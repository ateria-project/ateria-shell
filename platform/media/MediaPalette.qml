pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.platform.media
import qs.platform.network
import "../theme/MatugenParser.js" as MatugenParser

// Material You palette extracted from the active track's artwork with matugen.
// The media player tints its widgets with these roles the way Android does,
// instead of using a fixed accent color. Extraction only reads local artwork
// files and runs matugen in dry-run mode so the system theme is untouched.
Singleton {
    id: root

    readonly property var fallback: ({
            "primary": "#e7e2d9",
            "onPrimary": "#1d1b18",
            "primaryContainer": "#3a342b",
            "onPrimaryContainer": "#ffdea4",
            "surface": "#1a1815",
            "surfaceContainerHigh": "#2b2724",
            "surfaceContainerHighest": "#3a342b",
            "onSurface": "#f5f1e9",
            "onSurfaceVariant": "#a8a39b",
            "outline": "#8f8a83"
        })

    property var colors: root.fallback
    property string artworkKey: ""
    property string extractedUrl: ""
    property var pendingCommand: []
    // A failed extraction must remain retryable. Without this state the next
    // refresh sees the same track/artwork key and returns early, leaving the
    // card on the fallback palette forever.
    property bool extractionFailed: false
    property int failureCount: 0

    function localPath(url: string): string {
        const value = String(url || "");
        if (value.startsWith("file://"))
            return decodeURIComponent(value.slice(7));
        if (value.startsWith("/"))
            return value;
        return "";
    }

    function schedule(): void {
        paletteDebounce.restart();
    }

    function refresh(force): void {
        const trackKey = MprisService.trackKey;
        const url = String(MprisService.artworkUrl || "");
        const path = root.localPath(url);

        if (trackKey.length === 0) {
            root.artworkKey = "";
            root.extractedUrl = "";
            root.extractionFailed = false;
            root.failureCount = 0;
            retryTimer.stop();
            root.colors = root.fallback;
            return;
        }

        // Watch both the track and the artwork URL: players publish them in
        // separate updates and in either order. A temp-file rotation for the
        // same track re-extracts the same colors, which is cheap compared to
        // leaving the card on the wrong palette.
        const sameArtwork = trackKey === root.artworkKey && url === root.extractedUrl;
        if (force !== true && sameArtwork) {
            if (!root.extractionFailed || paletteProcess.running || retryTimer.running)
                return;
        }

        if (!sameArtwork) {
            root.artworkKey = trackKey;
            root.extractedUrl = url;
            root.failureCount = 0;
            retryTimer.stop();
        }
        root.extractionFailed = false;

        // The new track may not have artwork yet, or the player may report a
        // URL matugen cannot read (e.g. a data: URL). Keep the current palette
        // instead of flashing the fallback, and retry when a usable URL lands.
        if (path.length === 0 && !url.startsWith("http")) {
            root.extractedUrl = "";
            return;
        }

        root.extractedUrl = url;
        // Remote artwork has to be fetched before matugen can read it. The
        // temporary file is removed when the process exits. curl retries
        // transient failures itself; the surrounding timer handles the case
        // where the shell started without network at all.
        root.pendingCommand = path.length > 0
            ? ["matugen", "image", path, "--json", "hex", "--prefer", "saturation", "--mode", "dark", "--dry-run"]
            : ["sh", "-c",
                "tmp=$(mktemp /tmp/ateria-media-XXXXXX); trap 'rm -f \"$tmp\"' EXIT; "
                    + "curl -sfL --retry 2 --retry-delay 1 --connect-timeout 10 --max-time 20 \"$1\" -o \"$tmp\" || exit 1; "
                    + "matugen image \"$tmp\" --json hex --prefer saturation --mode dark --dry-run",
                "_", url];
        paletteProcess.running = false;
        paletteProcess.running = true;
    }

    function failExtraction(): void {
        root.extractionFailed = true;
        if (root.artworkKey.length === 0 || root.extractedUrl.length === 0)
            return;

        // Remote artwork is expected to recover once the connection returns.
        // Local files can be permanently broken, so only give them a couple of
        // quick attempts instead of running matugen forever.
        const remote = /^https?:\/\//i.test(root.extractedUrl);
        if (!remote && root.failureCount >= 2)
            return;

        root.failureCount += 1;
        const exponent = Math.min(root.failureCount - 1, 7);
        retryTimer.interval = Math.min(300000, 2000 * Math.pow(2, exponent));
        retryTimer.restart();
    }

    function retryNow(): void {
        if (!root.extractionFailed || root.artworkKey.length === 0 || root.extractedUrl.length === 0)
            return;

        // Connectivity came back. Retry immediately and reset the backoff so
        // the next transient failure starts from the short delay again.
        retryTimer.stop();
        root.failureCount = 0;
        root.refresh(true);
    }

    function parse(text: string, exitCode: int): void {
        if (exitCode !== 0) {
            root.failExtraction();
            return;
        }

        const parsed = MatugenParser.parse(String(text));
        if (!parsed.valid) {
            root.failExtraction();
            return;
        }

        // Full validated Material scheme, so every role used by the card is
        // the one matugen generated for this artwork. onSurface is guaranteed
        // to contrast with the surface scrim drawn over the blurred artwork.
        const scheme = parsed.dark;
        root.colors = {
            "primary": scheme.primary,
            "onPrimary": scheme.onPrimary,
            "primaryContainer": scheme.primaryContainer,
            "onPrimaryContainer": scheme.onPrimaryContainer,
            "surface": scheme.surface,
            "surfaceContainerHigh": scheme.surfaceContainerHigh,
            "surfaceContainerHighest": scheme.surfaceContainerHighest,
            "onSurface": scheme.onSurface,
            "onSurfaceVariant": scheme.onSurfaceVariant,
            "outline": scheme.outline
        };
        root.extractionFailed = false;
        root.failureCount = 0;
        retryTimer.stop();
    }

    Component.onCompleted: root.schedule()

    Connections {
        target: MprisService

        function onArtworkUrlChanged() {
            root.schedule();
        }

        function onTrackKeyChanged() {
            root.schedule();
        }
    }

    Connections {
        target: NetworkService

        function onHasInternetChanged() {
            if (NetworkService.hasInternet)
                root.retryNow();
        }

        function onConnectedChanged() {
            if (NetworkService.connected)
                root.retryNow();
        }
    }

    Timer {
        id: paletteDebounce

        interval: 150
        repeat: false
        onTriggered: root.refresh(false)
    }

    Timer {
        id: retryTimer

        interval: 2000
        repeat: false
        onTriggered: root.refresh(true)
    }

    Process {
        id: paletteProcess

        command: root.pendingCommand

        stdout: StdioCollector {
            id: paletteOutput

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => root.parse(paletteOutput.text, exitCode)
    }
}
