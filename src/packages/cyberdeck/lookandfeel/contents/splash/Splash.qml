import QtQuick
import "../components"

/**
  Plasma's login splash in Cyberdeck style. It opens on the "ACCESS GRANTED" frame the greeter
  ends on and closes the tear, holds that frame for a moment, and then shows a segmented loading bar,
  a status line and a scrolling boot log of subsystems coming online.

  The splash runs on the patched ksplashqml, which stays up for at least `minimumShownMs` (its
  `MINIMUM_SHOWN_MS`) even when Plasma is ready much sooner. The bar therefore runs on time: it
  fills over the remaining span and is full shortly before the splash closes, leaving the "ONLINE"
  frame on screen for `onlineHoldMs`. Should Plasma take longer than that, the bar stops at
  `waitingCeiling` and the status line shows that the shell is still coming up, until stage 6
  arrives. Stage 6 is drawn because the patched ksplashqml only delays its exit after reporting it.
*/
Rectangle {
    id: root

    property int stage
    readonly property int minimumShownMs: 9000
    readonly property int onlineHoldMs: 700
    readonly property real waitingCeiling: 0.96
    readonly property bool ready: stage >= 6

    property real timeProgress: 0
    readonly property real progress: ready ? timeProgress : Math.min(timeProgress, waitingCeiling)
    readonly property bool complete: progress >= 1
    readonly property bool waiting: !ready && timeProgress >= waitingCeiling

    readonly property var phases: [
        "BOOTING DECK SHELL",
        "LOADING SUBSYSTEMS",
        "DECRYPTING ICE",
        "SYNCING WORKSPACE"
    ]
    readonly property string statusLine: complete ? "ONLINE"
                                       : waiting ? "AWAITING SHELL"
                                       : phases[Math.min(phases.length - 1, Math.floor(progress * phases.length))]

    readonly property var bootLog: [
        "LINKING NEURAL INTERFACE",
        "MOUNTING /deck/core",
        "SPOOLING DAEMONS",
        "DECRYPTING ICE LAYER",
        "LOADING KERNEL SHARDS",
        "CALIBRATING OPTICS",
        "HANDSHAKE NET.UPLINK",
        "PATCHING CHROME",
        "WARMING CACHE MATRIX",
        "SYNCING WORKSPACE",
        "ARMING DESKTOP WIDGETS",
        "HANDOFF TO SHELL"
    ]
    readonly property int loggedLines: hud.revealed
                                       ? Math.min(bootLog.length, Math.floor(progress * bootLog.length) + 1)
                                       : 0

    color: Deck.background

    onStatusLineChanged: status.glitch()

    function hexWord() {
        return Math.floor(Math.random() * 0x10000).toString(16).toUpperCase().padStart(4, "0");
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
                color: index % 3 === 0 ? Deck.accent : index % 3 === 1 ? Deck.background : Deck.primary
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
        color: Deck.accent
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
        onTriggered: reveal.start()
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
                color: Deck.accent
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
                        color: lit ? (root.complete ? Deck.accent : Deck.primary) : Deck.alpha(Deck.primary, 0.12)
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
                    text: root.statusLine
                    color: root.complete ? Deck.accent : root.waiting ? Deck.detail : Deck.primary
                    font.family: Deck.headingFont
                    font.pixelSize: 14
                    font.letterSpacing: 4
                }

                Text {
                    anchors.right: parent.right
                    text: Math.floor(root.progress * 100) + "%"
                    color: Deck.dim
                    font.family: Deck.headingFont
                    font.pixelSize: 14
                    font.letterSpacing: 2
                }
            }

            BootLog {
                width: parent.width
            }
        }
    }

    component BootLog: Column {
        id: log

        readonly property int visibleLines: 6
        property int spinnerFrame: 0
        property string checksum: root.hexWord() + root.hexWord()

        spacing: 3

        Timer {
            running: hud.revealed && !root.complete
            interval: 90
            repeat: true
            onTriggered: {
                log.spinnerFrame = (log.spinnerFrame + 1) % 4;
                log.checksum = root.hexWord() + root.hexWord();
            }
        }

        Item {
            width: log.width
            height: header.implicitHeight

            Text {
                id: header
                text: "// BOOT LOG"
                color: Deck.dim
                font.family: Deck.monoFont
                font.pixelSize: 11
                font.letterSpacing: 2
            }

            Text {
                anchors.right: parent.right
                text: "SUM 0x" + log.checksum
                color: Deck.alpha(Deck.detail, 0.7)
                font.family: Deck.monoFont
                font.pixelSize: 11
                font.letterSpacing: 1
            }
        }

        Repeater {
            model: log.visibleLines

            Item {
                id: line

                readonly property int entry: root.loggedLines - log.visibleLines + index
                readonly property bool shown: entry >= 0
                readonly property bool done: root.complete || entry < root.loggedLines - 1
                readonly property int age: log.visibleLines - 1 - index

                width: log.width
                height: label.implicitHeight
                opacity: shown ? Math.max(0.3, 1 - age * 0.14) : 0

                Text {
                    id: label
                    anchors.left: parent.left
                    anchors.right: result.left
                    anchors.rightMargin: 8
                    elide: Text.ElideRight
                    text: line.shown
                          ? "0x" + (0x3F00 + line.entry * 0x2C).toString(16).toUpperCase() + "  "
                            + (root.bootLog[line.entry] + " ").padEnd(64, ".")
                          : ""
                    color: line.done ? Deck.text : Deck.primary
                    font.family: Deck.monoFont
                    font.pixelSize: 12
                }

                Text {
                    id: result
                    anchors.right: parent.right
                    width: 28
                    horizontalAlignment: Text.AlignRight
                    text: !line.shown ? "" : line.done ? "OK" : "|/-\\"[log.spinnerFrame]
                    color: line.done ? Deck.accent : Deck.detail
                    font.family: Deck.monoFont
                    font.pixelSize: 12
                    font.bold: true
                }
            }
        }
    }

    NumberAnimation {
        id: fill
        target: root
        property: "timeProgress"
        from: 0
        to: 1
        duration: root.minimumShownMs - hold.interval - root.onlineHoldMs
        easing.type: Easing.InOutSine
    }

    SequentialAnimation {
        id: reveal
        ScriptAction { script: { hud.revealed = true; banner.glitch(); fill.start(); } }
        ParallelAnimation {
            NumberAnimation { target: banner; property: "opacity"; to: 0; duration: 200 }
            NumberAnimation { target: hud; property: "opacity"; to: 1; duration: 200 }
        }
        ScriptAction { script: wordmark.typeOut() }
        NumberAnimation { target: sigil; property: "drawProgress"; to: 1; duration: 500; easing.type: Easing.OutCubic }
    }
}
