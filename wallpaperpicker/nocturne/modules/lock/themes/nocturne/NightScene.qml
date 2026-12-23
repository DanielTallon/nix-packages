import QtQuick

// A nocturne's place (shaders/<kind>_scene.frag): `cover` 0 is only what
// stands in front of the wallpaper, 1 all of it.
ShaderEffect {
    property string kind: "vesper"
    readonly property var pal: Night.of(kind)
    property real itemWidth: width
    property real itemHeight: height
    property real time: 0
    property real cover: 1
    property real boot: 1
    property real foot: 0
    property real light: 0
    property color nightColor: pal.night
    property color mistColor: pal.mist
    property color accentColor: Night.accent(kind)
    property color lightColor: pal.light

    fragmentShader: Qt.resolvedUrl("../../../../shaders/" + kind + "_scene.frag.qsb")
}
