import QtQuick

// Quickshell's Process, inert: the login screen runs no programs.
QtObject {
    default property list<QtObject> data
    property var command: []
    property var environment: ({})
    property bool clearEnvironment: false
    property string workingDirectory: ""
    property bool running: false
    property QtObject stdout: null
    property QtObject stderr: null
    property bool stdinEnabled: false
    readonly property int processId: 0

    signal started
    signal exited(int exitCode, int exitStatus)

    function startDetached() {}
    function write(data) {}
}
