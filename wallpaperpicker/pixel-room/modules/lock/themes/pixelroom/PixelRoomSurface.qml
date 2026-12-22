pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.modules.desktoptheme
import qs.modules.lock
import qs.services as Services

// "Title Screen", the Pixel Room lock: the desktop melts away in pixel
// columns with a candy-pink edge (chiezu's melt shader) and under it is the
// room, the wallpaper in big pixels under a plum veil, with your room's name
// up top like a game's title, the bunny hopping in the middle, and a dialog
// box that says "press any key". Each character typed is a heart in the box;
// the hearts in the corner are the tries left before a lockout, full or
// empty (outlined), so they read by shape, not colour. A wrong password
// shakes the box and the bunny squeezes its eyes shut; the right one fills
// the box with sparkles and the desktop falls back into place, column by
// column. After chiezu's lock in chiezus-rice; the melt, the sprites and the
// sounds are chiezu's.
//
// Theme contract (see ThemeHost): ctx, shot, shown, still, minScale.
Item {
    id: room

    required property LockContext ctx
    property url shot
    property bool shown: true
    property bool still: false
    property real minScale: 0.7

    readonly property real sc: Math.max(minScale, Math.min(2, Math.min(width / 1920, height / 1080)))
    // A sprite cell, in whole pixels so the art stays crisp.
    readonly property real px: Math.max(2, Math.round(4 * sc))

    // 0 = the capture in place (the desktop); 1 = melted away.
    property real melt: 0
    property real uiIn: 0
    property real shakeX: 0
    property real hop: 0
    property bool blink: false

    readonly property bool granted: ctx.phase === "granted" || ctx.phase === "exiting"
    readonly property bool bad: ctx.denying

    property bool _introStarted: false

    function startIntro() {
        if (_introStarted)
            return;
        _introStarted = true;
        introFallback.stop();
        intro.start();
        openSound.ring();
    }

    onShownChanged: if (shown && !still) startIntro()
    Component.onCompleted: {
        if (still) {
            melt = 1;
            uiIn = 1;
        } else if (shown) {
            startIntro();
        } else {
            introFallback.start();
        }
    }

    Timer {
        id: introFallback
        interval: 500
        onTriggered: room.startIntro()
    }

    Connections {
        target: room.ctx

        function onPhaseChanged() {
            if (room.ctx.phase === "exiting") {
                intro.stop();
                outro.start();
            } else if (room.ctx.phase === "granted") {
                okSound.ring();
            }
        }

        function onDenied(costLife) {
            shake.restart();
            badSound.ring();
        }

        function onTyped(index) {
            tapSound.ring();
        }

        function onErased(index) {
            tickSound.ring();
        }
    }

    PixSound { id: openSound; name: "open"; muted: room.still }
    PixSound { id: tapSound; name: "tap"; muted: room.still }
    PixSound { id: tickSound; name: "tick"; muted: room.still }
    PixSound { id: badSound; name: "bad"; muted: room.still }
    PixSound { id: okSound; name: "ok"; muted: room.still }

    // ── The room ──────────────────────────────────────────────────────
    PixelBackdrop {
        anchors.fill: parent
        cell: Math.max(6, Math.round(14 * room.sc))
    }

    LockInput {
        id: input
        ctx: room.ctx
        active: !room.still
        onEscapePressed: room.ctx.clearInput()
    }

    // ── The title screen ──────────────────────────────────────────────
    Item {
        id: ui
        anchors.fill: parent
        opacity: room.uiIn
        transform: Translate { y: (1 - room.uiIn) * 24 * room.sc }

        // The title, with a hard pink shadow like a game's logo.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.13
            spacing: 10 * room.sc

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: title.implicitWidth
                height: title.implicitHeight

                Text {
                    x: 5 * room.sc
                    y: 5 * room.sc
                    text: title.text
                    font: title.font
                    color: Pixel.pink
                }

                Text {
                    id: title
                    text: "♡ " + room.ctx.userName + "'s room ♡"
                    font.family: Pixel.font
                    font.pixelSize: 76 * room.sc
                    font.weight: Font.ExtraBold
                    color: Pixel.text
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Clocks.twelveHour(room.ctx.now, "h:mm") + " " + Qt.formatTime(room.ctx.now, "ap") + "  ·  " + Qt.formatDate(room.ctx.now, "dddd d MMMM").toLowerCase()
                font.family: Pixel.font
                font.pixelSize: 26 * room.sc
                font.weight: Font.Bold
                color: Pixel.butter
            }
        }

        // The bunny, hopping now and then (eyes shut on a blink, and while
        // a wrong password sinks in), a shadow under it.
        Item {
            id: stage
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.4
            width: bunny.width
            height: bunny.height + 6 * room.px

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: bunny.height + 2 * room.px
                width: bunny.width * (0.7 - 0.2 * room.hop)
                height: 2 * room.px
                color: Pixel.crust
                opacity: 0.7
            }

            PixBunny {
                id: bunny
                cell: room.px * 2
                y: -room.hop * 14 * room.px
                shut: room.blink || room.bad
            }

            // Sparkles round it once you're in.
            Repeater {
                model: [{ x: -0.35, y: 0.1, n: "sparkle" }, { x: 1.1, y: -0.05, n: "star" }, { x: 1.2, y: 0.6, n: "sparkle" }, { x: -0.3, y: 0.7, n: "heart" }]

                PixSprite {
                    required property var modelData
                    x: modelData.x * bunny.width
                    y: modelData.y * bunny.height
                    name: modelData.n
                    cell: room.px
                    visible: room.granted
                }
            }
        }

        // The dialog box.
        Item {
            id: box
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.64
            width: 760 * room.sc
            height: 150 * room.sc
            transform: Translate { x: room.shakeX }

            property real verifyT: 0
            NumberAnimation on verifyT {
                running: room.ctx.phase === "verifying"
                from: 0
                to: 1
                duration: 800
                loops: Animation.Infinite
            }

            PxFrame {
                x: room.px
                y: room.px
                width: parent.width
                height: parent.height
                radius: 16 * room.sc
                lineWidth: 0
                fill: Pixel.alpha(Pixel.crust, 0.85)
            }

            PxFrame {
                anchors.fill: parent
                radius: 16 * room.sc
                lineWidth: Math.max(2, Math.round(4 * room.sc))
                fill: Pixel.alpha(Pixel.base, 0.95)
                fill2: Pixel.alpha(Pixel.mantle, 0.95)
                // A wrong password: the line goes pale and thick-looking
                // (cream, not just a different pink).
                line: room.bad ? Pixel.text : Pixel.pink
            }

            // The name tag on the box's edge.
            PxFrame {
                x: 32 * room.sc
                y: -height / 2
                width: tag.implicitWidth + 28 * room.sc
                height: tag.implicitHeight + 10 * room.sc
                radius: 6 * room.sc
                lineWidth: Math.max(2, Math.round(3 * room.sc))
                fill: Pixel.pink
                line: Pixel.crust

                Text {
                    id: tag
                    anchors.centerIn: parent
                    text: "bunny"
                    font.family: Pixel.font
                    font.pixelSize: 17 * room.sc
                    font.weight: Font.Bold
                    color: Pixel.crust
                }
            }

            Text {
                anchors.centerIn: parent
                visible: room.ctx.cells === 0 && !room.granted && room.ctx.phase !== "verifying"
                text: room.ctx.lockedOut ? "the door's stuck… try again in " + (room.ctx.lockoutClock || "a while")
                    : room.bad ? "hmm, that's not it… try again?"
                    : "press any key ♡"
                font.family: Pixel.font
                font.pixelSize: 26 * room.sc
                font.weight: Font.Bold
                color: room.bad || room.ctx.lockedOut ? Pixel.butter : Pixel.text
                // "press any key" blinks like a title screen's.
                opacity: blinker.dark ? 0.15 : 1

                Timer {
                    id: blinker
                    property bool dark: false
                    interval: dark ? 450 : 750
                    repeat: true
                    running: !room.still && room.ctx.cells === 0 && !room.bad && !room.ctx.lockedOut
                    onRunningChanged: if (!running) dark = false
                    onTriggered: dark = !dark
                }
            }

            // A heart for each character, bobbing in a wave while it checks.
            Row {
                anchors.centerIn: parent
                spacing: room.px * 2
                visible: room.ctx.cells > 0 || room.ctx.phase === "verifying"

                Repeater {
                    model: Math.min(room.ctx.cells, 14)

                    PixSprite {
                        required property int index
                        name: room.granted ? "sparkle" : "heart"
                        cell: room.px
                        y: room.ctx.phase === "verifying" ? -Math.max(0, Math.sin((box.verifyT * 2 - index * 0.12) * Math.PI)) * 3 * room.px : 0
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: room.ctx.cells > 14
                    text: "+" + (room.ctx.cells - 14)
                    font.family: Pixel.font
                    font.pixelSize: 20 * room.sc
                    font.weight: Font.Bold
                    color: Pixel.soft
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14 * room.sc
                text: room.granted ? "welcome home ♡" : room.ctx.message.length > 0 ? room.ctx.message
                    : room.ctx.capsLock ? "caps lock is on!"
                    : room.ctx.lastLife ? "careful, last try before a " + Math.round(room.ctx.unlockTime / 60) + " minute nap"
                    : ""
                font.family: Pixel.font
                font.pixelSize: 15 * room.sc
                font.weight: Font.Bold
                color: Pixel.butter
            }
        }

        // Tries left, top left: full hearts and empty ones.
        Row {
            x: 40 * room.sc
            y: 36 * room.sc
            spacing: room.px * 2
            visible: room.ctx.maxLives > 1

            Repeater {
                model: room.ctx.maxLives

                PixSprite {
                    required property int index
                    readonly property bool full: index < room.ctx.lives && !room.ctx.lockedOut
                    name: "heart"
                    cell: room.px
                    tint: full ? null : ({ a: "transparent", w: "transparent", o: Pixel.soft })
                }
            }
        }

        // Battery and caps lock, top right.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 40 * room.sc
            y: 34 * room.sc
            spacing: 16 * room.sc

            Text {
                visible: room.ctx.capsLock
                text: "CAPS"
                font.family: Pixel.font
                font.pixelSize: 17 * room.sc
                font.weight: Font.ExtraBold
                color: Pixel.butter
            }

            Row {
                visible: Services.Battery.ready
                spacing: 8 * room.sc

                PixSprite {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bolt"
                    cell: room.px * 0.75
                    visible: Services.Battery.charging
                    tint: ({ a: Pixel.butter })
                }

                Text {
                    text: Math.round(Services.Battery.percentage) + "%"
                    font.family: Pixel.font
                    font.pixelSize: 17 * room.sc
                    font.weight: Font.Bold
                    color: Pixel.text
                }
            }
        }

        // Now playing, bottom left.
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 40 * room.sc
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36 * room.sc
            spacing: 12 * room.sc
            visible: Services.Media.activePlayer !== null

            PixSprite {
                anchors.verticalCenter: parent.verticalCenter
                name: "note"
                cell: room.px * 0.75
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 460 * room.sc)
                elide: Text.ElideRight
                text: (Services.Media.isPlaying ? "" : "(paused) ") + Services.Media.title + (Services.Media.artist ? " · " + Services.Media.artist : "")
                font.family: Pixel.font
                font.pixelSize: 15 * room.sc
                color: playArea.containsMouse ? Pixel.text : Pixel.soft

                MouseArea {
                    id: playArea
                    anchors.fill: parent
                    enabled: !room.still
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.Media.playPause()
                }
            }
        }

        // Power, bottom right: hold to confirm, the button filling as you do.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 40 * room.sc
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30 * room.sc
            spacing: 12 * room.sc

            Repeater {
                model: [
                    { label: "sleep", act: "suspend" },
                    { label: "restart", act: "reboot" },
                    { label: "power off", act: "poweroff" }
                ]

                Item {
                    id: power
                    required property var modelData
                    width: label.implicitWidth + 30 * room.sc
                    height: label.implicitHeight + 16 * room.sc

                    PxFrame {
                        anchors.fill: parent
                        radius: 8 * room.sc
                        lineWidth: Math.max(2, Math.round(3 * room.sc))
                        fill: Pixel.alpha(Pixel.base, 0.9)
                        line: hold.containsMouse ? Pixel.text : Pixel.surface2
                    }

                    // What's been held so far, filling from the left.
                    Rectangle {
                        x: 4 * room.sc
                        y: 4 * room.sc
                        width: (parent.width - 8 * room.sc) * hold.progress
                        height: parent.height - 8 * room.sc
                        color: Pixel.pink
                        visible: hold.progress > 0
                    }

                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: power.modelData.label
                        font.family: Pixel.font
                        font.pixelSize: 14 * room.sc
                        font.weight: Font.Bold
                        color: hold.progress > 0.5 ? Pixel.crust : hold.containsMouse ? Pixel.text : Pixel.soft
                    }

                    HoldArea {
                        id: hold
                        anchors.fill: parent
                        enabled: !room.still
                        onConfirmed: room.ctx[power.modelData.act]()
                    }
                }
            }
        }
    }

    // ── The desktop, melting away (and falling back into place) ──────
    Image {
        id: capture
        anchors.fill: parent
        source: room.shot
        asynchronous: false
        cache: false
        visible: status === Image.Ready && room.melt <= 0
    }

    PixelMelt {
        anchors.fill: parent
        source: capture.status === Image.Ready ? capture : null
        t: room.melt
        visible: capture.status === Image.Ready && room.melt > 0 && room.melt < 1
    }

    // No capture: fade in from the room's darkest plum instead.
    Rectangle {
        anchors.fill: parent
        color: Pixel.crust
        visible: capture.status !== Image.Ready && opacity > 0
        opacity: 1 - room.melt
    }

    // ── Life ─────────────────────────────────────────────────────────
    SequentialAnimation {
        running: !room.still && room.uiIn > 0 && !room.bad
        loops: Animation.Infinite
        PauseAnimation { duration: 1400 }
        NumberAnimation { target: room; property: "hop"; to: 1; duration: 200; easing.type: Easing.OutQuad }
        NumberAnimation { target: room; property: "hop"; to: 0; duration: 220; easing.type: Easing.InQuad }
        NumberAnimation { target: room; property: "hop"; to: 0.45; duration: 150; easing.type: Easing.OutQuad }
        NumberAnimation { target: room; property: "hop"; to: 0; duration: 160; easing.type: Easing.InQuad }
    }

    Timer {
        interval: 2800
        repeat: true
        running: !room.still
        onTriggered: {
            interval = 2200 + Math.random() * 2600;
            room.blink = true;
            unblink.restart();
        }
    }

    Timer {
        id: unblink
        interval: 150
        onTriggered: room.blink = false
    }

    // ── Choreography ─────────────────────────────────────────────────
    ParallelAnimation {
        id: intro
        SequentialAnimation {
            PauseAnimation { duration: 60 }
            NumberAnimation { target: room; property: "melt"; from: 0; to: 1; duration: 1000; easing.type: Easing.Linear }
        }
        SequentialAnimation {
            PauseAnimation { duration: 650 }
            NumberAnimation { target: room; property: "uiIn"; from: 0; to: 1; duration: 550; easing.type: Easing.OutCubic }
        }
    }

    ParallelAnimation {
        id: outro
        NumberAnimation { target: room; property: "uiIn"; to: 0; duration: 250; easing.type: Easing.InQuad }
        SequentialAnimation {
            PauseAnimation { duration: 120 }
            NumberAnimation { target: room; property: "melt"; to: 0; duration: 850; easing.type: Easing.Linear }
        }
    }

    SequentialAnimation {
        id: shake
        NumberAnimation { target: room; property: "shakeX"; to: -14 * room.sc; duration: 50 }
        NumberAnimation { target: room; property: "shakeX"; to: 12 * room.sc; duration: 70 }
        NumberAnimation { target: room; property: "shakeX"; to: -8 * room.sc; duration: 70 }
        NumberAnimation { target: room; property: "shakeX"; to: 4 * room.sc; duration: 70 }
        NumberAnimation { target: room; property: "shakeX"; to: 0; duration: 80 }
    }
}
