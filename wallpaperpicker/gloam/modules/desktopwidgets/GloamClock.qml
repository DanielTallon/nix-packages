import QtQuick
import QtQuick.Effects
import qs.modules.lock.themes.gloam

// Gloam's clock: the time beside a lamp, the day, and twelve seeds on a
// stem, one lit for each hour gone since noon or midnight.
Item {
    id: root

    property date now: new Date()
    readonly property int hour: now.getHours() % 12 || 12

    implicitWidth: row.implicitWidth + 32
    implicitHeight: row.implicitHeight + 24

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Gloam.night
        shadowOpacity: 0.9
        shadowBlur: 0.8
        blurMax: 24
        shadowVerticalOffset: 1
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 24

        GloamPod {
            size: 40
            thread: 44
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Row {
                spacing: 9

                Text {
                    id: time
                    text: Qt.formatTime(root.now, "h:mm ap").split(" ")[0]
                    font.family: Gloam.display
                    font.pixelSize: 66
                    color: Gloam.pale
                }

                Text {
                    anchors.baseline: time.baseline
                    text: Qt.formatTime(root.now, "ap")
                    font.family: Gloam.display
                    font.pixelSize: 20
                    color: Gloam.lamp
                }
            }

            Item {
                width: 252
                height: 12

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Gloam.alpha(Gloam.pale, 0.4)
                }

                Repeater {
                    model: 12

                    Rectangle {
                        required property int index
                        readonly property bool on: index < root.hour
                        width: on ? 9 : 5
                        height: width
                        radius: width / 2
                        x: 6 + index * 21.8 - width / 2
                        y: (parent.height - height) / 2
                        color: on ? Gloam.lamp : Gloam.husk
                    }
                }
            }

            Text {
                text: Qt.formatDate(root.now, "dddd, MMMM d")
                font.family: Gloam.book
                font.pixelSize: 20
                color: Gloam.pale
            }

            Text {
                text: Gloam.watch(root.now)
                font.family: Gloam.book
                font.italic: true
                font.pixelSize: 16
                color: Gloam.alpha(Gloam.pale, 0.75)
            }
        }
    }
}
