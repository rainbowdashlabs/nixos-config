import QtQuick

/**
  The access panel of the greeter and the lock screen: caption and title, user with avatar, password
  field, status line and the submit button.

  The panel reveals itself when it is created unless `revealOnStart` is off. The host drives it
  through `reveal()`, `busy()`, `deny(message)`, `grant(message)` and `reset()`, and receives
  `submitted(password)`; `phase` reflects the state those calls set. `notify(message)` shows a
  message in the status line without changing the state. `canSwitchUser` shows arrows
  that emit `previousUser` and `nextUser`; arrow keys in the empty password field do the same.
  `animated` stops the endless animations (cursor blink, title glitch); hosts bind it to their
  backdrop's idle state.
*/
FocusScope {
    id: root

    property string title
    property string caption: "// ACCESS NODE"
    property string userName
    property url avatar
    property string idleMessage: "AWAITING CREDENTIALS"
    property string submitLabel: "Jack in"
    property bool capsLock: false
    property bool canSwitchUser: false
    property bool animated: true
    property bool revealOnStart: true

    readonly property string phase: internal.phase
    readonly property alias password: input.text
    readonly property color accent: phase === "denied" ? Deck.alert
                                  : phase === "granted" ? Deck.highlight
                                  : Deck.primary

    signal submitted(string password)
    signal previousUser
    signal nextUser

    function reveal() {
        intro.restart();
    }

    function busy() {
        internal.phase = "busy";
        status.text = "AUTHENTICATING";
        sweep.restart();
    }

    function deny(message) {
        internal.phase = "denied";
        status.text = message || "ACCESS DENIED";
        input.text = "";
        sweep.stop();
        shake.restart();
        title.glitch();
        input.forceActiveFocus();
    }

    function grant(message) {
        internal.phase = "granted";
        status.text = message || "ACCESS GRANTED";
        sweep.stop();
        flash.restart();
        title.glitch();
    }

    function reset() {
        clearDenial();
        input.text = "";
        input.forceActiveFocus();
    }

    function notify(message) {
        status.text = message.toUpperCase();
    }

    function clearDenial() {
        internal.phase = "idle";
        status.text = idleMessage;
    }

    function submit() {
        if (phase === "busy" || phase === "granted")
            return;
        busy();
        submitted(input.text);
    }

    implicitWidth: 440
    implicitHeight: column.implicitHeight + 56

    Component.onCompleted: if (revealOnStart) reveal()

    QtObject {
        id: internal
        property string phase: "idle"
    }

    Item {
        id: body
        width: parent.width
        height: parent.height

        CutFrame {
            id: frame
            anchors.fill: parent
            cut: 22
            strokeWidth: 2
            strokeColor: root.accent
            fillColor: root.phase === "denied" ? Deck.alpha(Deck.alert, 0.16) : Deck.alpha(Deck.surface, 0.88)
        }

        Rectangle {
            x: 22
            y: -3
            width: 64
            height: 6
            color: root.accent
            opacity: frame.drawProgress
        }

        Column {
            id: column
            x: 32
            y: 28
            width: parent.width - 64
            spacing: 18

            Item {
                id: headerRow
                width: parent.width
                height: header.implicitHeight + title.implicitHeight + 4

                Text {
                    id: header
                    text: root.caption
                    color: Deck.accent
                    font.family: Deck.headingFont
                    font.pixelSize: 11
                    font.letterSpacing: 3
                }

                GlitchText {
                    id: title
                    anchors.top: header.bottom
                    anchors.topMargin: 4
                    width: parent.width
                    text: root.title.toUpperCase()
                    color: Deck.text
                    font.family: Deck.headingFont
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    font.letterSpacing: 4
                    autoGlitch: root.animated
                }
            }

            Row {
                id: userRow
                width: parent.width
                height: 112
                spacing: 20

                HexAvatar {
                    width: 104
                    height: 104
                    anchors.verticalCenter: parent.verticalCenter
                    source: root.avatar
                    rimColor: root.accent
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 124
                    spacing: 6

                    Text {
                        text: "OPERATOR"
                        color: Deck.dim
                        font.family: Deck.headingFont
                        font.pixelSize: 10
                        font.letterSpacing: 3
                    }

                    Row {
                        width: parent.width
                        spacing: 10

                        Text {
                            id: previousArrow
                            visible: root.canSwitchUser
                            text: "◂"
                            color: previousArea.containsMouse ? Deck.highlight : Deck.dim
                            font.pixelSize: 22
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                id: previousArea
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                onClicked: root.previousUser()
                            }
                        }

                        Text {
                            width: Math.min(implicitWidth, parent.width
                                            - (root.canSwitchUser ? previousArrow.width + nextArrow.width + 2 * parent.spacing : 0))
                            text: root.userName
                            color: Deck.highlight
                            font.family: Deck.bodyFont
                            font.pixelSize: 26
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            id: nextArrow
                            visible: root.canSwitchUser
                            text: "▸"
                            color: nextArea.containsMouse ? Deck.highlight : Deck.dim
                            font.pixelSize: 22
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                id: nextArea
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                onClicked: root.nextUser()
                            }
                        }
                    }
                }
            }

            Item {
                id: field
                width: parent.width
                height: 48

                CutFrame {
                    anchors.fill: parent
                    cut: 10
                    cutTopLeft: false
                    cutTopRight: true
                    cutBottomRight: false
                    cutBottomLeft: true
                    strokeColor: input.activeFocus ? Deck.highlight : Deck.alpha(Deck.highlight, 0.4)
                    fillColor: Deck.alpha(Deck.background, 0.9)
                }

                Rectangle {
                    id: progress
                    anchors.bottom: parent.bottom
                    height: 2
                    width: 0
                    color: Deck.accent
                }

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "◆"
                    color: Deck.highlight
                    selectionColor: Deck.highlight
                    selectedTextColor: Deck.background
                    font.family: Deck.bodyFont
                    font.pixelSize: 20
                    font.letterSpacing: 4
                    focus: true
                    enabled: root.phase !== "busy" && root.phase !== "granted"
                    clip: true
                    cursorDelegate: Rectangle {
                        width: 10
                        color: Deck.accent
                        visible: input.activeFocus
                        SequentialAnimation on opacity {
                            running: root.animated && input.activeFocus
                            alwaysRunToEnd: true
                            loops: Animation.Infinite
                            NumberAnimation { to: 0; duration: 450 }
                            NumberAnimation { to: 1; duration: 450 }
                        }
                    }

                    onAccepted: root.submit()
                    onTextEdited: if (root.phase === "denied") root.clearDenial()
                    Keys.onLeftPressed: event => {
                        if (text.length === 0 && root.canSwitchUser) root.previousUser();
                        else event.accepted = false;
                    }
                    Keys.onRightPressed: event => {
                        if (text.length === 0 && root.canSwitchUser) root.nextUser();
                        else event.accepted = false;
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 30
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text.length === 0
                    text: "PASSPHRASE"
                    color: Deck.dim
                    font.family: Deck.headingFont
                    font.pixelSize: 12
                    font.letterSpacing: 3
                }
            }

            Item {
                id: statusRow
                width: parent.width
                height: 36

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - submitButton.width - 16
                    spacing: 2

                    Text {
                        id: status
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.idleMessage
                        color: root.phase === "idle" ? Deck.dim : root.accent
                        font.family: Deck.headingFont
                        font.pixelSize: 11
                        font.letterSpacing: 2
                    }

                    Text {
                        visible: root.capsLock
                        text: "CAPS LOCK ENGAGED"
                        color: Deck.accent
                        font.family: Deck.headingFont
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }

                HudButton {
                    id: submitButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.submitLabel
                    accent: root.accent
                    primary: true
                    onClicked: root.submit()
                }
            }

            Canvas {
                id: stripes
                width: parent.width
                height: 8
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = Deck.accent;
                    for (let x = -8; x < width; x += 16) {
                        ctx.beginPath();
                        ctx.moveTo(x, height);
                        ctx.lineTo(x + 8, 0);
                        ctx.lineTo(x + 14, 0);
                        ctx.lineTo(x + 6, height);
                        ctx.fill();
                    }
                }
            }
        }

        CutFrame {
            id: flashOverlay
            anchors.fill: parent
            cut: frame.cut
            strokeColor: "transparent"
            fillColor: Deck.highlight
            opacity: 0
        }
    }

    SequentialAnimation {
        id: intro
        ScriptAction {
            script: {
                frame.drawProgress = 0;
                for (const row of [headerRow, userRow, field, statusRow, stripes])
                    row.opacity = 0;
            }
        }
        NumberAnimation { target: frame; property: "drawProgress"; from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
        ScriptAction { script: title.typeOut() }
        ParallelAnimation {
            NumberAnimation { target: headerRow; property: "opacity"; to: 1; duration: 120 }
            SequentialAnimation {
                PauseAnimation { duration: 80 }
                NumberAnimation { target: userRow; property: "opacity"; to: 1; duration: 180 }
            }
            SequentialAnimation {
                PauseAnimation { duration: 160 }
                NumberAnimation { target: field; property: "opacity"; to: 1; duration: 180 }
            }
            SequentialAnimation {
                PauseAnimation { duration: 240 }
                NumberAnimation { target: statusRow; property: "opacity"; to: 1; duration: 180 }
            }
            SequentialAnimation {
                PauseAnimation { duration: 320 }
                NumberAnimation { target: stripes; property: "opacity"; to: 0.85; duration: 180 }
            }
        }
        ScriptAction { script: input.forceActiveFocus() }
    }

    SequentialAnimation {
        id: sweep
        loops: Animation.Infinite
        NumberAnimation { target: progress; property: "width"; from: 0; to: field.width; duration: 700; easing.type: Easing.InOutQuad }
        ParallelAnimation {
            NumberAnimation { target: progress; property: "x"; from: 0; to: field.width; duration: 500 }
            NumberAnimation { target: progress; property: "width"; to: 0; duration: 500 }
        }
        NumberAnimation { target: progress; property: "x"; to: 0; duration: 0 }
        onStopped: { progress.width = 0; progress.x = 0; }
    }

    SequentialAnimation {
        id: shake
        NumberAnimation { target: body; property: "x"; to: -14; duration: 40 }
        NumberAnimation { target: body; property: "x"; to: 12; duration: 50 }
        NumberAnimation { target: body; property: "x"; to: -8; duration: 50 }
        NumberAnimation { target: body; property: "x"; to: 5; duration: 50 }
        NumberAnimation { target: body; property: "x"; to: 0; duration: 40 }
    }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: flashOverlay; property: "opacity"; from: 0; to: 0.55; duration: 60 }
        NumberAnimation { target: flashOverlay; property: "opacity"; to: 0; duration: 220 }
    }
}
