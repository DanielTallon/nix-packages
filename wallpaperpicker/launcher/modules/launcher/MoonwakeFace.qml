import QtQuick
import qs.modules.lock.themes.nocturne

// Moonwake's wheel: a small world by night. Pines stand all round its edge,
// pointing out at the apps that pass over them, with mist between the
// trunks; inside go the month's moons, new to full and back, and the one at
// the pointer brightens. Tonight's own moon hangs still at the hub.
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property var pal: Night.of("moonwake")
    readonly property var tonight: Night.moon(new Date())

    Canvas {
        id: disc
        x: face.dial.cx - face.r
        y: face.dial.cy - face.r
        width: face.r * 2
        height: width
        rotation: face.dial.turn
        smooth: true
        onWidthChanged: requestPaint()

        // The same world every time.
        property real seed: 1
        function rnd() {
            seed = (seed * 16807) % 2147483647;
            return seed / 2147483647;
        }

        function pine(ctx, foot, tall, wide, color) {
            ctx.fillStyle = color;
            ctx.fillRect(foot - 4, -tall * 0.025, tall * 0.2 + 4, tall * 0.05);
            for (let k = 0; k < 4; k++) {
                const at = foot + tall * (0.12 + k * 0.2);
                const w = wide * (1 - k * 0.21);
                ctx.beginPath();
                ctx.moveTo(at, -w);
                ctx.quadraticCurveTo(at + tall * 0.1, -w * 0.3, at + tall * 0.3, 0);
                ctx.quadraticCurveTo(at + tall * 0.1, w * 0.3, at, w);
                ctx.quadraticCurveTo(at + tall * 0.05, 0, at, -w);
                ctx.fill();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            seed = 4711;
            const r = face.r, tau = 2 * Math.PI, ground = r * 0.835;
            ctx.translate(r, r);
            // Sky, down to the hub.
            const g = ctx.createRadialGradient(0, 0, r * 0.15, 0, 0, ground);
            g.addColorStop(0, Night.alpha(Qt.darker(face.pal.mist, 1.9), 0.97));
            g.addColorStop(0.55, Night.alpha(face.pal.night, 0.97));
            g.addColorStop(1, Night.alpha(Qt.darker(face.pal.mist, 2.3), 0.97));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, ground, 0, tau);
            ctx.fill();
            for (let i = 0; i < 150; i++) {
                const a = rnd() * tau, d = r * (0.28 + 0.54 * Math.sqrt(rnd()));
                ctx.fillStyle = Night.alpha(face.pal.pale, 0.15 + 0.55 * rnd());
                ctx.beginPath();
                ctx.arc(Math.cos(a) * d, Math.sin(a) * d, 0.6 + rnd() * 1.1, 0, tau);
                ctx.fill();
            }
            // Two ranks of pines, the far one paler with the mist.
            const far = Qt.tint(face.pal.dark, Night.alpha(face.pal.mist, 0.45));
            for (const [n, color, lo, hi] of [[58, far, 0.1, 0.135], [44, Qt.darker(face.pal.dark, 1.9), 0.11, 0.16]]) {
                for (let i = 0; i < n; i++) {
                    ctx.save();
                    ctx.rotate((i + rnd() * 0.7) * tau / n);
                    const tall = r * (lo + (hi - lo) * rnd());
                    pine(ctx, ground - 3, tall, tall * 0.3, color);
                    ctx.restore();
                }
                // Mist at their feet.
                ctx.strokeStyle = Night.alpha(face.pal.mist, 0.2);
                ctx.lineWidth = r * 0.03;
                ctx.beginPath();
                ctx.arc(0, 0, ground + r * 0.012, 0, tau);
                ctx.stroke();
            }
            // The snow they stand on.
            ctx.strokeStyle = Night.alpha(face.pal.pale, 0.62);
            ctx.lineWidth = 2.4;
            ctx.beginPath();
            ctx.arc(0, 0, ground - 1, 0, tau);
            ctx.stroke();
            // The moons' path.
            ctx.strokeStyle = Night.alpha(face.pal.pale, 0.16);
            ctx.lineWidth = 1;
            for (const d of [0.56, 0.76]) {
                ctx.beginPath();
                ctx.arc(0, 0, r * d, 0, tau);
                ctx.stroke();
            }
        }
    }

    MarkRing {
        dial: face.dial
        kind: "moonwake"
        count: 14
        orbit: face.r * 0.66
        size: Math.round(face.r * 0.125)
        rest: 0.5
        span: 26
        valueOf: (i, lit) => (1 + Math.cos(2 * Math.PI * i / 14)) / 2
        waxingOf: i => i >= 7
    }

    NightMark {
        x: face.dial.cx + face.r * 0.38 - width / 2
        y: face.dial.cy - height / 2
        kind: "moonwake"
        size: Math.round(face.r * 0.24)
        value: face.tonight.lit
        waxing: face.tonight.waxing
    }

    // Moonlight on the app at the pointer, in a thin halo.
    Glow {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 200
        color: face.pal.light
        strength: 0.26
    }

    Rectangle {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 104
        height: 104
        radius: 52
        color: "transparent"
        border.width: 1.4
        border.color: Night.alpha(face.pal.light, 0.7)
    }

    // Tracks in the snow, on to the name.
    Repeater {
        model: 9

        Rectangle {
            required property int index
            readonly property real from: face.dial.cx + face.dial.track + 64
            readonly property real room: Math.max(0, face.dial.nameX - 30 - from)
            x: from + room * index / 8 - width / 2
            y: face.dial.cy + (index % 2 ? 4 : -4) - height / 2
            width: 8
            height: 4.5
            radius: 2.25
            rotation: index % 2 ? 8 : -8
            opacity: face.dial.nameShown * (0.4 + 0.06 * index)
            color: face.pal.pale
        }
    }
}
