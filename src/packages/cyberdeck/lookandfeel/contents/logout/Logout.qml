import QtQuick
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.sessions
import "../components"
import "countdown.js" as Countdown

/**
  Plasma's shut down, restart and log out confirmation in Cyberdeck style: a dimmed backdrop with
  scanlines and the access panel look, the user, a draining countdown, warnings for other sessions
  and special reboot targets, and the actions as HUD buttons.

  The root signals and the context values (`sdtype`, `maysd`, `canLogout`, `spdMethods`,
  `softwareUpdatePending`, `rebootToFirmwareSetup`, `rebootToBootLoaderMenu`,
  `rebootToBootLoaderEntry`, `screenGeometry`) are the contract of ksmserver's logout greeter, the
  same Breeze's dialog uses. As there, a dialog opened for one action counts down 30 seconds and
  then performs it once; any key press, focus moving to another button or a real mouse movement
  stops the countdown on every screen, while a dialog on another screen taking window focus does
  not. Escape or a click outside the panel cancels; arrow keys and Tab move between the
  buttons; Alt with the letters Breeze underlines (P, H, R, S, L, C) triggers an action directly,
  R and S picking the variant without updates as Breeze does.
  Focus starts on the button Breeze focuses, falling back to Log out and then Cancel when that one
  is not offered. The countdown keeps its space when it stops, so the buttons never move under the
  pointer.
*/
Item {
    id: root

    signal logoutRequested
    signal haltRequested
    signal haltUpdateRequested
    signal suspendRequested(int spdMethod)
    signal rebootRequested
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested
    signal cancelRequested
    signal lockScreenRequested
    signal cancelSoftwareUpdateRequested

    property real timeout: 30
    property real remainingTime: timeout
    property bool settled: false
    property point pointerStart: Qt.point(-1, -1)
    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault

    readonly property var currentAction: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot:
            return () => softwareUpdatePending ? rebootUpdateRequested() : rebootRequested();
        case ShutdownType.ShutdownTypeHalt:
            return () => softwareUpdatePending ? haltUpdateRequested() : haltRequested();
        default:
            return () => logoutRequested();
        }
    }

    readonly property string title: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot:
            return "Restart";
        case ShutdownType.ShutdownTypeHalt:
            return "Shut down";
        case ShutdownType.ShutdownTypeNone:
            return "Log out";
        default:
            return "Session";
        }
    }

    readonly property string countdownText: {
        const seconds = Math.max(0, Math.ceil(remainingTime)) + " S";
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot:
            return (softwareUpdatePending ? "UPDATING · RESTARTING IN " : "RESTARTING IN ") + seconds;
        case ShutdownType.ShutdownTypeNone:
            return "LOGGING OUT IN " + seconds;
        default:
            return (softwareUpdatePending ? "UPDATING · SHUTTING DOWN IN " : "SHUTTING DOWN IN ") + seconds;
        }
    }

    readonly property Item initialButton: {
        let preferred = null;
        if (sdtype === ShutdownType.ShutdownTypeReboot)
            preferred = rebootButton;
        else if (sdtype === ShutdownType.ShutdownTypeNone)
            preferred = logoutButton;
        else
            preferred = shutdownPlainButton.visible ? shutdownPlainButton : shutdownButton;
        if (preferred.visible)
            return preferred;
        return logoutButton.visible ? logoutButton : cancelButton;
    }

    function stopCountdown() {
        Countdown.stopAll();
    }

    function moveFocus(forward) {
        stopCountdown();
        const next = (Window.activeFocusItem || cancelButton).nextItemInFocusChain(forward);
        if (next)
            next.forceActiveFocus();
    }

    function isButton(item) {
        for (let current = item; current; current = current.parent) {
            if (current.parent === buttons)
                return true;
        }
        return false;
    }

    function pointerMoved(x, y) {
        if (pointerStart.x < 0) {
            pointerStart = Qt.point(x, y);
            return;
        }
        if (Math.abs(x - pointerStart.x) + Math.abs(y - pointerStart.y) > 6)
            stopCountdown();
    }

    width: screenGeometry.width
    height: screenGeometry.height

    onRemainingTimeChanged: {
        if (remainingTime <= 0) {
            countdown.running = false;
            currentAction();
        }
    }

    Component.onCompleted: {
        initialButton.forceActiveFocus();
        settled = true;
    }

    Connections {
        target: root.Window.window

        function onActiveFocusItemChanged() {
            const item = root.Window.activeFocusItem;
            if (root.settled && item && item !== root.initialButton && root.isButton(item))
                root.stopCountdown();
        }
    }

    Keys.onPressed: event => {
        stopCountdown();
        event.accepted = false;
    }
    Keys.onLeftPressed: moveFocus(false)
    Keys.onRightPressed: moveFocus(true)

    Shortcut {
        sequence: "Escape"
        onActivated: root.cancelRequested()
    }

    Shortcut { sequence: "Alt+P"; enabled: sleepButton.visible; onActivated: sleepButton.clicked() }
    Shortcut { sequence: "Alt+H"; enabled: hibernateButton.visible; onActivated: hibernateButton.clicked() }
    Shortcut {
        sequence: "Alt+R"
        enabled: rebootButton.visible
        onActivated: (rebootPlainButton.visible ? rebootPlainButton : rebootButton).clicked()
    }
    Shortcut {
        sequence: "Alt+S"
        enabled: shutdownButton.visible
        onActivated: (shutdownPlainButton.visible ? shutdownPlainButton : shutdownButton).clicked()
    }
    Shortcut { sequence: "Alt+L"; enabled: logoutButton.visible; onActivated: logoutButton.clicked() }
    Shortcut { sequence: "Alt+C"; onActivated: cancelButton.clicked() }

    KCoreAddons.KUser {
        id: user
    }

    SessionsModel {
        id: otherSessions
        includeUnusedSessions: false
        includeOwnSession: false
    }

    Timer {
        id: countdown
        running: !root.showAllOptions
        repeat: true
        interval: 1000
        onTriggered: root.remainingTime--
        Component.onCompleted: Countdown.onStop(() => countdown.running = false)
    }

    Rectangle {
        anchors.fill: parent
        color: Deck.background
        opacity: 0.88
    }

    Scanlines {
        anchors.fill: parent
        running: false
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.cancelRequested()
        onPositionChanged: mouse => root.pointerMoved(mouse.x, mouse.y)
    }

    Item {
        id: panel
        width: Math.min(620, root.width - 48)
        height: content.implicitHeight + 64
        anchors.centerIn: parent

        CutFrame {
            anchors.fill: parent
            cut: 22
            strokeWidth: 2
            strokeColor: Deck.primary
            fillColor: Deck.alpha(Deck.surface, 0.94)
        }

        Rectangle {
            x: 22
            y: -3
            width: 64
            height: 6
            color: Deck.accent
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: mouse => {
                const point = mapToItem(root, mouse.x, mouse.y);
                root.pointerMoved(point.x, point.y);
            }
        }

        Column {
            id: content
            x: 32
            y: 32
            width: parent.width - 64
            spacing: 18

            Row {
                spacing: 20

                HexAvatar {
                    width: 72
                    height: 72
                    source: user.faceIconUrl
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        text: "// SESSION CONTROL"
                        color: Deck.accent
                        font.family: Deck.headingFont
                        font.pixelSize: 11
                        font.letterSpacing: 3
                    }

                    GlitchText {
                        text: root.title.toUpperCase()
                        color: Deck.text
                        font.family: Deck.headingFont
                        font.pixelSize: 28
                        font.weight: Font.Bold
                        font.letterSpacing: 4
                        autoGlitch: true
                    }

                    Text {
                        text: user.fullName || user.loginName
                        color: Deck.dim
                        font.family: Deck.bodyFont
                        font.pixelSize: 18
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 6
                visible: !root.showAllOptions
                opacity: countdown.running ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 200 }
                }

                Text {
                    text: root.countdownText
                    color: Deck.text
                    font.family: Deck.headingFont
                    font.pixelSize: 12
                    font.letterSpacing: 3
                }

                Rectangle {
                    width: parent.width
                    height: 3
                    color: Deck.alpha(Deck.primary, 0.15)

                    Rectangle {
                        height: parent.height
                        width: parent.width * Math.max(0, root.remainingTime) / root.timeout
                        color: Deck.primary
                    }
                }
            }

            Repeater {
                model: [
                    {
                        shown: otherSessions.count > 0 && (sdtype !== ShutdownType.ShutdownTypeNone || root.showAllOptions),
                        text: otherSessions.count === 1
                              ? "ANOTHER USER IS LOGGED IN AND MAY LOSE WORK"
                              : otherSessions.count + " OTHER USERS ARE LOGGED IN AND MAY LOSE WORK"
                    },
                    { shown: rebootToFirmwareSetup, text: "NEXT BOOT ENTERS THE FIRMWARE SETUP" },
                    { shown: rebootToBootLoaderMenu, text: "NEXT BOOT SHOWS THE BOOT LOADER MENU" },
                    { shown: rebootToBootLoaderEntry != "", text: "NEXT BOOT STARTS " + rebootToBootLoaderEntry.toUpperCase() }
                ]

                Text {
                    required property var modelData
                    visible: modelData.shown
                    width: content.width
                    wrapMode: Text.WordWrap
                    text: modelData.text
                    color: Deck.alert
                    font.family: Deck.headingFont
                    font.pixelSize: 11
                    font.letterSpacing: 2
                }
            }

            Flow {
                id: buttons
                width: parent.width
                spacing: 10

                HudButton {
                    id: sleepButton
                    text: root.showAllOptions ? "Sleep" : "Sleep now"
                    visible: spdMethods.SuspendState && root.showAllOptions
                    onClicked: root.suspendRequested(2)
                }

                HudButton {
                    id: hibernateButton
                    text: root.showAllOptions ? "Hibernate" : "Hibernate now"
                    visible: spdMethods.HibernateState && root.showAllOptions
                    onClicked: root.suspendRequested(4)
                }

                HudButton {
                    id: rebootButton
                    text: softwareUpdatePending ? "Update & restart" : (root.showAllOptions ? "Restart" : "Restart now")
                    visible: maysd && (sdtype === ShutdownType.ShutdownTypeReboot || root.showAllOptions)
                    onClicked: softwareUpdatePending ? root.rebootUpdateRequested() : root.rebootRequested()
                }

                HudButton {
                    id: rebootPlainButton
                    text: root.showAllOptions ? "Restart" : "Restart now"
                    visible: maysd && softwareUpdatePending && (sdtype === ShutdownType.ShutdownTypeReboot || root.showAllOptions)
                    onClicked: root.rebootRequested()
                }

                HudButton {
                    id: shutdownButton
                    text: softwareUpdatePending ? "Update & shut down" : (root.showAllOptions ? "Shut down" : "Shut down now")
                    accent: Deck.alert
                    visible: maysd && (sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions)
                    onClicked: softwareUpdatePending ? root.haltUpdateRequested() : root.haltRequested()
                }

                HudButton {
                    id: shutdownPlainButton
                    text: root.showAllOptions ? "Shut down" : "Shut down now"
                    accent: Deck.alert
                    visible: maysd && softwareUpdatePending && (sdtype === ShutdownType.ShutdownTypeHalt || root.showAllOptions)
                    onClicked: root.haltRequested()
                }

                HudButton {
                    id: logoutButton
                    text: root.showAllOptions ? "Log out" : "Log out now"
                    visible: canLogout && (sdtype === ShutdownType.ShutdownTypeNone || root.showAllOptions)
                    onClicked: root.logoutRequested()
                }

                HudButton {
                    id: cancelButton
                    text: "Cancel"
                    onClicked: root.cancelRequested()
                }
            }
        }
    }
}
