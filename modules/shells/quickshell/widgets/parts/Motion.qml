pragma Singleton

// Centralized motion tokens for the shell.
//
// One place defines how things move, so every module shares the same
// feel and retiming is a single edit. Durations are deliberately
// asymmetric: expanding should arrive confidently (OutCubic), collapsing
// should leave quickly (shorter, OutQuad) — the classic material-ish
// pairing.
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
}
