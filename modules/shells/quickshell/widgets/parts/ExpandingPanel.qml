// Generic expanding bar module — the "ghost" pattern as a reusable part.
//
// A SlantPanel trigger that morphs (inside the bar's own layer surface,
// driven by a single animated `progress`) into a rounded menu panel,
// over which a transparent PopupWindow then materializes to provide
// focus-grab and compositor dismissal (click-away / Escape -> closed ->
// reverse morph). See Network.qml for a consumer.
//
// Contract with the host window (Bar.qml):
//  * The window must be permanently at least triggerHeight + menuHeight
//    tall and transparent, with a mask region tracking this item's live
//    geometry (so empty space stays click-through). Bar.qml does exactly
//    this per expanding module; exclusiveZone keeps layout untouched.
//  * Anchor this item top|right (or top|left — see `alignRight`) so the
//    popup's arithmetic stays exact.
//
// Everything you customize per module: `label` (or slot content via
// `labelContent`), `menuContent`, and the four geometry reals. Timing
// comes from the Style singleton, never from here — so all dropdowns
// in the shell animate identically by construction.
import Quickshell
import QtQuick
import qs
import qs.widgets.parts

Item {
    id: panel

    // ==== public API ====

    /// Toggle state; the single source of truth. External bindings and
    /// the popup's `closed` signal may both write it.
    property bool open: false

    // Mutual exclusion: taking the slot evicts the previous holder.
    // The inner close fires this panel's own onOpenChanged synchronously
    // (nulling the slot), so the assignment below always lands last.
    onOpenChanged: {
        if (open) {
            if (Style.activePanel !== null && Style.activePanel !== panel)
                Style.activePanel.open = false;
            Style.activePanel = open ? panel : null;
        } else if (Style.activePanel === panel) {
            Style.activePanel = null;
        }
    }

    /// Simple tab text (ignored if `labelContent` is set).
    property string label: ""

    /// Optional richer tab content, instantiated into the panel's Row.
    /// While in use, pass it like: labelContent: Component { ... }
    property Component labelContent: null

    /// Popup content, instantiated once the ghost is fully morphed.
    property Component menuContent: null

    // Geometry (menu extent; the tab sizes itself to its label).
    property real menuWidth: 280
    property real menuHeight: 200
    // Inner whitespace of the menu; one knob for every module's padding.
    property int menuPadding: 18
    readonly property real triggerHeight: Style.barHeight

    /// Set false when anchoring the module to the window's LEFT edge;
    /// the popup rect math mirrors accordingly.
    property bool alignRight: true

    /// Expose the ghost so hosts (or other widgets) can reach it — e.g.
    /// Region masks, or a future QsMenu anchoring.
    readonly property alias ghost: trigger

    // Collapsed/appearance knobs (defaults mirror the hand-tuned look).
    property real collapsedInset: 6
    property real collapsedAlpha: Style.panelOpacity
    property real expandedAlpha: Style.panelOpacityExpanded
    property real expandedBottomRadius: 12

    // ==== animation core ====

    // The one driver. Every visual is a pure function of `progress`.
    //
    // Direction-aware timing is expressed with the state/transition
    // system: `open` flips a State (which writes progress), and the
    // Transition chosen depends on which state we are entering, so
    // expand and collapse can have different duration/easing. A
    // mid-flight reversal just retargets the running animation from its
    // current value (QML transitions interrupt each other by design).
    //
    // Note: progress deliberately has NO ordinary binding — while a
    // state's PropertyChanges owns a property, the transition animation
    // takes over; that is the mechanism, not a workaround.
    property real progress: 0

    states: State {
        name: "open"
        when: panel.open
        PropertyChanges {
            target: panel
            progress: 1
        }
    }

    transitions: [
        Transition {
            from: "*"
            to: "open"
            NumberAnimation {
                target: panel
                property: "progress"
                duration: Style.expandDuration
                easing.type: Style.expandEasing
            }
        },
        Transition {
            from: "*"
            to: ""
            NumberAnimation {
                target: panel
                property: "progress"
                duration: Style.collapseDuration
                easing.type: Style.collapseEasing
            }
        }
    ]

    implicitWidth: trigger.width
    implicitHeight: trigger.height

    /// The window this module lives in, via the QsWindow attached object
    /// (PopupWindows do not infer their parent window from QML parenting).
    readonly property var hostWindow: QsWindow.window

    // ==== the ghost ====

    SlantPanel {
        id: trigger
        anchors.top: parent.top
        // Positioned by arithmetic rather than conditional anchors
        // (anchors lines cannot be cleanly "unset" with undefined once
        // bound). Keeps the chosen edge pinned while width animates.
        x: panel.alignRight ? parent.width - width : 0

        height: panel.triggerHeight + panel.progress * panel.menuHeight
        width: implicitWidth + panel.progress * (panel.menuWidth - implicitWidth)

        bottomInset: panel.collapsedInset * (1 - panel.progress)
        bottomCornerRadius: 8 + (panel.expandedBottomRadius - 8) * panel.progress
        alpha: panel.collapsedAlpha + (panel.expandedAlpha - panel.collapsedAlpha) * panel.progress

        Loader {
            // label slot: plain text by default, overridable via labelContent
            width: visible ? implicitWidth : 0
            visible: panel.labelContent === null
            sourceComponent: Text {
                color: Colors.on_surface
                font.pixelSize: Style.panelFontSize
                text: panel.label
                // faded out by half-time; real content lives in the popup
                opacity: Math.max(0, 1 - panel.progress * 2)
            }
        }

        Loader {
            width: visible ? implicitWidth : 0
            visible: panel.labelContent !== null
            sourceComponent: panel.labelContent
            // same fade as the plain-text slot, multiplied into the content
            opacity: Math.max(0, 1 - panel.progress * 2)
        }
    }

    MouseArea {
        anchors.fill: trigger
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.open = !panel.open
    }

    // x of this module in window coordinates, summed up the parent
    // chain (module -> Row -> window contentItem). Reactive because the
    // binding captures every .x read in the chain; mapToItem() is not.
    // Needed because plain `x` is parent-relative — a right-anchored
    // Row's children would otherwise report row-relative offsets.
    readonly property real windowX: {
        let sum = panel.x;
        let p = panel.parent;
        while (p) {
            sum += p.x;
            p = p.parent;
        }
        return sum;
    }

    // ==== the popup shell (focus + dismissal + content) ====

    PopupWindow {
        id: menuPopup

        color: "transparent" // the ghost below paints the background
        implicitWidth: panel.menuWidth
        implicitHeight: panel.menuHeight + panel.triggerHeight
        grabFocus: true

        // Materialize only once the morph has landed; floats dodge the
        // exact-equality edge at the animation endpoint.
        visible: panel.open && panel.progress >= 0.999

        // Mirrors the ghost's overhang with reactive arithmetic (the bar
        // spans the window, so right-alignment is pure subtraction).
        // Assign anchor.rect.* individually: `rect` is a readonly object
        // property, not a grouped property, so the block form is invalid.
        anchor.window: panel.hostWindow
        // Left-aligned menus open at the module's own position (mid-Row
        // modules like a powerline strip would otherwise snap to x=0);
        // right-aligned ones keep the pure window-edge subtraction.
        anchor.rect.x: panel.hostWindow
            ? (panel.alignRight ? panel.hostWindow.width - panel.menuWidth : panel.windowX)
            : 0
        anchor.rect.y: 0
        anchor.rect.width: panel.menuWidth
        anchor.rect.height: panel.menuHeight + panel.triggerHeight

        // Compositor dismissed us (outside click / Escape): state flows
        // back, progress retargets to 0, the ghost replays in reverse.
        onClosed: panel.open = false

        Loader {
            anchors.fill: parent
            anchors.margins: panel.menuPadding
            sourceComponent: panel.menuContent
        }
    }
}
