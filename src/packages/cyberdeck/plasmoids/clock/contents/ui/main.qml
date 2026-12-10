import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "components"

/**
  Cyberdeck clock for the desktop: a large time with the date under it, right aligned on a panel
  whose cut corners mirror the identity block. The panel hugs its content in the bottom right
  corner of whatever area the widget is given.
*/
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        Layout.minimumWidth: panel.width
        Layout.minimumHeight: panel.height
        Layout.preferredWidth: panel.width
        Layout.preferredHeight: panel.height

        HudPanel {
            id: panel
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            mirrored: true
            spacing: 4

            Text {
                anchors.right: parent.right
                text: "// CHRONO"
                color: Deck.detail
                font.family: Deck.headingFont
                font.pixelSize: 9
                font.letterSpacing: 3
            }

            Clock {
                anchors.right: parent.right
                timeSize: 72
            }
        }
    }
}
