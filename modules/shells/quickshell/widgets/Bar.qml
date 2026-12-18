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
            readonly property real stripHeight: Style.barHeight

            // When you add a second expanding module, extend this list;
            // the window stays permanently tall enough for the biggest
            // menu so no surface resize is ever animated.
            readonly property real maxMenuHeight: Math.max(network.menuHeight, hardwareStriped.menuHeight)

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
                    x: network.windowX
                    y: bar.stripHeight
                    width: network.width
                    height: Math.max(0, network.height - bar.stripHeight)
                }

                Region {
                    x: hardwareStriped.windowX
                    y: bar.stripHeight
                    width: hardwareStriped.width
                    height: Math.max(0, hardwareStriped.height - bar.stripHeight)
                }
            }

            // Left row
            Row {
                anchors {
                    left: parent.left
                    top: parent.top
                }

                DateTime {
                    id: datetime
                }

                SysTray {
                    id: systray
                }
            }

            // Right row
            Row {
                anchors {
                    right: parent.right
                    top: parent.top
                }

                HardwareStriped {
                    id: hardwareStriped
                }

                Network {
                    id: network
                }
            }
        }
    }
}
