import QtQuick
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"

Rectangle {
    id: root

    required property var statusController

    color: VmsTheme.viewport

    // Right border separating viewport panel from authentication canvas
    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: VmsTheme.viewportBorder
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VmsTheme.space3xl
        spacing: 0

        VmsBrandMark {
            darkSurface: true
            compact: false
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: 448
            spacing: VmsTheme.spaceXl

            ColumnLayout {
                Layout.fillWidth: true
                spacing: VmsTheme.spaceSm

                // Live camera recording status pill
                Rectangle {
                    implicitHeight: 28
                    implicitWidth: pillRow.implicitWidth + 24
                    radius: VmsTheme.radiusFull
                    color: VmsTheme.viewportPillBg
                    border.width: 1
                    border.color: VmsTheme.viewportBorder

                    RowLayout {
                        id: pillRow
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
                            text: root.statusController.active_cameras_label
                            font.family: VmsTheme.fontSans
                            font.pixelSize: VmsTheme.textLabelSm
                            font.weight: Font.Medium
                            color: VmsTheme.textOnViewport
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: VmsTheme.spaceBase
                    text: "Konsol Pemantauan Terpusat Multi-Cabang"
                    wrapMode: Text.WordWrap
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textHeadlineLg
                    font.weight: Font.Bold
                    color: VmsTheme.textOnViewport
                    lineHeight: 1.2
                }

                Text {
                    Layout.fillWidth: true
                    text: "Akses internal terbatas untuk operator CCTV, supervisor fasilitas, dan administrator sistem."
                    wrapMode: Text.WordWrap
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textBodySm
                    font.weight: Font.Medium
                    color: VmsTheme.viewportMuted
                    lineHeight: 1.38
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: VmsTheme.spaceLg

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: VmsTheme.viewportBorder
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: VmsTheme.spaceMd
                    rowSpacing: VmsTheme.spaceMd

                    VmsStatusMetricCard {
                        Layout.fillWidth: true
                        label: "Cabang Terhubung"
                        value: root.statusController.connected_branches_label
                    }

                    VmsStatusMetricCard {
                        Layout.fillWidth: true
                        label: "Node Kompresi"
                        value: root.statusController.compression_nodes_label
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Akses diawasi dan dicatat otomatis ke dalam Jejak Audit Sistem."
            font.family: VmsTheme.fontSans
            font.pixelSize: VmsTheme.textLabelSm
            font.weight: Font.Medium
            color: VmsTheme.viewportMuted
        }
    }
}
