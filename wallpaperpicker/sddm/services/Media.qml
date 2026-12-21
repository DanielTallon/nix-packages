pragma Singleton
import QtQuick
import Quickshell

// No media players exist before anyone has logged in.
Singleton {
    property var activePlayer: null
    property bool isPlaying: false
    property string title: "No Media"
    property string artist: ""
    property string album: ""
    property string artUrl: ""
    property double position: 0
    property double length: 0
    property string trackId: ""
    property int playerCount: 0
    property string currentPlayerName: ""
    property bool manualSelection: false

    function setPosition(pos) {}
    function playPause() {}
    function next() {}
    function previous() {}
    function selectPlayer(player) {}
    function nextPlayer() {}
    function previousPlayer() {}
    function updateActivePlayer() {}
}
