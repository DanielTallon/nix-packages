import QtQuick

// One of chiezu's sprites (PixArt.js), drawn cell by cell in the Pixel Room
// palette (Pixel.spriteColor): `cell` screen pixels a cell, hard-edged.
// Repaints only when something it shows changes.
Canvas {
    id: sprite

    property string name: "heart"
    property real cell: 3
    property bool flip: false
    // Eyes shut (asleep, or a blink).
    property bool shut: false
    // Part letter -> colour, over the sprite's own.
    property var tint: null

    readonly property var rows: Pixel.rows(name)

    implicitWidth: (rows.length ? rows[0].length : 0) * cell
    implicitHeight: rows.length * cell
    width: implicitWidth
    height: implicitHeight
    antialiasing: false
    renderStrategy: Canvas.Immediate

    onNameChanged: requestPaint()
    onCellChanged: requestPaint()
    onFlipChanged: requestPaint()
    onShutChanged: requestPaint()
    onTintChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        Pixel.paint(ctx, sprite.name, 0, 0, sprite.cell, sprite.flip, sprite.shut, sprite.tint);
    }
}
