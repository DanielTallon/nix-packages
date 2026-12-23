pragma Singleton
import QtQuick
import Quickshell
import qs.colors
import qs.services as Services

// The palettes, type and words of the four nocturnes, Vesper, Moonwake,
// Theorem and Briar, which share their lock, power menu, clock and layer (Night*.qml).
// What's lit and what isn't is told by brightness and shape (a flame, a full
// moon, a finished figure, an open rose), never by hue alone.
Singleton {
    id: root

    readonly property var kinds: ({
        vesper: {
            night: "#170810", mist: "#54202f", pale: "#f5e9e2", light: "#ffc27a", dark: "#5c4146",
            display: "Playfair Display", book: "Alegreya",
            greeting: "Who calls so late?", welcome: "Come in from the rain", denied: "Wrong password: a candle gutters out",
            partings: { logout: "Until tomorrow night", reboot: "One moment, while I find a match", poweroff: "Dawn is coming" }
        },
        moonwake: {
            night: "#0a121c", mist: "#486378", pale: "#e9f0f4", light: "#f4f1e0", dark: "#33434f",
            display: "IM FELL English SC", book: "IM FELL English",
            greeting: "Who goes there?", welcome: "The trail is yours", denied: "Wrong password: a moon goes dark",
            partings: { logout: "Run on", reboot: "Round again", poweroff: "Sleep under the pines" }
        },
        theorem: {
            night: "#110d22", mist: "#40346f", pale: "#efecfb", light: "#ffe9b0", dark: "#443c66",
            display: "Josefin Sans", book: "EB Garamond",
            greeting: "State your premise", welcome: "It follows", denied: "Wrong password: a figure comes undone",
            partings: { logout: "Left as an exercise", reboot: "From first principles", poweroff: "As was to be shown" }
        },
        briar: {
            night: "#07151c", mist: "#3a686c", pale: "#eef4f0", light: "#ffdcec", dark: "#3d4d56",
            display: "Almendra", book: "Alegreya",
            greeting: "Who comes up the path?", welcome: "Mind the thorns", denied: "Wrong password: a rose closes",
            partings: { logout: "Leave by the way you came", reboot: "Once upon a time, again", poweroff: "And the garden slept" }
        }
    })

    function of(kind) {
        return kinds[kind] ?? kinds.vesper;
    }

    function alpha(c, a) {
        return Colors.withAlpha(c, a);
    }

    function accent(kind) {
        return Services.DesktopTheme.accentOf(kind);
    }

    // The Moon tonight: days since new, how much is lit, and its name.
    function moon(date) {
        const cycle = 29.530588853;
        const age = (((date.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000) % cycle + cycle) % cycle;
        const names = ["new moon", "waxing crescent", "first quarter", "waxing gibbous", "full moon", "waning gibbous", "last quarter", "waning crescent"];
        return { lit: (1 - Math.cos(2 * Math.PI * age / cycle)) / 2, waxing: age < cycle / 2, name: names[Math.round(age / cycle * 8) % 8] };
    }

    // A line about the hour.
    function watch(kind, date) {
        const h = date.getHours();
        const part = h < 5 ? 0 : h < 9 ? 1 : h < 17 ? 2 : h < 21 ? 3 : 4;
        if (kind === "moonwake")
            return moon(date).name + ", " + ["the ridge is silent", "frost on the needles", "tracks in the snow", "the wind turns", "something is awake"][part];
        return ({
            vesper: ["the streets are empty", "draw the curtains", "the house is asleep", "the lamps come on", "the evening is young"],
            theorem: ["the last line resists", "a clean slate", "the work continues", "the pattern emerges", "everything connects"],
            briar: ["the door is open", "dew on the thorns", "the roses are shut", "petals on the path", "the garden wakes"]
        })[kind][part];
    }

    // What a theme's mark shows on its clock: the candle burns down over the
    // hour, the Moon is tonight's, the figure has a line for each hour, the
    // rose is shut at noon and open wide at midnight.
    function clockValue(kind, date) {
        if (kind === "briar")
            return 0.12 + 0.88 * (0.5 + 0.5 * Math.cos(2 * Math.PI * (date.getHours() + date.getMinutes() / 60) / 24));
        return kind === "vesper" ? 1 - 0.75 * date.getMinutes() / 60 : kind === "moonwake" ? moon(date).lit : (date.getHours() % 12 || 12) / 12;
    }
}
