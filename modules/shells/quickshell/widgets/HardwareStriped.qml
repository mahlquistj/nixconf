// HardwareStriped — A/B comparison variant of Hardware.qml.
//
// Instead of tinting each metric's background with its severity, every
// metric gets TWO powerline cells: a thin color "stripe" carrying the
// severity, then the neutral stats cell carrying the numbers:
//
//   \ ▌ 12% 52° \ ▌ 10% 53° \ ▌ 12% \ ▌ 73% /
//    cpu-stripe   cpu-stats    gpu     mem    disk
//
// Deliberately self-contained (own copies of the severity functions,
// own Components) so Hardware.qml is untouched and whichever variant
// loses can just be deleted. If striped wins, the shared bits get
// extracted to parts/ afterwards.
import Quickshell
import QtQuick
import qs
import qs.widgets.parts
import qs.resources

ExpandingPanel {
    id: hardwareStriped

    alignRight: false
    collapsedAlpha: 0
    ghost.hPadding: 0
    collapsedInset: 0
    menuWidth: 320
    menuHeight: 400

    // ==== severity mapping (vivid fills — stripes ARE the indicator) ====
    readonly property var severityColors: [Colors.success, Colors.warning, Colors.error]
    readonly property color statsFill: Qt.alpha(Colors.surface_container_high, Style.panelOpacity)

    function severityIndex(pct) {
        if (pct >= 90)
            return 2;
        if (pct >= 70)
            return 1;
        return 0;
    }

    function tempIndex(t, warnAt, errorAt) {
        if (t >= errorAt)
            return 2;
        if (t >= warnAt)
            return 1;
        return 0;
    }

    // Stripes are fully opaque — they ARE the indicator; the stats
    // cells behind them stay translucent.
    function tempFill(t, warnAt, errorAt) {
        return hardwareStriped.severityColors[hardwareStriped.tempIndex(t, warnAt, errorAt)];
    }

    function usageFill(pct) {
        return hardwareStriped.severityColors[hardwareStriped.severityIndex(pct)];
    }

    // Curated subset of the hwmon feed — the full 19-sensor dump is a
    // wall of noise; these are the chips whose temperature matters.
    // Static structural data (no Colors/Stats reads) so the Repeater
    // model never churns on ticks; values bind inside the delegate.
    readonly property var sensorList: [
        {n: "k10temp", l: "Tctl", name: "cpu tctl"},
        {n: "k10temp", l: "Tccd1", name: "cpu tccd1"},
        {n: "amdgpu", l: "junction", name: "gpu junction"},
        {n: "amdgpu", l: "edge", name: "gpu edge"},
        {n: "amdgpu", l: "mem", name: "gpu vram"},
        {n: "nvme", l: "Composite", name: "nvme"}
    ]

    labelContent: powerlineHardwareLabel

    menuContent: Component {
        // NO background here — like Network, the morphing ghost tab is
        // the panel's plate; content floats on it with menuPadding.
        Column {
            id: menuColumn
            width: hardwareStriped.menuWidth - 2 * hardwareStriped.menuPadding
            spacing: 12

            // ---- header: title + live heartbeat ----
            // Plain Item, NOT a Row: the two ends need right/left
            // anchoring, and any fill/horizontal anchor on a Row child
            // disables the whole positioner ("Row will not function").
            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "system"
                    color: Colors.on_surface
                    font.pixelSize: Style.menuHeaderFontSize
                    font.bold: true
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    // lastSeen is rewritten by the poller every tick —
                    // a frozen clock here means the loop died, which is
                    // exactly what no number on this panel can tell you.
                    text: Stats.lastSeen === "" ? "warming up" : "● " + Stats.lastSeen
                    color: Stats.lastSeen === "" ? Colors.error : Colors.success
                    font.pixelSize: Style.menuFontSize
                    opacity: 0.9
                }
            }

            // ---- CPU meter ----
            Row {
                width: parent.width
                spacing: 8

                Text {
                    width: 52
                    text: "cpu"
                    color: Colors.on_surface_variant
                    font.pixelSize: Style.menuFontSize
                }
                // track
                Rectangle {
                    width: 110
                    height: 8
                    radius: 3
                    color: Qt.alpha(Colors.surface_container_highest, 0.9)

                    Rectangle {
                        width: Math.max(0, Math.min(1, Stats.cpuPct / 100)) * parent.width
                        height: parent.height
                        radius: parent.radius
                        // The bar is the severity indicator; the value
                        // text stays neutral (temps live in the sensor
                        // table below, not here).
                        color: hardwareStriped.usageFill(Stats.cpuPct)
                    }
                }
                Text {
                    text: Stats.cpuPct + "%"
                    color: Colors.on_surface
                    font.pixelSize: Style.menuFontSize
                }
            }

            // ---- GPU meter ----
            Row {
                visible: Stats.hasGpu
                width: parent.width
                spacing: 8

                Text {
                    width: 52
                    text: "gpu"
                    color: Colors.on_surface_variant
                    font.pixelSize: Style.menuFontSize
                }
                Rectangle {
                    width: 110
                    height: 8
                    radius: 3
                    color: Qt.alpha(Colors.surface_container_highest, 0.9)

                    Rectangle {
                        width: Math.max(0, Math.min(1, Stats.gpuPct / 100)) * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: hardwareStriped.usageFill(Stats.gpuPct)
                    }
                }
                Text {
                    text: Stats.gpuPct + "%"
                    color: Colors.on_surface
                    font.pixelSize: Style.menuFontSize
                }
            }

            // ---- VRAM meter ----
            // Its own row: crammed into the GPU value it overflowed the
            // 320px menu. Usage percent drives the fill; the text shows
            // the absolute lease, which is what actually runs out.
            Row {
                width: parent.width
                spacing: 8
                visible: Stats.hasGpu

                Text {
                    width: 52
                    text: "vram"
                    color: Colors.on_surface_variant
                    font.pixelSize: Style.menuFontSize
                }
                Rectangle {
                    width: 110
                    height: 8
                    radius: 3
                    color: Qt.alpha(Colors.surface_container_highest, 0.9)

                    Rectangle {
                        width: Stats.vramTotalGb > 0 ? Math.max(0, Math.min(1, Stats.vramUsedGb / Stats.vramTotalGb)) * parent.width : 0
                        height: parent.height
                        radius: parent.radius
                        color: hardwareStriped.usageFill(Stats.vramTotalGb > 0 ? Stats.vramUsedGb / Stats.vramTotalGb * 100 : 0)
                    }
                }
                Text {
                    text: Stats.vramUsedGb.toFixed(1) + "/" + Math.round(Stats.vramTotalGb) + " gb"
                    color: Colors.on_surface
                    font.pixelSize: Style.menuFontSize
                }
            }

            // ---- RAM meter ----
            Row {
                width: parent.width
                spacing: 8

                Text {
                    width: 52
                    text: "ram"
                    color: Colors.on_surface_variant
                    font.pixelSize: Style.menuFontSize
                }
                Rectangle {
                    width: 110
                    height: 8
                    radius: 3
                    color: Qt.alpha(Colors.surface_container_highest, 0.9)

                    Rectangle {
                        width: Math.max(0, Math.min(1, Stats.memPct)) * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: hardwareStriped.usageFill(Stats.memPct * 100)
                    }
                }
                Text {
                    text: Stats.memUsedGb.toFixed(1) + "/" + Stats.memTotalGb.toFixed(0) + " gb"
                    color: Colors.on_surface
                    font.pixelSize: Style.menuFontSize
                }
            }

            // ---- disk meter (root) ----
            Row {
                width: parent.width
                spacing: 8

                Text {
                    width: 52
                    text: "disk"
                    color: Colors.on_surface_variant
                    font.pixelSize: Style.menuFontSize
                }
                Rectangle {
                    width: 110
                    height: 8
                    radius: 3
                    color: Qt.alpha(Colors.surface_container_highest, 0.9)

                    Rectangle {
                        width: Math.max(0, Math.min(1, Stats.disks.length ? Stats.disks[0].p / 100 : 0)) * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: hardwareStriped.usageFill(Stats.disks.length ? Stats.disks[0].p : 0)
                    }
                }
                Text {
                    text: (Stats.disks.length ? ((Stats.disks[0].s - Stats.disks[0].u) / 1073741824).toFixed(0) + "g free" : "—")
                    color: Colors.on_surface
                    font.pixelSize: Style.menuFontSize
                }
            }

            // ---- divider ----
            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(Colors.outline_variant, 0.5)
            }

            Text {
                text: "sensors"
                color: Colors.on_surface
                font.pixelSize: Style.menuHeaderFontSize
                font.bold: true
            }

            // ---- curated temps: scrollable, eats leftover height ----
            // The meters above occupy a fixed stack; this gets whatever
            // is left (menuColumn.height - y: y is the positioner's own
            // layout coordinate, safe to read in your own binding).
            // Scrolling beats growing: any future sensor added fits.
            Flickable {
                id: sensorScroll
                width: parent.width
                height: menuColumn.height - y
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: sensorColumn.implicitHeight
                interactive: contentHeight > height
                clip: true

                Column {
                    id: sensorColumn
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: hardwareStriped.sensorList

                        Row {
                            required property var modelData
                            width: sensorColumn.width

                            Text {
                                width: 120
                                text: modelData.name
                                color: Colors.on_surface_variant
                                font.pixelSize: Style.menuFontSize
                            }
                            Text {
                                property real t: Stats.temp(modelData.n, modelData.l)
                                text: t < 0 ? "—" : Math.round(t) + "°c"
                                color: t < 0 ? Colors.on_surface_variant : hardwareStriped.tempFill(t, 70, 90)
                                font.pixelSize: Style.menuFontSize
                            }
                        }
                    }
                }
            }
        }
    }

    // ==== stat cells: plain text, neutral colors ====
    Component {
        id: cpuStats

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰻫   " + Stats.cpuPct + "% " + Math.round(Stats.cpuTemp) + "°"
        }
    }

    Component {
        id: gpuStats

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰢮   " + Stats.gpuPct + "% " + Math.round(Stats.gpuTemp) + "°"
        }
    }

    Component {
        id: memStats

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰾆   " + Math.round(Stats.memPct * 100) + "%"
        }
    }

    Component {
        id: diskStats

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰋊   " + (Stats.disks.length ? Stats.disks[0].p : 0) + "%"
        }
    }

    // ==== the strip ====
    Component {
        id: powerlineHardwareLabel

        PowerlinePanel {
            height: Style.barHeight

            // A stripe cell is just an empty-content cell whose FILL is
            // the severity color. Stats cells share one neutral
            // background; only the leading stripe carries severity.
            segments: [
                {
                    text: "",
                    hPadding: 0,
                    color: () => hardwareStriped.tempFill(Stats.cpuTemp, 70, 90)
                },
                {
                    content: cpuStats,
                    color: hardwareStriped.statsFill
                },
            ].concat(Stats.hasGpu ? [
                {
                    text: "",
                    hPadding: 0,
                    color: () => hardwareStriped.tempFill(Stats.gpuTemp, 85, 105)
                },
                {
                    content: gpuStats,
                    color: hardwareStriped.statsFill
                },
            ] : [], [
                {
                    text: "",
                    hPadding: 0,
                    color: () => hardwareStriped.usageFill(Stats.memPct * 100)
                },
                {
                    content: memStats,
                    color: hardwareStriped.statsFill
                },
                {
                    text: "",
                    hPadding: 0,
                    color: () => hardwareStriped.usageFill(Stats.disks.length ? Stats.disks[0].p : 0)
                },
                {
                    content: diskStats,
                    color: hardwareStriped.statsFill
                },
            ])
        }
    }

    width: implicitWidth
    height: implicitHeight
}
