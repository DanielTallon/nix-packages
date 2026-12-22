pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.modules.lock.themes.pixelroom

// Pixel Room clock face: a desk clock in a pixel-cornered plum frame with a
// bunny sitting on top, the time in Maple Mono, the date, and the sky (sun
// or moon) with what the room is up to at this hour.
Item {
    id: root

    property date now: new Date()
    readonly property var hm: Qt.formatDateTime(now, "h:mm AP").split(" ")

    implicitWidth: body.width
    implicitHeight: body.height

    Item {
        id: body
        width: frame.width
        height: frame.height + bunny.height - 12

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Pixel.crust
            shadowOpacity: 0.85
            shadowBlur: 0
            shadowHorizontalOffset: 4
            shadowVerticalOffset: 4
        }

        PixSprite {
            id: bunny
            name: "bunny"
            cell: 4
            x: frame.width - width - 26
            y: 0
        }

        PxFrame {
            id: frame
            y: bunny.height - 12
            width: col.implicitWidth + 56
            height: col.implicitHeight + 40
            radius: 14
            lineWidth: 3
            fill: Pixel.base
            fill2: Pixel.mantle
            line: Pixel.pink

            Column {
                id: col
                x: 28
                y: 20
                spacing: 4

                Row {
                    spacing: 10

                    Text {
                        id: time
                        text: root.hm[0]
                        font.family: Pixel.font
                        font.pixelSize: 72
                        font.weight: Font.ExtraBold
                        color: Pixel.text
                    }

                    Text {
                        anchors.baseline: time.baseline
                        text: (root.hm[1] ?? "").toLowerCase()
                        font.family: Pixel.font
                        font.pixelSize: 24
                        font.weight: Font.Bold
                        color: Pixel.pink
                    }
                }

                Text {
                    text: Qt.formatDate(root.now, "dddd · d MMMM").toLowerCase()
                    font.family: Pixel.font
                    font.pixelSize: 17
                    font.weight: Font.Medium
                    color: Pixel.soft
                }

                Item {
                    width: 1
                    height: 6
                }

                Row {
                    spacing: 10

                    PixSprite {
                        anchors.verticalCenter: parent.verticalCenter
                        name: Pixel.skySprite(root.now)
                        cell: 2
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Pixel.moment(root.now)
                        font.family: Pixel.font
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Pixel.butter
                    }
                }
            }
        }
    }
}
