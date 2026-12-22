import QtQuick
import Quickshell

// The room behind Pixel Room's lock and power menu: the wallpaper in big
// pixels, sunk under a plum veil, its edges dithered into the dark as on
// the desktop (desktop_pixelroom shader). `cell` is the size of one of the
// wallpaper's pixels.
Item {
    id: room

    property real cell: 12
    property real dim: 0.55
    property url source: "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Pixel.base }
            GradientStop { position: 1; color: Pixel.crust }
        }
    }

    // Loaded tiny and drawn without smoothing: each of its pixels a block.
    Image {
        anchors.fill: parent
        source: room.source
        sourceSize: Qt.size(Math.max(1, Math.round(room.width / room.cell)), Math.max(1, Math.round(room.height / room.cell)))
        fillMode: Image.PreserveAspectCrop
        smooth: false
        asynchronous: true
        cache: false
    }

    Rectangle {
        anchors.fill: parent
        color: Pixel.crust
        opacity: room.dim
    }

    ShaderEffect {
        anchors.fill: parent

        property real itemWidth: width
        property real itemHeight: height
        property real boot: 1
        property real cellPx: Math.max(4, room.cell * 0.6)
        property color plum: Pixel.crust
        property color pink: Pixel.pink
        property color butter: Pixel.butter

        fragmentShader: Qt.resolvedUrl("../../../../shaders/desktop_pixelroom.frag.qsb")
    }
}
