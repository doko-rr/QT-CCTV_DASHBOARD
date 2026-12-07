import QtQuick
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

RowLayout {
    id: root

    property bool darkSurface: true
    property bool compact: false
    property string title: "VMS"
    property string subtitle: "Video Management"

    spacing: compact ? 10 : VmsTheme.spaceMd

    Rectangle {
        Layout.preferredWidth: root.compact ? 32 : 36
        Layout.preferredHeight: root.compact ? 32 : 36
        radius: VmsTheme.radiusDefault

        gradient: Gradient {
            GradientStop { position: 0.0; color: VmsTheme.focusRing }
            GradientStop { position: 1.0; color: VmsTheme.primary }
        }

        VmsIcon {
            anchors.centerIn: parent
            name: "videocam"
            size: root.compact ? 18 : 20
            color: VmsTheme.textOnPrimary
        }
    }

    ColumnLayout {
        spacing: 2

        Text {
            text: root.title
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textHeadlineMd
            font.weight: Font.DemiBold
            color: root.darkSurface ? VmsTheme.textOnViewport : VmsTheme.textPrimary
        }

        Text {
            text: root.subtitle
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelSm
            font.weight: Font.Medium
            color: root.darkSurface ? VmsTheme.viewportMuted : VmsTheme.textSecondary
        }
    }
}
