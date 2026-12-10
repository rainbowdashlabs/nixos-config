import QtQuick

/**
  The Cyberdeck header: the sigil drawing itself in, the CYBERDECK wordmark typing out, and a dim
  subtitle line under it. Items placed inside a Brand go under the wordmark after the subtitle; the
  subtitle is hidden when empty. `animated` gates the wordmark's glitch, `glitchMinInterval` and
  `glitchSpread` set how often it fires, and `wordmarkSize` sets its pixel size.
*/
Row {
    id: root

    property string subtitle
    property bool animated: true
    property int wordmarkSize: 26
    property int glitchMinInterval: 2500
    property int glitchSpread: 5000
    default property alias details: column.data

    spacing: 18

    Sigil {
        width: 64
        height: 64
        drawProgress: 0
        NumberAnimation on drawProgress { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }

    Column {
        id: column
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        GlitchText {
            text: "CYBERDECK"
            color: Deck.accent
            font.family: Deck.headingFont
            font.pixelSize: root.wordmarkSize
            font.weight: Font.Black
            font.letterSpacing: 6
            autoGlitch: root.animated
            glitchMinInterval: root.glitchMinInterval
            glitchSpread: root.glitchSpread
            Component.onCompleted: typeOut()
        }

        Text {
            visible: text !== ""
            text: root.subtitle
            color: Deck.dim
            font.family: Deck.headingFont
            font.pixelSize: 10
            font.letterSpacing: 3
        }
    }
}
