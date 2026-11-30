import QtQuick
import QtQml.Models
import "components"

/**
  Cyberdeck greeter for SDDM: animated backdrop, the access panel on the primary screen, a header
  with sigil, wordmark and clock, and a footer with session, keyboard layout and power controls.

  Login goes through `sddm.login()`. A failure shakes the panel and shows "ACCESS DENIED"; a
  success flashes "ACCESS GRANTED" and tears the screen in the moment before SDDM ends the greeter.
  A message from PAM, such as an expired password, replaces "ACCESS DENIED". Secondary screens show
  only the backdrop and a hint that the panel is on the primary display.
  The roles of `userModel` and `sessionModel` are read through instantiators, since SDDM only
  exposes them per delegate. A user without a picture of their own gets the sigil instead of the
  default face SDDM points at.
*/
Rectangle {
    id: root

    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property bool primary: typeof primaryScreen === "undefined" || primaryScreen
    property string pamMessage

    width: 1920
    height: 1080
    color: Deck.background

    function wake() {
        backdrop.wake();
    }

    function ownPicture(icon) {
        const isDefaultFace = icon.indexOf("/share/sddm/") >= 0 && icon.endsWith("/.face.icon");
        return icon && !isDefaultFace ? icon : "";
    }

    function cycle(index, count, step) {
        return count > 0 ? (index + step + count) % count : 0;
    }

    Instantiator {
        id: users
        readonly property var currentItem: count > root.userIndex ? objectAt(root.userIndex) : null
        model: userModel
        delegate: QtObject {
            required property string name
            required property string realName
            required property string icon
            property string userName: name
            property string displayName: realName || name
            property string avatar: icon
        }
    }

    Instantiator {
        id: sessions
        readonly property var currentItem: count > root.sessionIndex ? objectAt(root.sessionIndex) : null
        model: sessionModel
        delegate: QtObject {
            required property string name
            property string sessionName: name
        }
    }

    Backdrop {
        id: backdrop
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: root.wake()
    }

    Row {
        id: brand
        x: 48
        y: 40
        spacing: 18

        Sigil {
            id: sigil
            width: 64
            height: 64
            drawProgress: 0
            NumberAnimation on drawProgress { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            GlitchText {
                id: wordmark
                text: "CYBERDECK"
                color: Deck.yellow
                font.family: Deck.headingFont
                font.pixelSize: 26
                font.weight: Font.Black
                font.letterSpacing: 6
                autoGlitch: backdrop.active
                Component.onCompleted: typeOut()
            }

            Text {
                text: "NEURAL ACCESS TERMINAL // " + sddm.hostName.toUpperCase()
                color: Deck.dim
                font.family: Deck.headingFont
                font.pixelSize: 10
                font.letterSpacing: 3
            }
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 48
        y: 40
        spacing: 2

        Text {
            id: clock
            anchors.right: parent.right
            color: Deck.cyan
            font.family: Deck.headingFont
            font.pixelSize: 40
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
                clock.text = Qt.formatTime(now, "HH:mm");
                date.text = Qt.formatDate(now, "ddd dd.MM.yyyy").toUpperCase();
            }
        }
    }

    PasswordPanel {
        id: panel
        visible: root.primary
        width: Math.min(460, root.width - 48)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.height * 0.06
        focus: root.primary
        hostName: sddm.hostName
        userName: users.currentItem ? users.currentItem.displayName : ""
        avatar: users.currentItem ? root.ownPicture(users.currentItem.avatar) : ""
        capsLock: keyboard.capsLock
        canSwitchUser: users.count > 1
        animated: backdrop.active

        onSubmitted: password => {
            root.pamMessage = "";
            if (users.currentItem)
                sddm.login(users.currentItem.userName, password, root.sessionIndex);
            else
                deny("NO OPERATOR");
        }
        onPreviousUser: root.userIndex = root.cycle(root.userIndex, users.count, -1)
        onNextUser: root.userIndex = root.cycle(root.userIndex, users.count, 1)

        onPasswordChanged: root.wake()
        Keys.onPressed: root.wake()
    }

    Text {
        visible: !root.primary
        anchors.centerIn: parent
        text: "ACCESS NODE ON PRIMARY DISPLAY"
        color: Deck.dim
        font.family: Deck.headingFont
        font.pixelSize: 14
        font.letterSpacing: 4
    }

    Row {
        id: footer
        visible: root.primary
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        HudButton {
            text: "Session: " + (sessions.currentItem ? sessions.currentItem.sessionName : "")
            visible: sessions.count > 0
            onClicked: root.sessionIndex = root.cycle(root.sessionIndex, sessions.count, 1)
        }

        HudButton {
            text: "Layout: " + ((keyboard.layouts[keyboard.currentLayout] || {}).shortName || "")
            visible: keyboard.layouts.length > 1
            onClicked: keyboard.currentLayout = root.cycle(keyboard.currentLayout, keyboard.layouts.length, 1)
        }

        Item {
            width: 24
            height: 1
        }

        HudButton {
            text: "Suspend"
            visible: sddm.canSuspend
            onClicked: sddm.suspend()
        }

        HudButton {
            text: "Reboot"
            visible: sddm.canReboot
            onClicked: sddm.reboot()
        }

        HudButton {
            text: "Power off"
            accent: Deck.alert
            visible: sddm.canPowerOff
            onClicked: sddm.powerOff()
        }
    }

    Item {
        id: tear
        anchors.fill: parent
        visible: false

        Repeater {
            model: 14

            Rectangle {
                width: root.width
                height: root.height / 14
                y: index * height
                color: index % 3 === 0 ? Deck.magenta : index % 3 === 1 ? Deck.background : Deck.cyan
                opacity: index % 3 === 1 ? 0.9 : 0.35
                x: tear.visible ? (index % 2 ? 1 : -1) * root.width * (0.2 + (index * 37 % 11) / 14) : 0
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.InQuad } }
            }
        }
    }

    Connections {
        target: sddm

        function onInformationMessage(message) {
            root.pamMessage = message.toUpperCase();
        }

        function onLoginFailed() {
            panel.deny(root.pamMessage);
        }

        function onLoginSucceeded() {
            panel.grant();
            tear.visible = true;
        }
    }

}
