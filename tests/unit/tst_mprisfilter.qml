import QtQuick
import QtTest
import "../../src/services/media/MprisFilter.js" as MprisFilter

TestCase {
    name: "MprisFilter"

    readonly property var musicSites: [
        "music.youtube.com",
        "open.spotify.com",
        "soundcloud.com"
    ]

    function test_albumMetadataMarksBrowserMediaAsMusic() {
        const metadata = {
            "xesam:title": "Some song",
            "xesam:artist": ["Some artist"],
            "xesam:album": "Some album"
        };

        verify(MprisFilter.looksLikeMusic(metadata, musicSites));
    }

    function test_videoMetadataWithoutAlbumIsNotMusic() {
        const metadata = {
            "xesam:title": "A regular video",
            "xesam:artist": ["Some channel"]
        };

        verify(!MprisFilter.looksLikeMusic(metadata, musicSites));
    }

    function test_musicSiteUrlWinsWithoutAlbum() {
        const metadata = {
            "xesam:title": "Some song",
            "xesam:artist": ["Some artist"],
            "xesam:url": "https://open.spotify.com/track/abc"
        };

        verify(MprisFilter.looksLikeMusic(metadata, musicSites));
    }

    function test_nonMusicUrlIsRejectedEvenWithAlbum() {
        const metadata = {
            "xesam:title": "Some video",
            "xesam:album": "Channel uploads",
            "xesam:url": "https://www.youtube.com/watch?v=abc"
        };

        verify(!MprisFilter.looksLikeMusic(metadata, musicSites));
    }

    function test_hintMatchingIsCaseInsensitive() {
        verify(MprisFilter.matchesHint("https://MUSIC.YOUTUBE.COM/watch?v=abc", musicSites));
    }

    function test_emptyMetadataIsNotMusic() {
        verify(!MprisFilter.looksLikeMusic({}, musicSites));
        verify(!MprisFilter.looksLikeMusic(null, musicSites));
    }

    function test_metadataTextJoinsStringArrays() {
        compare(MprisFilter.metadataText(["First", "Second"]), "First Second");
        compare(MprisFilter.metadataText("  Single  "), "Single");
        compare(MprisFilter.metadataText(undefined), "");
    }
}
