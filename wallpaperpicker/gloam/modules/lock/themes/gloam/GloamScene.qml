import QtQuick

// The grotto (gloam_scene shader): `cover` 0 is only what stands in front
// of the wallpaper, 1 the whole place.
ShaderEffect {
    property real itemWidth: width
    property real itemHeight: height
    property real time: 0
    property real cover: 1
    property real boot: 1
    property real foot: 0
    property real light: 0
    property color nightColor: Gloam.night
    property color mistColor: Gloam.mist
    property color fernColor: Gloam.fern
    property color lampColor: Gloam.lamp

    fragmentShader: Qt.resolvedUrl("../../../../shaders/gloam_scene.frag.qsb")
}
