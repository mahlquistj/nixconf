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
    // Bar strip height, DERIVED from the type it must contain: text +
    // vertical breathing room. Everything downstream — PanelWindow
    // stripHeight/exclusiveZone in Bar, ExpandingPanel triggerHeight,
    // masks, ghost start geometry, SlantPanel users like SysTray — reads
    // barHeight, so raising panelFontSize grows the whole bar coherently
    // (and shrinking it never clips text, because the bar is defined BY
    // the text).
    readonly property int barHeight: panelFontSize + 8

    // Status-notifier icon edge: sized off the type too, so tray icons
    // scale with the rest of the strip. +7 keeps the historical 18px at
    // the 11px default.
    readonly property int trayIconSize: panelFontSize

    // ---- shared paint defaults ----
    // The ONE opacity every panel background uses. SlantPanel (bare
    // tabs), ExpandingPanel ghosts and pre-alpha'd PowerlinePanel
    // segments all resolve through this, so panels cannot drift apart
    // via accidental 0.7-vs-0.8 constants.
    readonly property real panelOpacity: 0.8

    // Expanded menus float over the desktop/workload, not the wallpaper:
    // they read better denser, and the jump 0.8 -> this value during the
    // morph is the "the panel solidified" cue. (SlantPanel tabs and bare
    // strips keep panelOpacity.)
    readonly property real panelOpacityExpanded: 0.92

    // ---- shared runtime state ----
    // The one ExpandingPanel currently open (null = none). Mutual
    // exclusion lives here rather than in a registry: opening a panel
    // evicts whoever holds the slot, so "max one menu" is enforced by
    // construction with zero bookkeeping. Reset automatically on
    // reload, because Style is recreated with everything else.
    property var activePanel: null

    // ---- shared typography ----
    // panelFontSize: text living IN THE STRIP (tab labels, powerline
    // segments). Menu sizes are steps up because menus are read at
    // arm's length, not glanced at like a bar.
    readonly property int panelFontSize: 14
    readonly property int menuFontSize: 12
    // captions/subtitles: the ipv4, connectivity, row-status lines
    readonly property int menuSubFontSize: 11
    readonly property int menuHeaderFontSize: 15
}
