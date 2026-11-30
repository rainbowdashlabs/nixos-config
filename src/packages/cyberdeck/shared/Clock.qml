import QtQuick

/**
  Time and date, right-aligned, refreshed every second. `timeSize` scales the time for screens
  where the clock is the main element.
*/
Column {
    id: root

    property int timeSize: 40

    spacing: 2

    Text {
        id: time
        anchors.right: parent.right
        color: Deck.highlight
        font.family: Deck.headingFont
        font.pixelSize: root.timeSize
        font.weight: Font.Bold
        font.letterSpacing: 4
    }

    Text {
        id: date
        anchors.right: parent.right
        color: Deck.dim
        font.family: Deck.headingFont
        font.pixelSize: 12
        font.letterSpacing: 3
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date();
            time.text = Qt.formatTime(now, "HH:mm");
            date.text = Qt.formatDate(now, "ddd dd.MM.yyyy").toUpperCase();
        }
    }
}
