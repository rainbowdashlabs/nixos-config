import QtQuick
import QtQuick.Shapes

/**
  A panel frame with angled corners. `drawProgress` traces the outline from 0 to 1, and the fill
  fades in with it, so a frame can draw itself onto the screen.
*/
Item {
    id: frame

    property color fillColor: Deck.alpha(Deck.surface, 0.85)
    property color strokeColor: Deck.primary
    property real strokeWidth: 1.5
    property real cut: 14
    property bool cutTopLeft: true
    property bool cutTopRight: false
    property bool cutBottomRight: true
    property bool cutBottomLeft: false
    property real drawProgress: 1

    readonly property var outline: {
        const w = width, h = height, c = Math.min(cut, w / 2, h / 2);
        const tl = cutTopLeft ? c : 0, tr = cutTopRight ? c : 0;
        const br = cutBottomRight ? c : 0, bl = cutBottomLeft ? c : 0;
        return [
            Qt.point(tl, 0), Qt.point(w - tr, 0), Qt.point(w, tr),
            Qt.point(w, h - br), Qt.point(w - br, h), Qt.point(bl, h),
            Qt.point(0, h - bl), Qt.point(0, tl), Qt.point(tl, 0)
        ];
    }

    readonly property real perimeter: {
        let length = 0;
        for (let i = 1; i < outline.length; i++) {
            const dx = outline[i].x - outline[i - 1].x, dy = outline[i].y - outline[i - 1].y;
            length += Math.sqrt(dx * dx + dy * dy);
        }
        return length;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Deck.alpha(frame.fillColor, frame.fillColor.a * frame.drawProgress)
            strokeColor: "transparent"
            PathPolyline { path: frame.outline }
        }

        ShapePath {
            readonly property real dash: frame.perimeter / frame.strokeWidth + 1

            fillColor: "transparent"
            strokeColor: frame.strokeColor
            strokeWidth: frame.strokeWidth
            joinStyle: ShapePath.MiterJoin
            strokeStyle: frame.drawProgress < 1 ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [dash, dash]
            dashOffset: dash * (1 - frame.drawProgress)
            PathPolyline { path: frame.outline }
        }
    }
}
