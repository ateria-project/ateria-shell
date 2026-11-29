pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.platform.media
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

    function refresh(): void {
        const trackKey = MprisService.trackKey;
        const url = String(MprisService.artworkUrl || "");
        const path = root.localPath(url);

        if (trackKey.length === 0) {
            root.artworkKey = "";
            root.extractedUrl = "";
            root.colors = root.fallback;
            return;
        }
        // Watch both the track and the artwork URL: players publish them in
        // separate updates and in either order. A temp-file rotation for the
        // same track re-extracts the same colors, which is cheap compared to
        // leaving the card on the wrong palette.
        if (trackKey === root.artworkKey && url === root.extractedUrl)
            return;

        root.artworkKey = trackKey;

        // The new track may not have artwork yet, or the player may report a
        // URL matugen cannot read (e.g. a data: URL). Keep the current palette
        // instead of flashing the fallback, and retry when a usable URL lands.
        if (path.length === 0 && !url.startsWith("http")) {
            root.extractedUrl = "";
            return;
        }

        root.extractedUrl = url;
        // Remote artwork has to be fetched before matugen can read it. The
        // temporary file is removed when the process exits.
        root.pendingCommand = path.length > 0
            ? ["matugen", "image", path, "--json", "hex", "--prefer", "saturation", "--mode", "dark", "--dry-run"]
            : ["sh", "-c",
                "tmp=$(mktemp /tmp/ateria-media-XXXXXX); trap 'rm -f \"$tmp\"' EXIT; "
                    + "curl -sfL --max-time 15 \"$1\" -o \"$tmp\" || exit 1; "
                    + "matugen image \"$tmp\" --json hex --prefer saturation --mode dark --dry-run",
                "_", url];
        paletteProcess.running = false;
        paletteProcess.running = true;
    }

    function parse(text: string, exitCode: int): void {
        if (exitCode !== 0)
            return;

        const parsed = MatugenParser.parse(String(text));
        if (!parsed.valid)
            return;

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

    Timer {
        id: paletteDebounce

        interval: 150
        repeat: false
        onTriggered: root.refresh()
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
