import QtQuick
import qs.services
import qs.modules.lock.themes.pixelroom

// Pixel: Pixel Room's skin for the workspace disc. A plum disc stepped out
// in pixels inside a candy-pink ring of them, a heart for each workspace
// and the bunny's face at the hub. The one you're on is a full heart, a
// bigger one; one with windows a heart of pale candy; an empty one only an
// outline: they differ in shape and brightness, never only in hue. The
// sprites are chiezu's (chiezus-rice).
Item {
    id: root

    property int discRadius: 0
    property int effectiveN: 1

    readonly property real orbitRadius: root.discRadius * 0.72
    readonly property bool counterRotateChambers: true
    readonly property color activeNumberColor: Pixel.crust
    readonly property real cell: Math.max(2, Math.round(2.5 * UIScale.value))

    property Component chamberDelegate: Component {
        Item {
            id: chamber
            property bool isActive: false
            property bool hasWindows: false

            PixSprite {
                anchors.centerIn: parent
                name: "heart"
                cell: Math.max(2, Math.round(Math.min(chamber.width, chamber.height) / (chamber.isActive ? 7 : 8.5)))
                tint: chamber.isActive ? null
                    : chamber.hasWindows ? ({ a: Pixel.candy, w: Pixel.text })
                    : ({ a: Pixel.alpha(Pixel.base, 0.9), w: Pixel.alpha(Pixel.base, 0.9), o: Pixel.dim })
            }
        }
    }

    // The disc: cells of plum inside a ring of pink cells, a circle drawn
    // in squares.
    Canvas {
        anchors.fill: parent
        antialiasing: false

        readonly property int _r: root.discRadius
        readonly property real _cell: root.cell * 2
        on_RChanged: requestPaint()
        on_CellChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = _cell;
            const r = _r * 0.92;
            const n = Math.ceil(r / c);
            for (let j = -n; j <= n; j++) {
                for (let i = -n; i <= n; i++) {
                    const d = Math.hypot(i + 0.5, j + 0.5) * c;
                    if (d > r)
                        continue;
                    ctx.fillStyle = d > r - c * 1.1 ? Pixel.pink : d > r - c * 2.1 ? Pixel.crust : Pixel.alpha(Pixel.base, 0.94);
                    ctx.fillRect(_r + i * c, _r + j * c, c, c);
                }
            }
        }
    }

    PixSprite {
        anchors.centerIn: parent
        name: "bunny"
        cell: Math.max(1, root.cell * 0.8)
    }
}
