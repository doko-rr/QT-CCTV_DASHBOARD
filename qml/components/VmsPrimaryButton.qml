import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme"

Button {
    id: root

    property bool loading: false

    implicitHeight: 40
    hoverEnabled: true
    opacity: loading ? 0.8 : 1.0

    HoverHandler {
        cursorShape: root.loading
            ? Qt.BusyCursor
            : (root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor)
    }

    background: Rectangle {
        radius: VmsTheme.radiusDefault
        color: (root.down || root.hovered) && root.enabled
            ? VmsTheme.primaryHover
            : VmsTheme.primary

        Behavior on color {
            ColorAnimation { duration: VmsTheme.durationHoverReveal }
        }
    }

    contentItem: RowLayout {
        spacing: VmsTheme.spaceSm

        Item { Layout.fillWidth: true }

        BusyIndicator {
            visible: root.loading
            running: root.loading
            Layout.preferredWidth: 15
            Layout.preferredHeight: 15
        }

        Text {
            text: root.text
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelMd
            font.weight: Font.DemiBold
            color: VmsTheme.textOnPrimary
        }

        Item { Layout.fillWidth: true }
    }
}
