import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property string rangeKey: "24h"
    property string subtitle: ""
    property string chartJson: "{}"

    signal rangeSelected(string rangeKey)

    property var targetBitrate: [60.0, 63.3, 68.3, 65.0, 73.3, 76.7, 71.7, 75.0]
    property var targetStreams: [43.3, 43.3, 45.0, 45.0, 46.7, 46.7, 45.8, 46.7]
    property var prevBitrate: [0, 0, 0, 0, 0, 0, 0, 0]
    property var prevStreams: [0, 0, 0, 0, 0, 0, 0]
    property var xLabels: ["00.00", "06.00", "12.00", "18.00", "24.00"]

    property real animProgress: 1.0
    property int hoverIndex: -1

    onChartJsonChanged: parseChartData()

    Component.onCompleted: {
        parseChartData()
        animProgress = 0.0
        morphAnim.restart()
    }

    function parseChartData() {
        if (!chartJson || chartJson === "{}") return
        try {
            var parsed = JSON.parse(chartJson)
            if (!parsed || !parsed.bitrate_points) return
            prevBitrate = currentInterpolated(prevBitrate, targetBitrate)
            prevStreams = currentInterpolated(prevStreams, targetStreams)
            targetBitrate = parsed.bitrate_points
            targetStreams = parsed.stream_points || targetStreams
            xLabels = parsed.x_labels || xLabels
            animProgress = 0.0
            morphAnim.restart()
        } catch (e) {}
    }

    function currentInterpolated(fromArr, toArr) {
        var out = []
        var len = toArr.length
        for (var i = 0; i < len; i++) {
            var a = (fromArr && i < fromArr.length) ? fromArr[i] : toArr[i]
            var b = toArr[i]
            out.push(a + (b - a) * animProgress)
        }
        return out
    }

    NumberAnimation {
        id: morphAnim
        target: root
        property: "animProgress"
        from: 0.0
        to: 1.0
        duration: 420
        easing.type: Easing.OutCubic
    }

    onAnimProgressChanged: chartCanvas.requestPaint()

    radius: VmsTheme.radiusMd
    color: VmsTheme.cardSurface
    border.width: 1
    border.color: VmsTheme.borderSubtle
    implicitHeight: chartCol.implicitHeight + (VmsTheme.spaceLg * 2)

    ColumnLayout {
        id: chartCol
        anchors.fill: parent
        anchors.margins: VmsTheme.spaceLg
        spacing: VmsTheme.spaceMd

        // Header + Range Switcher
        RowLayout {
            Layout.fillWidth: true
            spacing: VmsTheme.spaceSm

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "Aktivitas Bitrate & Rekaman"
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textHeadlineMd
                    font.weight: Font.DemiBold
                    color: VmsTheme.textPrimary
                }

                Text {
                    text: root.subtitle
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.textSecondary
                }
            }

            Rectangle {
                implicitHeight: 32
                implicitWidth: tabRow.implicitWidth + 4
                radius: VmsTheme.radiusDefault
                color: VmsTheme.appBackground
                border.width: 1
                border.color: VmsTheme.borderControl

                RowLayout {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: [
                            { key: "24h", label: "24 Jam" },
                            { key: "7d", label: "7 Hari" }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool selected: root.rangeKey === modelData.key

                            implicitWidth: rangeLbl.implicitWidth + 20
                            implicitHeight: 28
                            radius: VmsTheme.radiusSm
                            color: selected ? VmsTheme.primary : "transparent"

                            Behavior on color {
                                ColorAnimation { duration: VmsTheme.durationHoverReveal }
                            }

                            Text {
                                id: rangeLbl
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: VmsTheme.fontSans
                                font.pixelSize: VmsTheme.textLabelSm
                                font.weight: Font.Medium
                                color: selected
                                    ? VmsTheme.textOnPrimary
                                    : (tabHover.hovered ? VmsTheme.textPrimary : VmsTheme.textSecondary)
                            }

                            HoverHandler {
                                id: tabHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: root.rangeSelected(modelData.key)
                            }
                        }
                    }
                }
            }
        }

        // Interactive Animated Vector Chart
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 176

            Canvas {
                id: chartCanvas
                anchors.fill: parent
                antialiasing: true

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    var padLeft = 36
                    var padRight = 12
                    var padTop = 16
                    var padBottom = 28
                    var plotW = Math.max(40, width - padLeft - padRight)
                    var plotH = Math.max(40, height - padTop - padBottom)
                    var baseY = padTop + plotH

                    function valueToY(v) {
                        var clamped = Math.max(0, Math.min(100, v))
                        return baseY - (clamped / 100.0) * plotH
                    }

                    // Dashed horizontal gridlines (100, 75, 50)
                    var yTicks = [100, 75, 50, 0]
                    ctx.font = "500 10px 'JetBrains Mono', Consolas, monospace"
                    ctx.textAlign = "right"
                    ctx.textBaseline = "middle"

                    for (var g = 0; g < yTicks.length; g++) {
                        var val = yTicks[g]
                        var gy = Math.round(valueToY(val)) + 0.5
                        ctx.save()
                        ctx.beginPath()
                        if (val > 0) {
                            ctx.setLineDash([3, 3])
                            ctx.strokeStyle = "#E2E8F0"
                        } else {
                            ctx.setLineDash([])
                            ctx.strokeStyle = "#CBD5E1"
                        }
                        ctx.lineWidth = 1
                        ctx.moveTo(padLeft, gy)
                        ctx.lineTo(padLeft + plotW, gy)
                        ctx.stroke()
                        ctx.restore()

                        ctx.fillStyle = "#475569"
                        ctx.fillText(String(val), padLeft - 8, gy)
                    }

                    var bPts = root.currentInterpolated(root.prevBitrate, root.targetBitrate)
                    var sPts = root.currentInterpolated(root.prevStreams, root.targetStreams)
                    var count = bPts.length
                    if (count < 2) return

                    function indexToX(idx) {
                        return padLeft + (idx / (count - 1)) * plotW
                    }

                    // Filled area under primary bitrate line
                    ctx.beginPath()
                    ctx.moveTo(indexToX(0), baseY)
                    for (var i = 0; i < count; i++) {
                        ctx.lineTo(indexToX(i), valueToY(bPts[i]))
                    }
                    ctx.lineTo(indexToX(count - 1), baseY)
                    ctx.closePath()
                    ctx.fillStyle = "#EFF6FF"
                    ctx.fill()

                    // Primary bitrate line
                    ctx.beginPath()
                    for (var j = 0; j < count; j++) {
                        var bx = indexToX(j)
                        var by = valueToY(bPts[j])
                        if (j === 0) ctx.moveTo(bx, by)
                        else ctx.lineTo(bx, by)
                    }
                    ctx.strokeStyle = "#2563EB"
                    ctx.lineWidth = 2.2
                    ctx.lineJoin = "round"
                    ctx.stroke()

                    // Dashed green active cameras trend line
                    ctx.save()
                    ctx.setLineDash([4, 3])
                    ctx.beginPath()
                    for (var k = 0; k < sPts.length; k++) {
                        var sx = indexToX(k)
                        var sy = valueToY(sPts[k])
                        if (k === 0) ctx.moveTo(sx, sy)
                        else ctx.lineTo(sx, sy)
                    }
                    ctx.strokeStyle = "#10B981"
                    ctx.lineWidth = 1.8
                    ctx.stroke()
                    ctx.restore()

                    // Hover guide & active point dot
                    if (root.hoverIndex >= 0 && root.hoverIndex < count) {
                        var hx = indexToX(root.hoverIndex)
                        var hy = valueToY(bPts[root.hoverIndex])
                        ctx.save()
                        ctx.setLineDash([2, 2])
                        ctx.strokeStyle = "#94A3B8"
                        ctx.lineWidth = 1
                        ctx.beginPath()
                        ctx.moveTo(hx, padTop)
                        ctx.lineTo(hx, baseY)
                        ctx.stroke()
                        ctx.restore()

                        ctx.beginPath()
                        ctx.arc(hx, hy, 4, 0, Math.PI * 2)
                        ctx.fillStyle = "#2563EB"
                        ctx.fill()
                        ctx.lineWidth = 2
                        ctx.strokeStyle = "#FFFFFF"
                        ctx.stroke()
                    }

                    // X-axis monospace labels
                    var lbls = root.xLabels
                    if (lbls && lbls.length > 0) {
                        ctx.fillStyle = "#475569"
                        ctx.textBaseline = "top"
                        for (var l = 0; l < lbls.length; l++) {
                            var lx = padLeft + (l / (lbls.length - 1)) * plotW
                            if (l === 0) ctx.textAlign = "left"
                            else if (l === lbls.length - 1) ctx.textAlign = "right"
                            else ctx.textAlign = "center"
                            ctx.fillText(lbls[l], lx, baseY + 10)
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: function(mouse) {
                    var padLeft = 36
                    var padRight = 12
                    var plotW = Math.max(40, width - padLeft - padRight)
                    var count = root.targetBitrate.length
                    if (mouse.x >= padLeft && mouse.x <= width - padRight && count > 1) {
                        var ratio = (mouse.x - padLeft) / plotW
                        var idx = Math.round(ratio * (count - 1))
                        if (idx !== root.hoverIndex) {
                            root.hoverIndex = Math.max(0, Math.min(count - 1, idx))
                            chartCanvas.requestPaint()
                        }
                    }
                }
                onExited: {
                    root.hoverIndex = -1
                    chartCanvas.requestPaint()
                }
            }

            // Hover Tooltip Pill
            Rectangle {
                visible: root.hoverIndex >= 0 && root.hoverIndex < root.targetBitrate.length
                x: {
                    var count = Math.max(2, root.targetBitrate.length)
                    var px = 36 + (root.hoverIndex / (count - 1)) * Math.max(40, parent.width - 48)
                    return Math.max(36, Math.min(parent.width - width - 8, px - width / 2))
                }
                y: 2
                implicitWidth: tipText.implicitWidth + 16
                implicitHeight: 24
                radius: VmsTheme.radiusSm
                color: VmsTheme.viewport

                Text {
                    id: tipText
                    anchors.centerIn: parent
                    text: {
                        var idx = Math.max(0, root.hoverIndex)
                        var mbps = idx < root.targetBitrate.length ? root.targetBitrate[idx].toFixed(1) : "0"
                        var cams = idx < root.targetStreams.length ? Math.round(root.targetStreams[idx] * 0.73) : 33
                        return mbps + " Mbps " + VmsTheme.middleDot + " " + cams + " kamera"
                    }
                    font.family: VmsTheme.fontMono
                    font.pixelSize: VmsTheme.textMonoSm
                    color: VmsTheme.textOnViewport
                }
            }
        }

        // Legend Row
        RowLayout {
            Layout.fillWidth: true
            spacing: VmsTheme.spaceLg

            RowLayout {
                spacing: 6
                Rectangle {
                    width: 12
                    height: 2
                    color: VmsTheme.primary
                }
                Text {
                    text: "Bitrate Masuk (Mbps)"
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.textSecondary
                }
            }

            RowLayout {
                spacing: 6
                Rectangle {
                    width: 12
                    height: 2
                    color: VmsTheme.successDot
                }
                Text {
                    text: "Kamera Merekam"
                    font.family: VmsTheme.fontSans
                    font.pixelSize: VmsTheme.textLabelSm
                    font.weight: Font.Medium
                    color: VmsTheme.textSecondary
                }
            }

            Item { Layout.fillWidth: true }
        }
    }
}
