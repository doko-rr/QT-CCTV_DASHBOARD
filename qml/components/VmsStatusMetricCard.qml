import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property string label: ""
    property string value: ""

    radius: VmsTheme.radiusDefault
    color: VmsTheme.viewportCardBg
    border.width: 1
    border.color: VmsTheme.viewportBorder
    implicitHeight: cardColumn.implicitHeight + (VmsTheme.spaceMd * 2)

    ColumnLayout {
        id: cardColumn
        anchors.fill: parent
        anchors.margins: VmsTheme.spaceMd
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: root.label
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelSm
            font.weight: Font.Medium
            color: VmsTheme.viewportMuted
        }

        Text {
            Layout.fillWidth: true
            text: root.value
            font.family: VmsTheme.fontMono
            font.pixelSize: VmsTheme.textMonoMd
            font.weight: Font.Medium
            color: VmsTheme.textOnViewport
        }
    }
}
