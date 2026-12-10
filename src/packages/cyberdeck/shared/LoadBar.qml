import QtQuick

/**
  A labelled HUD gauge: a short label, a row of slanted segments filled up to `value` (0–100) and the
  value in percent. The lit segments are `primary`, turn `accent` from `warnAt` and `alert` from
  `critAt`; unlit ones stay a faint outline.
*/
Row {
    id: root

    property string label
    property real value: 0
    property int segments: 12
    property real warnAt: 80
    property real critAt: 95

    readonly property real clamped: Math.max(0, Math.min(100, value))
    readonly property int lit: Math.round(clamped / 100 * segments)
    readonly property color tone: clamped >= critAt ? Deck.alert
                                : clamped >= warnAt ? Deck.accent
                                : Deck.primary

    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Deck.dim
        font.family: Deck.headingFont
        font.pixelSize: 10
        font.letterSpacing: 2
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Repeater {
            model: root.segments

            Rectangle {
                required property int index
                width: 6
                height: 11
                antialiasing: true
                color: index < root.lit ? root.tone : "transparent"
                border.width: index < root.lit ? 0 : 1
                border.color: Deck.alpha(Deck.primary, 0.25)
                transform: Shear { xFactor: -0.3 }

                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.clamped) + "%"
        color: root.tone
        font.family: Deck.headingFont
        font.pixelSize: 10
        font.letterSpacing: 1
    }
}
