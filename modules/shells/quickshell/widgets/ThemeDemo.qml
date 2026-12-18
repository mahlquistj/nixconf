pragma ComponentBehavior: Bound

// ThemeDemo: the matugen-usage showcase. A floating strip of chips,
// one per Material 3 *pair* convention: a colour with its matching
// on-* foreground. Change the wallpaper (or run `apply-colors
// <image> dark`) and watch it repaint live — that is the whole
// point of the Colors singleton. The Bound pragma at the top is
// required for the Repeater delegates below (and must stay on the
// first line, same pragma trap as Colors.qml).
//
// Delete this file (override the my.quickshell.files key with an
// empty string) once the real widgets have absorbed the pattern.
import Quickshell
import QtQuick
import qs

PanelWindow {
  anchors {
    bottom: true
    left: true
    right: true
  }

  // Pure overlay: this must not shift the niri layout.
  exclusiveZone: 0
  implicitHeight: strip.implicitHeight + margins.top + margins.bottom

  margins {
    bottom: 72
    left: 48
    right: 48
    top: 24
  }

  color: "transparent"

  Row {
    id: strip
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: margins.top
    spacing: 8

    // The accent pairs, plus success and warning.
    Repeater {
      model: ["primary", "secondary", "tertiary", "error", "success", "warning"]

      Rectangle {
        id: accentChip
        required property string modelData

        radius: 10
        height: 36
        width: accentLabel.implicitWidth + 28
        color: Colors[accentChip.modelData]

        Text {
          id: accentLabel
          anchors.centerIn: parent
          text: accentChip.modelData
          color: Colors["on_" + accentChip.modelData]
        }
      }
    }

    // Container pairs, outlined — the card/badge look.
    Repeater {
      model: [
        "primary_container",
        "secondary_container",
        "tertiary_container",
        "error_container",
        "success_container",
        "warning_container"
      ]

      Rectangle {
        id: containerChip
        required property string modelData

        radius: 10
        height: 36
        width: containerLabel.implicitWidth + 28
        color: Colors[containerChip.modelData]
        border.width: 1
        border.color: Colors.outline_variant

        Text {
          id: containerLabel
          anchors.centerIn: parent
          text: containerChip.modelData.replace("_container", "") + " cont."
          color: Colors["on_" + containerChip.modelData]
        }
      }
    }

    // Neutral layer: surface_container + muted text + outline.
    Rectangle {
      radius: 10
      height: 36
      width: neutralLabel.implicitWidth + 28
      color: Colors.surface_container
      border.width: 1
      border.color: Colors.outline

      Text {
        id: neutralLabel
        anchors.centerIn: parent
        text: "surface / outline"
        color: Colors.on_surface_variant
      }
    }
  }
}
