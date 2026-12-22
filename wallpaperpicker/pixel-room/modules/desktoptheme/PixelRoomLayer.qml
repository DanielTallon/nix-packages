pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.modules.desktoptheme
import qs.modules.lock
import qs.modules.lock.themes.pixelroom
import qs.services as Services

// Pixel Room desktop theme, over the wallpaper: the edges sink into the
// room's plum in big dithered pixels with a few sparkles caught in them
// (desktop_pixelroom shader), and bottom right a little shelf: a nameplate
// for your room with a bunny peeking over it, a flower and a heart beside
// it, the day, and how far along you are in the room (the lock level).
// Static once drawn: the dither grows in from the corners as it switches
// on and the shelf pops up after. See ThemeLayer. The look is after
// chiezu's chiezus-rice, and its sprites are chiezu's (PixArt.js).
Item {
    id: root

    property real boot: 1
    property date now: new Date()
    property real pxScale: 1

    // Cells stay chunky in a small preview too.
    readonly property real cell: Math.max(2, Math.round(4 / Math.max(root.pxScale, 0.5)))
    readonly property int level: Services.LockStats.level
    readonly property int floorXp: Services.LockStats.xpForLevel(level)
    readonly property int ceilXp: Services.LockStats.xpForLevel(level + 1)
    readonly property real progress: Math.max(0, Math.min(1, (Services.LockStats.xp - floorXp) / Math.max(1, ceilXp - floorXp)))

    ShaderEffect {
        anchors.fill: parent

        property real itemWidth: width
        property real itemHeight: height
        property real boot: LockTheme.seg(root.boot, 0, 0.8)
        property real cellPx: Math.max(3, 6 * Math.min(1.5, 1 / root.pxScale))
        property color plum: Pixel.crust
        property color pink: Pixel.pink
        property color butter: Pixel.butter

        fragmentShader: Qt.resolvedUrl("../../shaders/desktop_pixelroom.frag.qsb")
    }

    // The shelf, bottom right.
    Item {
        id: shelf
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 44 + Services.BarLayout.reserveRight
        anchors.bottomMargin: 40 + Services.BarLayout.reserveBottom
        width: plate.width + flower.width + 10
        height: plate.height + bunny.height * 0.62
        opacity: LockTheme.seg(root.boot, 0.45, 0.8)
        transform: Translate {
            y: (1 - LockTheme.seg(root.boot, 0.45, 1)) * 18
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Pixel.crust
            shadowOpacity: 0.85
            shadowBlur: 0
            shadowHorizontalOffset: 4
            shadowVerticalOffset: 4
        }

        // A flower in a pot, and a heart floating over it.
        Column {
            id: flower
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 4

            PixSprite {
                name: "heart"
                cell: root.cell
                anchors.horizontalCenter: parent.horizontalCenter
            }

            PixSprite {
                name: "flower"
                cell: root.cell
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.cell * 7
                height: root.cell * 5
                color: Pixel.peach
                border.width: root.cell
                border.color: Pixel.crust
            }
        }

        // The bunny peeking over the plate's top edge.
        PixSprite {
            id: bunny
            name: "bunny"
            cell: root.cell
            x: plate.x + plate.width - width - 24
            y: 0
            z: -1
        }

        PxFrame {
            id: plate
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: tag.implicitWidth + 44
            height: tag.implicitHeight + 32
            radius: 12
            lineWidth: 3
            fill: Pixel.base
            fill2: Pixel.mantle
            line: Pixel.pink

            Column {
                id: tag
                anchors.centerIn: parent
                spacing: 5

                Text {
                    text: "♡ " + (Quickshell.env("USER") || "my") + "'s room ♡"
                    font.family: Pixel.font
                    font.pixelSize: 19
                    font.weight: Font.Bold
                    color: Pixel.text
                }

                Text {
                    text: Qt.formatDate(root.now, "dddd d MMMM").toLowerCase() + "  ·  " + Pixel.moment(root.now)
                    font.family: Pixel.font
                    font.pixelSize: 13
                    color: Pixel.soft
                }

                Row {
                    spacing: 8

                    // How far along: chunky cells, lit ones bright and empty
                    // ones dark, so it reads without the pink.
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Repeater {
                            model: 12

                            Rectangle {
                                required property int index
                                width: 8
                                height: 8
                                color: index < Math.round(root.progress * 12) ? Pixel.pink : Pixel.surface1
                                border.width: index < Math.round(root.progress * 12) ? 0 : 1
                                border.color: Pixel.surface2
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "lv " + root.level + " · " + Pixel.rank(root.level)
                        font.family: Pixel.font
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Pixel.butter
                    }
                }
            }
        }
    }
}
