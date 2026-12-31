pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.lock.themes.pixelroom

// Pixel Room's wheel: a round toy box, drawn in squares. Toys ride it like a
// carousel, always the right way up and moving a cell at a time, the one at
// the pointer bigger; stars twinkle between them and Mochi the capybara
// sits in the middle, blinking. Pixel corners hold the chosen app, and a
// row of beads and an arrow lead to its name. The sprites are chiezu's
// (chiezus-rice).
Item {
    id: face

    required property LauncherDial dial

    readonly property real r: dial.radius
    readonly property real cell: Math.max(4, Math.round(r / 90))
    readonly property var toys: ["bunny", "mug", "chick", "bigstar", "cat", "flower", "ghost", "heart", "frog", "cup", "octo", "bow"]

    function snap(v) {
        return Math.round(v / cell) * cell;
    }

    // The box: it doesn't turn (its squares would come off their grid); what
    // it holds does.
    Canvas {
        id: disc
        x: Math.round(face.dial.cx - face.r)
        y: Math.round(face.dial.cy - face.r)
        width: face.r * 2
        height: width
        antialiasing: false
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = face.cell, r = face.r, n = Math.floor(r / c);
            for (let j = -n; j < n; j++) {
                for (let i = -n; i < n; i++) {
                    const d = Math.hypot(i + 0.5, j + 0.5);
                    if (d > n)
                        continue;
                    const f = d / n, odd = (i + j) & 1;
                    // Rim, outline, a lighter track for the toys with
                    // dithered edges, then the plum of the room.
                    let color = Pixel.base;
                    if (d > n - 1.2)
                        color = Pixel.crust;
                    else if (d > n - 3.2)
                        color = Pixel.pink;
                    else if (d > n - 4.2)
                        color = Pixel.crust;
                    else if (f > 0.9)
                        color = odd ? Pixel.surface0 : Pixel.base;
                    else if (f > 0.6)
                        color = Pixel.surface0;
                    else if (f > 0.56)
                        color = odd ? Pixel.surface0 : Pixel.base;
                    else if (f > 0.34 && f < 0.36)
                        color = odd ? Pixel.dim : Pixel.base;
                    ctx.fillStyle = Pixel.alpha(color, 0.97);
                    ctx.fillRect(r + i * c, r + j * c, c, c);
                }
            }
        }
    }

    // Little stars, twinkling in turn.
    Repeater {
        model: 14

        PixSprite {
            required property int index
            readonly property real a: (index * 360 / 14 + 12 + face.dial.turn * 0.5) * Math.PI / 180
            readonly property real d: face.r * (index % 2 ? 0.47 : 0.4)
            name: index % 3 ? "dot" : "star"
            cell: Math.max(2, face.cell - 2)
            tint: ({ a: index % 3 ? Pixel.candy : Pixel.butter })
            x: face.snap(face.dial.cx + Math.cos(a) * d - width / 2)
            y: face.snap(face.dial.cy + Math.sin(a) * d - height / 2)
            opacity: (index + twinkle.beat) % 4 === 0 ? 0.25 : 0.85
        }
    }

    Timer {
        id: twinkle
        property int beat: 0
        interval: 520
        repeat: true
        running: true
        onTriggered: beat++
    }

    // The toys.
    Repeater {
        model: face.toys.length

        Item {
            id: toy
            required property int index
            readonly property real raw: index * 360 / face.toys.length + face.dial.turn
            readonly property real angle: raw - 360 * Math.round(raw / 360)
            readonly property bool front: Math.abs(angle) < 15
            x: face.snap(face.dial.cx + Math.cos(angle * Math.PI / 180) * face.r * 0.75)
            y: face.snap(face.dial.cy + Math.sin(angle * Math.PI / 180) * face.r * 0.75) - (front ? face.cell : 0)
            visible: x > -80

            PixSprite {
                anchors.centerIn: parent
                name: face.toys[toy.index]
                // The small sprites in bigger squares, so all are of a size.
                cell: {
                    const across = Math.max(rows.length, rows[0]?.length ?? 1);
                    const fit = face.r * (toy.front ? 0.2 : 0.145) / across;
                    return Math.max(2, Math.round(fit));
                }
            }
        }
    }

    PixSprite {
        id: mochi
        name: "capy"
        cell: face.cell
        x: face.snap(face.dial.cx + face.r * 0.24 + 14)
        y: face.snap(face.dial.cy - height / 2)
        shut: twinkle.beat % 9 === 8
        visible: x > 0
    }

    // ── The pointer ──────────────────────────────────────────────────────────

    // Corners of five squares a side.
    Repeater {
        model: 4

        Item {
            id: corner
            required property int index
            readonly property real c: face.cell
            readonly property int sx: index % 2 ? 1 : -1
            readonly property int sy: index < 2 ? -1 : 1
            x: Math.round(face.dial.cx + face.dial.track) + sx * 54
            y: Math.round(face.dial.cy) + sy * 54

            Rectangle {
                x: corner.sx > 0 ? -corner.c * 5 : 0
                y: corner.sy > 0 ? 0 : -corner.c
                width: corner.c * 5
                height: corner.c
                color: Pixel.pink
            }

            Rectangle {
                x: corner.sx > 0 ? 0 : -corner.c
                y: corner.sy > 0 ? -corner.c * 5 : 0
                width: corner.c
                height: corner.c * 5
                color: Pixel.pink
            }
        }
    }

    // Beads, and the arrow.
    Row {
        id: beads
        readonly property real from: face.dial.cx + face.dial.track + 72
        x: Math.round(from)
        y: Math.round(face.dial.cy - height / 2)
        spacing: face.cell * 2
        opacity: face.dial.nameShown

        Repeater {
            model: Math.max(0, Math.floor((face.dial.nameX - 26 - arrow.width - beads.from) / (face.cell * 3.5)))

            Rectangle {
                required property int index
                width: Math.round(face.cell * 1.5)
                height: width
                color: index % 2 ? Pixel.candy : Pixel.pink
            }
        }
    }

    PixSprite {
        id: arrow
        name: "rarr"
        cell: face.cell
        tint: ({ a: Pixel.butter })
        x: Math.round(face.dial.nameX - 22 - width)
        y: Math.round(face.dial.cy - height / 2)
        opacity: face.dial.nameShown
    }
}
