pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "MprisFilter.js" as MprisFilter

Singleton {
    id: root

    readonly property var preferredMusicApplications: MediaSettings.preferredMusicApplications
    readonly property var browserApplications: MediaSettings.browserApplications
    readonly property var browserMusicSites: MediaSettings.browserMusicSites
    readonly property var configuredApplications: MediaSettings.applications.map(value => root.normalizedApplicationName(value)).filter(value => value.length > 0)
    readonly property var players: Mpris.players.values
    readonly property bool hasNonProxyPlayer: root.players.some(player => !root.playerIsProxy(player))
    // Quickshell's desktop-entry scan is asynchronous. Bindings that use it
    // need a revision dependency so they retry once the database is populated.
    property int desktopEntriesRevision: 0

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.desktopEntriesRevision += 1;
        }
    }

    readonly property var activePlayer: {
        let selectedPlayer = null;
        let selectedScore = -1;

        for (let index = 0; index < root.players.length; ++index) {
            const player = root.players[index];
            if (!root.playerIsAllowed(player))
                continue;

            const score = root.playerScore(player);
            if (score > selectedScore) {
                selectedPlayer = player;
                selectedScore = score;
            }
        }

        return selectedPlayer;
    }
    readonly property bool available: root.activePlayer !== null
    readonly property bool isPlaying: root.available && root.activePlayer.isPlaying
    readonly property bool canTogglePlayback: root.available && (root.activePlayer.canTogglePlaying || (root.isPlaying ? root.activePlayer.canPause : root.activePlayer.canPlay))
    readonly property bool canGoNext: root.available && root.activePlayer.canGoNext
    readonly property bool canGoPrevious: root.available && root.activePlayer.canGoPrevious
    readonly property bool canSeek: root.available && root.activePlayer.canSeek
    readonly property real position: root.available ? Number(root.activePlayer.position ?? 0) : 0
    readonly property real length: root.available ? Number(root.activePlayer.length ?? 0) : 0
    // Quickshell does not emit MPRIS position every second, so a recreated
    // card cannot initialize from `position` alone. Keep a local clock while
    // playing and correct it whenever the player reports an actual position.
    property real smoothPosition: 0
    property real smoothPositionTimestamp: 0
    readonly property string identity: root.available ? String(root.activePlayer.identity ?? "").trim() : ""
    readonly property string desktopEntry: root.available ? String(root.activePlayer.desktopEntry ?? "").trim() : ""
    // Quickshell stores desktop-entry ids without the ".desktop" suffix;
    // MPRIS normally reports them that way too, but tolerate both.
    function desktopEntryFor(value): var {
        const id = String(value ?? "").trim();
        if (id.length === 0)
            return null;

        const baseId = id.replace(/\.desktop$/i, "");
        try {
            return DesktopEntries.byId(baseId)
                ?? DesktopEntries.byId(id)
                ?? DesktopEntries.heuristicLookup(baseId)
                ?? DesktopEntries.heuristicLookup(id);
        } catch (error) {
            // Desktop entry database unavailable; callers fall back to the
            // raw basename or the player identity.
            return null;
        }
    }

    // MPRIS reports a desktop-file basename or a human identity, not always an
    // icon name, so resolve it through the desktop entry database first.
    readonly property string appIconName: {
        // Retry after the asynchronous desktop-entry scan lands.
        root.desktopEntriesRevision;

        if (!root.available)
            return "";

        const desktopId = String(root.activePlayer.desktopEntry ?? "").trim();
        const entry = root.desktopEntryFor(desktopId) ?? root.desktopEntryFor(root.identity);
        const icon = entry ? String(entry.icon ?? "").trim() : "";
        if (icon.length > 0)
            return icon;

        return desktopId.length > 0 ? desktopId.replace(/\.desktop$/i, "") : root.identity;
    }
    readonly property string artist: {
        if (!root.available)
            return "";

        const trackArtist = String(root.activePlayer.trackArtist ?? "").trim();
        return trackArtist.length > 0 ? trackArtist : root.identity || qsTr("Unknown artist");
    }
    readonly property string title: {
        if (!root.available)
            return "";

        const trackTitle = String(root.activePlayer.trackTitle ?? "").trim();
        return trackTitle.length > 0 ? trackTitle : qsTr("Unknown title");
    }
    readonly property string artworkUrl: root.available ? String(root.activePlayer.trackArtUrl ?? "") : ""
    readonly property string displayText: root.available ? root.artist + " - " + root.title : ""
    // Chromium rotates the artwork temp-file URL during playback even though
    // the track has not changed. Use this stable key to avoid reloading the
    // image and re-extracting the palette for every metadata update.
    readonly property string trackKey: {
        if (!root.available)
            return "";

        const metadata = root.activePlayer.metadata ?? {};
        const trackId = String(metadata["mpris:trackid"] ?? "");
        return [root.identity, trackId, root.artist, root.title].join("\u001f");
    }

    function playerKey(player): string {
        return [
            player.identity ?? "",
            player.desktopEntry ?? "",
            player.dbusName ?? ""
        ].join(" ").toLowerCase();
    }

    function normalizedApplicationName(value): string {
        return String(value ?? "").trim().toLowerCase().replace(/\.desktop$/, "");
    }

    function playerApplicationNames(player): var {
        if (player === null || player === undefined)
            return [];

        return [
            root.normalizedApplicationName(player.desktopEntry),
            root.normalizedApplicationName(player.identity),
            root.normalizedApplicationName(player.dbusName)
        ].filter(value => value.length > 0);
    }

    function applicationIsAllowed(player): bool {
        const filterMode = MediaSettings.applicationFilterMode;
        if (filterMode === MediaSettings.showAll)
            return true;

        const applicationNames = root.playerApplicationNames(player);
        const isListed = root.configuredApplications.some(name => applicationNames.indexOf(name) !== -1);

        if (filterMode === MediaSettings.showOnlyListed)
            return isListed;

        return !isListed;
    }

    function playerIsBrowser(player): bool {
        if (player === null || player === undefined)
            return false;

        return root.matchesHint(root.playerKey(player), root.browserApplications);
    }

    function playerIsExplicitlyListed(player): bool {
        const applicationNames = root.playerApplicationNames(player);
        return root.configuredApplications.some(name => applicationNames.indexOf(name) !== -1);
    }

    function playerLooksLikeMusic(player): bool {
        if (player === null || player === undefined)
            return false;

        return MprisFilter.looksLikeMusic(player.metadata, root.browserMusicSites);
    }

    function browserMediaIsAllowed(player): bool {
        switch (MediaSettings.browserMediaFilter) {
        case MediaSettings.browserAllMedia:
            return true;
        case MediaSettings.browserNoMedia:
            return false;
        default:
            return root.playerLooksLikeMusic(player);
        }
    }

    // playerctld mirrors whichever player it last saw. Selecting it can pair
    // a stale identity with another app's metadata, which bypasses the app
    // filter and pins the wrong icon.
    function playerIsProxy(player): bool {
        if (player === null || player === undefined)
            return false;

        const dbusName = String(player.dbusName ?? "").toLowerCase();
        const identity = String(player.identity ?? "").toLowerCase();
        return dbusName.endsWith(".playerctld") || identity === "playerctld";
    }

    function playerIsAllowed(player): bool {
        // Prefer real services whenever they exist. A proxy is only a fallback
        // for setups where playerctld is the sole registered service.
        if (root.playerIsProxy(player) && root.hasNonProxyPlayer)
            return false;

        // Browsers register one MPRIS player for every tab, so the app filter
        // alone cannot tell YouTube Music from a YouTube video. Apply the
        // browser content filter instead. A browser listed under "All except
        // listed apps" is an explicit exclusion and stays blocked.
        if (root.playerIsBrowser(player)) {
            if (MediaSettings.applicationFilterMode === MediaSettings.showAllExceptListed
                    && root.playerIsExplicitlyListed(player))
                return false;

            return root.browserMediaIsAllowed(player);
        }

        return root.applicationIsAllowed(player);
    }

    function matchesHint(value: string, hints): bool {
        return MprisFilter.matchesHint(value, hints);
    }

    function playerKindScore(player): int {
        const key = root.playerKey(player);
        if (root.matchesHint(key, root.preferredMusicApplications))
            return 40;
        if (root.playerIsBrowser(player))
            return -10;

        return 0;
    }

    function playerScore(player): int {
        if (player === null || player === undefined)
            return -1;

        let score;
        switch (player.playbackState) {
        case MprisPlaybackState.Playing:
            score = 300;
            break;
        case MprisPlaybackState.Paused:
            score = 200;
            break;
        default:
            score = 100;
            break;
        }

        score += root.playerKindScore(player);
        if (player.canControl)
            score += 4;
        if (String(player.trackTitle ?? "").trim().length > 0)
            score += 2;
        if (String(player.trackArtist ?? "").trim().length > 0)
            score += 1;
        if (String(player.trackArtUrl ?? "").length > 0)
            score += 1;

        return score;
    }

    onPositionChanged: {
        root.smoothPosition = root.position;
        root.smoothPositionTimestamp = Date.now();
    }
    onIsPlayingChanged: {
        // Resuming after a pause should continue from the player's current
        // position rather than from the clock's last paused tick.
        if (root.isPlaying)
            root.smoothPosition = root.length > 0 ? Math.min(root.position, root.length) : root.position;
        root.smoothPositionTimestamp = Date.now();
    }
    onActivePlayerChanged: {
        root.smoothPosition = root.position;
        root.smoothPositionTimestamp = Date.now();
    }
    onLengthChanged: {
        if (root.length > 0)
            root.smoothPosition = Math.min(root.smoothPosition, root.length);
    }
    onAvailableChanged: {
        root.smoothPosition = root.position;
        root.smoothPositionTimestamp = Date.now();
    }
    onDisplayTextChanged: {
        root.smoothPosition = root.position;
        root.smoothPositionTimestamp = Date.now();
    }
    Component.onCompleted: {
        root.smoothPosition = root.position;
        root.smoothPositionTimestamp = Date.now();
    }

    function togglePlayback(): bool {
        const player = root.activePlayer;
        if (player === null)
            return false;

        if (player.canTogglePlaying) {
            player.togglePlaying();
            return true;
        }
        if (player.isPlaying && player.canPause) {
            player.pause();
            return true;
        }
        if (!player.isPlaying && player.canPlay) {
            player.play();
            return true;
        }

        return false;
    }

    function nextTrack(): bool {
        const player = root.activePlayer;
        if (player === null || !player.canGoNext)
            return false;

        player.next();
        return true;
    }

    function previousTrack(): bool {
        const player = root.activePlayer;
        if (player === null || !player.canGoPrevious)
            return false;

        player.previous();
        return true;
    }

    function seekTo(seconds: real): bool {
        const player = root.activePlayer;
        if (player === null || !player.canSeek || !Number.isFinite(seconds))
            return false;

        const target = Math.max(0, Math.min(seconds, root.length > 0 ? root.length : seconds));
        player.position = target;
        root.smoothPosition = target;
        root.smoothPositionTimestamp = Date.now();
        return true;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.available && root.isPlaying
        onTriggered: {
            const now = Date.now();
            const elapsed = root.smoothPositionTimestamp > 0
                ? Math.max(0, now - root.smoothPositionTimestamp) / 1000
                : interval / 1000;
            root.smoothPositionTimestamp = now;
            const next = root.smoothPosition + elapsed;
            root.smoothPosition = root.length > 0 ? Math.min(root.length, next) : next;
        }
    }
}
