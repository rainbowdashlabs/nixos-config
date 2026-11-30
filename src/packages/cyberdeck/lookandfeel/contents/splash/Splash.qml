import QtQuick
import "../components"

/**
  Plasma's login splash in Cyberdeck style. It opens on the "ACCESS GRANTED" frame the greeter
  ends on and closes the tear, holds that frame for a moment, and then shows a segmented loading bar
  with a status line until Plasma is up.

  ksplashqml sets `stage` from 1 upwards, one step per startup stage, and exits as soon as stage 6
  arrives, before it is drawn; 5 is therefore the last stage on screen and shows the bar full.
  Stage numbers follow the order in which Plasma reports its stages, which varies, so the status
  lines describe progress rather than specific events.
*/
Rectangle {
    id: root

    property int stage
    readonly property int lastVisibleStage: 5
    readonly property var stageLines: [
        "ACCESS GRANTED",
        "BOOTING DECK SHELL",
        "LOADING SUBSYSTEMS",
        "SYNCING WORKSPACE",
        "ONLINE"
    ]
    readonly property int shownStage: Math.max(1, Math.min(stage, lastVisibleStage))
    readonly property bool complete: stage >= lastVisibleStage
    property real progress: 0

    color: Deck.background

    onStageChanged: {
        status.glitch();
        const reached = Math.max(1, Math.min(stage, lastVisibleStage));
        progressAnimation.stop();
        if (reached === lastVisibleStage) {
            progress = 1;
        } else {
            progressAnimation.to = reached / lastVisibleStage;
            progressAnimation.start();
        }
        startReveal();
    }

    function startReveal() {
        if (stage >= 2 && !hold.running && !hud.revealed)
            reveal.start();
    }

    NumberAnimation {
        id: progressAnimation
        target: root
        property: "progress"
        duration: 300
        easing.type: Easing.OutCubic
    }

    HexRain {
        anchors.fill: parent
        columns: 14
    }

    Scanlines {
        anchors.fill: parent
    }

    Item {
        id: tear
        property real spread: 1

        anchors.fill: parent
        opacity: spread
        visible: spread > 0

        NumberAnimation on spread { from: 1; to: 0; duration: 420; easing.type: Easing.OutCubic }

        Repeater {
            model: 14

            Rectangle {
                width: root.width
                height: root.height / 14
                y: index * height
                color: index % 3 === 0 ? Deck.primary : index % 3 === 1 ? Deck.background : Deck.highlight
                opacity: index % 3 === 1 ? 0.9 : 0.35
                x: (index % 2 ? 1 : -1) * root.width * (0.2 + (index * 37 % 11) / 14) * tear.spread
            }
        }
    }

    GlitchText {
        id: banner
        anchors.centerIn: parent
        visible: opacity > 0
        text: "ACCESS GRANTED"
        color: Deck.highlight
        font.family: Deck.headingFont
        font.pixelSize: 44
        font.weight: Font.Black
        font.letterSpacing: 8
        autoGlitch: true
    }

    Timer {
        id: hold
        interval: 750
        running: true
        onTriggered: root.startReveal()
    }

    Item {
        id: hud
        property bool revealed: false

        anchors.centerIn: parent
        width: Math.min(560, root.width - 64)
        height: column.implicitHeight
        opacity: 0

        Column {
            id: column
            width: parent.width
            spacing: 22

            Sigil {
                id: sigil
                anchors.horizontalCenter: parent.horizontalCenter
                width: 112
                height: 112
                drawProgress: 0
            }

            GlitchText {
                id: wordmark
                anchors.horizontalCenter: parent.horizontalCenter
                typed: 0
                text: "CYBERDECK"
                color: Deck.primary
                font.family: Deck.headingFont
                font.pixelSize: 40
                font.weight: Font.Black
                font.letterSpacing: 10
                autoGlitch: true
            }

            Row {
                id: bar
                width: parent.width
                height: 14
                spacing: 4

                Repeater {
                    id: segments
                    model: 25

                    Rectangle {
                        readonly property bool lit: (index + 1) / segments.count <= root.progress + 0.001
                        width: (bar.width - bar.spacing * (segments.count - 1)) / segments.count
                        height: bar.height
                        color: lit ? (root.complete ? Deck.highlight : Deck.primary) : Deck.alpha(Deck.primary, 0.12)
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }

            Item {
                width: parent.width
                height: status.implicitHeight

                GlitchText {
                    id: status
                    anchors.left: parent.left
                    text: root.stageLines[root.shownStage - 1]
                    color: root.complete ? Deck.accent : Deck.highlight
                    font.family: Deck.headingFont
                    font.pixelSize: 14
                    font.letterSpacing: 4
                }

                Text {
                    anchors.right: parent.right
                    text: Math.round(root.progress * 100) + "%"
                    color: Deck.dim
                    font.family: Deck.headingFont
                    font.pixelSize: 14
                    font.letterSpacing: 2
                }
            }
        }
    }

    SequentialAnimation {
        id: reveal
        ScriptAction { script: { hud.revealed = true; banner.glitch(); } }
        ParallelAnimation {
            NumberAnimation { target: banner; property: "opacity"; to: 0; duration: 200 }
            NumberAnimation { target: hud; property: "opacity"; to: 1; duration: 200 }
        }
        ScriptAction { script: wordmark.typeOut() }
        NumberAnimation { target: sigil; property: "drawProgress"; to: 1; duration: 500; easing.type: Easing.OutCubic }
    }
}
