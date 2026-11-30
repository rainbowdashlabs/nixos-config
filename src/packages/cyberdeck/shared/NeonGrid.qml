import QtQuick
import QtQuick.Shapes

/**
  A neon floor grid in perspective that scrolls towards the viewer and meets an off-magenta horizon.
  The lines are projected in 2D: rays from the vanishing point drawn once as a shape, and cross
  lines as plain rectangles at `1 / depth` below the horizon, so scrolling only moves rectangles.
  `running` pauses the scroll.
*/
Item {
    id: root

    property bool running: true
    property real horizon: 0.55
    property int rays: 26
    property int depthLines: 22
    property real phase: 0

    readonly property real horizonY: height * horizon
    readonly property real floorHeight: height - horizonY

    clip: true

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 1800
        loops: Animation.Infinite
        paused: !root.running
    }

    readonly property var rayLines: {
        const lines = [], cx = width / 2, spread = width * 3;
        for (let i = -rays; i <= rays; i++)
            lines.push([Qt.point(cx, horizonY), Qt.point(cx + i * spread / rays, height + floorHeight)]);
        return lines;
    }

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: "transparent"
            strokeColor: Deck.alpha(Deck.highlight, 0.4)
            strokeWidth: 1.5
            PathMultiline { paths: root.rayLines }
        }
    }

    Repeater {
        model: root.depthLines

        Rectangle {
            readonly property real depth: index + 1 - root.phase
            width: root.width
            height: 1.5
            y: root.horizonY + root.floorHeight * 0.6 / Math.max(depth, 0.2)
            visible: depth > 0.2
            color: Deck.alpha(Deck.primary, 0.5)
        }
    }

    Rectangle {
        width: parent.width
        height: root.floorHeight * 0.45
        y: root.horizonY
        gradient: Gradient {
            GradientStop { position: 0; color: Deck.alpha(Deck.background, 0.9) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Rectangle {
        width: parent.width
        height: root.horizonY
        color: Deck.background
    }

    Rectangle {
        width: parent.width
        height: parent.height * 0.2
        y: root.horizonY - height
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Deck.alpha(Deck.primary, 0.16) }
        }
    }

    Rectangle {
        width: parent.width
        height: 2
        y: root.horizonY
        color: Deck.primary
    }
}
