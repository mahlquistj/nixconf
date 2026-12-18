// Powerline-style panel: one flat strip split into segments, each with its
// own fill color, separated by shared diagonal edges:
//
//   ╲ TIME ╲ DATE ╱        (all separators "\", last edge mirrored "/")
//
// Purely visual — it has no click/expand logic of its own. To make it
// expand like every other bar module, use it as ExpandingPanel's
// `labelContent` (see Bar.qml): the whole strip is the trigger, and the
// standard ghost morph + popup handle the rest.
//
// Geometry: every segment is a parallelogram whose slanted edges all have
// the same slope. Placing segment i at `x(prev) + w(prev) - slant` makes
// its left edge coincide exactly with the previous segment's right edge,
// so the diagonal "border" between two colors is just where one segment's
// fill starts (later segments draw on top of earlier ones). Each segment
// bleeds 0.5 px left of the shared edge to hide antialiasing seams.
//
// A segment entry is any JS object with optional keys:
//   text      — label content
//   content   — Component: arbitrary QML replacing the label
//               (declare `Component { id: ... }` in the calling file and
//               pass the id — object literals can't declare Components)
//   color     — fill; a color OR a function returning one. A function
//               is *called inside the delegate's binding*, so it may
//               read live properties (Stats.*) without making the
//               `segments` array itself reactive. (default: baseColor)
//   textColor — label color; also accepts a function (same contract)
//               (default: Colors.on_surface)
//   hPadding  — horizontal padding override for this segment
//               (default: panel.hPadding; 0 + no text = thin stripe)
import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: panel

    property var segments: []
    property real slant: 6
    property real hPadding: 12
    // Horizontal gap between segments (0 = colors touch across the diagonal).
    property real spacing: 0
    property color baseColor: Colors.surface_container
    property real vPadding: 4
    // SlantPanel-style end caps: sharp at the top (screen edge), rounded
    // at the bottom outer corners only. Internal segment joints stay sharp.
    property real bottomRadius: 8

    // A plain Item starts at 0x0 and does NOT bootstrap from implicitWidth/
    // implicitHeight — without these the strip is invisible in a Row.
    // Callers can still override with explicit sizes or anchors.
    width: implicitWidth
    height: implicitHeight
    implicitHeight: (segments.length > 0 ? 11 : 0) + 2 * vPadding

    // Lay out by hand rather than in a Row: segments must OVERLAP their
    // slanted neighbors by exactly `slant` to share an edge, which Row
    // cannot express.
    function relayout() {
        let x = 0;
        const n = repeater.count;
        for (let i = 0; i < n; i++) {
            const it = repeater.itemAt(i);
            if (!it)
                return; // mid-construction; width signals will re-run this
            it.x = x;
            x += it.width - panel.slant + panel.spacing;
        }
        panel.implicitWidth = n > 0 ? x + panel.slant - panel.spacing : 0;
    }

    // SVG fragment for a rounded corner at vertex P between edges P->A
    // (incoming) and P->B (outgoing): line cut-in, quadratic through P.
    // Same tangent math as SlantPanel: the cut-in along each edge is
    // r / tan(alpha/2), clamped so tiny edges can't overshoot.
    function corner(A, P, B, r) {
        const a1x = A.x - P.x, a1y = A.y - P.y;
        const a2x = B.x - P.x, a2y = B.y - P.y;
        const l1 = Math.hypot(a1x, a1y), l2 = Math.hypot(a2x, a2y);
        if (r <= 0 || l1 < 1e-6 || l2 < 1e-6)
            return "L " + P.x + " " + P.y + " ";
        const cos = (a1x * a2x + a1y * a2y) / (l1 * l2);
        const alpha = Math.acos(Math.max(-1, Math.min(1, cos)));
        if (alpha < 0.02 || Math.PI - alpha < 0.02)
            return "L " + P.x + " " + P.y + " ";
        let t = Math.min(r / Math.tan(alpha / 2), l1 / 2, l2 / 2);
        return "L " + (P.x + a1x / l1 * t) + " " + (P.y + a1y / l1 * t) + " "
            + "Q " + P.x + " " + P.y + " "
            + (P.x + a2x / l2 * t) + " " + (P.y + a2y / l2 * t) + " ";
    }

    Repeater {
        id: repeater
        model: panel.segments

        Item {
            id: seg
            required property var modelData
            required property int index
            readonly property bool isLast: index === repeater.count - 1

            height: panel.height
            // content + both diagonal edges' horizontal travel.
            // Sized by whichever slot is active.
            readonly property real contentWidth: loader.active ? loader.implicitWidth : label.implicitWidth
            readonly property real padX: seg.modelData.hPadding !== undefined ? seg.modelData.hPadding : panel.hPadding
            width: contentWidth + 2 * padX + 2 * panel.slant
            onWidthChanged: panel.relayout()

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                asynchronous: true

                ShapePath {
                    fillColor: {
                        const c = seg.modelData.color;
                        if (c === undefined)
                            return panel.baseColor;
                        // function-valued key: calling here means any
                        // property read inside the call is captured as a
                        // dependency of THIS binding — live fills, no
                        // Repeater churn.
                        return typeof c === "function" ? c() : c;
                    }
                    strokeColor: "transparent"

                    PathSvg {
                        path: {
                            const s = panel.slant, w = seg.width, h = seg.height;
                            const r = panel.bottomRadius;
                            const bleed = -0.5; // hides AA seams on shared diagonals
                            // winding: TL -> TR -> BR -> BL -> close
                            const TL = { x: bleed, y: 0 };
                            const TR = { x: seg.isLast ? w : w - s, y: 0 };
                            const BR = { x: seg.isLast ? w - s : w, y: h };
                            const BL = { x: s + bleed, y: h };
                            // only the OUTER bottom corners round (SlantPanel style)
                            const rBL = seg.index === 0 ? r : 0;
                            const rBR = seg.isLast ? r : 0;

                            let d = "M " + TL.x + " " + TL.y + " ";
                            d += panel.corner(TL, TR, BR, 0);
                            d += panel.corner(TR, BR, BL, rBR);
                            d += panel.corner(BR, BL, TL, rBL);
                            d += "L " + TL.x + " " + TL.y + " Z";
                            return d;
                        }
                    }
                }
            }

            // Arbitrary per-segment content (icon rows, meters, buttons...).
            Loader {
                id: loader
                anchors.centerIn: parent
                sourceComponent: seg.modelData.content !== undefined ? seg.modelData.content : null
            }

            Text {
                id: label
                visible: !loader.active
                anchors.centerIn: parent
                text: seg.modelData.text !== undefined ? seg.modelData.text : ""
                color: {
                    const c = seg.modelData.textColor;
                    if (c === undefined)
                        return Colors.on_surface;
                    return typeof c === "function" ? c() : c;
                }
                font.pixelSize: Style.panelFontSize
            }
        }
    }
}
