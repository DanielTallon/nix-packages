import QtQuick
import qs.modules.lock.themes.nocturne

// Theorem's wheel: a figure under construction, in light on slate. Twelve
// points round a circle, and every way of stepping between them ruled in;
// compass arcs cross at the rim, and a smaller figure turns against it at
// the hub. The pointer drops a perpendicular from the rim to the app, and
// draws it on to the name.
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property var pal: Night.of("theorem")
    readonly property color accent: dial.accent
    onAccentChanged: {
        disc.requestPaint();
        inner.requestPaint();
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

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = face.r, tau = 2 * Math.PI, n = 12;
            const at = (i, d) => [Math.cos(i * tau / n) * d, Math.sin(i * tau / n) * d];
            const circle = (x, y, d, w, c) => {
                ctx.beginPath();
                ctx.arc(x, y, d, 0, tau);
                ctx.lineWidth = w;
                ctx.strokeStyle = c;
                ctx.stroke();
            };
            ctx.translate(r, r);
            const g = ctx.createRadialGradient(0, 0, 0, 0, 0, r);
            g.addColorStop(0, Night.alpha(Qt.darker(face.pal.mist, 1.7), 0.97));
            g.addColorStop(1, Night.alpha(face.pal.night, 0.97));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, r - 1, 0, tau);
            ctx.fill();
            // The rule round the edge.
            circle(0, 0, r - 2, 1.6, Night.alpha(face.accent, 0.9));
            circle(0, 0, r - 26, 1, Night.alpha(face.accent, 0.5));
            for (let i = 0; i < 180; i++) {
                const a = i * tau / 180, l = i % 15 === 0 ? 22 : i % 5 === 0 ? 14 : 7;
                ctx.strokeStyle = Night.alpha(face.pal.pale, i % 15 === 0 ? 0.8 : 0.35);
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.moveTo(Math.cos(a) * (r - 3), Math.sin(a) * (r - 3));
                ctx.lineTo(Math.cos(a) * (r - 3 - l), Math.sin(a) * (r - 3 - l));
                ctx.stroke();
            }
            // Compass arcs, struck from each point through its
            // neighbors; only what falls inside is kept.
            const R = r * 0.86;
            ctx.save();
            ctx.beginPath();
            ctx.arc(0, 0, R, 0, tau);
            ctx.clip();
            for (let i = 0; i < n; i++) {
                const p = at(i, R);
                circle(p[0], p[1], R * 0.5176, 1, Night.alpha(face.accent, 0.3));
            }
            ctx.restore();
            circle(0, 0, R, 1.6, Night.alpha(face.accent, 0.8));
            // The figure: points joined two, three, four and five apart.
            for (const [step, w, c] of [[2, 1, Night.alpha(face.accent, 0.34)], [3, 1, Night.alpha(face.accent, 0.34)],
                    [4, 1, Night.alpha(face.pal.pale, 0.3)], [5, 1.5, Night.alpha(face.pal.light, 0.72)]]) {
                ctx.strokeStyle = c;
                ctx.lineWidth = w;
                for (let i = 0; i < n; i++) {
                    const a = at(i, R), b = at(i + step, R);
                    ctx.beginPath();
                    ctx.moveTo(a[0], a[1]);
                    ctx.lineTo(b[0], b[1]);
                    ctx.stroke();
                }
            }
            for (let i = 0; i < n; i++) {
                const p = at(i, R);
                ctx.fillStyle = face.pal.night;
                ctx.beginPath();
                ctx.arc(p[0], p[1], 8, 0, tau);
                ctx.fill();
                ctx.fillStyle = face.pal.light;
                ctx.beginPath();
                ctx.arc(p[0], p[1], 4.4, 0, tau);
                ctx.fill();
                circle(p[0], p[1], 8, 1.2, Night.alpha(face.pal.light, 0.7));
            }
        }
    }

    // The points' names, upright.
    Repeater {
        model: 12

        Text {
            required property int index
            readonly property real a: (index * 30 + face.dial.turn) * Math.PI / 180
            x: face.dial.cx + Math.cos(a) * face.r * 0.785 - width / 2
            y: face.dial.cy + Math.sin(a) * face.r * 0.785 - height / 2
            text: "ΑΒΓΔΕΖΗΘΙΚΛΜ"[index]
            font.family: face.pal.book
            font.italic: true
            font.pixelSize: 19
            color: face.pal.pale
            style: Text.Outline
            styleColor: face.pal.night
        }
    }

    // The smaller figure, turning the other way: {8/3} in a ring.
    Canvas {
        id: inner
        readonly property real s: face.r * 0.225
        x: face.dial.cx - s
        y: face.dial.cy - s
        width: s * 2
        height: width
        rotation: -face.dial.turn * 2
        smooth: true
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const tau = 2 * Math.PI, d = s - 3;
            ctx.translate(s, s);
            ctx.fillStyle = face.pal.night;
            ctx.beginPath();
            ctx.arc(0, 0, d, 0, tau);
            ctx.fill();
            ctx.strokeStyle = Night.alpha(face.pal.light, 0.85);
            ctx.lineWidth = 1.5;
            ctx.stroke();
            for (let i = 0; i < 8; i++) {
                ctx.beginPath();
                ctx.moveTo(Math.cos(i * tau / 8) * d, Math.sin(i * tau / 8) * d);
                ctx.lineTo(Math.cos((i + 3) * tau / 8) * d, Math.sin((i + 3) * tau / 8) * d);
                ctx.stroke();
            }
        }
    }

    // A circle struck round the app, the line to the name, and the right
    // angle where they meet.
    Rectangle {
        x: face.dial.cx + face.dial.track - width / 2
        y: face.dial.cy - height / 2
        width: 106
        height: 106
        radius: 53
        color: Night.alpha(face.pal.light, 0.08)
        border.width: 1.5
        border.color: Night.alpha(face.pal.light, 0.9)
    }

    Item {
        x: face.dial.cx + face.dial.track + 53
        y: face.dial.cy
        width: Math.max(0, face.dial.nameX - 26 - x)
        opacity: face.dial.nameShown

        Rectangle {
            y: -0.75
            width: parent.width
            height: 1.5
            color: Night.alpha(face.pal.light, 0.9)
        }

        Rectangle {
            x: -0.75
            y: -34
            width: 1.5
            height: 68
            color: Night.alpha(face.accent, 0.9)
        }

        Rectangle {
            x: 0
            y: -12
            width: 12
            height: 12
            color: "transparent"
            border.width: 1.2
            border.color: Night.alpha(face.pal.light, 0.8)
        }

        Rectangle {
            x: parent.width - 4
            y: -4
            width: 8
            height: 8
            radius: 4
            color: face.pal.light
        }

        Text {
            x: (parent.width - width) / 2 + 6
            y: -height - 2
            text: "∴"
            font.family: face.pal.book
            font.pixelSize: 24
            color: face.pal.light
        }
    }
}
