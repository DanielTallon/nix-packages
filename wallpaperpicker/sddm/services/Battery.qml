pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The login screen's battery (UPower isn't reachable from the greeter):
// read from sysfs, every 30 s. No battery (a desktop) reads as 0 and not
// charging, as the picker's own service does.
Singleton {
    id: root

    property string _dir: "/sys/class/power_supply/BAT0"
    readonly property bool ready: capacityFile.text().trim() !== ""
    property real percentage: ready ? parseInt(capacityFile.text()) : 0
    readonly property string _status: statusFile.text().trim()
    property bool charging: ready && _status === "Charging"
    property bool full: percentage >= 100 || (ready && _status === "Full")

    FileView {
        id: capacityFile
        path: root._dir + "/capacity"
        printErrors: false
        onLoadFailed: if (root._dir.endsWith("BAT0")) root._dir = "/sys/class/power_supply/BAT1"
    }

    FileView {
        id: statusFile
        path: root._dir + "/status"
        printErrors: false
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.ready
        onTriggered: {
            capacityFile.reload();
            statusFile.reload();
        }
    }
}
