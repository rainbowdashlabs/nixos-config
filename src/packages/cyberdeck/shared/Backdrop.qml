import QtQuick

/**
  The animated background of the greeter and the lock screen: neon grid, hex rain and scanlines on
  near-black. Animations pause after `Deck.idleTimeout` without `wake()` and resume on the next
  call, so an idle screen costs next to nothing.
*/
Rectangle {
    id: root

    property bool animated: true
    readonly property bool active: animated && !idle.expired

    function wake() {
        idle.expired = false;
        idle.restart();
    }

    color: Deck.background

    NeonGrid {
        anchors.fill: parent
        running: root.active
    }

    HexRain {
        anchors.fill: parent
        running: root.active
    }

    Scanlines {
        anchors.fill: parent
        running: root.active
    }

    Timer {
        id: idle
        property bool expired: false
        interval: Deck.idleTimeout
        running: true
        onTriggered: expired = true
    }
}
