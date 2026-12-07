import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

Rectangle {
    id: root

    property string pageTitle: "Dashboard"
    property string username: "Administrator"
    property string roleSubtitle: "Operator Pusat"
    property string recordingLabel: "33 merekam"
    property string clockText: "08.43.26"
    property bool showMenuButton: false
    property bool isRefreshing: false
    property bool isDesktop: true
    property bool showClock: true
    property bool showUserLabels: true

    signal menuRequested()
    signal refreshRequested()
    signal logoutRequested()

    function userInitials(name) {
        if (!name || name.length === 0) return "AD"
        if (name.toLowerCase().indexOf("admin") !== -1) return "AD"
        var clean = name.split("@")[0].replace(".", " ").trim()
        var parts = clean.split(/\s+/)
        if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase()
        return clean.slice(0, 2).toUpperCase()
    }

    implicitHeight: VmsTheme.topbarHeight
    color: VmsTheme.cardSurface

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: VmsTheme.borderSubtle
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.isDesktop ? VmsTheme.space2xl : VmsTheme.spaceLg
        anchors.rightMargin: root.isDesktop ? VmsTheme.space2xl : VmsTheme.spaceLg
        spacing: VmsTheme.spaceLg

        RowLayout {
            spacing: VmsTheme.spaceMd

            MouseArea {
                visible: root.showMenuButton
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.menuRequested()

                Rectangle {
                    anchors.fill: parent
                    radius: VmsTheme.radiusDefault
                    color: parent.containsMouse ? VmsTheme.appBackground : "transparent"
                }

                VmsIcon {
                    anchors.centerIn: parent
                    name: "menu"
                    size: 22
                    color: VmsTheme.textPrimary
                }
            }

            Text {
                text: root.pageTitle
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textHeadlineMd
                font.weight: Font.DemiBold
                color: VmsTheme.textPrimary
            }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
            spacing: root.showClock ? VmsTheme.spaceLg : VmsTheme.spaceSm

            // Recording Status Pill
            Rectangle {
                implicitHeight: 28
                implicitWidth: recPillRow.implicitWidth + 24
                radius: VmsTheme.radiusFull
                color: VmsTheme.successSurface
                border.width: 1
                border.color: VmsTheme.successBorder

                RowLayout {
                    id: recPillRow
                    anchors.centerIn: parent
                    spacing: VmsTheme.spaceSm

                    Rectangle {
                        width: 8
                        height: 8
                        radius: VmsTheme.radiusFull
                        color: VmsTheme.successDot

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.35; to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        text: root.recordingLabel
                        font.family: VmsTheme.fontSans
                        font.pixelSize: VmsTheme.textLabelMd
                        font.weight: Font.DemiBold
                        color: VmsTheme.textOnSuccessSurface
                    }
                }
            }

            // Tabular Monospace Clock
            Text {
                visible: root.showClock
                text: root.clockText
                font.family: VmsTheme.fontMono
                font.pixelSize: VmsTheme.textMonoMd
                font.weight: Font.Medium
                color: VmsTheme.textSecondary
            }

            // Manual Refresh Icon Button
            Rectangle {
                id: refreshBtn
                Layout.preferredWidth: root.isDesktop ? 32 : 40
                Layout.preferredHeight: root.isDesktop ? 32 : 40
                radius: VmsTheme.radiusDefault
                color: refreshHover.hovered ? VmsTheme.appBackground : VmsTheme.cardSurface
                border.width: 1
                border.color: VmsTheme.borderControl

                Behavior on color {
                    ColorAnimation { duration: VmsTheme.durationHoverReveal }
                }

                VmsIcon {
                    id: refreshIcon
                    anchors.centerIn: parent
                    name: "refresh"
                    size: 18
                    color: refreshHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary

                    RotationAnimation on rotation {
                        running: root.isRefreshing
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 750
                    }

                    onRotationChanged: {
                        if (!root.isRefreshing && rotation !== 0) {
                            rotation = 0
                        }
                    }
                }

                HoverHandler {
                    id: refreshHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.refreshRequested()
                }
            }

            // User Chip with Logout Menu
            Item {
                Layout.preferredWidth: userChipRow.implicitWidth + 4
                Layout.preferredHeight: 36

                RowLayout {
                    id: userChipRow
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    spacing: VmsTheme.spaceSm

                    Rectangle {
                        width: 32
                        height: 32
                        radius: VmsTheme.radiusFull
                        color: VmsTheme.primary

                        Text {
                            anchors.centerIn: parent
                            text: root.userInitials(root.username)
                            font.family: VmsTheme.fontSans
                            font.pixelSize: VmsTheme.textLabelMd
                            font.weight: Font.DemiBold
                            color: VmsTheme.textOnPrimary
                        }
                    }

                    ColumnLayout {
                        visible: root.showUserLabels
                        spacing: 1

                        Text {
                            text: root.username.indexOf("@") !== -1 ? root.username.split("@")[0] : root.username
                            font.family: VmsTheme.fontSans
                            font.pixelSize: VmsTheme.textLabelMd
                            font.weight: Font.DemiBold
                            color: VmsTheme.textPrimary
                        }

                        Text {
                            text: root.roleSubtitle
                            font.family: VmsTheme.fontSans
                            font.pixelSize: VmsTheme.textLabelSm
                            font.weight: Font.Medium
                            color: VmsTheme.textSecondary
                        }
                    }
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: userMenuPopup.open()
                }

                Popup {
                    id: userMenuPopup
                    x: parent.width - width
                    y: parent.height + 6
                    width: 170
                    padding: 6
                    modal: false
                    focus: true
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

                    background: Rectangle {
                        radius: VmsTheme.radiusDefault
                        color: VmsTheme.cardSurface
                        border.width: 1
                        border.color: VmsTheme.borderSubtle
                    }

                    contentItem: Rectangle {
                        implicitHeight: 36
                        radius: VmsTheme.radiusSm
                        color: logoutHover.hovered ? VmsTheme.appBackground : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            VmsIcon {
                                name: "logout"
                                size: 16
                                color: VmsTheme.danger
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Keluar"
                                font.family: VmsTheme.fontSans
                                font.pixelSize: VmsTheme.textBodySm
                                font.weight: Font.Medium
                                color: VmsTheme.textPrimary
                            }
                        }

                        HoverHandler {
                            id: logoutHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: {
                                userMenuPopup.close()
                                root.logoutRequested()
                            }
                        }
                    }
                }
            }
        }
    }
}
