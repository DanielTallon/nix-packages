import QtQuick

// A panel with corners cut in pixel steps, its fill shading from `fill` at
// the top to `fill2` at the foot, inside a `line` of `lineWidth` pixels
// (chiezu's pxrect shader, shaders/pxrect.frag). `radius` is how far each
// corner reaches in; `radii` sets them one by one (top left, top right,
// bottom left, bottom right).
ShaderEffect {
    id: frame

    property real radius: 12
    property vector4d radii: Qt.vector4d(radius, radius, radius, radius)
    property real lineWidth: 3
    property color fill: Pixel.base
    property color fill2: fill
    property color line: Pixel.pink

    readonly property real pxz_lineW: lineWidth
    readonly property real pxz_across: 0
    readonly property real pxz_at4: 1
    readonly property vector4d pxz_radii: radii
    readonly property vector4d pxz_at: Qt.vector4d(0, 1, 1, 1)
    readonly property color pxz_line: line
    readonly property color pxz_c0: fill
    readonly property color pxz_c1: fill2
    readonly property color pxz_c2: fill2
    readonly property color pxz_c3: fill2
    readonly property color pxz_c4: fill2
    readonly property vector2d pxz_px: Qt.vector2d(width, height)

    fragmentShader: Qt.resolvedUrl("../../../../shaders/pxrect.frag.qsb")
}
