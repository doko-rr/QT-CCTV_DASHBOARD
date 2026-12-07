import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

Rectangle {
    id: root

    property string activeRoute: "dashboard"
    property int unreadAlarmCount: 0
    property string roleLabel: "Administrator"
    property bool drawerMode: false

    signal routeSelected(string routeId, string routeTitle)
    signal closeDrawerRequested()

    readonly property var primaryItems: [
        { id: "dashboard", label: "Dashboard", icon: "dashboard", badge: 0 },
        { id: "live_view", label: "Live View", icon: "grid_view", badge: 0 },
        { id: "playback", label: "Playback", icon: "history", badge: 0 },
        { id: "event_alarm", label: "Event & Alarm", icon: "notifications", badge: unreadAlarmCount },
        { id: "export", label: "Export", icon: "download", badge: 0 }
    ]

    readonly property var manageItems: [
        { id: "cabang", label: "Cabang", icon: "domain" },
        { id: "kamera", label: "Kamera", icon: "linked_camera" },
        { id: "node_kompresi", label: "Node Kompresi", icon: "dns" },
        { id: "pengguna", label: "Pengguna", icon: "group" },
        { id: "storage", label: "Storage", icon: "hard_drive" }
    ]

    readonly property var systemItems: [
        { id: "audit_log", label: "Audit Log", icon: "receipt_long" },
        { id: "pengaturan", label: "Pengaturan", icon: "settings" },
        { id: "status_sistem", label: "Status Sistem", icon: "monitor_heart" }
    ]

    implicitWidth: VmsTheme.sidebarWidth
    color: VmsTheme.sidebarSurface

    // Right border
    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: VmsTheme.borderSubtle
    }

    component NavRowItem: Rectangle {
        id: navItem
        required property string routeId
        required property string label
        required property string iconName
        property int itemHeight: 36
        property int iconSize: 18
        property int badgeCount: 0

        readonly property bool isActive: root.activeRoute === routeId

        Layout.fillWidth: true
        Layout.preferredHeight: itemHeight
        radius: VmsTheme.radiusDefault
        color: isActive
            ? VmsTheme.primarySubtleActive
            : (navHover.hovered ? VmsTheme.borderSubtle : "transparent")

        Behavior on color {
            ColorAnimation { duration: VmsTheme.durationHoverReveal }
        }

        // Left active indicator bar
        Rectangle {
            visible: navItem.isActive
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            width: 4
            radius: VmsTheme.radiusXs
            color: VmsTheme.primary
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: VmsTheme.spaceMd
            anchors.rightMargin: VmsTheme.spaceMd
            spacing: 10

            VmsIcon {
                name: navItem.iconName
                size: navItem.iconSize
                color: navItem.isActive
                    ? VmsTheme.primaryHover
                    : (navHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary)
            }

            Text {
                Layout.fillWidth: true
                text: navItem.label
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textBodySm
                font.weight: navItem.isActive ? Font.DemiBold : Font.Medium
                color: navItem.isActive
                    ? VmsTheme.primaryHover
                    : (navHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary)
                elide: Text.ElideRight
            }

            Rectangle {
                visible: navItem.badgeCount > 0
                implicitWidth: Math.max(20, badgeText.implicitWidth + 10)
                implicitHeight: 20
                radius: VmsTheme.radiusFull
                color: VmsTheme.danger

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: navItem.badgeCount
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textMicroBadge
                    font.weight: Font.Bold
                    color: VmsTheme.textOnDanger
                }
            }
        }

        HoverHandler {
            id: navHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: root.routeSelected(navItem.routeId, navItem.label)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Brand Header (56px)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: VmsTheme.topbarHeight
            color: "transparent"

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
                anchors.rightMargin: VmsTheme.spaceMd
                spacing: VmsTheme.spaceSm

                VmsBrandMark {
                    darkSurface: false
                    compact: true
                }

                Item { Layout.fillWidth: true }

                MouseArea {
                    visible: root.drawerMode
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeDrawerRequested()

                    Rectangle {
                        anchors.fill: parent
                        radius: VmsTheme.radiusDefault
                        color: parent.containsMouse ? VmsTheme.borderSubtle : "transparent"
                    }

                    VmsIcon {
                        anchors.centerIn: parent
                        name: "close"
                        size: 20
                        color: VmsTheme.textSecondary
                    }
                }
            }
        }

        // Scrollable Navigation Groups
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: VmsTheme.spaceLg

                Item { height: 2 }

                // Primary Menu
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    spacing: 2

                    Repeater {
                        model: root.primaryItems
                        delegate: NavRowItem {
                            required property var modelData
                            routeId: modelData.id
                            label: modelData.label
                            iconName: modelData.icon
                            itemHeight: 36
                            iconSize: 18
                            badgeCount: modelData.badge
                        }
                    }
                }

                // Section: KELOLA
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    spacing: 4

                    Text {
                        Layout.leftMargin: VmsTheme.spaceMd
                        text: "KELOLA"
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textMicroBadge
                        font.weight: Font.Bold
                        font.letterSpacing: 0.6
                        color: VmsTheme.textSecondary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Repeater {
                            model: root.manageItems
                            delegate: NavRowItem {
                                required property var modelData
                                routeId: modelData.id
                                label: modelData.label
                                iconName: modelData.icon
                                itemHeight: 32
                                iconSize: 17
                            }
                        }
                    }
                }

                // Section: SISTEM
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    spacing: 4

                    Text {
                        Layout.leftMargin: VmsTheme.spaceMd
                        text: "SISTEM"
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textMicroBadge
                        font.weight: Font.Bold
                        font.letterSpacing: 0.6
                        color: VmsTheme.textSecondary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Repeater {
                            model: root.systemItems
                            delegate: NavRowItem {
                                required property var modelData
                                routeId: modelData.id
                                label: modelData.label
                                iconName: modelData.icon
                                itemHeight: 32
                                iconSize: 17
                            }
                        }
                    }
                }

                Item { height: 12 }
            }
        }

        // Sticky Bottom Footer
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: footerLabel.implicitHeight + 24
            color: VmsTheme.sidebarSurface

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 1
                color: VmsTheme.borderSubtle
            }

            Text {
                id: footerLabel
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: VmsTheme.spaceLg
                anchors.rightMargin: VmsTheme.spaceLg
                text: "VMS 0.3 " + VmsTheme.middleDot + " " + root.roleLabel
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textLabelSm
                font.weight: Font.Medium
                color: VmsTheme.textSecondary
                elide: Text.ElideRight
            }
        }
    }
}
