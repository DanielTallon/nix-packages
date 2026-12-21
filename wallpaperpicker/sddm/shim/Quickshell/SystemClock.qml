import QtQuick

// Quickshell's SystemClock: the time, updated at the chosen precision.
QtObject {
    id: clock

    enum Precision {
        Hours,
        Minutes,
        Seconds
    }

    property bool enabled: true
    property int precision: SystemClock.Seconds
    property date date: new Date()
    readonly property int hours: date.getHours()
    readonly property int minutes: date.getMinutes()
    readonly property int seconds: date.getSeconds()

    property Timer _timer: Timer {
        running: clock.enabled
        repeat: true
        triggeredOnStart: true
        interval: clock.precision === SystemClock.Seconds ? 1000 : clock.precision === SystemClock.Minutes ? 15000 : 60000
        onTriggered: clock.date = new Date()
    }
}
