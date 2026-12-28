// Shown between signing in and the desktop: a moon that waxes while the desktop loads. stage is set by KDE and ends at 6.
import QtQuick

Rectangle {
    property int stage
    color: "#15161b"

    Canvas {
        id: moon
        property real phase: Math.min(1, (parent.stage + 0.6) / 6) // 0 is a new moon, 1 a full one
        Behavior on phase { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
        onPhaseChanged: requestPaint()

        anchors.centerIn: parent
        width: 132; height: 132
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: 500; easing.type: Easing.OutCubic }

        onPaint: {
            const c = getContext("2d"), r = 64, m = width / 2;
            c.reset();
            c.fillStyle = "#23252d";
            c.beginPath();
            c.arc(m, m, r, 0, 2 * Math.PI);
            c.fill();

            // The colours of the logo. Lit from the right, up to the edge between day and night: half an ellipse
            const gold = c.createLinearGradient(m - r, m - r, m + r, m + r);
            gold.addColorStop(0, "#f7dc98");
            gold.addColorStop(1, "#c8923a");
            c.fillStyle = gold;
            c.beginPath();
            for (let i = 0; i <= 60; ++i) {
                const a = -Math.PI / 2 + Math.PI * i / 60;
                c.lineTo(m + r * Math.cos(a), m + r * Math.sin(a));
            }
            for (let i = 60; i >= 0; --i) {
                const a = -Math.PI / 2 + Math.PI * i / 60;
                c.lineTo(m + r * Math.cos(a) * Math.cos(Math.PI * phase), m + r * Math.sin(a));
            }
            c.fill();
        }
    }
}
