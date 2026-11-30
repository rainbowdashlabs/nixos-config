import QtQuick

/**
  A small cut-corner button with an uppercase label. Lights up in `accent` on keyboard focus and in
  the theme's off-magenta on hover (unless `accent` is a signal colour such as the alert red), and
  triggers on click, Return, Enter and Space.
*/
FocusScope {
    id: root

    property string text
    property color accent: Deck.primary
    property bool primary: false

    signal clicked

    implicitWidth: Math.max(label.implicitWidth + 32, 44)
    implicitHeight: 36
    activeFocusOnTab: true

    readonly property bool lit: mouse.containsMouse || root.activeFocus
    readonly property color tone: mouse.containsMouse && Qt.colorEqual(root.accent, Deck.primary)
                                  ? Deck.accent : root.accent

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    CutFrame {
        anchors.fill: parent
        cut: 8
        strokeColor: root.lit || root.primary ? root.tone : Deck.alpha(root.tone, 0.45)
        fillColor: root.primary ? Deck.alpha(root.tone, root.lit ? 1 : 0.85)
                                : Deck.alpha(root.tone, root.lit ? 0.16 : 0.04)
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text.toUpperCase()
        color: root.primary ? Deck.background : (root.lit ? root.tone : Deck.text)
        font.family: Deck.headingFont
        font.pixelSize: 12
        font.letterSpacing: 2
        font.weight: Font.Bold
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
