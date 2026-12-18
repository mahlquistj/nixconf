import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: root

    property real alpha: Style.panelOpacity
    property real topInset: 0
    // Matches PowerlinePanel's `slant: 6` edge angle (6 px over the
    // 24 px bar). Change here and every tab follows — that is the
    // point of the defaults.
    property real bottomInset: 6
    property color fillColor: Colors.surface_container
    property color borderColor: Colors.outline_variant
    property real borderWidth: 0
    property real hPadding: 16
    property real vPadding: 0
    property real topCornerRadius: 0
    property real bottomCornerRadius: 8

    default property alias content: body.data

    implicitWidth: body.implicitWidth + 2 * hPadding + Math.max(topInset, bottomInset)
    implicitHeight: body.implicitHeight + 2 * vPadding

    // ---- corner-cut geometry (purely declarative) ----
    //
    // Vertices of the trapezoid (clockwise, from top-left):
    //   A=(ti,0)  B=(w-ti,0)  C=(w-bi,h)  D=(bi,h)
    // At every corner we stop the incoming line a distance t short of the
    // vertex, then quadratic-curve through it (the vertex is the control
    // point, so the curve is tangent to both edges at its endpoints).
    // For an inscribed rounding radius r between edges meeting at interior
    // angle a, the tangent length is t = r / tan(a/2).
    //
    // The trapezoid has only two distinct corner angles (adjacent angles on
    // a leg are supplementary): top corners have cos a = (bi-ti)/|slant|,
    // bottom corners have pi - a. Unit vector of the left slant A->D:
    readonly property real slantLen: Math.hypot(bottomInset - topInset, height)
    readonly property real ux: (bottomInset - topInset) / slantLen
    readonly property real uy: height / slantLen

    // Per-corner radii: 0 = sharp. A zero tangent length degenerates the
    // PathQuad exactly onto its vertex, i.e. the sharp corner — no branch
    // in the path itself is needed.
    readonly property real effTopRadius: Math.min(topCornerRadius, height / 2)
    readonly property real effBotRadius: Math.min(bottomCornerRadius, height / 2)
    readonly property real topAngle: Math.acos(Math.min(1, Math.max(-1, ux)))
    readonly property real tTopRaw: effTopRadius > 0 ? effTopRadius / Math.tan(topAngle / 2) : 0
    readonly property real tBotRaw: effBotRadius > 0 ? effBotRadius / Math.tan((Math.PI - topAngle) / 2) : 0

    // Safety: two cuts sharing one edge must not cross. Cap the slant pair
    // (both corners' cuts shrink together) and the horizontal edges.
    readonly property real slantScale: slantLen * 0.9 / Math.max(1e-6, tTopRaw + tBotRaw)
    readonly property real tTop: Math.min(tTopRaw, tTopRaw * slantScale, 0.45 * (width - 2 * topInset))
    readonly property real tBot: Math.min(tBotRaw, tBotRaw * slantScale, 0.45 * (width - 2 * bottomInset))

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        asynchronous: true

        ShapePath {
            fillColor: Qt.alpha(root.fillColor, root.alpha)
            strokeColor: Qt.alpha(root.borderColor, root.alpha)
            strokeWidth: root.borderWidth

            // Start at A's exit point; the final PathQuad lands exactly
            // back here, so no closePolicy/return segment is needed.
            PathMove {
                x: root.topInset + root.tTop
                y: 0
            }

            // top edge -> round B
            PathLine {
                x: root.width - root.topInset - root.tTop
                y: 0
            }
            PathQuad {
                controlX: root.width - root.topInset
                controlY: 0
                x: root.width - root.topInset - root.ux * root.tTop
                y: root.uy * root.tTop
            }

            // right slant -> round C
            PathLine {
                x: root.width - root.bottomInset + root.ux * root.tBot
                y: root.height - root.uy * root.tBot
            }
            PathQuad {
                controlX: root.width - root.bottomInset
                controlY: root.height
                x: root.width - root.bottomInset - root.tBot
                y: root.height
            }

            // bottom edge -> round D
            PathLine {
                x: root.bottomInset + root.tBot
                y: root.height
            }
            PathQuad {
                controlX: root.bottomInset
                controlY: root.height
                x: root.bottomInset - root.ux * root.tBot
                y: root.height - root.uy * root.tBot
            }

            // left slant -> round A, closing the loop
            PathLine {
                x: root.topInset + root.ux * root.tTop
                y: root.uy * root.tTop
            }
            PathQuad {
                controlX: root.topInset
                controlY: 0
                x: root.topInset + root.tTop
                y: 0
            }
        }
    }

    Row {
        id: body
        anchors.centerIn: parent
        spacing: 8
    }
}
