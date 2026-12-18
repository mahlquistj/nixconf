import QtQuick
import qs
import qs.widgets.parts
import qs.resources

SlantPanel {
    height: Style.barHeight

    Row {
        spacing: 8

        Text {
            color: Colors.on_surface
            text: ""
        }
        Text {
            color: Colors.on_surface
            text: Qt.formatDateTime(Clock.date, "ddd dd MMM yyyy")
        }
    }
}
