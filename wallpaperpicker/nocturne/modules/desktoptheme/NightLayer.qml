import QtQuick
import qs.modules.lock
import qs.modules.lock.themes.nocturne
import qs.services as Services

// A nocturne's desktop layer, over the wallpaper: what stands in front of
// its place (Vesper's curtains, Moonwake's pines and mist, Theorem's corner
// constructions) and its mark: a candle bottom right, tonight's moon or a
// figure with a line for each hour, top right. Still once drawn. See
// ThemeLayer.
Item {
    id: root

    property string kind: "vesper"
    property real boot: 1
    property date now: new Date()
    property real pxScale: 1
    readonly property bool low: kind === "vesper"

    NightScene {
        anchors.fill: parent
        kind: root.kind
        cover: 0
        boot: LockTheme.seg(root.boot, 0, 0.85)
        foot: Services.BarLayout.reserveBottom / Math.max(1, height)
    }

    NightMark {
        kind: root.kind
        size: root.low ? 130 : 116
        x: root.width - width - (root.low ? 150 : 78) - Services.BarLayout.reserveRight
        y: root.low ? root.height - height - 14 - Services.BarLayout.reserveBottom : 62 + Services.BarLayout.reserveTop
        lit: LockTheme.seg(root.boot, 0.45, 1)
        opacity: LockTheme.seg(root.boot, 0.2, 0.7)
        value: Night.clockValue(root.kind, root.now)
        waxing: Night.moon(root.now).waxing
    }
}
