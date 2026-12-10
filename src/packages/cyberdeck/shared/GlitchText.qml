import QtQuick

/**
  Text with a chromatic glitch: two coloured copies split off and jitter for a moment, neon magenta
  and cyan by default, neon magenta and yellow on cyan text, and cyan and yellow on off-magenta
  text, so both halves of the split stay visible against the text.
  `typeOut()` types the text in character by character with a block cursor, `glitch()` triggers a
  burst, and `autoGlitch` fires short bursts at random intervals between `glitchMinInterval` and
  `glitchMinInterval + glitchSpread` milliseconds.
*/
Item {
    id: root

    property string text
    property color color: Deck.text
    property alias font: label.font
    property alias horizontalAlignment: label.horizontalAlignment
    property bool autoGlitch: false
    property int typeInterval: 45
    property int glitchMinInterval: 2500
    property int glitchSpread: 5000

    readonly property bool cyanText: Qt.colorEqual(color, Deck.primary)
                                     || Qt.colorEqual(color, Deck.text)
    readonly property bool accentText: Qt.colorEqual(color, Deck.accent)
    property int typed: text.length
    property real split: 0
    property real jitter: 0
    readonly property bool typing: typed < text.length

    signal typedOut

    onTextChanged: if (!typer.running) typed = text.length

    function typeOut() {
        typed = 0;
        typer.restart();
    }

    function glitch() {
        burst.ticks = 6 + Math.floor(Math.random() * 6);
        burst.restart();
    }

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    readonly property string shown: text.substring(0, typed) + (typing ? "▌" : "")

    Text {
        anchors.fill: label
        anchors.leftMargin: root.split
        text: root.shown
        font: label.font
        horizontalAlignment: label.horizontalAlignment
        color: root.accentText ? Deck.primary : Deck.glitch
        opacity: root.split !== 0 ? 0.8 : 0
    }

    Text {
        anchors.fill: label
        anchors.leftMargin: -root.split
        text: root.shown
        font: label.font
        horizontalAlignment: label.horizontalAlignment
        color: root.cyanText || root.accentText ? Deck.detail : Deck.primary
        opacity: root.split !== 0 ? 0.8 : 0
    }

    Text {
        id: label
        width: root.width
        x: root.jitter
        text: root.shown
        color: root.color
    }

    Timer {
        id: typer
        interval: root.typeInterval
        repeat: true
        onTriggered: {
            root.typed++;
            if (!root.typing) {
                stop();
                root.typedOut();
            }
        }
    }

    Timer {
        id: burst
        property int ticks: 0
        interval: 45
        repeat: true
        onTriggered: {
            if (ticks-- <= 0) {
                stop();
                root.split = 0;
                root.jitter = 0;
                return;
            }
            root.split = (Math.random() - 0.5) * 8;
            root.jitter = (Math.random() - 0.5) * 4;
        }
    }

    Timer {
        running: root.autoGlitch && root.visible
        repeat: true
        interval: root.glitchMinInterval + Math.random() * root.glitchSpread
        onTriggered: {
            interval = root.glitchMinInterval + Math.random() * root.glitchSpread;
            root.glitch();
        }
    }
}
