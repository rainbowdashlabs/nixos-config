import QtQuick

/**
  A translucent cut-corner panel that sizes itself to the column of items placed in it and draws
  itself in when created. Cut top left and bottom right by default; `mirrored` cuts the other two
  corners, for a panel on the right side of the screen.
*/
Item {
    id: root

    property bool mirrored: false
    property real padding: 20
    property alias spacing: column.spacing
    default property alias content: column.data

    implicitWidth: column.implicitWidth + padding * 2
    implicitHeight: column.implicitHeight + padding * 2
    width: implicitWidth
    height: implicitHeight

    CutFrame {
        anchors.fill: parent
        cut: 18
        cutTopLeft: !root.mirrored
        cutTopRight: root.mirrored
        cutBottomRight: !root.mirrored
        cutBottomLeft: root.mirrored
        fillColor: Deck.alpha(Deck.background, 0.75)
        strokeColor: Deck.alpha(Deck.primary, 0.7)
        drawProgress: 0
        NumberAnimation on drawProgress { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }

    Column {
        id: column
        x: root.padding
        y: root.padding
    }
}
