pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.lock
import qs.modules.lock.themes.gloam
import qs.services as Services

// Gloam desktop theme, over the wallpaper: the edges sink into a deep blue
// dark, ferns grow up in the bottom corners with a few spores about them,
// and three seed-pod lamps hang top right, lighting one after another as it
// switches on. Still once drawn, so it costs nothing. See ThemeLayer.
Item {
    id: root

    property real boot: 1
    property date now: new Date()
    property real pxScale: 1

    GloamScene {
        anchors.fill: parent
        cover: 0
        boot: LockTheme.seg(root.boot, 0, 0.8)
        foot: Services.BarLayout.reserveBottom / Math.max(1, height)
    }

    Repeater {
        model: [
            { right: 74, thread: 96, size: 30 },
            { right: 138, thread: 48, size: 22 },
            { right: 190, thread: 128, size: 18 }
        ]

        GloamPod {
            required property var modelData
            required property int index
            readonly property real drop: LockTheme.seg(root.boot, 0.1 * index, 0.55 + 0.1 * index)

            x: root.width - modelData.right - Services.BarLayout.reserveRight - width / 2
            y: Services.BarLayout.reserveTop - (1 - drop) * height
            size: modelData.size
            thread: modelData.thread
            lit: LockTheme.seg(root.boot, 0.5 + 0.12 * index, 0.76 + 0.12 * index)
        }
    }
}
