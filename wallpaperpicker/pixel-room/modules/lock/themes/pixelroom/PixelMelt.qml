import QtQuick

// The desktop melting away in pixel columns (chiezu's melt shader,
// shaders/melt.frag): `source` (a texture provider: an Image, a captured
// screen) slides down column by column as `t` runs 0 → 1, each column with
// a candy-pink edge on top; run `t` back to put it together again. At 0 it's
// the source as it is, at 1 nothing.
ShaderEffect {
    id: melt

    property var source: null
    property real t: 0
    property real cols: Math.max(24, Math.round(width / 22))
    property real rim: 0.012
    property color rimCol: Pixel.pink

    readonly property var shot: source

    visible: source !== null && t < 1
    fragmentShader: Qt.resolvedUrl("../../../../shaders/melt.frag.qsb")
}
