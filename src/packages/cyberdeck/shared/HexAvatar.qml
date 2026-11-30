import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

/**
  A user picture cut to a hexagon with an off-magenta rim. Falls back to the sigil when there is no
  picture or it cannot be loaded.
*/
Item {
    id: root

    property url source
    property color rimColor: Deck.primary

    implicitWidth: 112
    implicitHeight: 112

    readonly property bool hasPicture: picture.status === Image.Ready

    Image {
        id: picture
        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(width * 2, height * 2)
        visible: false
    }

    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        ShapePath {
            fillColor: "white"
            strokeColor: "transparent"
            PathPolyline { path: Deck.hexagon(root.width / 2, root.height / 2, root.width / 2) }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: picture
        maskEnabled: true
        maskSource: mask
        visible: root.hasPicture
    }

    Sigil {
        anchors.centerIn: parent
        width: parent.width * 0.7
        height: width
        visible: !root.hasPicture
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.rimColor
            strokeWidth: 2
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: Deck.hexagon(root.width / 2, root.height / 2, root.width / 2 - 1) }
        }
    }
}
