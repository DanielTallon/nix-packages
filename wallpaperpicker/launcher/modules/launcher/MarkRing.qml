pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.lock.themes.nocturne

// A nocturne's marks (NightMark: candles, moons, roses) set round the
// launcher's wheel: they go round with it and stay upright, and the one
// coming to the pointer brightens. Each is two pictures, dim and lit, one
// faded over the other, so turning the wheel never redraws them.
Item {
    id: ring

    required property LauncherDial dial
    property string kind: "vesper"
    property int count: 12
    // How far out from the hub, and how big.
    property real orbit: dial.radius * 0.76
    property real size: 60
    // How brightly the dim ones still burn, and how far round from the
    // pointer (degrees) a mark starts to brighten.
    property real rest: 0.45
    property real span: 38
    // What mark `i` shows, dim and lit (NightMark.value).
    property var valueOf: (i, lit) => 1
    property var waxingOf: i => true

    Repeater {
        model: ring.count

        Item {
            id: mark

            required property int index
            readonly property real raw: index * 360 / ring.count + ring.dial.turn
            readonly property real angle: raw - 360 * Math.round(raw / 360)
            readonly property real near: Math.max(0, 1 - Math.abs(angle) / ring.span)

            x: ring.dial.cx + Math.cos(angle * Math.PI / 180) * ring.orbit - width / 2
            y: ring.dial.cy + Math.sin(angle * Math.PI / 180) * ring.orbit - height / 2
            width: ring.size
            height: ring.size
            visible: x > -ring.size * 1.5
            scale: 1 + 0.22 * near

            NightMark {
                kind: ring.kind
                size: ring.size
                lit: ring.rest
                value: ring.valueOf(mark.index, false)
                waxing: ring.waxingOf(mark.index)
                opacity: 1 - Math.max(0, mark.near * 2 - 1)
            }

            NightMark {
                kind: ring.kind
                size: ring.size
                lit: 1
                value: ring.valueOf(mark.index, true)
                waxing: ring.waxingOf(mark.index)
                opacity: Math.min(1, mark.near * 2)
                visible: opacity > 0
            }
        }
    }
}
