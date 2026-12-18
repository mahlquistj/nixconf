import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Controls
import qs
import qs.widgets.parts

SlantPanel {
    height: Style.barHeight

    Row {
        Repeater {
            model: SystemTray.items

            delegate: MouseArea {
                id: trayItem

                required property SystemTrayItem modelData

                width: Style.trayIconSize + 4
                height: Style.trayIconSize + 4

                hoverEnabled: true

                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                IconImage {
                    anchors.centerIn: parent
                    // IconImage is an Item wrapper, not an Image: there is
                    // no sourceSize to set — its internal Image already
                    // rasterizes at min(width, height). Width/height (and
                    // mipmap for the downscale) is the whole API here.
                    width: Style.trayIconSize
                    height: Style.trayIconSize
                    mipmap: true
                    source: trayItem.modelData.icon
                }

                QsMenuAnchor {
                    id: menuAnchor

                    menu: trayItem.modelData.menu

                    anchor.item: trayItem
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom
                }

                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && modelData.onlyMenu)) {
                        if (modelData.hasMenu)
                            menuAnchor.open();
                    } else if (mouse.button === Qt.LeftButton) {
                        modelData.activate();
                    } else if (mouse.button === Qt.MiddleButton) {
                        modelData.secondaryActivate();
                    }
                }

                onWheel: wheel => {
                    const horizontal = wheel.angleDelta.x !== 0;

                    modelData.scroll(horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
                }

                // The ATTACHED ToolTip (QQuickToolTipAttached) is only a
                // trigger with visible/delay/timeout/text — font, padding,
                // contentItem are NOT on it ("non-existent property"
                // error). Instantiate the real ToolTip control as a child
                // instead; the attached syntax would create exactly this
                // object with the default look anyway.
                ToolTip {
                    id: tip
                    visible: trayItem.containsMouse
                    delay: 500
                    text: modelData.tooltipTitle || modelData.title
                    font.pixelSize: Style.menuSubFontSize
                    padding: 6

                    contentItem: Text {
                        text: tip.text
                        font: tip.font
                        color: Colors.on_surface
                        wrapMode: Text.Wrap
                    }

                    background: Rectangle {
                        radius: 6
                        color: Qt.alpha(Colors.surface_container_high, Style.panelOpacity)
                        border.color: Qt.alpha(Colors.outline_variant, 0.6)
                        border.width: 1
                    }
                }
            }
        }
    }
}
