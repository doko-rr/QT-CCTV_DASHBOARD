import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtMultimedia
import com.vms.sentinel
import "../theme"

Dialog {
    id: root

    property var cameraData: null

    function openForCamera(slotData) {
        cameraData = slotData
        open()
        previewPlayer.play()
    }

    onClosed: previewPlayer.stop()

    modal: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(680, parent ? parent.width - 32 : 680)
    padding: 0

    background: Rectangle {
        radius: VmsTheme.radiusMd
        color: VmsTheme.cardSurface
        border.width: 1
        border.color: VmsTheme.borderSubtle
    }

    contentItem: ColumnLayout {
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: VmsTheme.spaceLg
            spacing: VmsTheme.spaceSm

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "Playback Cepat " + VmsTheme.middleDot + " " + (root.cameraData ? root.cameraData.camera_name : "")
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textHeadlineMd
                    font.weight: Font.DemiBold
                    color: VmsTheme.textPrimary
                }

                Text {
                    text: root.cameraData
                        ? ("IP " + root.cameraData.ip_address + " " + VmsTheme.middleDot + " "
                           + root.cameraData.quality_label + " " + VmsTheme.middleDot + " " + root.cameraData.source_kind)
                        : ""
                    font.family: VmsTheme.fontMono
                    font.pixelSize: VmsTheme.textMonoSm
                    color: VmsTheme.textSecondary
                }
            }

            MouseArea {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.close()

                Rectangle {
                    anchors.fill: parent
                    radius: VmsTheme.radiusDefault
                    color: parent.containsMouse ? VmsTheme.appBackground : "transparent"
                }

                VmsIcon {
                    anchors.centerIn: parent
                    name: "close"
                    size: 18
                    color: VmsTheme.textSecondary
                }
            }
        }

        // Video Viewport
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            color: VmsTheme.viewport

            MediaPlayer {
                id: previewPlayer
                source: root.cameraData ? (root.cameraData.stream_url || "") : ""
                loops: MediaPlayer.Infinite
                videoOutput: previewVideoOut
            }

            VideoOutput {
                id: previewVideoOut
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectFit
            }
        }

        // Simple Transport Bar
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: VmsTheme.spaceMd
            spacing: VmsTheme.spaceSm

            Rectangle {
                implicitWidth: playRow.implicitWidth + 20
                height: 32
                radius: VmsTheme.radiusDefault
                color: playHover.hovered ? VmsTheme.primaryHover : VmsTheme.primary

                RowLayout {
                    id: playRow
                    anchors.centerIn: parent
                    spacing: 4

                    VmsIcon {
                        name: previewPlayer.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                        size: 16
                        color: VmsTheme.textOnPrimary
                    }

                    Text {
                        text: previewPlayer.playbackState === MediaPlayer.PlayingState ? "Jeda" : "Putar"
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textLabelMd
                        font.weight: Font.DemiBold
                        color: VmsTheme.textOnPrimary
                    }
                }

                HoverHandler { id: playHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (previewPlayer.playbackState === MediaPlayer.PlayingState) previewPlayer.pause()
                        else previewPlayer.play()
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.cameraData ? (root.cameraData.stream_url || "") : ""
                font.family: VmsTheme.fontMono
                font.pixelSize: VmsTheme.textMonoSm
                color: VmsTheme.textSecondary
                elide: Text.ElideMiddle
            }
        }
    }
}
