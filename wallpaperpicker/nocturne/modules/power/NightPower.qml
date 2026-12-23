pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.modules.lock.themes.nocturne

// The nocturnes' power menu: the desktop gives way to the theme's place and
// five of its marks, out until pointed at: Vesper's candles on the window
// sill, Moonwake's moons on their way across the sky, waxing and waning,
// Theorem's figures at the corners of a pentagon, Briar's roses in an arch. Choosing one to leave by
// puts out the rest, then everything, and that one last of all.
PowerScene {
    id: scene

    property string kind: "vesper"
    readonly property var pal: Night.of(kind)

    introMs: 1000
    outroMs: 420
    riteMs: 2400
    quickMs: 300
    ambient: true

    readonly property real k: ease(intro, 0, 0.75)
    readonly property real leaving: quickChosen ? 0 : rite
    readonly property bool five: kind === "theorem"
    // Middle of each mark, its size, and how tall or full it is.
    readonly property real markSize: (kind === "vesper" ? 200 : kind === "moonwake" ? 136 : 128) * sc
    readonly property real ringY: height * 0.45
    readonly property real ringR: 330 * sc
    readonly property var values: kind === "vesper" ? [0.55, 0.8, 1, 0.7, 0.45] : kind === "moonwake" ? [0.2, 0.55, 1, 0.55, 0.2] : [1, 1, 1, 1, 1]

    function at(i) {
        if (five) {
            const a = (i * 72 - 90) * Math.PI / 180;
            return Qt.point(width / 2 + Math.cos(a) * ringR * 1.15, ringY + Math.sin(a) * ringR);
        }
        const x = width / 2 + (i - 2) * (kind === "vesper" ? 220 : 270) * sc;
        return Qt.point(x, kind === "vesper" ? height * 0.87 - markSize * 0.46 : height * (0.24 + 0.045 * (i - 2) * (i - 2)));
    }

    MultiEffect {
        anchors.fill: parent
        visible: scene.menu.hasWorld
        source: scene.menu.world
        blurEnabled: true
        blur: scene.k
        blurMax: 48
        opacity: 1 - scene.ease(scene.intro, 0.4, 0.95)
    }

    NightScene {
        anchors.fill: parent
        kind: scene.kind
        time: scene.menu.time
        opacity: scene.k
        boot: scene.seg(scene.intro, 0.1, 1)
        light: scene.current >= 0 ? 1 : 0.35
        Behavior on light { NumberAnimation { duration: 400 } }
    }

    // Theorem: a line to each corner, bright to the one pointed at.
    Repeater {
        model: scene.five ? 5 : 0

        Shape {
            id: spoke
            required property int index
            readonly property point from: scene.at(index)
            readonly property point to: scene.at((index + 1) % 5)
            readonly property point mid: Qt.point(scene.width / 2, scene.ringY)
            readonly property bool lit: scene.current === index
            anchors.fill: parent
            opacity: scene.seg(scene.intro, 0.3 + 0.08 * index, 0.8 + 0.04 * index) * (1 - scene.ease(scene.leaving, 0, 0.3))
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Night.alpha(Night.accent(scene.kind), 0.55)
                strokeWidth: 1.5 * scene.sc
                fillColor: "transparent"
                startX: spoke.from.x
                startY: spoke.from.y
                PathLine { x: spoke.to.x; y: spoke.to.y }
            }
            ShapePath {
                strokeColor: Night.alpha(scene.pal.light, spoke.lit ? 0.95 : 0.16)
                strokeWidth: (spoke.lit ? 2.5 : 1.2) * scene.sc
                fillColor: "transparent"
                startX: spoke.from.x
                startY: spoke.from.y
                PathLine { x: spoke.from.x + (spoke.mid.x - spoke.from.x) * 0.56; y: spoke.from.y + (spoke.mid.y - spoke.from.y) * 0.56 }
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: (scene.five ? scene.ringY : scene.height * (scene.kind === "vesper" ? 0.3 : 0.62)) - height / 2
        spacing: 4 * scene.sc
        opacity: scene.seg(scene.intro, 0.5, 1) * (1 - scene.ease(scene.leaving, 0, 0.3))

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(scene.menu.now, "h:mm ap")
            font.family: scene.pal.display
            font.pixelSize: (scene.five ? 48 : 64) * scene.sc
            color: scene.pal.pale
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: Night.watch(scene.kind, scene.menu.now) + (scene.five ? "\n" : "  ·  ") + "up " + scene.uptimeText(scene.menu.uptime)
            font.family: scene.pal.book
            font.italic: true
            font.pixelSize: 21 * scene.sc
            color: Night.alpha(scene.pal.pale, 0.82)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: scene.ease(scene.leaving, 0.3, 0.8)
    }

    Repeater {
        model: scene.actions

        Item {
            id: item

            required property var modelData
            required property int index
            readonly property bool lit: scene.current === index
            readonly property point mid: scene.at(index)
            readonly property real up: scene.seg(scene.intro, 0.12 + 0.06 * index, 0.7 + 0.06 * index)
            readonly property real gone: scene.quickChosen || scene.chosen < 0 ? 0
                : scene.chosen === index ? scene.ease(scene.rite, 0.75, 0.98) : scene.ease(scene.rite, 0, 0.3)
            property real on: lit ? 1 : 0
            Behavior on on { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            width: scene.markSize
            height: scene.markSize + 56 * scene.sc
            x: mid.x - width / 2
            y: mid.y - scene.markSize / 2 + (1 - up) * 40 * scene.sc
            opacity: up * (1 - gone)

            NightMark {
                kind: scene.kind
                size: scene.markSize
                lit: item.on
                value: scene.values[item.index]
                waxing: item.index < 3
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: scene.markSize + 10 * scene.sc
                text: item.modelData.label
                font.family: scene.pal.display
                font.pixelSize: 26 * scene.sc
                font.underline: item.lit
                color: Night.alpha(scene.pal.pale, 0.68 + 0.32 * item.on)
                opacity: 1 - scene.ease(scene.leaving, 0, 0.3)
            }

            PowerHit {
                anchors.fill: parent
                anchors.margins: -10 * scene.sc
                menu: scene.menu
                index: item.index
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.height * 0.44
        visible: scene.chosen >= 0 && !scene.quickChosen
        opacity: scene.seg(scene.rite, 0.45, 0.7)
        text: scene.pal.partings[scene.chosenId] ?? ""
        font.family: scene.pal.book
        font.italic: true
        font.pixelSize: 34 * scene.sc
        color: scene.pal.pale
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.height - 44 * scene.sc
        opacity: scene.seg(scene.intro, 0.7, 1) * 0.65 * (1 - scene.aside)
        text: "Esc to stay"
        font.family: scene.pal.book
        font.pixelSize: 17 * scene.sc
        color: scene.pal.pale
    }
}
