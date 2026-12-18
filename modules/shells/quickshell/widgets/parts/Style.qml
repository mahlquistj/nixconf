pragma Singleton

// Centralized design tokens for the shell.
//
// One place defines how things move, how tall the strip is, and how
// opaque panels are, so every module shares the same feel and any of
// it is retunable with a single edit. Durations are deliberately
// asymmetric: expanding should arrive confidently (OutCubic), collapsing
// should leave quickly (shorter, OutQuad) — the classic material-ish
// pairing.
//
// Renamed from Motion.qml: it outgrew the name when barHeight moved in;
// panelOpacity is the second non-motion token.
//
// NOTE: `pragma Singleton` must be the literal first line of the file
// (see Colors.qml comment) — comments above it silently break the pragma.
import QtQuick

QtObject {
    // ---- durations (ms) ----
    readonly property int expandDuration: 200
    readonly property int collapseDuration: 150

    // ---- easing ----
    readonly property int expandEasing: Easing.OutCubic
    readonly property int collapseEasing: Easing.OutQuad

    // ---- shared geometry defaults ----
    // Bar strip height; every trigger and the mask start from this.
    readonly property int barHeight: 24

    // ---- shared paint defaults ----
    // The ONE opacity every panel background uses. SlantPanel (bare
    // tabs), ExpandingPanel ghosts and pre-alpha'd PowerlinePanel
    // segments all resolve through this, so panels cannot drift apart
    // via accidental 0.7-vs-0.8 constants.
    readonly property real panelOpacity: 0.8
}
