import QtQuick

// A nocturne's mark, lit (1) or out (0): Vesper's candle (`value`: how tall
// it still stands), Moonwake's moon (how much of its face shows, growing
// from the right while `waxing`) Theorem's figure (how many of its twelve
// lines are ruled) or Briar's rose (how far it can open). Its glow reaches past its bounds.
Item {
    id: mark

    property string kind: "vesper"
    property real size: 60
    property real lit: 1
    property real value: 1
    property bool waxing: true

    width: size
    height: size
    onLitChanged: canvas.requestPaint()
    onValueChanged: canvas.requestPaint()
    onWaxingChanged: canvas.requestPaint()
    onKindChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.centerIn: parent
        width: Math.ceil(mark.size * 2.6)
        height: width
        onWidthChanged: requestPaint()

        function mix(a, b, t) {
            const p = Qt.color(a), q = Qt.color(b);
            return Qt.rgba(p.r + (q.r - p.r) * t, p.g + (q.g - p.g) * t, p.b + (q.b - p.b) * t, 1);
        }

        function glow(ctx, x, y, r, a) {
            const g = ctx.createRadialGradient(x, y, 0, x, y, r);
            const c = Night.of(mark.kind).light;
            g.addColorStop(0, Night.alpha(c, a));
            g.addColorStop(0.4, Night.alpha(c, a * 0.28));
            g.addColorStop(1, Night.alpha(c, 0));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(x, y, r, 0, 2 * Math.PI);
            ctx.fill();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (width < 1)
                return;
            const pal = Night.of(mark.kind);
            const lit = Math.max(0, Math.min(1, mark.lit));
            const v = Math.max(0, Math.min(1, mark.value));
            // A hundred units to the mark's size, from its middle.
            ctx.translate(width / 2, height / 2);
            ctx.scale(mark.size / 100, mark.size / 100);
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            if (mark.kind === "vesper")
                candle(ctx, pal, lit, v);
            else if (mark.kind === "moonwake")
                moon(ctx, pal, lit, v);
            else if (mark.kind === "briar")
                rose(ctx, pal, lit, v);
            else
                figure(ctx, pal, lit, v);
        }

        function candle(ctx, pal, lit, v) {
            const top = 40 - 52 * v;
            if (lit > 0.01)
                glow(ctx, 0, top - 20, 78, 0.5 * lit);
            // The dish, and the wax with a run down one side.
            ctx.fillStyle = mix(pal.dark, pal.light, 0.22 + 0.2 * lit);
            ctx.beginPath();
            ctx.ellipse(-27, 39, 54, 9);
            ctx.fill();
            const wax = ctx.createLinearGradient(0, top, 0, 44);
            wax.addColorStop(0, mix(mix(pal.dark, pal.pale, 0.4), pal.light, 0.75 * lit));
            wax.addColorStop(1, mix(pal.dark, pal.pale, 0.42));
            ctx.fillStyle = wax;
            ctx.beginPath();
            ctx.moveTo(-10, top + 2);
            ctx.quadraticCurveTo(0, top + 6, 10, top);
            ctx.lineTo(10, 43);
            ctx.lineTo(-10, 43);
            ctx.lineTo(-10, Math.min(38, top + 24));
            ctx.quadraticCurveTo(-14.5, Math.min(42, top + 26), -13.5, Math.min(34, top + 14));
            ctx.quadraticCurveTo(-13, top + 5, -10, top + 2);
            ctx.closePath();
            ctx.fill();
            ctx.strokeStyle = pal.night;
            ctx.lineWidth = 2;
            ctx.beginPath();
            ctx.moveTo(0, top + 3);
            ctx.lineTo(0.8, top - 5);
            ctx.stroke();
            if (lit > 0.03) {
                const h = 30 * (0.35 + 0.65 * lit);
                for (const [k, c] of [[1, pal.light], [0.55, "#fff6e2"]]) {
                    ctx.fillStyle = Night.alpha(c, Math.min(1, lit * 1.4));
                    ctx.beginPath();
                    ctx.moveTo(1, top - 3 - h * k);
                    ctx.bezierCurveTo(4 * k, top - 3 - h * 0.6 * k, 9.5 * k, top - 3 - h * 0.35 * k, 0.5, top - 2);
                    ctx.bezierCurveTo(-9.5 * k, top - 3 - h * 0.3 * k, -4 * k, top - 3 - h * 0.6 * k, 1, top - 3 - h * k);
                    ctx.fill();
                }
            } else {
                // Out: a thread of smoke.
                ctx.strokeStyle = Night.alpha(pal.pale, 0.35);
                ctx.lineWidth = 1.6;
                ctx.beginPath();
                ctx.moveTo(1, top - 7);
                ctx.bezierCurveTo(8, top - 16, -7, top - 21, 2, top - 33);
                ctx.stroke();
            }
        }

        function moon(ctx, pal, lit, v) {
            const r = 44;
            glow(ctx, 0, 0, 125, 0.34 * lit * v);
            ctx.save();
            if (!mark.waxing)
                ctx.scale(-1, 1);
            ctx.beginPath();
            ctx.arc(0, 0, r, 0, 2 * Math.PI);
            ctx.fillStyle = mix(pal.night, pal.dark, 0.75);
            ctx.fill();
            // The lit face: a half circle and the edge of the shadow, worked
            // out a step at a time.
            if (v > 0.01) {
                ctx.beginPath();
                for (let i = 0; i <= 40; i++) {
                    const a = -Math.PI / 2 + Math.PI * i / 40;
                    ctx[i === 0 ? "moveTo" : "lineTo"](Math.cos(a) * r, Math.sin(a) * r);
                }
                for (let i = 40; i >= 0; i--) {
                    const a = -Math.PI / 2 + Math.PI * i / 40;
                    ctx.lineTo(Math.cos(a) * r * (1 - 2 * v), Math.sin(a) * r);
                }
                ctx.closePath();
                ctx.fillStyle = mix(pal.dark, pal.light, 0.16 + 0.84 * lit);
                ctx.fill();
                ctx.clip();
                ctx.fillStyle = Night.alpha(pal.mist, 0.16 + 0.12 * lit);
                for (const [x, y, s] of [[-14, -16, 13], [8, -22, 8], [18, -4, 11], [-4, 6, 9], [-22, 12, 7], [14, 20, 6], [-2, 27, 5], [30, 12, 5]]) {
                    ctx.beginPath();
                    ctx.arc(x, y, s, 0, 2 * Math.PI);
                    ctx.fill();
                }
            }
            ctx.restore();
            ctx.strokeStyle = Night.alpha(pal.light, 0.28 + 0.3 * lit);
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            ctx.arc(0, 0, r, 0, 2 * Math.PI);
            ctx.stroke();
        }

        // A wild rose from above: shut in its sepals, or open wide.
        function rose(ctx, pal, lit, v) {
            const open = v * (0.1 + 0.9 * lit);
            glow(ctx, 0, 0, 112, 0.36 * lit * (0.25 + 0.75 * v));
            const petal = mix(mix(pal.dark, Night.accent(mark.kind), 0.55), Night.accent(mark.kind), lit);
            const tip = mix(mix(pal.dark, pal.light, 0.45), pal.light, lit);
            for (let i = 0; i < 5; i++) {
                ctx.save();
                ctx.rotate(2 * Math.PI * (i + 0.5) / 5);
                ctx.fillStyle = mix(pal.dark, pal.mist, 0.5 + 0.4 * lit);
                ctx.beginPath();
                ctx.moveTo(-6, 0);
                ctx.quadraticCurveTo(-9, -20, 0, -38);
                ctx.quadraticCurveTo(9, -20, 6, 0);
                ctx.fill();
                ctx.restore();
            }
            const len = 17 + 29 * open, half = 9 + 17 * open;
            for (let i = 0; i < 5; i++) {
                ctx.save();
                // A bud's petals are wound about each other.
                ctx.rotate(2 * Math.PI * i / 5 + 0.7 * (1 - open));
                const g = ctx.createLinearGradient(0, 0, 0, -len);
                g.addColorStop(0, petal);
                g.addColorStop(1, tip);
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.moveTo(0, 0);
                ctx.bezierCurveTo(-half * 0.7, -len * 0.25, -half * 1.35, -len * 0.95, -half * 0.45, -len);
                ctx.quadraticCurveTo(-half * 0.12, -len, 0, -len * (1 - 0.14 * open));
                ctx.quadraticCurveTo(half * 0.12, -len, half * 0.45, -len);
                ctx.bezierCurveTo(half * 1.35, -len * 0.95, half * 0.7, -len * 0.25, 0, 0);
                ctx.fill();
                ctx.strokeStyle = Night.alpha(pal.night, 0.45);
                ctx.lineWidth = 1.4;
                ctx.stroke();
                ctx.restore();
            }
            if (open > 0.2) {
                const k = Math.min(1, (open - 0.2) / 0.5);
                ctx.fillStyle = Night.alpha("#ffe08a", k);
                ctx.beginPath();
                ctx.arc(0, 0, 5.5 * k, 0, 2 * Math.PI);
                ctx.fill();
                for (let i = 0; i < 15; i++) {
                    const a = 2 * Math.PI * i / 15, r = (10 + 3 * (i % 2)) * k;
                    ctx.beginPath();
                    ctx.arc(Math.cos(a) * r, Math.sin(a) * r, 1.6, 0, 2 * Math.PI);
                    ctx.fill();
                }
            }
        }

        function figure(ctx, pal, lit, v) {
            const r = 42, n = 12;
            const at = i => [Math.cos(2 * Math.PI * i / n - Math.PI / 2) * r, Math.sin(2 * Math.PI * i / n - Math.PI / 2) * r];
            glow(ctx, 0, 0, 100, 0.3 * lit * (0.3 + 0.7 * v));
            // Thicker when small, so the lines hold.
            const w = Math.max(1.3, 100 / mark.size * 1.1);
            ctx.strokeStyle = mix(pal.dark, Night.accent(mark.kind), 0.45 + 0.55 * lit);
            ctx.lineWidth = w;
            ctx.beginPath();
            ctx.arc(0, 0, r, 0, 2 * Math.PI);
            ctx.stroke();
            ctx.strokeStyle = Night.alpha(mix(pal.dark, pal.light, lit), 0.35 + 0.6 * lit);
            const lines = v * n;
            for (let i = 0; i < Math.ceil(lines - 0.001); i++) {
                const a = at(i * 5), b = at((i + 1) * 5), k = Math.min(1, lines - i);
                ctx.beginPath();
                ctx.moveTo(a[0], a[1]);
                ctx.lineTo(a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k);
                ctx.stroke();
            }
            for (let i = 0; i < n; i++) {
                const a = at(i);
                ctx.fillStyle = mix(pal.dark, pal.light, 0.2 + 0.8 * lit);
                ctx.beginPath();
                ctx.arc(a[0], a[1], Math.max(2.2, w * 1.3), 0, 2 * Math.PI);
                ctx.fill();
            }
        }
    }
}
