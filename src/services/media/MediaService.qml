pragma Singleton

import QtQuick

// Compatibility facade over MprisService. The original UI names remain on
// MprisService; the compact rewrite widgets use these aliases.
QtObject {
    id: root

    readonly property var players: MprisService.players
    readonly property var player: MprisService.activePlayer
    readonly property bool available: MprisService.available
    readonly property bool playing: MprisService.isPlaying
    readonly property string title: MprisService.title
    readonly property string artist: MprisService.artist
    readonly property string album: MprisService.album
    readonly property string identity: MprisService.identity
    readonly property string artworkUrl: MprisService.artworkUrl
    readonly property real position: MprisService.positionAt()
    readonly property real length: MprisService.length
    readonly property bool canGoNext: MprisService.canGoNext
    readonly property bool canGoPrevious: MprisService.canGoPrevious
    readonly property bool canSeek: MprisService.canSeek
    readonly property string displayText: MprisService.displayText

    readonly property bool hideWhenInactive: MediaSettings.hideWhenInactive
    readonly property int inactiveTimeout: MediaSettings.inactiveTimeout
    property bool _inactive: false

    readonly property bool visible: root.available
        && (!root.hideWhenInactive || root.playing || !root._inactive)

    onPlayingChanged: {
        if (!root.available || root.playing) {
            root._inactive = false;
            inactiveTimer.stop();
        } else {
            inactiveTimer.restart();
        }
    }

    onAvailableChanged: {
        if (!root.available) {
            root._inactive = false;
            inactiveTimer.stop();
        }
    }

    function initialize() {
        return root.available;
    }

    function togglePlaying(): bool { return MprisService.togglePlayback(); }
    function next(): bool { return MprisService.nextTrack(); }
    function previous(): bool { return MprisService.previousTrack(); }
    function seek(seconds: real): bool { return MprisService.seekTo(seconds); }

    property Timer inactiveTimer: Timer {
        interval: root.inactiveTimeout * 1000
        repeat: false
        onTriggered: {
            if (root.available && !root.playing)
                root._inactive = true;
        }
    }
}
