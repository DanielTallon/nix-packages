pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.lock.themes.gloam

// Gloam's wheel: a great fern, curled up on itself. Its stem winds in from
// the rim to the hub, in frond all the way, and turns with the apps; round
// it hang seed-pod lamps, dark until they come to the pointer, which swing
// as the wheel does. A runner with a lit seed at its end leads on to the
// app's name.
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property color fern: Gloam.fern
    onFernChanged: {
        disc.requestPaint();
        runner.requestPaint();
    }

    // The lamps hang back as the wheel turns, and settle after it.
    property real lag: 0
    readonly property real turn: dial.turn
    onTurnChanged: lag = Math.max(-26, Math.min(26, (dial.target - dial.position) * 16))
    Behavior on lag {
        SpringAnimation {
            spring: 2.2
            damping: 0.14
            epsilon: 0.05
        }
    }

    Canvas {
        id: disc
        x: face.dial.cx - face.r
        y: face.dial.cy - face.r
        width: face.r * 2
        height: width
        rotation: face.dial.turn
        smooth: true
        onWidthChanged: requestPaint()

        // Three turns in, from just inside the rim.
        function along(t) {
            const a = t * 3 * 2 * Math.PI, d = face.r * 0.93 * Math.exp(-1.35 * t);
            return { x: Math.cos(a) * d, y: Math.sin(a) * d, a: a, d: d };
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = face.r, tau = 2 * Math.PI;
            ctx.translate(r, r);
            ctx.lineCap = "round";
            const g = ctx.createRadialGradient(0, 0, r * 0.1, 0, 0, r);
            g.addColorStop(0, Gloam.alpha(Qt.darker(Gloam.mist, 1.5), 0.96));
            g.addColorStop(0.6, Gloam.alpha(Gloam.deep, 0.96));
            g.addColorStop(1, Gloam.alpha(Gloam.night, 0.96));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, r - 1, 0, tau);
            ctx.fill();
            ctx.strokeStyle = Gloam.alpha(face.fern, 0.55);
            ctx.lineWidth = 1.6;
            ctx.stroke();
            // The fronds, on the inside of the stem, shorter as it winds in.
            for (let i = 0; i < 300; i++) {
                const t = i / 300, p = along(t), len = p.d * 0.3;
                ctx.save();
                ctx.translate(p.x, p.y);
                ctx.rotate(p.a + Math.PI - 0.5);
                ctx.fillStyle = Qt.darker(face.fern, 2.7 - 1.2 * t - (i % 2) * 0.35);
                ctx.beginPath();
                ctx.moveTo(0, -len * 0.045);
                ctx.quadraticCurveTo(len * 0.55, -len * 0.13, len, len * 0.1);
                ctx.quadraticCurveTo(len * 0.5, len * 0.09, 0, len * 0.045);
                ctx.fill();
                ctx.restore();
            }
            // The stem, thinner as it goes.
            ctx.strokeStyle = Qt.darker(face.fern, 1.15);
            for (let i = 0; i < 400; i++) {
                const a = along(i / 400), b = along((i + 1) / 400);
                ctx.lineWidth = Math.max(2, r * 0.02 * (1 - 0.75 * i / 400));
                ctx.beginPath();
                ctx.moveTo(a.x, a.y);
                ctx.lineTo(b.x, b.y);
                ctx.stroke();
            }
            // Spores, brighter ones fewer.
            for (let i = 0; i < 60; i++) {
                const a = i * 2.39996, d = r * (0.2 + 0.74 * ((i * 0.618) % 1));
                ctx.fillStyle = Gloam.alpha(Gloam.pale, i % 5 === 0 ? 0.6 : 0.24);
                ctx.beginPath();
                ctx.arc(Math.cos(a) * d, Math.sin(a) * d, i % 5 === 0 ? 1.9 : 1.3, 0, tau);
                ctx.fill();
            }
        }
    }

    Repeater {
        model: 9

        GloamPod {
            required property int index
            readonly property real raw: index * 40 + face.dial.turn
            readonly property real angle: raw - 360 * Math.round(raw / 360)

            size: Math.round(face.r * 0.085)
            thread: Math.round(face.r * 0.07)
            // By the lamp itself, not its thread.
            x: face.dial.cx + Math.cos(angle * Math.PI / 180) * face.r * 0.74 - width / 2
            y: face.dial.cy + Math.sin(angle * Math.PI / 180) * face.r * 0.74 - thread - size * 0.75
            visible: x > -size * 3
            lit: 0.12 + 0.88 * Math.max(0, 1 - Math.abs(angle) / 50)
            swing: face.lag
        }
    }

    Glow {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 200
        color: Gloam.lamp
        strength: 0.3
    }

    // The runner, and the seed it ends in.
    Canvas {
        id: runner
        x: face.dial.cx + face.dial.track + 50
        y: face.dial.cy - 26
        width: Math.max(1, face.dial.reach - 50 - 30)
        height: 52
        opacity: face.dial.nameShown
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, c = height / 2;
            ctx.lineCap = "round";
            for (let i = 1; i < 12; i++) {
                const x = w * i / 13, y = c + Math.sin(i / 13 * Math.PI) * -9, l = 15 * (1 - i / 16);
                for (const s of [-1, 1]) {
                    ctx.fillStyle = Gloam.alpha(face.fern, 0.75);
                    ctx.beginPath();
                    ctx.moveTo(x - 2, y);
                    ctx.quadraticCurveTo(x + l * 0.3, y + s * l * 0.4, x + l * 0.75, y + s * l);
                    ctx.quadraticCurveTo(x + l * 0.6, y + s * l * 0.35, x + 3, y);
                    ctx.fill();
                }
            }
            ctx.strokeStyle = Qt.lighter(face.fern, 1.25);
            ctx.lineWidth = 2;
            ctx.beginPath();
            ctx.moveTo(2, c);
            ctx.quadraticCurveTo(w / 2, c - 18, w - 5, c);
            ctx.stroke();
            ctx.fillStyle = Gloam.lamp;
            ctx.beginPath();
            ctx.arc(w - 5, c, 4.5, 0, 2 * Math.PI);
            ctx.fill();
        }
    }
}
