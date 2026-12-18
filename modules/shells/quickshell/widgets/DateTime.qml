import Quickshell
import QtQuick
import qs
import qs.widgets.parts
import qs.resources

PowerlinePanel {
    height: Style.barHeight

    segments: [
        {
            content: time,
            color: Qt.alpha(Colors.tertiary_container, Style.panelOpacity)
        },
        {
            content: date,
            color: Qt.alpha(Colors.surface_container, Style.panelOpacity)
        }
    ]

    Component {
        id: date
        Row {
            spacing: 8
            Text {
                color: Colors.on_surface
                font.pixelSize: Style.panelFontSize
                text: ""
            }
            Text {
                color: Colors.on_surface
                font.pixelSize: Style.panelFontSize
                text: Qt.formatDateTime(Clock.date, "ddd dd MMM yyyy")
            }
        }
    }

    Component {
        id: time
        Row {
            spacing: 8
            Text {
                color: Colors.on_surface
                font.pixelSize: Style.panelFontSize
                text: "󰥔"
            }
            Text {
                color: Colors.on_surface
                font.pixelSize: Style.panelFontSize
                text: Qt.formatDateTime(Clock.date, "hh:mm")
            }
        }
    }
}
