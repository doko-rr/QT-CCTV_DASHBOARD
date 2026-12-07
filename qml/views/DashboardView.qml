import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"
import "../components"

Item {
    id: root

    required property var dashboardController
    property bool isDesktopWindow: width >= 1000
    property bool isXlWindow: width >= 1040

    signal openBranchLiveView(string branchId, string branchName)

    readonly property bool isXl: isXlWindow
    readonly property bool isDesktop: isDesktopWindow
    readonly property bool isSmallUp: width >= 540

    property var branchesModel: parseJsonArray(dashboardController.branches_json)
    property var alarmsModel: parseJsonArray(dashboardController.alarms_json)
    property var storageModel: parseJsonArray(dashboardController.storage_volumes_json)
    property bool storageHighlighted: false
    property bool barsRevealed: false
    property real entranceOpacity: 0.0
    property real entranceShift: 10.0

    function parseJsonArray(raw) {
        if (!raw || raw.length === 0) return []
        try {
            var parsed = JSON.parse(raw)
            return Array.isArray(parsed) ? parsed : []
        } catch (e) {
            return []
        }
    }

    function scrollToItem(targetItem) {
        var flick = scrollArea.contentItem
        if (!flick || !targetItem) return
        var mapped = targetItem.mapToItem(contentColumn, 0, 0)
        var maxY = Math.max(0, flick.contentHeight - flick.height)
        scrollAnim.to = Math.min(maxY, Math.max(0, mapped.y - 12))
        scrollAnim.restart()
    }

    Component.onCompleted: {
        entranceAnim.restart()
        revealBarsTimer.restart()
    }

    ParallelAnimation {
        id: entranceAnim
        NumberAnimation {
            target: root
            property: "entranceOpacity"
            from: 0.0
            to: 1.0
            duration: 240
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "entranceShift"
            from: 10.0
            to: 0.0
            duration: 260
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: revealBarsTimer
        interval: 80
        repeat: false
        onTriggered: root.barsRevealed = true
    }

    Timer {
        id: highlightResetTimer
        interval: 1200
        repeat: false
        onTriggered: root.storageHighlighted = false
    }

    NumberAnimation {
        id: scrollAnim
        target: scrollArea.contentItem
        property: "contentY"
        duration: 280
        easing.type: Easing.OutCubic
    }

    // Skeleton pulse opacity while refreshing dummy API
    property real refreshPulseOpacity: 1.0
    SequentialAnimation on refreshPulseOpacity {
        running: root.dashboardController.is_refreshing
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.55; duration: 420; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.55; to: 1.0; duration: 420; easing.type: Easing.InOutSine }
        onRunningChanged: {
            if (!running) root.refreshPulseOpacity = 1.0
        }
    }

    component KpiCard: Rectangle {
        id: kpiCard
        required property string title
        required property string value
        required property string subText
        required property string iconName
        property color iconColor: VmsTheme.primary
        property color valueColor: VmsTheme.textPrimary
        property string linkText: ""

        signal linkClicked()

        radius: VmsTheme.radiusMd
        color: VmsTheme.cardSurface
        border.width: 1
        border.color: kpiHover.hovered ? VmsTheme.borderControl : VmsTheme.borderSubtle
        implicitHeight: kpiInner.implicitHeight + 32
        opacity: root.refreshPulseOpacity

        Behavior on border.color {
            ColorAnimation { duration: VmsTheme.durationHoverReveal }
        }

        HoverHandler { id: kpiHover }

        ColumnLayout {
            id: kpiInner
            anchors.fill: parent
            anchors.margins: VmsTheme.spaceLg
            spacing: VmsTheme.spaceSm

            RowLayout {
                Layout.fillWidth: true
                spacing: VmsTheme.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: kpiCard.title
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelMd
                    font.weight: Font.DemiBold
                    color: VmsTheme.textSecondary
                }

                VmsIcon {
                    name: kpiCard.iconName
                    size: 18
                    color: kpiCard.iconColor
                }
            }

            Text {
                Layout.fillWidth: true
                text: kpiCard.value
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textHeadlineLg
                font.weight: Font.Bold
                color: kpiCard.valueColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VmsTheme.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: kpiCard.subText
                    wrapMode: Text.WordWrap
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.textSecondary
                }

                MouseArea {
                    visible: kpiCard.linkText.length > 0
                    implicitWidth: linkLbl.implicitWidth
                    implicitHeight: linkLbl.implicitHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: kpiCard.linkClicked()

                    Text {
                        id: linkLbl
                        text: kpiCard.linkText
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textLabelSm
                        font.weight: Font.Medium
                        color: parent.containsMouse ? VmsTheme.primaryHover : VmsTheme.primary
                    }
                }
            }
        }
    }

    ScrollView {
        id: scrollArea
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            id: contentColumn
            width: scrollArea.availableWidth
            opacity: root.entranceOpacity
            transform: Translate { y: root.entranceShift }
            spacing: VmsTheme.spaceLg

            Item { height: 0 }

            // Workspace inner padding wrapper
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: root.isDesktop ? VmsTheme.space2xl : VmsTheme.spaceLg
                Layout.rightMargin: root.isDesktop ? VmsTheme.space2xl : VmsTheme.spaceLg
                Layout.topMargin: VmsTheme.spaceLg
                Layout.bottomMargin: 48
                spacing: VmsTheme.spaceLg

                // Row 1: 4 KPI Summary Cards
                GridLayout {
                    Layout.fillWidth: true
                    columns: root.isXl ? 4 : (root.isSmallUp ? 2 : 1)
                    columnSpacing: VmsTheme.spaceMd
                    rowSpacing: VmsTheme.spaceMd

                    KpiCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        title: "Total Kamera"
                        value: root.dashboardController.total_cameras_value
                        subText: root.dashboardController.total_cameras_sub
                        iconName: "videocam"
                        iconColor: VmsTheme.primary
                    }

                    KpiCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        title: "Cabang Aktif"
                        value: root.dashboardController.active_branches_value
                        subText: root.dashboardController.active_branches_sub
                        iconName: "domain"
                        iconColor: VmsTheme.primary
                    }

                    KpiCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        title: "Event & Alarm Aktif"
                        value: String(root.dashboardController.active_alarms_count)
                        subText: root.dashboardController.active_alarms_sub
                        iconName: "notifications_active"
                        iconColor: VmsTheme.danger
                        valueColor: VmsTheme.danger
                        linkText: "Tinjau sekarang"
                        onLinkClicked: root.scrollToItem(alarmPanelCard)
                    }

                    KpiCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        title: "Kapasitas Storage"
                        value: root.dashboardController.storage_percent_value
                        subText: root.dashboardController.storage_detail_sub
                        iconName: "hard_drive"
                        iconColor: VmsTheme.primary
                    }
                }

                // Row 2: Branch Table (~65%) + Active Alarms Panel (~35%)
                GridLayout {
                    Layout.fillWidth: true
                    columns: root.isDesktop ? 20 : 1
                    columnSpacing: VmsTheme.spaceMd
                    rowSpacing: VmsTheme.spaceMd

                    // Branch Camera Status Table
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: root.isDesktop ? 65 : 100
                        Layout.columnSpan: root.isDesktop ? 13 : 1
                        radius: VmsTheme.radiusMd
                        color: VmsTheme.cardSurface
                        border.width: 1
                        border.color: VmsTheme.borderSubtle
                        implicitHeight: branchCardCol.implicitHeight
                        opacity: root.refreshPulseOpacity

                        ColumnLayout {
                            id: branchCardCol
                            anchors.fill: parent
                            spacing: 0

                            // Card Header
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: VmsTheme.spaceLg
                                Layout.rightMargin: VmsTheme.spaceLg
                                Layout.topMargin: VmsTheme.spaceMd
                                Layout.bottomMargin: VmsTheme.spaceMd

                                Text {
                                    Layout.fillWidth: true
                                    text: "Ringkasan per Cabang"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textHeadlineMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textPrimary
                                }

                                Text {
                                    text: root.dashboardController.branch_count_label
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textLabelSm
                                    font.weight: Font.Medium
                                    color: VmsTheme.textSecondary
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: VmsTheme.borderSubtle
                            }

                            // Horizontal scroll container for narrow viewports
                            Flickable {
                                id: branchTableScroll
                                Layout.fillWidth: true
                                Layout.preferredHeight: tableContentCol.implicitHeight
                                contentWidth: Math.max(width, 548)
                                contentHeight: tableContentCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                ColumnLayout {
                                    id: tableContentCol
                                    width: branchTableScroll.contentWidth
                                    spacing: 0

                                    // Table Header Row
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 36
                                        color: VmsTheme.appBackground

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            height: 1
                                            color: VmsTheme.borderSubtle
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: VmsTheme.spaceLg
                                            anchors.rightMargin: VmsTheme.spaceLg
                                            spacing: VmsTheme.spaceSm

                                            Text {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 112
                                                text: "Cabang"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                            Text {
                                                Layout.preferredWidth: 74
                                                horizontalAlignment: Text.AlignRight
                                                text: "Total Kamera"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                            Text {
                                                Layout.preferredWidth: 56
                                                horizontalAlignment: Text.AlignRight
                                                text: "Merekam"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                            Text {
                                                Layout.preferredWidth: 42
                                                horizontalAlignment: Text.AlignRight
                                                text: "Offline"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                            Text {
                                                Layout.preferredWidth: 96
                                                text: "Status Node"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                            Text {
                                                Layout.preferredWidth: 88
                                                horizontalAlignment: Text.AlignRight
                                                text: "Aksi"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textSecondary
                                            }
                                        }
                                    }

                                    // Table Rows
                                    Repeater {
                                        model: root.branchesModel

                                        delegate: Rectangle {
                                            required property var modelData
                                            required property int index

                                            readonly property bool isWarning: modelData.status_kind === "warning"

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 48
                                            color: rowHover.hovered ? VmsTheme.appBackground : VmsTheme.cardSurface

                                            Behavior on color {
                                                ColorAnimation { duration: VmsTheme.durationHoverReveal }
                                            }

                                            HoverHandler { id: rowHover }

                                            Rectangle {
                                                visible: index < root.branchesModel.length - 1
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: 1
                                                color: VmsTheme.borderSubtle
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: VmsTheme.spaceLg
                                                anchors.rightMargin: VmsTheme.spaceLg
                                                spacing: VmsTheme.spaceSm

                                                Text {
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 112
                                                    text: modelData.name
                                                    font.family: VmsTheme.fontSans
                                                    font.pixelSize: VmsTheme.textBodySm
                                                    font.weight: Font.Medium
                                                    color: VmsTheme.textPrimary
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    Layout.preferredWidth: 74
                                                    horizontalAlignment: Text.AlignRight
                                                    text: modelData.total_cameras
                                                    font.family: VmsTheme.fontMono
                                                    font.pixelSize: VmsTheme.textMonoMd
                                                    font.weight: Font.Medium
                                                    color: VmsTheme.textPrimary
                                                }
                                                Text {
                                                    Layout.preferredWidth: 56
                                                    horizontalAlignment: Text.AlignRight
                                                    text: modelData.recording_cameras
                                                    font.family: VmsTheme.fontMono
                                                    font.pixelSize: VmsTheme.textMonoMd
                                                    font.weight: Font.Medium
                                                    color: VmsTheme.textPrimary
                                                }
                                                Text {
                                                    Layout.preferredWidth: 42
                                                    horizontalAlignment: Text.AlignRight
                                                    text: modelData.offline_cameras
                                                    font.family: VmsTheme.fontMono
                                                    font.pixelSize: VmsTheme.textMonoMd
                                                    font.weight: Font.Medium
                                                    color: modelData.offline_cameras > 0 ? VmsTheme.danger : VmsTheme.textSecondary
                                                }

                                                Item {
                                                    Layout.preferredWidth: 96
                                                    Layout.preferredHeight: 24

                                                    Rectangle {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        implicitWidth: statusPillRow.implicitWidth + 18
                                                        implicitHeight: 22
                                                        radius: VmsTheme.radiusFull
                                                        color: isWarning ? VmsTheme.warningSurface : VmsTheme.successSurface
                                                        border.width: isWarning ? 0 : 1
                                                        border.color: VmsTheme.successBorder

                                                        RowLayout {
                                                            id: statusPillRow
                                                            anchors.centerIn: parent
                                                            spacing: 6

                                                            Rectangle {
                                                                width: 6
                                                                height: 6
                                                                radius: VmsTheme.radiusFull
                                                                color: isWarning ? VmsTheme.warning : VmsTheme.successDot
                                                            }

                                                            Text {
                                                                text: modelData.status_label
                                                                font.family: VmsTheme.fontSans
                                                                font.pixelSize: VmsTheme.textLabelSm
                                                                font.weight: Font.Medium
                                                                color: isWarning ? VmsTheme.textOnWarningSurface : VmsTheme.textOnSuccessSurface
                                                            }
                                                        }
                                                    }
                                                }

                                                Item {
                                                    Layout.preferredWidth: 88
                                                    Layout.preferredHeight: 28

                                                    Rectangle {
                                                        anchors.right: parent.right
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        implicitWidth: liveBtnRow.implicitWidth + 16
                                                        height: 28
                                                        radius: VmsTheme.radiusDefault
                                                        color: liveBtnHover.hovered ? VmsTheme.primarySubtle : VmsTheme.cardSurface
                                                        border.width: 1
                                                        border.color: VmsTheme.borderControl

                                                        Behavior on color {
                                                            ColorAnimation { duration: VmsTheme.durationHoverReveal }
                                                        }

                                                        RowLayout {
                                                            id: liveBtnRow
                                                            anchors.centerIn: parent
                                                            spacing: 4

                                                            Text {
                                                                text: "Live View"
                                                                font.family: VmsTheme.fontSans
                                                                font.pixelSize: VmsTheme.textLabelSm
                                                                font.weight: Font.Medium
                                                                color: VmsTheme.primary
                                                            }

                                                            VmsIcon {
                                                                name: "arrow_forward"
                                                                size: 14
                                                                color: VmsTheme.primary
                                                            }
                                                        }

                                                        HoverHandler {
                                                            id: liveBtnHover
                                                            cursorShape: Qt.PointingHandCursor
                                                        }

                                                        TapHandler {
                                                            onTapped: root.openBranchLiveView(modelData.id, modelData.name)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }

                    // Active Alarms Panel
                    Rectangle {
                        id: alarmPanelCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: root.isDesktop ? 35 : 100
                        Layout.columnSpan: root.isDesktop ? 7 : 1
                        radius: VmsTheme.radiusMd
                        color: VmsTheme.cardSurface
                        border.width: 1
                        border.color: VmsTheme.borderSubtle
                        implicitHeight: alarmPanelCol.implicitHeight

                        ColumnLayout {
                            id: alarmPanelCol
                            anchors.fill: parent
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: VmsTheme.spaceLg
                                Layout.rightMargin: VmsTheme.spaceLg
                                Layout.topMargin: VmsTheme.spaceMd
                                Layout.bottomMargin: VmsTheme.spaceMd

                                Text {
                                    Layout.fillWidth: true
                                    text: "Alarm Membutuhkan Tindakan"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textHeadlineMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textPrimary
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: VmsTheme.borderSubtle
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.margins: VmsTheme.spaceMd
                                spacing: 10

                                Repeater {
                                    model: root.alarmsModel

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isCritical: modelData.severity === "critical"

                                        Layout.fillWidth: true
                                        radius: VmsTheme.radiusDefault
                                        color: VmsTheme.appBackground
                                        border.width: 1
                                        border.color: VmsTheme.borderSubtle
                                        implicitHeight: alarmItemCol.implicitHeight + 24
                                        opacity: modelData.acknowledged ? 0.6 : 1.0

                                        Behavior on opacity {
                                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                                        }

                                        ColumnLayout {
                                            id: alarmItemCol
                                            anchors.fill: parent
                                            anchors.margins: VmsTheme.spaceMd
                                            spacing: VmsTheme.spaceSm

                                            RowLayout {
                                                Layout.fillWidth: true

                                                Rectangle {
                                                    implicitWidth: alarmBadgeLbl.implicitWidth + 16
                                                    implicitHeight: 20
                                                    radius: VmsTheme.radiusXs
                                                    color: isCritical ? VmsTheme.danger : VmsTheme.warningSurface

                                                    Text {
                                                        id: alarmBadgeLbl
                                                        anchors.centerIn: parent
                                                        text: modelData.badge_label
                                                        font.family: VmsTheme.fontSans
                                                        font.pixelSize: VmsTheme.textMicroBadge
                                                        font.weight: Font.Bold
                                                        color: isCritical ? VmsTheme.textOnDanger : VmsTheme.textOnWarningSurface
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                Text {
                                                    text: modelData.timestamp
                                                    font.family: VmsTheme.fontMono
                                                    font.pixelSize: VmsTheme.textMonoSm
                                                    font.weight: Font.Medium
                                                    color: VmsTheme.textSecondary
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.message
                                                wrapMode: Text.WordWrap
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textBodySm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textPrimary
                                            }

                                            RowLayout {
                                                Layout.fillWidth: true

                                                Item { Layout.fillWidth: true }

                                                Rectangle {
                                                    implicitWidth: actionLbl.implicitWidth + 20
                                                    height: 28
                                                    radius: VmsTheme.radiusDefault
                                                    color: (!modelData.acknowledged && actionHover.hovered)
                                                        ? VmsTheme.primarySubtle
                                                        : VmsTheme.cardSurface
                                                    border.width: 1
                                                    border.color: VmsTheme.borderControl

                                                    Behavior on color {
                                                        ColorAnimation { duration: VmsTheme.durationHoverReveal }
                                                    }

                                                    Text {
                                                        id: actionLbl
                                                        anchors.centerIn: parent
                                                        text: modelData.action_label
                                                        font.family: VmsTheme.fontSans
                                                        font.pixelSize: VmsTheme.textLabelSm
                                                        font.weight: Font.Medium
                                                        color: VmsTheme.textPrimary
                                                    }

                                                    HoverHandler {
                                                        id: actionHover
                                                        cursorShape: modelData.acknowledged ? Qt.ArrowCursor : Qt.PointingHandCursor
                                                    }

                                                    TapHandler {
                                                        enabled: !modelData.acknowledged
                                                        onTapped: {
                                                            if (modelData.action_type === "acknowledge") {
                                                                root.dashboardController.acknowledge_alarm(modelData.id)
                                                            } else if (modelData.action_type === "check_storage") {
                                                                root.scrollToItem(storageCard)
                                                                root.storageHighlighted = true
                                                                highlightResetTimer.restart()
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }
                }

                // Row 3: Bitrate Chart (50%) + Node & Storage Health (50%)
                GridLayout {
                    Layout.fillWidth: true
                    columns: root.isDesktop ? 2 : 1
                    columnSpacing: VmsTheme.spaceMd
                    rowSpacing: VmsTheme.spaceMd

                    VmsBitrateChart {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 50
                        rangeKey: root.dashboardController.chart_range_key
                        subtitle: root.dashboardController.chart_subtitle
                        chartJson: root.dashboardController.chart_json
                        onRangeSelected: function(key) {
                            root.dashboardController.set_chart_range(key)
                        }
                    }

                    Rectangle {
                        id: storageCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 50
                        radius: VmsTheme.radiusMd
                        color: VmsTheme.cardSurface
                        border.width: root.storageHighlighted ? 2 : 1
                        border.color: root.storageHighlighted ? VmsTheme.focusRing : VmsTheme.borderSubtle
                        implicitHeight: storageCol.implicitHeight + (VmsTheme.spaceLg * 2)

                        Behavior on border.color {
                            ColorAnimation { duration: 250 }
                        }

                        ColumnLayout {
                            id: storageCol
                            anchors.fill: parent
                            anchors.margins: VmsTheme.spaceLg
                            spacing: VmsTheme.spaceMd

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: "Kapasitas Node & Storage"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textHeadlineMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textPrimary
                                }

                                Text {
                                    text: root.dashboardController.storage_summary_label
                                    font.family: VmsTheme.fontMono
                                    font.pixelSize: VmsTheme.textMonoSm
                                    font.weight: Font.Medium
                                    color: VmsTheme.textSecondary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 14

                                Item { Layout.fillHeight: true }

                                Repeater {
                                    model: root.storageModel

                                    delegate: ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 6

                                        RowLayout {
                                            Layout.fillWidth: true

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textBodySm
                                                font.weight: Font.Medium
                                                color: VmsTheme.textPrimary
                                            }

                                            Text {
                                                text: modelData.usage_label
                                                font.family: VmsTheme.fontMono
                                                font.pixelSize: VmsTheme.textMonoSm
                                                font.weight: Font.Medium
                                                color: modelData.is_warning ? VmsTheme.textOnWarningSurface : VmsTheme.textSecondary
                                            }
                                        }

                                        Rectangle {
                                            id: progressTrack
                                            Layout.fillWidth: true
                                            height: 8
                                            radius: VmsTheme.radiusFull
                                            color: VmsTheme.appBackground
                                            border.width: 1
                                            border.color: VmsTheme.borderSubtle
                                            clip: true

                                            Rectangle {
                                                anchors.left: parent.left
                                                anchors.top: parent.top
                                                anchors.bottom: parent.bottom
                                                radius: VmsTheme.radiusFull
                                                color: modelData.is_warning ? VmsTheme.warning : VmsTheme.primary
                                                width: root.barsRevealed
                                                    ? Math.round(progressTrack.width * (Math.min(100, modelData.percent) / 100.0))
                                                    : 0

                                                Behavior on width {
                                                    NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
                                                }
                                            }
                                        }
                                    }
                                }

                                Item { Layout.fillHeight: true }
                            }
                        }
                    }
                }
            }
        }
    }
}
