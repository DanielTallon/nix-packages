import QtQuick
import qs.modules.lock.themes.nocturne

// Vesper's wheel: a chandelier seen from below, a wrought ring on scrolled
// spokes over wine-red velvet, twelve candles round it. They stand upright
// however it turns, and the one nearest the pointer flares; a gilt finial
// and a fine double rule lead from the rim to the app's name.
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property var pal: Night.of("vesper")

    Canvas {
        id: disc
        x: face.dial.cx - face.r
        y: face.dial.cy - face.r
        width: face.r * 2
        height: width
        rotation: face.dial.turn
        smooth: true
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = face.r, tau = 2 * Math.PI;
            const gold = a => Night.alpha(face.pal.light, a);
            const ring = (d, w, c) => {
                ctx.beginPath();
                ctx.arc(0, 0, d, 0, tau);
                ctx.lineWidth = w;
                ctx.strokeStyle = c;
                ctx.stroke();
            };
            ctx.translate(r, r);
            ctx.lineCap = "round";
            // Velvet, darker towards the hub, its folds gathered to it.
            const g = ctx.createRadialGradient(0, 0, r * 0.2, 0, 0, r);
            g.addColorStop(0, Night.alpha(face.pal.night, 0.97));
            g.addColorStop(0.7, Night.alpha(Qt.darker(face.pal.mist, 1.5), 0.96));
            g.addColorStop(1, Night.alpha(face.pal.night, 0.97));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, r - 1, 0, tau);
            ctx.fill();
            for (let i = 0; i < 72; i++) {
                ctx.save();
                ctx.rotate(i * tau / 72);
                ctx.fillStyle = Night.alpha(i % 2 ? "#000000" : face.pal.mist, i % 2 ? 0.2 : 0.2);
                ctx.beginPath();
                ctx.moveTo(r * 0.25, 0);
                ctx.lineTo(r * 0.94, -r * 0.03);
                ctx.lineTo(r * 0.94, r * 0.03);
                ctx.fill();
                ctx.restore();
            }
            // The rim, beaded.
            ring(r - 3, 3, gold(0.75));
            ring(r - 24, 1.4, gold(0.45));
            ctx.fillStyle = gold(0.7);
            for (let i = 0; i < 96; i++) {
                const a = i * tau / 96;
                ctx.beginPath();
                ctx.arc(Math.cos(a) * (r - 14), Math.sin(a) * (r - 14), i % 8 === 0 ? 4.4 : 2, 0, tau);
                ctx.fill();
            }
            // The ring the candles stand on, and the spokes to it, each
            // ending in a pair of scrolls.
            ring(r * 0.6, 7, Night.alpha(face.pal.dark, 1));
            ring(r * 0.6 + 4, 1.4, gold(0.6));
            ring(r * 0.6 - 4, 1.4, gold(0.35));
            for (let i = 0; i < 12; i++) {
                ctx.save();
                ctx.rotate(i * tau / 12);
                ctx.strokeStyle = gold(0.5);
                ctx.lineWidth = 2.4;
                ctx.beginPath();
                ctx.moveTo(r * 0.3, 0);
                ctx.lineTo(r * 0.58, 0);
                ctx.stroke();
                ctx.lineWidth = 1.8;
                for (const s of [-1, 1]) {
                    ctx.beginPath();
                    ctx.moveTo(r * 0.36, 0);
                    ctx.bezierCurveTo(r * 0.43, s * r * 0.02, r * 0.46, s * r * 0.1, r * 0.53, s * r * 0.085);
                    ctx.bezierCurveTo(r * 0.57, s * r * 0.07, r * 0.535, s * r * 0.03, r * 0.505, s * r * 0.05);
                    ctx.stroke();
                }
                ctx.restore();
            }
            ring(r * 0.3, 4, gold(0.6));
        }
    }

    MarkRing {
        dial: face.dial
        kind: "vesper"
        count: 12
        orbit: face.r * 0.735
        size: Math.round(face.r * 0.17)
        rest: 0.42
        // Burnt down by different amounts.
        valueOf: (i, lit) => [0.9, 0.62, 0.78, 0.5, 1, 0.7, 0.56, 0.86, 0.66, 0.95, 0.54, 0.74][i % 12]
    }

    // Candlelight on the app at the pointer.
    Glow {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 190
        color: face.pal.light
        strength: 0.34
    }

    // The finial, and the rule to the name.
    Rectangle {
        x: face.dial.cx + face.r - 2 - width / 2
        y: face.dial.cy - height / 2
        width: 13
        height: 13
        rotation: 45
        color: face.pal.light
        border.width: 2
        border.color: face.pal.night
    }

    Item {
        x: face.dial.cx + face.dial.track + 54
        y: face.dial.cy
        width: Math.max(0, face.dial.nameX - 26 - x)
        opacity: face.dial.nameShown

        Rectangle {
            y: -2
            width: parent.width
            height: 1.4
            color: Night.alpha(face.pal.light, 0.85)
        }

        Rectangle {
            x: 10
            y: 2
            width: Math.max(0, parent.width - 20)
            height: 1
            color: Night.alpha(face.pal.light, 0.4)
        }

        Rectangle {
            x: parent.width - 4
            y: -4
            width: 8
            height: 8
            rotation: 45
            color: face.pal.light
        }
    }
}
