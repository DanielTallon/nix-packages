pragma Singleton
import QtQuick
import Quickshell
import "PixArt.js" as PixArt

// Palette, type and sprites for the Pixel Room desktop theme and its
// "Title Screen" lock: a little pink room in pixel art, after chiezu's
// chiezus-rice (github.com/chiezuru/chiezus-rice). Unlike the other themes
// it keeps one fixed palette, plum and candy pink, whatever the wallpaper
// (services/DesktopTheme.qml, tone "candy"). Its sprites are chiezu's
// (PixArt.js), coloured here.
//
// States are never told apart by hue alone: what's on, chosen or today is
// brighter, filled or outlined, never just pinker.
Singleton {
    id: root

    readonly property string font: "Maple Mono NF"

    // The room, darkest first.
    readonly property color crust: "#36202a"
    readonly property color mantle: "#3f2531"
    readonly property color base: "#482a37"
    readonly property color surface0: "#5c3647"
    readonly property color surface1: "#6d4254"
    readonly property color surface2: "#7f4f62"
    readonly property color overlay: "#bd7f93"
    readonly property color dim: "#d295a8"
    readonly property color soft: "#f2c6d3"
    readonly property color text: "#fff2f6"
    // Candy pink, the theme's accent; butter, the second; and a few sweets.
    readonly property color pink: "#ff8fb1"
    readonly property color candy: "#ffc8e6"
    readonly property color butter: "#fbe5b8"
    readonly property color lilac: "#dcbdff"
    readonly property color peach: "#ffc39f"
    readonly property color mint: "#a3e6da"

    function alpha(c, a) {
        const q = Qt.color(c);
        return Qt.rgba(q.r, q.g, q.b, a);
    }

    // ── Sprites ─────────────────────────────────────────────────────────────
    function rows(name) {
        return PixArt.art[name] ?? [];
    }

    function has(name) {
        return PixArt.art[name] !== undefined;
    }

    // Each sprite's body and accent, where the default (cream with candy
    // cheeks) won't do. Mochi the capybara is toffee.
    readonly property var bodies: ({
        capy: { b: "#d39a74", d: "#a8724f", l: "#eec19c" },
        capyb: { b: "#d39a74", d: "#a8724f", l: "#eec19c" },
        bunny: { b: "#fff2f6", a: "#ff8fb1" },
        topbunny: { b: "#fff2f6", a: "#ffc8e6" },
        ear: { b: "#fff2f6", a: "#ffc8e6" },
        cat: { b: "#f6d2b4", a: "#ff8fb1", p: "#ffc8e6" },
        chick: { b: "#fbe5b8", a: "#ffc39f" },
        heart: { a: "#ff8fb1" },
        love: { a: "#ff8fb1" },
        star: { a: "#fbe5b8" },
        bigstar: { a: "#fbe5b8" },
        sparkle: { a: "#fbe5b8" },
        note: { a: "#ffc8e6" },
        moon: { a: "#fbe5b8" },
        sun: {},
        flower: { a: "#ffc8e6" },
        bow: { a: "#ff8fb1" },
        mug: { b: "#ffc8e6", a: "#fff2f6" },
        cup: { b: "#fff2f6", a: "#ff8fb1" },
        egg: { b: "#fff2f6", a: "#ffc8e6" },
        door: { b: "#7f4f62", d: "#5c3647", s: "#bd7f93" },
        chest: { b: "#a8724f", d: "#7a4f37" }
    })

    readonly property var parts: ({
        o: "#36202a", b: "#fff2f6", d: "#e3abbc", l: "#ffffff", k: "#ffb3cb", m: "#7f4f62",
        a: "#ff8fb1", w: "#fff2f6", y: "#fbe5b8", z: "#a3e6da", s: "#bd7f93", g: "#dcbdff",
        h: "#ffffff", p: "#ffc8e6", "1": "#36202a", "2": "#36202a", "3": "#fff2f6",
        "4": "#36202a", "5": "#36202a", "6": "#36202a"
    })

    // The colour of one cell, or "" for none. `shut` closes the eyes (their
    // upper row takes the body's colour); `tint` overrides any part.
    function spriteColor(name, ch, shut, tint) {
        if (ch === ".")
            return "";
        if (shut && (ch === "1" || ch === "2" || ch === "3"))
            ch = "b";
        if (tint && tint[ch] !== undefined)
            return tint[ch];
        const body = bodies[name];
        if (body && body[ch] !== undefined)
            return body[ch];
        return parts[ch] ?? "";
    }

    // Draws sprite `name` on a 2D context at (x, y), `cell` pixels a cell;
    // `flip` mirrors it.
    function paint(ctx, name, x, y, cell, flip, shut, tint) {
        const r = rows(name);
        for (let j = 0; j < r.length; j++) {
            const row = r[j];
            for (let i = 0; i < row.length; i++) {
                const c = spriteColor(name, row[i], shut, tint);
                if (!c)
                    continue;
                ctx.fillStyle = c;
                const cx = flip ? row.length - 1 - i : i;
                ctx.fillRect(x + cx * cell, y + j * cell, cell, cell);
            }
        }
    }

    // ── Words ───────────────────────────────────────────────────────────────
    // What the room is up to, by the hour.
    function moment(d) {
        const h = d.getHours();
        return h < 5 ? "sleepy hours" : h < 9 ? "good morning ♡" : h < 12 ? "cozy morning"
            : h < 14 ? "lunch time!" : h < 17 ? "snack o'clock" : h < 20 ? "golden hour"
            : h < 23 ? "cozy evening" : "bed time soon";
    }

    // The sky's sprite, by the hour.
    function skySprite(d) {
        const h = d.getHours();
        return h >= 7 && h < 19 ? "sun" : "moon";
    }

    // Lock levels as stages of a little game.
    readonly property var ranks: [
        [1, "new friend"], [3, "visitor"], [5, "regular"], [8, "roommate"],
        [12, "best friend"], [16, "decorator"], [20, "night owl"], [25, "room keeper"],
        [30, "pixel artist"], [40, "cozy legend"], [50, "heart of the room"]
    ]

    function rank(level) {
        let name = ranks[0][1];
        for (let i = 0; i < ranks.length; i++)
            if (level >= ranks[i][0])
                name = ranks[i][1];
        return name;
    }
}
