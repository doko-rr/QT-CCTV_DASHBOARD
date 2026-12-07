import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property string message: ""
    property bool showing: false

    function show(text) {
        message = text
        showing = true
        hideTimer.restart()
    }

    opacity: showing ? 1.0 : 0.0
    visible: opacity > 0.01
    implicitWidth: toastRow.implicitWidth + 24
    implicitHeight: toastRow.implicitHeight + 16
    radius: VmsTheme.radiusDefault
    color: VmsTheme.viewport
    border.width: 1
    border.color: VmsTheme.viewportBorder

    transform: Translate {
        y: root.showing ? 0 : 12
        Behavior on y {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    Timer {
        id: hideTimer
        interval: 2800
        repeat: false
        onTriggered: root.showing = false
    }

    RowLayout {
        id: toastRow
        anchors.centerIn: parent
        spacing: VmsTheme.spaceSm

        Rectangle {
            width: 8
            height: 8
            radius: VmsTheme.radiusFull
            color: VmsTheme.successDot
        }

        Text {
            text: root.message
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelMd
            font.weight: Font.DemiBold
            color: VmsTheme.textOnViewport
        }
    }
}
