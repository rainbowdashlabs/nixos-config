pragma Singleton
import QtQuick

/**
  Colours, fonts and timings of the Cyberdeck theme, shared by the greeter, the splash and the lock
  screen. The fonts ship next to this file, so the theme does not depend on them being installed.
*/
QtObject {
    readonly property color background: "#0a0a12"
    readonly property color surface: "#10101a"
    readonly property color surfaceHigh: "#1a1a28"
    readonly property color yellow: "#fcee0a"
    readonly property color cyan: "#00f0ff"
    readonly property color magenta: "#ff2a6d"
    readonly property color darkRed: "#7a0a1e"
    readonly property color alert: "#ff3b4e"
    readonly property color text: "#e6faff"
    readonly property color dim: "#5c6f80"

    readonly property string headingFont: orbitron.name
    readonly property string bodyFont: rajdhaniRegular.name
    readonly property string monoFont: "monospace"

    readonly property int idleTimeout: 60000

    property FontLoader orbitron: FontLoader { source: "fonts/Orbitron.ttf" }
    property FontLoader rajdhaniRegular: FontLoader { source: "fonts/Rajdhani-Regular.ttf" }
    property FontLoader rajdhaniMedium: FontLoader { source: "fonts/Rajdhani-Medium.ttf" }
    property FontLoader rajdhaniSemiBold: FontLoader { source: "fonts/Rajdhani-SemiBold.ttf" }
    property FontLoader rajdhaniBold: FontLoader { source: "fonts/Rajdhani-Bold.ttf" }

    function alpha(colour, opacity) {
        return Qt.rgba(colour.r, colour.g, colour.b, opacity);
    }

    function hexagon(cx, cy, radius) {
        const points = [];
        for (let i = 0; i <= 6; i++) {
            const a = Math.PI / 3 * i - Math.PI / 2;
            points.push(Qt.point(cx + radius * Math.cos(a), cy + radius * Math.sin(a)));
        }
        return points;
    }
}
