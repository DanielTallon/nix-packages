pragma Singleton
import QtQuick
import Quickshell

// Nothing plays at the login screen: the visualizer stays flat.
Singleton {
    property bool running: false
    property int barsCount: 32
    property var values: []
}
