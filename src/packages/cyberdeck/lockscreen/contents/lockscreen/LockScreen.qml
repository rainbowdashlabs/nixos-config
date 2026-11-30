import QtQuick
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import "../components"

/**
  Cyberdeck lock screen for kscreenlocker: the greeter's backdrop, header and access panel, with a
  large clock and "SESSION LOCKED".

  The root properties and signals (`viewVisible`, `suspendToRamSupported`, `suspendToDiskSupported`,
  `notification`, `clearPassword`, `suspendToRam`, `suspendToDisk`) are the contract kscreenlocker
  looks for. Authentication runs through the `authenticator` context object. Starting the PAM
  conversation is ignored while the lock grace time runs, so, as in Breeze, it is started again on
  every mouse move or key press, when the grace time ends and right before each answer; it is a
  no-op while a conversation runs. A failed attempt re-arms after three seconds, and a password
  submitted meanwhile is held and answered then. Escape clears the field and any held password, which
  also leaves the busy state if an answer never comes back. A visible PAM prompt (one-time code,
  expired password) reopens the field and shows the prompt. A successful password
  unlock plays "LINK RESTORED" and quits. When the session unlocks without a prompt (no password,
  or a fingerprint), the panel waits for Return or the button before quitting, so nothing unlocks
  by accident.
*/
Item {
    id: root

    property bool debug: false
    property string notification
    property bool viewVisible: false
    property bool locked: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false

    property bool rearming: false
    property bool unlockReady: false
    property var pendingPassword: null

    signal clearPassword
    signal notificationRepeated
    signal suspendToDisk
    signal suspendToRam

    implicitWidth: 800
    implicitHeight: 600

    function wake() {
        backdrop.wake();
        if (!rearming)
            authenticator.startAuthenticating();
    }

    function picture() {
        if (typeof kscreenlocker_userImage === "undefined" || kscreenlocker_userImage === "")
            return "";
        return "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/");
    }

    function respond(password) {
        if (unlockReady) {
            Qt.quit();
            return;
        }
        if (rearming) {
            pendingPassword = password;
            return;
        }
        authenticator.startAuthenticating();
        authenticator.respond(password);
    }

    function rearm() {
        rearming = false;
        authenticator.startAuthenticating();
        if (pendingPassword !== null) {
            const password = pendingPassword;
            pendingPassword = null;
            authenticator.respond(password);
        }
    }

    onLockedChanged: authenticator.startAuthenticating()
    onNotificationChanged: if (notification !== "") panel.notify(notification)
    onClearPassword: {
        pendingPassword = null;
        panel.reset();
    }

    Component.onCompleted: authenticator.startAuthenticating()

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Connections {
        target: authenticator

        function onFailed(kind) {
            if (kind !== 0)
                return;
            panel.deny();
            root.rearming = true;
            rearmTimer.restart();
        }

        function onSucceeded() {
            if (authenticator.hadPrompt) {
                panel.grant("LINK RESTORED");
                quitTimer.start();
            } else {
                root.unlockReady = true;
                panel.reset();
                panel.notify("IDENTITY VERIFIED // PRESS RETURN");
            }
        }

        function onInfoMessageChanged() {
            if (authenticator.infoMessage)
                panel.notify(authenticator.infoMessage);
        }

        function onErrorMessageChanged() {
            if (authenticator.errorMessage)
                panel.notify(authenticator.errorMessage);
        }

        function onPromptForSecretChanged() {
            panel.forceActiveFocus();
        }

        function onPromptChanged() {
            if (!authenticator.prompt)
                return;
            panel.reset();
            panel.notify(authenticator.prompt);
        }
    }

    Timer {
        id: rearmTimer
        interval: 3000
        onTriggered: root.rearm()
    }

    Timer {
        id: quitTimer
        interval: 350
        onTriggered: Qt.quit()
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

    Brand {
        x: 48
        y: 40
        subtitle: "SESSION LOCKED // ICE ACTIVE"
        animated: backdrop.active
    }

    Clock {
        anchors.right: parent.right
        anchors.rightMargin: 48
        y: 40
        timeSize: 64
    }

    PasswordPanel {
        id: panel
        width: Math.min(460, root.width - 48)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.height * 0.06
        focus: true
        caption: "// SESSION"
        title: "Locked"
        userName: typeof kscreenlocker_userName !== "undefined" ? kscreenlocker_userName : ""
        avatar: root.picture()
        idleMessage: "ENTER PASSPHRASE"
        submitLabel: root.unlockReady ? "Unlock" : "Jack in"
        capsLock: capsLockState.locked
        animated: backdrop.active

        onSubmitted: password => root.respond(password)
        onPasswordChanged: root.wake()
        Keys.onPressed: event => {
            root.wake();
            event.accepted = false;
        }
        Keys.onEscapePressed: root.clearPassword()
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        HudButton {
            text: "Sleep"
            visible: root.suspendToRamSupported
            onClicked: root.suspendToRam()
        }

        HudButton {
            text: "Hibernate"
            visible: root.suspendToDiskSupported
            onClicked: root.suspendToDisk()
        }
    }
}
