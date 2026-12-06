import QtQuick
import QtTest
import "../../src/services/media/PlaybackPosition.js" as PlaybackPosition

TestCase {
    name: "PlaybackPosition"

    function test_pausedReturnsAnchor() {
        compare(PlaybackPosition.estimate(12, 1000, 5000, false, 100), 12);
    }

    function test_playingAdvancesFromAnchor() {
        compare(PlaybackPosition.estimate(12, 1000, 6000, true, 100), 17);
    }

    function test_clampsToDuration() {
        compare(PlaybackPosition.estimate(90, 1000, 21000, true, 100), 100);
    }

    function test_missingAnchorTimestampDoesNotAdvance() {
        compare(PlaybackPosition.estimate(12, 0, 6000, true, 100), 12);
    }

    function test_invalidNowDoesNotAdvance() {
        compare(PlaybackPosition.estimate(12, 1000, NaN, true, 100), 12);
    }
}
