import QtQuick
import QtQuick.Effects
import qs.modules.lock.themes.nocturne

// The nocturnes' clock: the theme's mark beside the time (Vesper's candle
// burns down over the hour, Moonwake's moon is tonight's, Theorem's figure
// has a line for each hour), the day, and a line about it.
Item {
    id: root

    property string kind: "vesper"
    property date now: new Date()
    readonly property var pal: Night.of(kind)

    implicitWidth: row.implicitWidth + 60
    implicitHeight: row.implicitHeight + 50

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: root.pal.night
        shadowOpacity: 1
        shadowBlur: 0.8
        blurMax: 26
        shadowVerticalOffset: 1
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 26

        NightMark {
            anchors.verticalCenter: parent.verticalCenter
            kind: root.kind
            size: 118
            value: Night.clockValue(root.kind, root.now)
            waxing: Night.moon(root.now).waxing
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Row {
                spacing: 9

                Text {
                    id: time
                    text: Qt.formatTime(root.now, "h:mm ap").split(" ")[0]
                    font.family: root.pal.display
                    font.pixelSize: 66
                    color: root.pal.pale
                }

                Text {
                    anchors.baseline: time.baseline
                    text: Qt.formatTime(root.now, "ap")
                    font.family: root.pal.display
                    font.pixelSize: 20
                    color: root.pal.light
                }
            }

            Text {
                text: Qt.formatDate(root.now, "dddd, MMMM d")
                font.family: root.pal.book
                font.pixelSize: 21
                color: root.pal.pale
            }

            Text {
                text: Night.watch(root.kind, root.now)
                font.family: root.pal.book
                font.italic: true
                font.pixelSize: 17
                color: Night.alpha(root.pal.pale, 0.82)
            }
        }
    }
}
