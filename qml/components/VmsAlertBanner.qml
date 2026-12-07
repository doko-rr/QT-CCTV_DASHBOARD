import QtQuick
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

Rectangle {
    id: root

    property string variant: "warning"
    property string message: ""
    property bool closable: false

    signal closed()

    readonly property var palette: ({
        "warning": {
            bg: VmsTheme.warningSurface,
            border: VmsTheme.warningBorder,
            accent: VmsTheme.textOnWarningSurface,
            text: VmsTheme.textOnWarningSurface,
            icon: "schedule"
        },
        "danger": {
            bg: VmsTheme.dangerSurface,
            border: VmsTheme.dangerBorder,
            accent: VmsTheme.danger,
            text: VmsTheme.textOnDangerSurface,
            icon: "error"
        },
        "info": {
            bg: VmsTheme.appBackground,
            border: VmsTheme.borderSubtle,
            accent: VmsTheme.primary,
            text: VmsTheme.textSecondary,
            icon: "info"
        },
        "success": {
            bg: VmsTheme.successSurface,
            border: VmsTheme.successBorder,
            accent: VmsTheme.success,
            text: VmsTheme.textOnSuccessSurface,
            icon: "check_circle"
        }
    })

    readonly property var activeStyle: palette[variant] || palette["warning"]

    visible: message.length > 0
    radius: VmsTheme.radiusDefault
    color: activeStyle.bg
    border.width: 1
    border.color: activeStyle.border
    implicitHeight: contentRow.implicitHeight + 20

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.leftMargin: VmsTheme.spaceMd
        anchors.rightMargin: VmsTheme.spaceMd
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        spacing: 10

        VmsIcon {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 1
            name: root.activeStyle.icon
            size: root.variant === "info" ? 17 : 18
            color: root.activeStyle.accent
        }

        Text {
            Layout.fillWidth: true
            text: root.message
            wrapMode: Text.WordWrap
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textBodySm
            font.weight: Font.Medium
            color: root.activeStyle.text
            lineHeight: 1.38
        }

        MouseArea {
            visible: root.closable
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closed()

            VmsIcon {
                anchors.centerIn: parent
                name: "close"
                size: 16
                color: parent.containsMouse ? VmsTheme.textPrimary : VmsTheme.textSecondary
            }
        }
    }
}
