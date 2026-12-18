import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Controls
import qs.widgets.parts

SlantPanel {
    height: Style.barHeight

    Row {
        Repeater {
            model: SystemTray.items

            delegate: MouseArea {
                id: trayItem

                required property SystemTrayItem modelData

                width: Style.barHeight - 2
                height: Style.barHeight - 2

                hoverEnabled: true

                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                IconImage {
                    anchors.fill: parent
                    anchors.margins: 2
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

                ToolTip.visible: containsMouse
                ToolTip.delay: 500
                ToolTip.text: modelData.tooltipTitle || modelData.title
            }
        }
    }
}
