import QtQuick
import QtMultimedia

// One of chiezu's little sounds (sounds/pixelroom: tap, tick, open, on,
// off, ok, bad, snap), soft and short like a handheld's beeps. `play()` it;
// `muted` (a still preview) keeps it quiet.
SoundEffect {
    id: sfx

    property string name: "tap"
    property bool muted: false

    source: Qt.resolvedUrl("../../../../sounds/pixelroom/" + name + ".wav")
    volume: 0.7

    function ring() {
        if (!muted)
            play();
    }
}
