import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

ColumnLayout {
    id: root

    property string label: ""
    property string placeholderText: ""
    property alias text: inputField.text
    property string errorText: ""
    property bool isPassword: false
    property bool revealPassword: false
    property bool autoFocus: false

    signal textEditedByUser()
    signal submitted()

    function focusInput() {
        inputField.forceActiveFocus()
    }

    spacing: VmsTheme.spaceBase

    Text {
        visible: root.label.length > 0
        text: root.label
        font.family: VmsTheme.fontSans
        font.pixelSize: VmsTheme.textLabelMd
        font.weight: Font.DemiBold
        color: VmsTheme.textPrimary
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        radius: VmsTheme.radiusDefault
        color: root.enabled ? VmsTheme.inputSurface : VmsTheme.inputDisabledSurface
        border.width: inputField.activeFocus ? 2 : 1
        border.color: root.errorText.length > 0
            ? VmsTheme.danger
            : (inputField.activeFocus ? VmsTheme.focusRing : VmsTheme.borderControl)

        Behavior on border.color {
            ColorAnimation { duration: VmsTheme.durationHoverReveal }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: VmsTheme.spaceMd
            anchors.rightMargin: root.isPassword ? 6 : VmsTheme.spaceMd
            spacing: 4

            TextField {
                id: inputField
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: root.autoFocus
                verticalAlignment: TextInput.AlignVCenter
                placeholderText: root.placeholderText
                placeholderTextColor: VmsTheme.textSecondary
                color: VmsTheme.textPrimary
                selectionColor: VmsTheme.primary
                selectedTextColor: VmsTheme.textOnPrimary
                font.family: VmsTheme.fontSans
                font.pixelSize: VmsTheme.textBodySm
                font.weight: Font.Medium
                echoMode: (root.isPassword && !root.revealPassword)
                    ? TextInput.Password
                    : TextInput.Normal
                selectByMouse: true
                background: Item {}
                padding: 0
                leftPadding: 0
                rightPadding: 0

                onTextEdited: root.textEditedByUser()
                onAccepted: root.submitted()
            }

            MouseArea {
                visible: root.isPassword
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.revealPassword = !root.revealPassword

                VmsIcon {
                    anchors.centerIn: parent
                    name: root.revealPassword ? "visibility_off" : "visibility"
                    size: 18
                    color: parent.containsMouse ? VmsTheme.textPrimary : VmsTheme.textSecondary
                }
            }
        }
    }

    Text {
        visible: root.errorText.length > 0
        text: root.errorText
        font.family: VmsTheme.fontSans
        font.pixelSize: VmsTheme.textLabelSm
        font.weight: Font.Medium
        color: VmsTheme.danger
    }
}
