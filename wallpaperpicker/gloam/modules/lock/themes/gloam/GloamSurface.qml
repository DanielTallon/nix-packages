pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.modules.desktoptheme
import qs.modules.lock
import qs.services as Services

// "Lamplighter", Gloam's lock: the desktop sinks into the grotto. Each
// character lights a seed on the stem under the great lamp, which brightens
// as you go; the small lamps top left are the tries you have left, and a
// wrong password puts one out.
//
// Theme contract (see ThemeHost): ctx, shot, shown, still, minScale.
Item {
    id: root

    required property LockContext ctx
    property url shot
    property bool shown: true
    property bool still: false
    property real minScale: 0.7

    readonly property real sc: Math.max(minScale, Math.min(2, Math.min(width / 1920, height / 1080)))
    readonly property bool granted: ctx.phase === "granted" || ctx.phase === "exiting"
    readonly property bool verifying: ctx.phase === "verifying"

    property real reveal: 0
    property real uiIn: 0
    property real swing: 0
    property bool _started: false

    function startIntro() {
        if (_started)
            return;
        _started = true;
        fallback.stop();
        intro.start();
    }

    onShownChanged: if (shown && !still) startIntro()
    Component.onCompleted: {
        if (still) {
            reveal = 1;
            uiIn = 1;
        } else if (shown) {
            startIntro();
        } else {
            fallback.start();
        }
    }

    Timer {
        id: fallback
        interval: 500
        onTriggered: root.startIntro()
    }

    Connections {
        target: root.ctx

        function onPhaseChanged() {
            if (root.ctx.phase === "exiting") {
                intro.stop();
                outro.start();
            }
        }

        function onDenied(costLife) {
            knock.restart();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Gloam.night
    }

    GloamScene {
        anchors.fill: parent
        time: root.ctx.ambientTime
        boot: root.reveal
        light: great.lit
    }

    LockInput {
        ctx: root.ctx
        active: !root.still
        onEscapePressed: root.ctx.clearInput()
    }

    Item {
        anchors.fill: parent
        opacity: root.uiIn

        // The tries left: lit or out.
        Row {
            x: 60 * root.sc
            y: -(1 - root.uiIn) * 80 * root.sc
            spacing: 24 * root.sc

            Repeater {
                model: root.ctx.maxLives

                GloamPod {
                    required property int index
                    size: 26 * root.sc
                    thread: (index % 2 === 0 ? 64 : 92) * root.sc
                    swing: root.swing * 0.5
                    lit: index < root.ctx.lives && !root.ctx.lockedOut ? 1 : 0
                    Behavior on lit { NumberAnimation { duration: 500 } }
                }
            }
        }

        GloamPod {
            id: great
            anchors.horizontalCenter: parent.horizontalCenter
            y: -(1 - root.uiIn) * 160 * root.sc
            size: 92 * root.sc
            thread: 110 * root.sc
            swing: root.swing + 0.8 * Math.sin(root.ctx.ambientTime * 0.7)
            lit: root.granted ? 1 : root.ctx.denying ? 0.05 : Math.min(0.9, 0.3 + root.ctx.cells * 0.06)
            Behavior on lit { NumberAnimation { duration: 260 } }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.32
            spacing: 2 * root.sc

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14 * root.sc

                Text {
                    id: time
                    text: Clocks.twelveHour(root.ctx.now, "h:mm")
                    font.family: Gloam.display
                    font.pixelSize: 138 * root.sc
                    color: Gloam.pale
                }

                Text {
                    anchors.baseline: time.baseline
                    text: Qt.formatTime(root.ctx.now, "ap")
                    font.family: Gloam.display
                    font.pixelSize: 34 * root.sc
                    color: Gloam.lamp
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.ctx.now, "dddd, MMMM d")
                font.family: Gloam.book
                font.pixelSize: 27 * root.sc
                color: Gloam.pale
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Gloam.watch(root.ctx.now)
                font.family: Gloam.book
                font.italic: true
                font.pixelSize: 21 * root.sc
                color: Gloam.alpha(Gloam.pale, 0.72)
            }
        }

        // The stem and its seeds.
        Item {
            id: stem
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.645
            width: 480 * root.sc
            height: 44 * root.sc

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(1, 1.5 * root.sc)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Gloam.alpha(Gloam.pale, 0) }
                    GradientStop { position: 0.5; color: Gloam.alpha(Gloam.pale, 0.75) }
                    GradientStop { position: 1; color: Gloam.alpha(Gloam.pale, 0) }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.ctx.cells === 0 && !root.verifying && !root.granted
                text: root.ctx.lockedOut ? "Locked for " + (root.ctx.lockoutClock || "a while") : "Speak the word, " + root.ctx.userName
                font.family: Gloam.book
                font.italic: true
                font.pixelSize: 22 * root.sc
                color: Gloam.alpha(Gloam.pale, 0.72)
            }

            Text {
                anchors.centerIn: parent
                visible: root.granted
                text: "Welcome back"
                font.family: Gloam.display
                font.pixelSize: 26 * root.sc
                color: Gloam.lamp
            }

            Row {
                anchors.centerIn: parent
                spacing: 12 * root.sc
                visible: !root.granted

                Repeater {
                    model: 20

                    Rectangle {
                        required property int index
                        visible: index < root.ctx.cells
                        width: 11 * root.sc
                        height: 15 * root.sc
                        radius: width / 2
                        color: root.ctx.denying ? Gloam.husk : Gloam.lamp
                        opacity: root.verifying ? 0.55 + 0.45 * Math.sin(root.ctx.ambientTime * 6 - index * 0.7) : 1
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: stem.bottom
            anchors.topMargin: 16 * root.sc
            width: 560 * root.sc
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.ctx.message.length > 0 ? root.ctx.message
                : root.ctx.capsLock ? "Caps Lock is on"
                : root.ctx.lastLife ? "Last try before a " + Math.round(root.ctx.unlockTime / 60) + " minute lockout"
                : root.ctx.denying ? "Wrong password: a lamp goes out" : ""
            font.family: Gloam.book
            font.pixelSize: 19 * root.sc
            color: Gloam.pale
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 40 * root.sc
            y: 34 * root.sc
            visible: Services.Battery.ready
            spacing: 5 * root.sc

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: Services.Battery.charging ? "battery_charging_full" : "battery_full"
                font.pixelSize: 19 * root.sc
                color: Gloam.pale
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(Services.Battery.percentage) + "%"
                font.family: Gloam.book
                font.pixelSize: 18 * root.sc
                color: Gloam.pale
            }
        }

        // Hold to sleep, restart or shut down.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 40 * root.sc
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30 * root.sc
            spacing: 14 * root.sc

            Repeater {
                model: [
                    { icon: "bedtime", act: "suspend" },
                    { icon: "restart_alt", act: "reboot" },
                    { icon: "power_settings_new", act: "poweroff" }
                ]

                Rectangle {
                    id: power
                    required property var modelData
                    width: 44 * root.sc
                    height: width
                    radius: width / 2
                    clip: true
                    color: Gloam.alpha(Gloam.night, 0.8)
                    border.width: 1
                    border.color: Gloam.alpha(Gloam.pale, hold.containsMouse ? 0.8 : 0.35)

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width * hold.progress
                        height: width
                        radius: width / 2
                        color: Gloam.alpha(Gloam.lamp, 0.55)
                    }

                    Glyph {
                        anchors.centerIn: parent
                        text: power.modelData.icon
                        font.pixelSize: 21 * root.sc
                        color: Gloam.pale
                    }

                    HoldArea {
                        id: hold
                        anchors.fill: parent
                        enabled: !root.still
                        onConfirmed: root.ctx[power.modelData.act]()
                    }
                }
            }
        }
    }

    // The desktop, exactly as it was at the first and last frames.
    Image {
        id: capture
        anchors.fill: parent
        source: root.shot
        asynchronous: false
        cache: false
        visible: status === Image.Ready && root.reveal <= 0
    }

    MultiEffect {
        anchors.fill: parent
        source: capture
        visible: capture.status === Image.Ready && root.reveal > 0 && root.reveal < 1
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: Math.min(1, root.reveal * 1.5)
        brightness: -0.3 * root.reveal
        opacity: 1 - Math.max(0, (root.reveal - 0.2) / 0.8)
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        visible: capture.status !== Image.Ready && opacity > 0
        opacity: 1 - root.reveal
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: root; property: "reveal"; from: 0; to: 1; duration: 950; easing.type: Easing.InOutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 450 }
            NumberAnimation { target: root; property: "uiIn"; from: 0; to: 1; duration: 750; easing.type: Easing.OutCubic }
        }
    }

    ParallelAnimation {
        id: outro
        NumberAnimation { target: root; property: "uiIn"; to: 0; duration: 300; easing.type: Easing.InQuad }
        SequentialAnimation {
            PauseAnimation { duration: 120 }
            NumberAnimation { target: root; property: "reveal"; to: 0; duration: 620; easing.type: Easing.InOutCubic }
        }
    }

    SequentialAnimation {
        id: knock
        NumberAnimation { target: root; property: "swing"; to: 9; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "swing"; to: -6; duration: 220; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "swing"; to: 3; duration: 220; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "swing"; to: 0; duration: 260; easing.type: Easing.InOutQuad }
    }
}
