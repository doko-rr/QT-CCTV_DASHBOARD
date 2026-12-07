import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"
import "../components"

Item {
    id: root

    required property var liveViewController
    required property var statusController
    property bool activeInShell: true
    property bool isFullscreen: false
    property bool isDesktopWindow: true
    property bool isXlWindow: true

    signal toggleFullscreenRequested()

    readonly property bool isMdWindow: width >= 768
    readonly property bool isSmallWindow: width >= 540

    property var branchesModel: parseJsonArray(liveViewController.branches_json)
    property var branchCamerasModel: parseJsonArray(liveViewController.branch_cameras_json)
    property int visibleTileCount: 0
    property real entranceOpacity: 0.0

    readonly property string formattedTileClock: "04/12/2026 " + root.statusController.server_clock_text.replace(/\./g, ":")

    readonly property int gridColumns: {
        if (root.liveViewController.focused_slot_index >= 0 || root.liveViewController.grid_size === 1) {
            return 1
        }
        var sz = root.liveViewController.grid_size
        if (sz === 4) return root.isSmallWindow ? 2 : 1
        if (sz === 9) return root.isMdWindow ? 3 : (root.isSmallWindow ? 2 : 1)
        if (sz === 16) return root.isDesktopWindow ? 4 : (root.isMdWindow ? 3 : (root.isSmallWindow ? 2 : 1))
        if (sz === 32) return root.isXlWindow ? 6 : (root.isDesktopWindow ? 4 : (root.isMdWindow ? 3 : (root.isSmallWindow ? 2 : 1)))
        return root.isXlWindow ? 5 : (root.isDesktopWindow ? 4 : (root.isMdWindow ? 3 : (root.isSmallWindow ? 2 : 1)))
    }

    function parseJsonArray(raw) {
        if (!raw || raw.length === 0) return []
        try {
            var parsed = JSON.parse(raw)
            return Array.isArray(parsed) ? parsed : []
        } catch (e) {
            return []
        }
    }

    // Update ListModel roles in-place so untouched CameraTile delegates keep playing uninterrupted.
    function syncSlotsModel() {
        var nextSlots = parseJsonArray(root.liveViewController.visible_slots_json)
        var targetCount = nextSlots.length

        while (slotsModel.count > targetCount) {
            slotsModel.remove(slotsModel.count - 1)
        }

        var visCount = 0
        for (var i = 0; i < targetCount; i++) {
            var s = nextSlots[i]
            if (s.is_visible) visCount += 1

            if (i >= slotsModel.count) {
                slotsModel.append(s)
            } else {
                var cur = slotsModel.get(i)
                if (cur.slot_index !== s.slot_index) slotsModel.setProperty(i, "slot_index", s.slot_index)
                if (cur.camera_id !== s.camera_id) slotsModel.setProperty(i, "camera_id", s.camera_id)
                if (cur.camera_name !== s.camera_name) slotsModel.setProperty(i, "camera_name", s.camera_name)
                if (cur.ip_address !== s.ip_address) slotsModel.setProperty(i, "ip_address", s.ip_address)
                if (cur.stream_url !== s.stream_url) slotsModel.setProperty(i, "stream_url", s.stream_url)
                if (cur.source_kind !== s.source_kind) slotsModel.setProperty(i, "source_kind", s.source_kind)
                if (cur.quality_label !== s.quality_label) slotsModel.setProperty(i, "quality_label", s.quality_label)
                if (cur.is_empty !== s.is_empty) slotsModel.setProperty(i, "is_empty", s.is_empty)
                if (cur.is_visible !== s.is_visible) slotsModel.setProperty(i, "is_visible", s.is_visible)
            }
        }
        root.visibleTileCount = visCount
    }

    ListModel {
        id: slotsModel
    }

    Connections {
        target: root.liveViewController
        function onVisible_slots_jsonChanged() {
            root.syncSlotsModel()
        }
    }

    Timer {
        id: searchDebounceTimer
        interval: 160
        repeat: false
        onTriggered: root.liveViewController.update_search_query(searchInput.text)
    }

    onActiveInShellChanged: {
        if (activeInShell) {
            entranceOpacity = 0.0
            fadeInAnim.restart()
        }
    }

    Component.onCompleted: {
        syncSlotsModel()
        entranceOpacity = 0.0
        fadeInAnim.restart()
    }

    NumberAnimation {
        id: fadeInAnim
        target: root
        property: "entranceOpacity"
        from: 0.0
        to: 1.0
        duration: 220
        easing.type: Easing.OutCubic
    }

    Keys.onEscapePressed: {
        if (root.liveViewController.focused_slot_index >= 0) {
            root.liveViewController.exit_focus()
        } else if (root.isFullscreen) {
            root.toggleFullscreenRequested()
        }
    }

    QuickPlaybackDialog {
        id: quickPlaybackDialog
    }

    ScrollView {
        id: scrollArea
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: scrollArea.availableWidth
            opacity: root.entranceOpacity
            spacing: VmsTheme.spaceMd

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: root.isDesktopWindow ? VmsTheme.space2xl : VmsTheme.spaceLg
                Layout.rightMargin: root.isDesktopWindow ? VmsTheme.space2xl : VmsTheme.spaceLg
                Layout.topMargin: VmsTheme.spaceMd
                Layout.bottomMargin: 48
                spacing: VmsTheme.spaceMd

                // Horizontal Control Toolbar
                Rectangle {
                    Layout.fillWidth: true
                    radius: VmsTheme.radiusMd
                    color: VmsTheme.cardSurface
                    border.width: 1
                    border.color: VmsTheme.borderSubtle
                    implicitHeight: toolbarFlow.implicitHeight + 16

                    Flow {
                        id: toolbarFlow
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 5

                        // Search Input (debounced 160ms so typing stays instant)
                        Rectangle {
                            width: root.isDesktopWindow ? 120 : 160
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: VmsTheme.cardSurface
                            border.width: searchInput.activeFocus ? 2 : 1
                            border.color: searchInput.activeFocus ? VmsTheme.focusRing : VmsTheme.borderControl

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 6
                                spacing: 5

                                VmsIcon {
                                    name: "search"
                                    size: 16
                                    color: VmsTheme.textSecondary
                                }

                                TextField {
                                    id: searchInput
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    placeholderText: "Cari kamera..."
                                    placeholderTextColor: VmsTheme.textSecondary
                                    color: VmsTheme.textPrimary
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textBodySm
                                    font.weight: Font.Medium
                                    background: Item {}
                                    padding: 0
                                    leftPadding: 0
                                    rightPadding: 0
                                    selectByMouse: true

                                    onTextEdited: searchDebounceTimer.restart()
                                    onAccepted: {
                                        searchDebounceTimer.stop()
                                        root.liveViewController.update_search_query(text)
                                    }
                                }

                                MouseArea {
                                    visible: searchInput.text.length > 0
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        searchDebounceTimer.stop()
                                        searchInput.text = ""
                                        root.liveViewController.update_search_query("")
                                    }

                                    VmsIcon {
                                        anchors.centerIn: parent
                                        name: "close"
                                        size: 14
                                        color: VmsTheme.textSecondary
                                    }
                                }
                            }
                        }

                        // Branch Selector Dropdown
                        ComboBox {
                            id: branchCombo
                            width: 166
                            height: root.isDesktopWindow ? 32 : 40
                            model: root.branchesModel
                            textRole: "label"
                            valueRole: "id"
                            currentIndex: {
                                for (var i = 0; i < root.branchesModel.length; i++) {
                                    if (root.branchesModel[i].id === root.liveViewController.active_branch_id) {
                                        return i
                                    }
                                }
                                return 0
                            }

                            onActivated: function(index) {
                                var chosen = root.branchesModel[index]
                                if (chosen) {
                                    root.liveViewController.select_branch(chosen.id, true)
                                }
                            }

                            background: Rectangle {
                                radius: VmsTheme.radiusDefault
                                color: VmsTheme.cardSurface
                                border.width: branchCombo.activeFocus ? 2 : 1
                                border.color: branchCombo.activeFocus ? VmsTheme.focusRing : VmsTheme.borderControl
                            }

                            contentItem: Text {
                                leftPadding: 10
                                rightPadding: 26
                                text: branchCombo.displayText
                                font.family: VmsTheme.fontSans
                                font.pixelSize: VmsTheme.textLabelMd
                                font.weight: Font.DemiBold
                                color: VmsTheme.textPrimary
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }

                            indicator: VmsIcon {
                                x: branchCombo.width - width - 6
                                y: (branchCombo.height - height) / 2
                                name: "arrow_drop_down"
                                size: 18
                                color: VmsTheme.textSecondary
                            }
                        }

                        // Grid Preset Segmented Control (1, 4, 9, 16, 25, 32)
                        Rectangle {
                            implicitWidth: gridTabsRow.implicitWidth + 4
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: VmsTheme.appBackground
                            border.width: 1
                            border.color: VmsTheme.borderControl

                            RowLayout {
                                id: gridTabsRow
                                anchors.centerIn: parent
                                spacing: 2

                                Repeater {
                                    model: [
                                        { size: 1, icon: "crop_square" },
                                        { size: 4, icon: "grid_view" },
                                        { size: 9, icon: "grid_on" },
                                        { size: 16, icon: "view_comfy_alt" },
                                        { size: 25, icon: "apps" },
                                        { size: 32, icon: "dataset" }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool selected: root.liveViewController.focused_slot_index < 0
                                                                         && root.liveViewController.grid_size === modelData.size

                                        implicitWidth: gridBtnRow.implicitWidth + 9
                                        height: root.isDesktopWindow ? 28 : 34
                                        radius: VmsTheme.radiusSm
                                        color: selected ? VmsTheme.primary : "transparent"

                                        Behavior on color {
                                            ColorAnimation { duration: VmsTheme.durationHoverReveal }
                                        }

                                        RowLayout {
                                            id: gridBtnRow
                                            anchors.centerIn: parent
                                            spacing: 3

                                            VmsIcon {
                                                name: modelData.icon
                                                size: 14
                                                color: selected ? VmsTheme.textOnPrimary : VmsTheme.textSecondary
                                            }

                                            Text {
                                                text: String(modelData.size)
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelMd
                                                font.weight: Font.DemiBold
                                                color: selected
                                                    ? VmsTheme.textOnPrimary
                                                    : (gridBtnHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary)
                                            }
                                        }

                                        HoverHandler { id: gridBtnHover; cursorShape: Qt.PointingHandCursor }
                                        TapHandler {
                                            onTapped: root.liveViewController.change_grid_size(modelData.size)
                                        }
                                    }
                                }
                            }
                        }

                        // Stream Quality Segmented Control (Otomatis, Main, Sub)
                        Rectangle {
                            implicitWidth: qualityTabsRow.implicitWidth + 4
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: VmsTheme.appBackground
                            border.width: 1
                            border.color: VmsTheme.borderControl

                            RowLayout {
                                id: qualityTabsRow
                                anchors.centerIn: parent
                                spacing: 2

                                Repeater {
                                    model: [
                                        { key: "auto", label: "Otomatis" },
                                        { key: "main", label: "Main" },
                                        { key: "sub", label: "Sub" }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool selected: root.liveViewController.stream_quality === modelData.key

                                        implicitWidth: qLbl.implicitWidth + 12
                                        height: root.isDesktopWindow ? 28 : 34
                                        radius: VmsTheme.radiusSm
                                        color: selected ? VmsTheme.primary : "transparent"

                                        Behavior on color {
                                            ColorAnimation { duration: VmsTheme.durationHoverReveal }
                                        }

                                        Text {
                                            id: qLbl
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: VmsTheme.fontSans
                                            font.pixelSize: VmsTheme.textLabelMd
                                            font.weight: Font.DemiBold
                                            color: selected
                                                ? VmsTheme.textOnPrimary
                                                : (qHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary)
                                        }

                                        HoverHandler { id: qHover; cursorShape: Qt.PointingHandCursor }
                                        TapHandler {
                                            onTapped: root.liveViewController.change_stream_quality(modelData.key)
                                        }
                                    }
                                }
                            }
                        }

                        // Back to Grid Button (visible only in Single-Camera Focus Mode)
                        Rectangle {
                            visible: root.liveViewController.focused_slot_index >= 0
                            implicitWidth: backGridRow.implicitWidth + 16
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: backGridHover.hovered ? VmsTheme.primaryHover : VmsTheme.primary

                            RowLayout {
                                id: backGridRow
                                anchors.centerIn: parent
                                spacing: 6

                                VmsIcon {
                                    name: "grid_view"
                                    size: 16
                                    color: VmsTheme.textOnPrimary
                                }

                                Text {
                                    text: "Kembali ke Grid (" + root.liveViewController.grid_size + ")"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textLabelMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textOnPrimary
                                }
                            }

                            HoverHandler { id: backGridHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: root.liveViewController.exit_focus()
                            }
                        }

                        // Autofill Button
                        Rectangle {
                            implicitWidth: autoRow.implicitWidth + 14
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: autoHover.hovered ? VmsTheme.appBackground : VmsTheme.cardSurface
                            border.width: 1
                            border.color: VmsTheme.borderControl

                            Behavior on color {
                                ColorAnimation { duration: VmsTheme.durationHoverReveal }
                            }

                            RowLayout {
                                id: autoRow
                                anchors.centerIn: parent
                                spacing: 6

                                VmsIcon {
                                    name: "refresh"
                                    size: 16
                                    color: VmsTheme.textSecondary
                                }

                                Text {
                                    text: "Isi otomatis"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textLabelMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textPrimary
                                }
                            }

                            HoverHandler { id: autoHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: root.liveViewController.autofill_slots()
                            }
                        }

                        // Fullscreen Button
                        Rectangle {
                            implicitWidth: fsRow.implicitWidth + 14
                            height: root.isDesktopWindow ? 32 : 40
                            radius: VmsTheme.radiusDefault
                            color: fsHover.hovered ? VmsTheme.appBackground : VmsTheme.cardSurface
                            border.width: 1
                            border.color: VmsTheme.borderControl

                            Behavior on color {
                                ColorAnimation { duration: VmsTheme.durationHoverReveal }
                            }

                            RowLayout {
                                id: fsRow
                                anchors.centerIn: parent
                                spacing: 6

                                VmsIcon {
                                    name: root.isFullscreen ? "fullscreen_exit" : "fullscreen"
                                    size: 16
                                    color: VmsTheme.textSecondary
                                }

                                Text {
                                    text: root.isFullscreen ? "Keluar penuh" : "Layar penuh"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textLabelMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textPrimary
                                }
                            }

                            HoverHandler { id: fsHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: root.toggleFullscreenRequested()
                            }
                        }
                    }
                }

                // Empty Search Result Notice
                Rectangle {
                    visible: root.visibleTileCount === 0 && root.liveViewController.search_query.length > 0
                    Layout.fillWidth: true
                    implicitHeight: 140
                    radius: VmsTheme.radiusMd
                    color: VmsTheme.cardSurface
                    border.width: 1
                    border.color: VmsTheme.borderSubtle

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        VmsIcon {
                            Layout.alignment: Qt.AlignHCenter
                            name: "videocam_off"
                            size: 24
                            color: VmsTheme.textSecondary
                        }

                        Text {
                            text: "Tidak ada kamera yang cocok dengan pencarian \"" + root.liveViewController.search_query + "\""
                            font.family: VmsTheme.fontSans
                            font.pixelSize: VmsTheme.textBodySm
                            font.weight: Font.Medium
                            color: VmsTheme.textSecondary
                        }
                    }
                }

                // Multi-Camera Matrix using fixed-width Grid so 1 search match stays compact
                Item {
                    id: gridContainer
                    Layout.fillWidth: true
                    implicitHeight: cameraGrid.implicitHeight

                    readonly property real tileWidth: Math.max(
                        120,
                        (width - (root.gridColumns - 1) * VmsTheme.spaceSm) / root.gridColumns
                    )

                    Grid {
                        id: cameraGrid
                        width: parent.width
                        columns: root.gridColumns
                        spacing: VmsTheme.spaceSm

                        Repeater {
                            model: slotsModel

                            delegate: CameraTile {
                                required property int slot_index
                                required property bool is_empty
                                required property bool is_visible
                                required property string camera_id
                                required property string camera_name
                                required property string ip_address
                                required property string stream_url
                                required property string source_kind
                                required property string quality_label

                                visible: is_visible
                                width: gridContainer.tileWidth
                                height: Math.round(gridContainer.tileWidth * 9 / 16)
                                slotIndex: slot_index
                                isEmpty: is_empty
                                cameraId: camera_id
                                cameraName: camera_name
                                ipAddress: ip_address
                                streamUrl: stream_url
                                sourceKind: source_kind
                                qualityLabel: quality_label
                                branchCameras: root.branchCamerasModel
                                tileClockText: root.formattedTileClock
                                snapshotsDirUrl: root.liveViewController.snapshots_dir_url
                                playbackEnabled: root.activeInShell && is_visible && !is_empty

                                onToggleFocusRequested: function(idx) {
                                    root.liveViewController.toggle_focus_slot(idx)
                                }
                                onClearSlotRequested: function(idx) {
                                    root.liveViewController.clear_slot(idx)
                                }
                                onAssignSlotRequested: function(idx, cid) {
                                    root.liveViewController.assign_slot(idx, cid)
                                }
                                onSnapshotTaken: function(camName) {
                                    root.liveViewController.notify_snapshot_saved(camName)
                                }
                                onQuickPlaybackRequested: function(slotData) {
                                    quickPlaybackDialog.openForCamera(slotData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
