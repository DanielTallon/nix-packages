pragma Singleton
import QtQuick

// Stand-in for Quickshell's global object, for the picker's lock screen
// running as an SDDM login theme. The greeter can't read the user's home,
// so HOME and the picker's state folder point at the copy kept in the
// login folder (the Home Manager module's loginScreen sync).
QtObject {
    // Set by Main.qml from SDDM's last user.
    property string userName: ""

    readonly property string loginDir: "@loginDir@"
    readonly property string home: loginDir + "/home"
    readonly property var screens: []

    function env(name) {
        switch (name) {
        case "HOME":
            return home;
        case "WALLPAPERPICKER_STATE":
            return home + "/.config/wallpaperpicker";
        case "USER":
            return userName;
        case "XDG_RUNTIME_DIR":
            return "/tmp";
        default:
            return undefined;
        }
    }

    // The picker's tree sits next to this module, under qs/.
    function shellPath(path) {
        return Qt.resolvedUrl("../qs/" + path).toString().replace(/^file:\/\//, "");
    }

    function iconPath(name, fallback) {
        return "";
    }

    // Nothing is started from the login screen; power actions go through
    // SDDM (Main.qml).
    function execDetached(command) {
        console.warn("wallpaperpicker-sddm: not running", JSON.stringify(command));
    }
}
