pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.lock.themes.pixelroom

// Pixel Room's power menu: an RPG's dialog. The desktop melts away in pixel
// columns (chiezu's melt shader) into the room, the bunny stands in the
// middle, and a dialog box at the foot asks what you'll do, the five choices
// in a menu beside it with a pointer at the one you're on (shown by the
// pointer and brighter, bolder type, not by colour). Choosing to log out,
// restart or shut down, the bunny says its piece in the box, a letter at a
// time, and the room goes dark round it as it nods off. After chiezu's
// chiezus-rice (its bunny says good night when the laptop shuts down); the
// melt, the sprites and the sounds are chiezu's.
PowerScene {
    id: scene

    introMs: 900
    outroMs: 560
    riteMs: 2200
    quickMs: 320
    defaultCurrent: 0
    // No grab to melt: fade in over the live desktop instead.
    opacity: menu.hasWorld ? 1 : seg(intro, 0, 0.6)

    readonly property real px: Math.max(2, Math.round(4 * sc))
    readonly property string who: menu.userName
    // What the bunny says: asking, and once one is chosen.
    readonly property var says: ({
        lock: "be right back? i'll keep the door shut ♡",
        sleep: "nap time… sweet dreams ♡",
        logout: "see you soon, " + who + "! ♡",
        reboot: "brb! don't go anywhere ♡",
        poweroff: "good night, " + who + "…"
    })
    readonly property string question: "what will you do, " + who + "?"
    readonly property string line: chosen >= 0 ? (says[chosenId] ?? "") : question
    // Letters of `line` shown: typed out as the menu opens, and again
    // through the ceremony.
    readonly property int shownChars: chosen >= 0
        ? Math.round(line.length * lin(rite, 0, quickChosen ? 0.6 : 0.45))
        : Math.round(line.length * lin(intro, 0.45, 1))
    // The room going dark round the bunny as it nods off.
    readonly property real night: chosen >= 0 && !quickChosen ? ease(rite, 0.5, 0.95) : 0

    onCurrentChanged: if (current >= 0 && intro > 0.9) tapSound.ring()
    onChosenChanged: if (chosen >= 0) okSound.ring()
    Component.onCompleted: openSound.ring()

    PixSound { id: openSound; name: "open" }
    PixSound { id: tapSound; name: "tick" }
    PixSound { id: okSound; name: "ok" }

    // ── The room, under the desktop ──────────────────────────────────────
    PixelBackdrop {
        anchors.fill: parent
        cell: Math.max(6, Math.round(14 * scene.sc))
        source: scene.menu.wallpaper
    }

    // ── The bunny ────────────────────────────────────────────────────────
    Item {
        id: stage
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.3
        width: bunny.width
        height: bunny.height
        opacity: scene.seg(scene.intro, 0.4, 0.9)
        transform: Translate { y: (1 - scene.seg(scene.intro, 0.4, 1)) * 30 * scene.sc }

        PixBunny {
            id: bunny
            cell: scene.px * 2.5
            // Asleep by the end of the ceremony, ears flopped.
            shut: scene.night > 0.6
            droop: scene.night
        }

        // z's as it nods off.
        Repeater {
            model: 3

            Text {
                required property int index
                x: bunny.width + (10 + index * 22) * scene.sc
                y: bunny.earRise - (index * 26) * scene.sc - scene.night * 20 * scene.sc
                opacity: scene.seg(scene.night, 0.3 + index * 0.2, 0.6 + index * 0.2)
                text: "z"
                font.family: Pixel.font
                font.pixelSize: (22 + index * 8) * scene.sc
                font.weight: Font.ExtraBold
                color: Pixel.butter
            }
        }
    }

    // ── The night falling, with the bunny left in a pool of light ────────
    Rectangle {
        anchors.fill: parent
        color: Pixel.crust
        opacity: scene.night * 0.85
        z: 1
    }

    // ── The dialog, and the menu beside it ───────────────────────────────
    Item {
        id: dialog
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.62 + (1 - scene.seg(scene.intro, 0.3, 0.85)) * 60 * scene.sc
        width: talk.width + 24 * scene.sc + choices.width
        height: Math.max(talk.height, choices.height)
        opacity: scene.seg(scene.intro, 0.3, 0.8)

        Item {
            id: talk
            width: 760 * scene.sc
            height: 190 * scene.sc

            PxFrame {
                x: scene.px
                y: scene.px
                width: parent.width
                height: parent.height
                radius: 16 * scene.sc
                lineWidth: 0
                fill: Pixel.alpha(Pixel.crust, 0.85)
            }

            PxFrame {
                anchors.fill: parent
                radius: 16 * scene.sc
                lineWidth: Math.max(2, Math.round(4 * scene.sc))
                fill: Pixel.alpha(Pixel.base, 0.96)
                fill2: Pixel.alpha(Pixel.mantle, 0.96)
                line: Pixel.pink
            }

            PxFrame {
                x: 32 * scene.sc
                y: -height / 2
                width: tag.implicitWidth + 28 * scene.sc
                height: tag.implicitHeight + 10 * scene.sc
                radius: 6 * scene.sc
                lineWidth: Math.max(2, Math.round(3 * scene.sc))
                fill: Pixel.pink
                line: Pixel.crust

                Text {
                    id: tag
                    anchors.centerIn: parent
                    text: "bunny"
                    font.family: Pixel.font
                    font.pixelSize: 17 * scene.sc
                    font.weight: Font.Bold
                    color: Pixel.crust
                }
            }

            Text {
                x: 36 * scene.sc
                y: 40 * scene.sc
                width: parent.width - 72 * scene.sc
                wrapMode: Text.WordWrap
                text: scene.line.slice(0, scene.shownChars)
                font.family: Pixel.font
                font.pixelSize: 30 * scene.sc
                font.weight: Font.Bold
                lineHeight: 1.2
                color: Pixel.text
            }

            // The "more" arrow, bobbing once it's all said.
            PixSprite {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 22 * scene.sc
                name: "darr"
                cell: scene.px
                visible: scene.shownChars >= scene.line.length && scene.chosen < 0
                tint: ({ a: Pixel.pink })
            }

            Text {
                x: 36 * scene.sc
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 20 * scene.sc
                visible: scene.chosen < 0
                text: "up " + scene.uptimeText(scene.menu.uptime) + "  ·  " + Qt.formatDate(scene.menu.now, "dddd d MMMM").toLowerCase()
                font.family: Pixel.font
                font.pixelSize: 14 * scene.sc
                color: Pixel.dim
            }
        }

        Item {
            id: choices
            x: talk.width + 24 * scene.sc
            width: 270 * scene.sc
            height: list.height + 44 * scene.sc
            opacity: 1 - scene.aside * (scene.quickChosen ? 0 : 1)

            PxFrame {
                x: scene.px
                y: scene.px
                width: parent.width
                height: parent.height
                radius: 16 * scene.sc
                lineWidth: 0
                fill: Pixel.alpha(Pixel.crust, 0.85)
            }

            PxFrame {
                anchors.fill: parent
                radius: 16 * scene.sc
                lineWidth: Math.max(2, Math.round(4 * scene.sc))
                fill: Pixel.alpha(Pixel.base, 0.96)
                fill2: Pixel.alpha(Pixel.mantle, 0.96)
                line: Pixel.pink
            }

            Column {
                id: list
                x: 20 * scene.sc
                y: 22 * scene.sc

                Repeater {
                    model: scene.actions.length

                    Item {
                        id: row
                        required property int index
                        readonly property var act: scene.actions[index]
                        readonly property bool lit: scene.current === index || scene.chosen === index
                        width: choices.width - 40 * scene.sc
                        height: 40 * scene.sc

                        // The pointer: there or not, and it nudges forward.
                        PixSprite {
                            anchors.verticalCenter: parent.verticalCenter
                            x: row.lit && scene.chosen === row.index ? 4 * scene.sc : 0
                            name: "rarr"
                            cell: scene.px
                            visible: row.lit
                            tint: ({ a: Pixel.pink })
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 42 * scene.sc
                            text: row.act.label.toLowerCase()
                            font.family: Pixel.font
                            font.pixelSize: 22 * scene.sc
                            font.weight: row.lit ? Font.ExtraBold : Font.Normal
                            color: row.lit ? Pixel.text : Pixel.dim
                        }

                        PowerHit {
                            anchors.fill: parent
                            menu: scene.menu
                            index: row.index
                        }
                    }
                }
            }
        }
    }

    Text {
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28 * scene.sc
        opacity: scene.seg(scene.intro, 0.6, 1) * 0.8 * (1 - scene.aside)
        text: "↑↓ choose  ·  enter ok  ·  esc back"
        font.family: Pixel.font
        font.pixelSize: 14 * scene.sc
        color: Pixel.soft
    }

    // ── The desktop, melting away over all of it ─────────────────────────
    PixelMelt {
        z: 3
        anchors.fill: parent
        source: scene.menu.hasWorld ? scene.menu.world : null
        t: scene.intro
    }

}
