import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.coreaddons as KCoreAddons
import org.kde.ksysguard.sensors as Sensors
import "components"

/**
  Cyberdeck identity block for the desktop: the sigil and the CYBERDECK wordmark, `USER@HOST`, a
  system line with the OS, kernel and uptime, and live CPU, memory and network load.

  The panel hugs its content in the bottom left corner of whatever area the widget is given, so it
  stays in place when the widget is resized. Values come from ksystemstats and refresh every two
  seconds; the uptime every minute. The wordmark types out once and glitches every 10 to 30 seconds.
*/
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    /** Formats seconds as the two largest units, e.g. `3D 04H` or `2H 15M`. */
    function uptime(seconds) {
        const pad = n => String(n).padStart(2, "0");
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor(seconds % 86400 / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        if (days > 0)
            return days + "D " + pad(hours) + "H";
        return hours + "H " + pad(minutes) + "M";
    }

    /** Formats a rate in bytes per second compactly, e.g. `1.2M` or `80K`. */
    function rate(bytes) {
        const units = ["B", "K", "M", "G"];
        let value = bytes || 0;
        let unit = 0;
        while (value >= 1000 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value < 10 && unit > 0 ? value.toFixed(1) : Math.round(value)) + units[unit];
    }

    /** The OS name and version in capitals, without the release name in parentheses. */
    function osName(prettyName) {
        return String(prettyName || "").replace(/\s*\(.*\)/, "").toUpperCase();
    }

    KCoreAddons.KUser {
        id: user
    }

    Sensors.Sensor { id: hostname; sensorId: "os/system/hostname" }
    Sensors.Sensor { id: os; sensorId: "os/system/prettyName" }
    Sensors.Sensor { id: kernel; sensorId: "os/kernel/version" }
    Sensors.Sensor { id: uptimeSensor; sensorId: "os/system/uptime"; updateRateLimit: 60000 }
    Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: memory; sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
    Sensors.Sensor { id: download; sensorId: "network/all/download"; updateRateLimit: 2000 }
    Sensors.Sensor { id: upload; sensorId: "network/all/upload"; updateRateLimit: 2000 }

    fullRepresentation: Item {
        Layout.minimumWidth: panel.width
        Layout.minimumHeight: panel.height
        Layout.preferredWidth: panel.width
        Layout.preferredHeight: panel.height

        HudPanel {
            id: panel
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 10

            Brand {
                id: brand
                wordmarkSize: 28
                glitchMinInterval: 10000
                glitchSpread: 20000

                Text {
                    text: (user.loginName + "@" + (hostname.value || "")).toUpperCase()
                    color: Deck.text
                    font.family: Deck.bodyFont
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    font.letterSpacing: 4
                }
            }

            Rectangle {
                width: Math.max(brand.width, systemLine.width, loadRow.width)
                height: 1
                color: Deck.alpha(Deck.primary, 0.35)

                Rectangle {
                    width: 24
                    height: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Deck.detail
                }
            }

            Text {
                id: systemLine
                text: [root.osName(os.value),
                       "LINUX " + (kernel.value || ""),
                       "UP " + root.uptime(uptimeSensor.value || 0)].join("  //  ")
                color: Deck.alpha(Deck.text, 0.7)
                font.family: Deck.headingFont
                font.pixelSize: 10
                font.letterSpacing: 2
            }

            Row {
                id: loadRow
                spacing: 22

                LoadBar {
                    label: "CPU"
                    value: cpu.value || 0
                }

                LoadBar {
                    label: "RAM"
                    value: memory.value || 0
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: widest.advanceWidth + 4
                    text: "NET  ↓ " + root.rate(download.value) + "  ↑ " + root.rate(upload.value)
                    color: Deck.dim
                    font.family: Deck.headingFont
                    font.pixelSize: 10
                    font.letterSpacing: 2

                    TextMetrics {
                        id: widest
                        font: parent.font
                        text: "NET  ↓ 888M  ↑ 888M"
                    }
                }
            }
        }
    }
}
