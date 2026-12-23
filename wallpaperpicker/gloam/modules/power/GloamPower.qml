pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.modules.lock.themes.gloam

// Gloam: the desktop sinks into the grotto and five lamps come down on
// their threads, dark until pointed at. Choosing one to leave by puts out
// the rest, then the grotto, and that lamp last of all.
PowerScene {
    id: scene

    introMs: 1000
    outroMs: 420
    riteMs: 2400
    quickMs: 300
    ambient: true

    readonly property var partings: ({
        logout: "Go gently",
        reboot: "The lamps will be lit again",
        poweroff: "Rest now"
    })
    readonly property var threads: [250, 330, 380, 330, 250]
    readonly property real k: ease(intro, 0, 0.75)
    readonly property real leaving: quickChosen ? 0 : rite

    MultiEffect {
        anchors.fill: parent
        visible: scene.menu.hasWorld
        source: scene.menu.world
        blurEnabled: true
        blur: scene.k
        blurMax: 48
        opacity: 1 - scene.ease(scene.intro, 0.4, 0.95)
    }

    GloamScene {
        anchors.fill: parent
        time: scene.menu.time
        opacity: scene.k
        boot: scene.seg(scene.intro, 0.1, 1)
        light: scene.current >= 0 ? 1 : 0.35
        Behavior on light { NumberAnimation { duration: 400 } }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.height * 0.68
        spacing: 4 * scene.sc
        opacity: scene.seg(scene.intro, 0.5, 1) * (1 - scene.ease(scene.leaving, 0, 0.3))

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(scene.menu.now, "h:mm ap")
            font.family: Gloam.display
            font.pixelSize: 58 * scene.sc
            color: Gloam.pale
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Gloam.watch(scene.menu.now) + "  ·  up " + scene.uptimeText(scene.menu.uptime)
            font.family: Gloam.book
            font.italic: true
            font.pixelSize: 21 * scene.sc
            color: Gloam.alpha(Gloam.pale, 0.75)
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
            id: lamp

            required property var modelData
            required property int index
            readonly property bool lit: scene.current === index
            readonly property real down: scene.seg(scene.intro, 0.12 + 0.06 * index, 0.7 + 0.06 * index)
            readonly property real gone: scene.quickChosen || scene.chosen < 0 ? 0
                : scene.chosen === index ? scene.ease(scene.rite, 0.75, 0.98) : scene.ease(scene.rite, 0, 0.3)
            property real on: lit ? 1 : 0
            Behavior on on { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            width: 170 * scene.sc
            height: pod.height + 70 * scene.sc
            x: scene.width / 2 + (index - 2) * 230 * scene.sc - width / 2
            y: -(1 - down) * height
            opacity: 1 - gone

            GloamPod {
                id: pod
                anchors.horizontalCenter: parent.horizontalCenter
                size: 66 * scene.sc
                thread: scene.threads[lamp.index] * scene.sc
                swing: 1.3 * Math.sin(scene.menu.time * 0.8 + lamp.index * 1.7)
                lit: 0.06 + 0.94 * lamp.on
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: pod.height + 20 * scene.sc
                text: lamp.modelData.label
                font.family: Gloam.display
                font.pixelSize: 26 * scene.sc
                font.underline: lamp.lit
                color: Gloam.alpha(Gloam.pale, 0.6 + 0.4 * lamp.on)
                opacity: 1 - scene.ease(scene.leaving, 0, 0.3)
            }

            PowerHit {
                anchors.fill: parent
                anchors.topMargin: pod.thread * 0.7
                menu: scene.menu
                index: lamp.index
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.height * 0.56
        visible: scene.chosen >= 0 && !scene.quickChosen
        opacity: scene.seg(scene.rite, 0.45, 0.7)
        text: scene.partings[scene.chosenId] ?? ""
        font.family: Gloam.book
        font.italic: true
        font.pixelSize: 34 * scene.sc
        color: Gloam.pale
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: scene.height - 60 * scene.sc
        opacity: scene.seg(scene.intro, 0.7, 1) * 0.6 * (1 - scene.aside)
        text: "Esc to stay"
        font.family: Gloam.book
        font.pixelSize: 17 * scene.sc
        color: Gloam.pale
    }
}
