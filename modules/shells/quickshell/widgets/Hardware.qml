import Quickshell
import QtQuick
import qs
import qs.widgets.parts
import qs.resources

ExpandingPanel {
    id: hardware

    width: implicitWidth
    height: implicitHeight

    // ==== severity mapping ====
    // Usage percent (0–100) -> palette color. Index-first so a future
    // bar meter or menu row reuses the same thresholds + palette
    // without re-deriving anything.
    readonly property var severityColors: [Colors.success, Colors.warning, Colors.error]

    function severityIndex(pct) {
        if (pct >= 90)
            return 2;
        if (pct >= 70)
            return 1;
        return 0;
    }

    function usageColor(pct) {
        return hardware.severityColors[hardware.severityIndex(pct)];
    }

    // Temperature variant: thresholds cannot be global — k10temp Tctl
    // runs happily at 60 °C while 60 °C would fry an nvme — so the
    // caller (who knows the chip) supplies warn/error degrees.
    function tempIndex(t, warnAt, errorAt) {
        if (t >= errorAt)
            return 2;
        if (t >= warnAt)
            return 1;
        return 0;
    }

    function tempColor(t, warnAt, errorAt) {
        return hardware.severityColors[hardware.tempIndex(t, warnAt, errorAt)];
    }

    // Container pair: matugen ships *_container (dark, desaturated —
    // designed to sit *behind* text) and on_* (guaranteed-contrast
    // foreground for those backgrounds). So: fill = container, text =
    // on_*, and alpha tuning disappears — the palette does it.
    readonly property var severityContainers: [Colors.success_container, Colors.warning_container, Colors.error_container]
    readonly property var severityOn: [Colors.on_success, Colors.on_warning, Colors.on_error]

    function usageFill(pct) {
        return hardware.severityContainers[hardware.severityIndex(pct)];
    }

    function tempFill(t, warnAt, errorAt) {
        return hardware.severityContainers[hardware.tempIndex(t, warnAt, errorAt)];
    }

    function usageOn(pct) {
        return hardware.severityOn[hardware.severityIndex(pct)];
    }

    function tempOn(t, warnAt, errorAt) {
        return hardware.severityOn[hardware.tempIndex(t, warnAt, errorAt)];
    }

    alignRight: false
    collapsedAlpha: 0
    ghost.hPadding: 0
    collapsedInset: 0

    labelContent: powerlineHardwareLabel

    // Dynamic text lives INSIDE content Components, never in the
    // `segments` array itself. `segments` is a `var` binding: if it
    // reads Stats.* directly, every 1 s tick rebuilds the whole array,
    // resets the Repeater model, and destroys/recreates every segment
    // delegate. With only ids + colors referenced here, the binding
    // never re-evaluates — the Texts inside the Components below do
    // the reactive work instead, which is what bindings are for.
    Component {
        id: cpuSeg

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰻫   " + Stats.cpuPct + "% " + Math.round(Stats.cpuTemp) + "°"
        }
    }

    Component {
        id: memSeg

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰾆   " + Math.round(Stats.memPct * 100) + "%"
        }
    }

    Component {
        id: diskSeg

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰋊   " + (Stats.disks.length ? Stats.disks[0].p : 0) + "%"
        }
    }

    Component {
        id: gpuSeg

        Text {
            color: Colors.on_surface
            font.pixelSize: Style.panelFontSize
            text: "󰢮   " + Stats.gpuPct + "% " + Math.round(Stats.gpuTemp) + "°"
        }
    }

    Component {
        id: powerlineHardwareLabel

        PowerlinePanel {
            height: Style.barHeight

            // concat rather than a ternary inside the literal: the only
            // dependency is Stats.hasGpu, so the array is rebuilt on
            // GPU appear/disappear — not on every Stats tick. (When the
            // sensor is gone there is no segment to lie about it with.)
            segments: [
                {
                    content: cpuSeg,
                    // Function-valued: PowerlinePanel calls this inside
                    // the delegate's fillColor binding, so the reads of
                    // Stats.* below are dependencies of THAT binding —
                    // the segments array itself stays static (no tick
                    // churn), and the alpha lives in one place.
                    color: () => Qt.alpha(hardware.tempFill(Stats.cpuTemp, 70, 90), 0.8)
                },
            ].concat(Stats.hasGpu ? [
                {
                    content: gpuSeg,
                    color: () => Qt.alpha(hardware.tempFill(Stats.gpuTemp, 85, 105), 0.8)
                },
            ] : [], [
                {
                    content: memSeg,
                    color: () => Qt.alpha(hardware.usageFill(Stats.memPct * 100), 0.8)
                },
                {
                    content: diskSeg,
                    color: () => Qt.alpha(hardware.usageFill(Stats.disks.length ? Stats.disks[0].p : 0), 0.8)
                },
            ])
        }
    }
}
