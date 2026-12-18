// Minimal button primitive for dialog-ish views.
//
// A file-based component rather than an inline `component` declaration:
// quickshell's docs support inline components and minimal repros load fine,
// yet this config's real-world inline declaration failed to compile
// ("RectButton is not a type") for reasons left unresolved. File-based
// components — any Uppercase .qml automatically becomes a type in its
// folder's namespace (qs.widgets.parts here) — are the robust path.
import QtQuick
import qs

Rectangle {
    id: btn

    required property string text
    property bool filled: false
    property bool enabled: true
    signal clicked

    width: label.implicitWidth + 20
    height: 24
    radius: 6
    color: filled
        ? (mouse.containsMouse ? Colors.primary : Qt.alpha(Colors.primary, 0.85))
        : "transparent"
    border.width: filled ? 0 : 1
    border.color: Qt.alpha(Colors.outline_variant, 0.8)
    opacity: btn.enabled ? 1.0 : 0.5

    Text {
        id: label
        anchors.centerIn: parent
        color: Colors.on_surface
        font.pixelSize: Style.menuFontSize
        text: btn.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabled
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
