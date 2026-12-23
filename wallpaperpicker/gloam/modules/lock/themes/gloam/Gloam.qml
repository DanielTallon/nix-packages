pragma Singleton
import QtQuick
import Quickshell
import qs.colors
import qs.services as Services

// Gloam's palette, type and words. The dark, the mist and the lamplight are
// its own; the ferns take a breath of the wallpaper. What's on and what's
// off is told by brightness (a lamp lit or dark), never by hue alone.
Singleton {
    readonly property color night: "#0c1226"
    readonly property color deep: "#121b36"
    readonly property color mist: "#33507c"
    readonly property color pale: "#e4ecf5"
    readonly property color lamp: "#ffd58a"
    readonly property color husk: "#3a4463"
    readonly property color fern: Services.DesktopTheme.accentOf("gloam")
    readonly property string display: "Marcellus SC"
    readonly property string book: "EB Garamond"

    function alpha(c, a) {
        return Colors.withAlpha(c, a);
    }

    // The hour, as it would be told down here.
    function watch(date) {
        const h = date.getHours();
        return h < 5 ? "the lamps burn low" : h < 9 ? "the first lamps are lit"
            : h < 12 ? "light finds a way down" : h < 17 ? "the ferns stand still"
            : h < 21 ? "the mist comes in" : "the long quiet";
    }
}
