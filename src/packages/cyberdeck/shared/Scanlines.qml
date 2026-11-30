import QtQuick

/**
  CRT scanlines over the whole screen plus a soft bright band that sweeps down now and then.
  The lines are painted once; only the band moves, and only while `running`.
*/
Item {
    id: root

    property bool running: true

    Canvas {
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = "rgba(0, 0, 0, 0.22)";
            for (let y = 0; y < height; y += 3)
                ctx.fillRect(0, y, width, 1);
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    Rectangle {
        id: band
        width: parent.width
        height: 140
        y: -height
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Deck.alpha(Deck.highlight, 0.035) }
            GradientStop { position: 1; color: "transparent" }
        }

        SequentialAnimation on y {
            paused: !root.running
            loops: Animation.Infinite
            NumberAnimation { from: -band.height; to: root.height; duration: 5000 }
            PauseAnimation { duration: 7000 }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Deck.alpha(Deck.background, 0.6) }
            GradientStop { position: 0.2; color: "transparent" }
            GradientStop { position: 0.8; color: "transparent" }
            GradientStop { position: 1; color: Deck.alpha(Deck.background, 0.6) }
        }
    }
}
