import QtQuick

// The bunny: chiezu's face sprite with two of its ear sprites standing up
// behind it, `cell` pixels a cell. The ears can droop (asleep) or tilt.
Item {
    id: bunny

    property real cell: 3
    property bool shut: false
    // 0 up .. 1 flopped over to the sides.
    property real droop: 0

    readonly property real earRise: 8 * cell

    implicitWidth: face.width
    implicitHeight: face.height + earRise
    width: implicitWidth
    height: implicitHeight

    Repeater {
        model: [{ x: 3, side: -1 }, { x: 12, side: 1 }]

        PixSprite {
            required property var modelData
            name: "ear"
            cell: bunny.cell
            x: modelData.x * bunny.cell
            y: 0
            transformOrigin: Item.Bottom
            rotation: modelData.side * (8 + 62 * bunny.droop)
        }
    }

    PixSprite {
        id: face
        y: bunny.earRise
        name: "bunny"
        cell: bunny.cell
        shut: bunny.shut
    }
}
