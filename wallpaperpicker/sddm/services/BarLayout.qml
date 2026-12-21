pragma Singleton
import QtQuick
import Quickshell

// No bar at the login screen, so nothing to keep clear of.
Singleton {
    readonly property int reserveTop: 0
    readonly property int reserveBottom: 0
    readonly property int reserveLeft: 0
    readonly property int reserveRight: 0
    readonly property string edge: "top"
    readonly property bool vertical: false
    readonly property bool atBottom: false
    readonly property bool atLeft: false
    readonly property bool shown: false
    readonly property int clearTop: 0
    readonly property int clearBottom: 0
    readonly property int clearLeft: 0
    readonly property int clearRight: 0
}
