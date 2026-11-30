import QtQuick

/**
  The header of the greeter and the lock screen: the sigil drawing itself in, the CYBERDECK
  wordmark typing out, and a dim subtitle line under it. `animated` gates the wordmark's glitch.
*/
Row {
    id: root

    property string subtitle
    property bool animated: true

    spacing: 18

    Sigil {
        width: 64
        height: 64
        drawProgress: 0
        NumberAnimation on drawProgress { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        GlitchText {
            text: "CYBERDECK"
            color: Deck.primary
            font.family: Deck.headingFont
            font.pixelSize: 26
            font.weight: Font.Black
            font.letterSpacing: 6
            autoGlitch: root.animated
            Component.onCompleted: typeOut()
        }

        Text {
            text: root.subtitle
            color: Deck.dim
            font.family: Deck.headingFont
            font.pixelSize: 10
            font.letterSpacing: 3
        }
    }
}
