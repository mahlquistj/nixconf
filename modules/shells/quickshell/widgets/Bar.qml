// The starter bar, now palette-driven: every colour below follows the
// wallpaper through Colors (see Colors.qml).
import Quickshell
import QtQuick
import qs
import qs.widgets
import qs.widgets.parts

Scope {
    Variants {
        // TODO: Rework this so that it isn't *tied* to my screen name
        model: Quickshell.screens.filter(s => s.name == "DP-3")

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            // The strip height every module and mask region agrees on.
            readonly property real stripHeight: Motion.barHeight

            // When you add a second expanding module, extend this list;
            // the window stays permanently tall enough for the biggest
            // menu so no surface resize is ever animated.
            readonly property real maxMenuHeight: Math.max(network.menuHeight)

            // Reserves space at the top edge so niri columns don't
            // underlap the bar. Set to 0 for a pure overlay.
            exclusiveZone: bar.stripHeight

            // Permanently tall enough for the tallest menu: the ghost
            // animation never resizes the surface (that would be a
            // compositor configure per frame). The empty space below the
            // strip is made inert by the mask below.
            implicitHeight: bar.stripHeight + bar.maxMenuHeight
            color: "transparent"

            // Click-through mask: union of the bar strip and whatever
            // each expanding ghost currently covers. Clicks outside these
            // rects pass through to the desktop; the rects follow the
            // modules' live geometry, so masks grow/shrink with morphs.
            // One Region block per expanding module.
            mask: Region {
                Region {
                    x: 0
                    y: 0
                    width: bar.width
                    height: bar.stripHeight
                }
                Region {
                    x: network.x
                    y: bar.stripHeight
                    width: network.width
                    height: Math.max(0, network.height - bar.stripHeight)
                }
            }

            SlantPanel {
                anchors {
                    left: parent.left
                    top: parent.top
                }
                height: bar.stripHeight
                Text {
                    color: Colors.on_surface
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                }
            }

            Network {
                id: network
                anchors {
                    right: parent.right
                    top: parent.top
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
