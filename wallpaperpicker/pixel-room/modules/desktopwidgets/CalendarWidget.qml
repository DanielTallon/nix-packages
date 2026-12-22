pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.colors
import qs.services as Services

// Desktop calendar: this month as a grid, in the look of the desktop theme
// (WidgetFrame), the week starting on the locale's first day. Today is a
// filled block in the theme's accent with its number in bold, so it stands
// out by shape and weight as well as colour; weekends are a little dimmer.
// The arrows page through the months, and the month's name goes back to
// this one. Redrawn once a minute, so it turns over at midnight.
WidgetFrame {
    id: root

    themeId: Services.DesktopTheme.enabled ? Services.DesktopTheme.theme : ""
    desk: true
    title: WidgetStyle.word("calendar", themeId)
    seal: "暦"

    // Months away from this one.
    property int offset: 0
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    readonly property int lead: (month.getDay() - firstDay + 7) % 7
    readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
    readonly property real cellSize: 34
    readonly property string numFont: root.st.frame === "glass" ? root.st.display : root.st.mono
    // Text on today's block: dark on a light accent, light on a dark one.
    readonly property color onAccent: root.accent.hslLightness > 0.55 ? "#1b1a17" : "#f6f1e7"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Item {
        width: root.cellSize * 7
        height: monthName.implicitHeight

        Text {
            id: monthName
            text: WidgetStyle.label(Qt.locale().standaloneMonthName(root.month.getMonth()) + " " + root.month.getFullYear(), root.st)
            font.family: root.st.display || root.st.font
            font.pixelSize: root.st.frame === "bare" ? 20 : 17
            font.weight: root.st.frame === "bare" ? Font.Light : Font.DemiBold
            font.capitalization: WidgetStyle.caps(root.st)
            color: root.ink

            MouseArea {
                anchors.fill: parent
                cursorShape: root.offset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.offset = 0
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: [-1, 1]

                Text {
                    id: arrow
                    required property int modelData
                    text: modelData < 0 ? "‹" : "›"
                    font.family: root.numFont
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    width: 22
                    horizontalAlignment: Text.AlignHCenter
                    color: hover.containsMouse ? root.accent : Colors.withAlpha(root.ink, 0.55)

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.offset += arrow.modelData
                    }
                }
            }
        }
    }

    // The days of the week.
    Row {
        Repeater {
            model: 7

            Text {
                required property int index
                readonly property int day: (root.firstDay + index) % 7
                width: root.cellSize
                horizontalAlignment: Text.AlignHCenter
                text: WidgetStyle.label(Qt.locale().dayName(day, Locale.NarrowFormat), root.st)
                font.family: root.st.ui ?? root.st.font
                font.pixelSize: 11
                font.weight: Font.Bold
                font.capitalization: WidgetStyle.caps(root.st)
                color: WidgetStyle.labelColor(root.themeId)
                opacity: day === 0 || day === 6 ? 0.65 : 1
            }
        }
    }

    Grid {
        columns: 7

        Repeater {
            model: root.lead + root.days

            Item {
                id: cell
                required property int index
                readonly property int date: index - root.lead + 1
                readonly property int weekday: (root.firstDay + index) % 7
                readonly property bool isToday: root.offset === 0 && date === root.today.getDate()
                width: root.cellSize
                height: root.cellSize - 6
                // Not `visible`: a Grid closes up round hidden items.
                opacity: date >= 1 ? 1 : 0

                Rectangle {
                    anchors.centerIn: parent
                    width: root.cellSize - 6
                    height: root.cellSize - 8
                    visible: cell.isToday
                    radius: Services.DesktopTheme.squareShapes.includes(Services.DesktopTheme.lookFor(root.themeId).shape) ? 0 : 6
                    color: root.accent
                }

                Text {
                    anchors.centerIn: parent
                    text: cell.date
                    font.family: root.numFont
                    font.pixelSize: 14
                    font.weight: cell.isToday ? Font.Black : Font.Normal
                    color: cell.isToday ? root.onAccent : root.ink
                    opacity: cell.isToday ? 1 : cell.weekday === 0 || cell.weekday === 6 ? 0.6 : 0.9
                }
            }
        }
    }
}
