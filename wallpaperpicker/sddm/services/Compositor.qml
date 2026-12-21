pragma Singleton
import QtQuick
import Quickshell

// The login screen runs in SDDM's own compositor, not Niri or Hyprland.
Singleton {
    readonly property bool available: false
    readonly property bool isHyprland: false
    readonly property bool isNiri: false
    readonly property bool canSetOptions: false
    readonly property bool canPictureWindows: false
    readonly property bool canRouteSwitches: false
    readonly property int focusedId: 1
    readonly property var workspaceIds: [1]
    readonly property int lastId: 1
    readonly property string focusedScreenName: ""
    readonly property var focusedScreen: null
    property var windowList: []
    property var activeWorkspaces: ({})

    function exists(id) { return id === 1; }
    function goTo(id) {}
    function windowsOn(id) { return []; }
    function occupied(id) { return false; }
    function workspaceFor(screen) { return 1; }
    function covered(screen) { return false; }
    function refresh() {}
}
