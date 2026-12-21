pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.modules.lock
import qs.colors
import qs.services as Services

// SDDM login theme: the wallpaper picker's lock screen, signing in instead
// of unlocking. The theme is the one the desktop's lock would use (the
// desktop theme's matching lock, else the lock screen's active one), and it
// opens on the current wallpaper. Both, with the matugen colors and the lock
// stats, come from the login folder the Home Manager module keeps in sync.
//
// SDDM's context: sddm (login, powerOff, reboot, suspend; loginSucceeded,
// loginFailed), userModel.lastUser, sessionModel, keyboard.capsLock.
Rectangle {
    id: root

    color: "black"
    width: 1920
    height: 1080

    // Who signs in: the last user SDDM signed in. A fresh install has none,
    // and logging in a nameless user fails whatever the password, so then
    // the user the NixOS module names, else the first one SDDM lists.
    readonly property string defaultUser: "@defaultUser@"
    readonly property string user: userModel.lastUser || defaultUser || firstUser()

    function firstUser() {
        if (userModel.count < 1)
            return "";
        // UserModel's NameRole is Qt.UserRole + 1.
        return userModel.data(userModel.index(0, 0), Qt.UserRole + 1) ?? "";
    }
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property bool settingsReady: Services.LockScreen.ready && Services.DesktopTheme.ready
    property bool started: false
    property string themeId: ""
    readonly property alias lockContext: ctx

    function start() {
        if (started)
            return;
        const wanted = Services.DesktopTheme.lockTheme;
        themeId = wanted && Services.LockScreen.has(wanted) ? wanted : Services.LockScreen.current;
        ctx.configure(Services.LockScreen.theme(themeId));
        ctx.begin();
        started = true;
    }

    Component.onCompleted: Quickshell.userName = root.user
    onUserChanged: Quickshell.userName = root.user
    onSettingsReadyChanged: if (settingsReady) start()

    // Don't wait on a missing or unreadable login folder.
    Timer {
        interval: 600
        running: true
        onTriggered: root.start()
    }

    LockContext {
        id: ctx
        capsLock: keyboard.capsLock
        onLoginRequested: password => sddm.login(root.user, password, root.session)
        onPowerRequested: action => {
            if (action === "poweroff")
                sddm.powerOff();
            else if (action === "reboot")
                sddm.reboot();
            else if (action === "suspend")
                sddm.suspend();
        }
    }

    Connections {
        target: sddm
        function onLoginSucceeded() {
            ctx.loginSucceeded();
        }
        function onLoginFailed() {
            ctx.loginFailed();
        }
    }

    // Made once the theme is known, so the default theme never flashes.
    Loader {
        anchors.fill: parent
        active: root.started
        focus: true
        sourceComponent: ThemeHost {
            ctx: ctx
            themeId: root.themeId
            shot: "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper"
            shown: true
        }
    }

    // ── Session chooser ─────────────────────────────────────────────
    // The lock themes have none, and Niri or Plasma is picked here.
    // Click, or F10, steps through the sessions.
    function nextSession(step) {
        const n = sessionModel.rowCount();
        if (n > 0)
            session = (session + step + n) % n;
    }

    readonly property string sessionName: {
        const i = sessionModel.index(session, 0);
        return sessionModel.data(i, Qt.UserRole + 4) ?? "";
    }

    Shortcut {
        sequence: "F10"
        onActivated: root.nextSession(1)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 24
        visible: root.started && sessionModel.rowCount() > 1
        width: label.implicitWidth + 28
        height: label.implicitHeight + 14
        radius: height / 2
        color: LockTheme.panel
        border.color: LockTheme.line
        opacity: area.containsMouse ? 1 : 0.7

        Text {
            id: label
            anchors.centerIn: parent
            text: "Session: " + root.sessionName + "  (F10)"
            color: LockTheme.ink
            font.family: LockTheme.mono
            font.pixelSize: 14
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.nextSession(1)
        }
    }
}
