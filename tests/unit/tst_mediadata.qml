import QtQuick
import QtTest
import "../../src/features/home/widgets/media/MediaData.js" as MediaData

TestCase {
    name: "MediaData"

    function test_empty_url_stays_empty() {
        compare(MediaData.normalizeArtworkUrl(""), "");
        compare(MediaData.normalizeArtworkUrl(null), "");
    }

    function test_absolute_paths_get_a_file_scheme() {
        compare(MediaData.normalizeArtworkUrl("/home/broki/a.png"), "file:///home/broki/a.png");
    }

    function test_existing_schemes_are_kept() {
        compare(MediaData.normalizeArtworkUrl("file:///a.png"), "file:///a.png");
        compare(MediaData.normalizeArtworkUrl("data:image/png;base64,abc"), "data:image/png;base64,abc");
        compare(MediaData.normalizeArtworkUrl("https://example.com/a.png"), "https://example.com/a.png");
    }
}
