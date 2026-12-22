import QtQuick
import Quickshell

// One of chiezu's little sounds (sounds/pixelroom: tap, tick, open, on,
// off, ok, bad, snap), soft and short like a handheld's beeps. `ring()` it;
// `muted` (a still preview) keeps it quiet. Played with pw-play, as the rice
// does: Qt's SoundEffect stayed silent for sounds this short.
QtObject {
    id: sfx

    property string name: "tap"
    property bool muted: false
    property real volume: 0.7

    readonly property string path: decodeURIComponent(
        Qt.resolvedUrl("../../../../sounds/pixelroom/" + name + ".wav").toString().replace(/^file:\/\//, ""))

    function ring() {
        if (!muted)
            Quickshell.execDetached(["pw-play", "--volume=" + volume, path]);
    }
}
