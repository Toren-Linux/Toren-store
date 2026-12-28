import QtQuick
import Quickshell.Services.Mpris

// The player to show: the one that plays, or the first there is. Players
// announce their own changes; nothing is asked on a timer.
Item {
    id: svc

    property var pluginApi

    readonly property var player: {
        const players = Mpris.players.values;
        return players.find(player => player.isPlaying) ?? players[0] ?? null;
    }
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property string app: player?.identity ?? ""
    readonly property bool isPlaying: player?.isPlaying ?? false
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0

    // The position moves without announcing it.
    Timer {
        interval: 1000
        repeat: true
        running: svc.isPlaying && svc.length > 0
        onTriggered: svc.player.positionChanged()
    }

    function togglePlay() {
        if (svc.player?.canTogglePlaying)
            svc.player.togglePlaying();
    }
    function nextTrack() {
        if (svc.player?.canGoNext)
            svc.player.next();
    }
    function prevTrack() {
        if (svc.player?.canGoPrevious)
            svc.player.previous();
    }
}
