import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtMultimedia
import com.vms.sentinel
import "../theme"

Rectangle {
    id: root

    required property int slotIndex
    required property bool isEmpty
    required property string cameraId
    required property string cameraName
    required property string ipAddress
    required property string streamUrl
    required property string sourceKind
    required property string qualityLabel
    required property var branchCameras
    required property string tileClockText
    required property string snapshotsDirUrl
    property bool playbackEnabled: true

    signal toggleFocusRequested(int slotIndex)
    signal clearSlotRequested(int slotIndex)
    signal assignSlotRequested(int slotIndex, string cameraId)
    signal snapshotTaken(string cameraName)
    signal quickPlaybackRequested(var slotData)

    function syncPlayback() {
        if (typeof mediaPlayer === "undefined") return
        if (!isEmpty && playbackEnabled && streamUrl.length > 0) {
            if (mediaPlayer.playbackState !== MediaPlayer.PlayingState) {
                mediaPlayer.play()
            }
        } else if (mediaPlayer.playbackState === MediaPlayer.PlayingState) {
            mediaPlayer.pause()
        }
    }

    onPlaybackEnabledChanged: syncPlayback()
    onIsEmptyChanged: syncPlayback()
    onStreamUrlChanged: syncPlayback()

    radius: VmsTheme.radiusDefault
    color: VmsTheme.viewport
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? VmsTheme.focusRing : VmsTheme.viewportBorder
    clip: true

    component TileActionButton: Rectangle {
        id: actBtn
        required property string iconName
        property color hoverBg: VmsTheme.primary
        signal triggered()

        width: 24
        height: 24
        radius: VmsTheme.radiusXs
        color: actHover.hovered ? hoverBg : "#D90B0F17"
        border.width: 1
        border.color: "#26FFFFFF"

        Behavior on color {
            ColorAnimation { duration: VmsTheme.durationHoverReveal }
        }

        VmsIcon {
            anchors.centerIn: parent
            name: actBtn.iconName
            size: 14
            color: VmsTheme.textOnPrimary
        }

        HoverHandler {
            id: actHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: actBtn.triggered()
        }
    }

    // Active Camera Feed
    Item {
        id: activeView
        anchors.fill: parent
        visible: !root.isEmpty

        MediaPlayer {
            id: mediaPlayer
            source: (!root.isEmpty && root.streamUrl.length > 0) ? root.streamUrl : ""
            loops: MediaPlayer.Infinite
            videoOutput: videoOutput

            Component.onCompleted: root.syncPlayback()
            onSourceChanged: root.syncPlayback()
        }

        VideoOutput {
            id: videoOutput
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
        }

        // Loading / Connecting Stream State
        Rectangle {
            anchors.fill: parent
            color: VmsTheme.viewport
            visible: mediaPlayer.error === MediaPlayer.NoError
                     && (mediaPlayer.mediaStatus === MediaPlayer.LoadingMedia
                         || mediaPlayer.mediaStatus === MediaPlayer.NoMedia)

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6

                VmsIcon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "videocam"
                    size: 22
                    color: VmsTheme.viewportMuted
                }

                Text {
                    text: "Menghubungkan stream..."
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.viewportMuted
                }
            }
        }

        // Stream Error / Reconnect Overlay
        Rectangle {
            anchors.fill: parent
            color: VmsTheme.viewport
            visible: mediaPlayer.error !== MediaPlayer.NoError

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 8

                VmsIcon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "videocam_off"
                    size: 22
                    color: VmsTheme.danger
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Koneksi terputus"
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.viewportMuted
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: retryLbl.implicitWidth + 16
                    height: 26
                    radius: VmsTheme.radiusSm
                    color: retryHover.hovered ? VmsTheme.primaryHover : VmsTheme.primary

                    Text {
                        id: retryLbl
                        anchors.centerIn: parent
                        text: "Hubungkan ulang"
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textLabelSm
                        font.weight: Font.DemiBold
                        color: VmsTheme.textOnPrimary
                    }

                    HoverHandler {
                        id: retryHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            var src = mediaPlayer.source
                            mediaPlayer.source = ""
                            mediaPlayer.source = src
                            mediaPlayer.play()
                        }
                    }
                }
            }
        }

        // Top Dark Scrim for WCAG AA Contrast
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 64
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#D9000000" }
                GradientStop { position: 0.55; color: "#80000000" }
                GradientStop { position: 1.0; color: "#00000000" }
            }
        }

        // Bottom Dark Scrim
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 56
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 0.45; color: "#80000000" }
                GradientStop { position: 1.0; color: "#D9000000" }
            }
        }

        // Shutter Flash Overlay
        Rectangle {
            id: shutterOverlay
            anchors.fill: parent
            color: VmsTheme.textOnPrimary
            opacity: 0.0

            NumberAnimation on opacity {
                id: shutterAnim
                running: false
                from: 0.9
                to: 0.0
                duration: 300
                easing.type: Easing.OutCubic
            }
        }

        // Double-click tile to focus
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onClicked: root.forceActiveFocus()
            onDoubleClicked: root.toggleFocusRequested(root.slotIndex)
        }

        // Header Overlay: Camera Name + LIVE Badge
        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.cameraName
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textLabelMd
                font.weight: Font.DemiBold
                color: VmsTheme.textOnPrimary
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: liveBadgeRow.implicitWidth + 12
                implicitHeight: 18
                radius: VmsTheme.radiusXs
                color: VmsTheme.danger

                RowLayout {
                    id: liveBadgeRow
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        width: 6
                        height: 6
                        radius: VmsTheme.radiusFull
                        color: VmsTheme.textOnPrimary

                        SequentialAnimation on opacity {
                            running: !root.isEmpty && root.playbackEnabled
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.35; duration: 850; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.35; to: 1.0; duration: 850; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        text: "LIVE"
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textMicroBadge
                        font.weight: Font.Bold
                        font.letterSpacing: 0.6
                        color: VmsTheme.textOnDanger
                    }
                }
            }
        }

        // Footer Overlay: Live Timestamp + Hover Action Bar
        RowLayout {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottomMargin: 8
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: root.tileClockText
                font.family: VmsTheme.fontMono
                font.pixelSize: VmsTheme.textMonoSm
                font.weight: Font.Medium
                color: VmsTheme.textOnPrimary
                elide: Text.ElideRight
            }

            RowLayout {
                id: actionBar
                spacing: 4
                opacity: (tileHover.hovered || root.activeFocus) ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation { duration: VmsTheme.durationHoverReveal; easing.type: Easing.OutCubic }
                }

                TileActionButton {
                    iconName: "photo_camera"
                    onTriggered: {
                        shutterAnim.restart()
                        if (root.snapshotsDirUrl && root.snapshotsDirUrl.length > 0) {
                            var safeId = (root.cameraId || "cam").replace(/[^a-zA-Z0-9_-]/g, "_")
                            var stamp = root.tileClockText.replace(/[^0-9]/g, "")
                            var baseDir = root.snapshotsDirUrl.replace(/^file:\/\/\//, "")
                            videoOutput.grabToImage(function(result) {
                                result.saveToFile(baseDir + "/" + safeId + "_" + stamp + ".png")
                            })
                        }
                        root.snapshotTaken(root.cameraName)
                    }
                }

                TileActionButton {
                    iconName: "history"
                    onTriggered: root.quickPlaybackRequested({
                        slot_index: root.slotIndex,
                        camera_id: root.cameraId,
                        camera_name: root.cameraName,
                        ip_address: root.ipAddress,
                        stream_url: root.streamUrl,
                        source_kind: root.sourceKind,
                        quality_label: root.qualityLabel
                    })
                }

                TileActionButton {
                    iconName: "fullscreen"
                    onTriggered: root.toggleFocusRequested(root.slotIndex)
                }

                TileActionButton {
                    iconName: "close"
                    hoverBg: VmsTheme.danger
                    onTriggered: root.clearSlotRequested(root.slotIndex)
                }
            }
        }

        HoverHandler { id: tileHover }
    }

    // Empty Slot View ("Tile kosong")
    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 24
        visible: root.isEmpty
        spacing: 6

        VmsIcon {
            Layout.alignment: Qt.AlignHCenter
            name: "videocam_off"
            size: 24
            color: VmsTheme.viewportMuted
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Tile kosong"
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelSm
            font.weight: Font.Medium
            color: VmsTheme.viewportMuted
        }

        ComboBox {
            id: assignCombo
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 180
            implicitWidth: Math.min(180, parent.width)
            implicitHeight: 28
            model: {
                var items = [{ id: "", name: "- pilih kamera -" }]
                if (root.branchCameras) {
                    for (var i = 0; i < root.branchCameras.length; i++) {
                        items.push(root.branchCameras[i])
                    }
                }
                return items
            }
            textRole: "name"
            valueRole: "id"
            currentIndex: 0

            onActivated: function(index) {
                var chosen = model[index]
                if (chosen && chosen.id && chosen.id.length > 0) {
                    root.assignSlotRequested(root.slotIndex, chosen.id)
                    currentIndex = 0
                }
            }

            background: Rectangle {
                radius: VmsTheme.radiusSm
                color: "#0F172A"
                border.width: assignCombo.activeFocus ? 2 : 1
                border.color: assignCombo.activeFocus ? VmsTheme.focusRing : VmsTheme.viewportBorder
            }

            contentItem: Text {
                leftPadding: 10
                rightPadding: 24
                text: assignCombo.displayText
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textLabelSm
                font.weight: Font.Medium
                color: VmsTheme.viewportMuted
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            indicator: VmsIcon {
                x: assignCombo.width - width - 6
                y: (assignCombo.height - height) / 2
                name: "arrow_drop_down"
                size: 16
                color: VmsTheme.viewportMuted
            }
        }
    }
}
