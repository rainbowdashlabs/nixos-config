import QtQuick
import QtQuick.Shapes

/**
  The Cyberdeck sigil: an off-magenta hexagon with a cyan inner hexagon and a yellow notch.
  `drawProgress` traces it in like a frame.
*/
Item {
    id: root

    property real drawProgress: 1
    property real lineWidth: Math.max(2, width / 28)

    implicitWidth: 96
    implicitHeight: 96

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            readonly property real dash: root.width * 3.2 / root.lineWidth
            fillColor: "transparent"
            strokeColor: Deck.primary
            strokeWidth: root.lineWidth
            joinStyle: ShapePath.MiterJoin
            strokeStyle: root.drawProgress < 1 ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [dash, dash]
            dashOffset: dash * (1 - root.drawProgress)
            PathPolyline { path: Deck.hexagon(root.width / 2, root.height / 2, root.width * 0.46) }
        }

        ShapePath {
            fillColor: Deck.alpha(Deck.highlight, 0.12 * root.drawProgress)
            strokeColor: Deck.alpha(Deck.highlight, root.drawProgress)
            strokeWidth: root.lineWidth * 0.6
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: Deck.hexagon(root.width / 2, root.height / 2, root.width * 0.26) }
        }

        ShapePath {
            fillColor: Deck.alpha(Deck.accent, root.drawProgress)
            strokeColor: "transparent"
            startX: root.width * 0.5
            startY: root.height * 0.04
            PathLine { x: root.width * 0.62; y: root.height * 0.11 }
            PathLine { x: root.width * 0.5; y: root.height * 0.18 }
            PathLine { x: root.width * 0.38; y: root.height * 0.11 }
            PathLine { x: root.width * 0.5; y: root.height * 0.04 }
        }
    }
}
