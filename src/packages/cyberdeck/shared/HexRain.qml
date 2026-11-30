import QtQuick

/**
  Faint columns of hex digits falling down the screen behind everything else. `running` pauses them.
*/
Item {
    id: root

    property bool running: true
    property int columns: 18

    clip: true

    function hexLine(length) {
        let line = "";
        for (let i = 0; i < length; i++)
            line += "0123456789ABCDEF"[Math.floor(Math.random() * 16)] + "\n";
        return line;
    }

    Repeater {
        model: root.columns

        Text {
            id: column
            x: (index + Math.random() * 0.6) * root.width / root.columns
            text: root.hexLine(24 + Math.floor(Math.random() * 16))
            color: index % 5 === 0 ? Deck.primary : Deck.highlight
            opacity: 0.05 + Math.random() * 0.1
            font.family: Deck.monoFont
            font.pixelSize: 14
            lineHeight: 1.1

            NumberAnimation on y {
                from: -column.height
                to: root.height
                duration: 9000 + Math.random() * 14000
                loops: Animation.Infinite
                paused: !root.running
            }
        }
    }
}
