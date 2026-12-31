import QtQuick
import qs.modules.lock.themes.nocturne

// Briar's wheel: a wreath. Two thorned stems wind about each other round
// the rim, in leaf, over an old garden's rose trellis; ten wild roses ride
// it, shut in the dark and opening as they come to the pointer, from which
// a tendril runs out to the app's name.
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property var pal: Night.of("briar")
    readonly property color accent: dial.accent
    onAccentChanged: tendril.requestPaint()

    Canvas {
        id: disc
        x: face.dial.cx - face.r
        y: face.dial.cy - face.r
        width: face.r * 2
        height: width
        rotation: face.dial.turn
        smooth: true
        onWidthChanged: requestPaint()

        // Out from the hub at `a` along stem `k`, which weaves ten times.
        function stem(a, k) {
            return face.r * (0.845 + 0.062 * Math.sin(a * 10 + k * Math.PI));
        }

        function leaf(ctx, x, y, dir, len, color, vein) {
            ctx.save();
            ctx.translate(x, y);
            ctx.rotate(dir);
            ctx.fillStyle = color;
            ctx.beginPath();
            ctx.moveTo(0, 0);
            ctx.bezierCurveTo(len * 0.25, -len * 0.42, len * 0.7, -len * 0.32, len, 0);
            ctx.bezierCurveTo(len * 0.7, len * 0.32, len * 0.25, len * 0.42, 0, 0);
            ctx.fill();
            ctx.strokeStyle = vein;
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(0, 0);
            ctx.lineTo(len * 0.85, 0);
            ctx.stroke();
            ctx.restore();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = face.r, tau = 2 * Math.PI;
            ctx.translate(r, r);
            ctx.lineCap = "round";
            const g = ctx.createRadialGradient(0, 0, r * 0.1, 0, 0, r);
            g.addColorStop(0, Night.alpha(Qt.darker(face.pal.mist, 1.9), 0.96));
            g.addColorStop(0.75, Night.alpha(face.pal.night, 0.96));
            g.addColorStop(1, Night.alpha(face.pal.night, 0.9));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, r - 1, 0, tau);
            ctx.fill();
            // The trellis: hoops, and laths crossing both ways.
            ctx.strokeStyle = Night.alpha(face.pal.pale, 0.13);
            ctx.lineWidth = 2;
            for (const d of [0.34, 0.52, 0.7]) {
                ctx.beginPath();
                ctx.arc(0, 0, r * d, 0, tau);
                ctx.stroke();
            }
            ctx.lineWidth = 1.4;
            for (let i = 0; i < 20; i++) {
                for (const s of [-1, 1]) {
                    ctx.beginPath();
                    for (let k = 0; k <= 16; k++) {
                        const a = i * tau / 20 + s * k / 16 * 0.75, d = r * (0.34 + 0.36 * k / 16);
                        ctx[k === 0 ? "moveTo" : "lineTo"](Math.cos(a) * d, Math.sin(a) * d);
                    }
                    ctx.stroke();
                }
            }
            // The stems, their leaves behind them and their thorns before.
            const wood = [Qt.lighter(face.pal.dark, 1.15), Qt.lighter(face.pal.mist, 1.05)];
            for (let k = 0; k < 2; k++) {
                for (let i = 0; i < 40; i++) {
                    const a = (i + 0.35 + k * 0.5) * tau / 40, d = stem(a, k), out = (i % 2 ? 1 : -1);
                    leaf(ctx, Math.cos(a) * d, Math.sin(a) * d, a + (out > 0 ? 0.75 : Math.PI - 0.75), r * (0.058 + 0.014 * (i % 3)),
                        Qt.darker(face.pal.mist, i % 3 === 0 ? 1.05 : 1.45), Night.alpha(face.pal.pale, 0.3));
                }
            }
            for (let k = 0; k < 2; k++) {
                ctx.strokeStyle = wood[k];
                ctx.fillStyle = wood[k];
                ctx.lineWidth = Math.max(4, r * 0.0125);
                ctx.beginPath();
                for (let i = 0; i <= 720; i++) {
                    const a = i * tau / 720, d = stem(a, k);
                    ctx[i === 0 ? "moveTo" : "lineTo"](Math.cos(a) * d, Math.sin(a) * d);
                }
                ctx.stroke();
                for (let i = 0; i < 50; i++) {
                    const a = i * tau / 50 + k * 0.05, d = stem(a, k), s = i % 2 ? 1 : -1;
                    ctx.save();
                    ctx.rotate(a);
                    ctx.beginPath();
                    ctx.moveTo(d, -r * 0.011);
                    ctx.quadraticCurveTo(d + s * r * 0.012, 0, d + s * r * 0.032, r * 0.012);
                    ctx.quadraticCurveTo(d + s * r * 0.012, r * 0.008, d, r * 0.011);
                    ctx.fill();
                    ctx.restore();
                }
            }
        }
    }

    MarkRing {
        dial: face.dial
        kind: "briar"
        count: 10
        orbit: face.r * 0.845
        size: Math.round(face.r * 0.16)
        rest: 0.5
        span: 34
        valueOf: (i, lit) => lit ? 1 : 0.3
    }

    Glow {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 190
        color: face.pal.light
        strength: 0.26
    }

    // The tendril.
    Canvas {
        id: tendril
        x: face.dial.cx + face.dial.track + 48
        y: face.dial.cy - 34
        width: Math.max(1, face.dial.reach - 48 - 22)
        height: 68
        opacity: face.dial.nameShown
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, c = height / 2;
            ctx.lineCap = "round";
            ctx.strokeStyle = face.pal.light;
            ctx.lineWidth = 2;
            ctx.beginPath();
            ctx.moveTo(2, c);
            ctx.bezierCurveTo(w * 0.3, c - 20, w * 0.55, c + 20, w - 10, c);
            // Curled at its tip.
            ctx.bezierCurveTo(w, c - 7, w - 6, c - 16, w - 13, c - 11);
            ctx.bezierCurveTo(w - 17, c - 7, w - 12, c - 3, w - 9, c - 6);
            ctx.stroke();
            ctx.lineWidth = 1.4;
            ctx.beginPath();
            ctx.moveTo(w * 0.5, c + 3);
            ctx.bezierCurveTo(w * 0.56, c + 24, w * 0.74, c + 26, w * 0.7, c + 15);
            ctx.stroke();
            disc.leaf(ctx, w * 0.24, c - 6, -0.9, 20, face.accent, Night.alpha(face.pal.night, 0.5));
            disc.leaf(ctx, w * 0.6, c + 5, 0.5, 17, face.accent, Night.alpha(face.pal.night, 0.5));
        }
    }
}
