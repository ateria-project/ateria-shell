import QtQuick
import QtTest
import "../../src/app/PanelAnchor.js" as Anchor

TestCase {
    name: "PanelAnchor"

    function test_centers_on_trigger() {
        compare(Anchor.anchoredX(500, 400, 1000, 8), 300);
    }

    function test_clamps_to_left_edge() {
        compare(Anchor.anchoredX(100, 400, 1000, 8), 8);
    }

    function test_clamps_to_right_edge() {
        compare(Anchor.anchoredX(900, 400, 1000, 8), 592);
    }

    function test_uses_centered_fallback_without_anchor() {
        compare(Anchor.anchoredX(-1, 400, 1000, 8), 300);
        compare(Anchor.anchoredX(NaN, 400, 1000, 8), 300);
    }

    function test_uses_explicit_fallback() {
        compare(Anchor.anchoredX(-1, 400, 1000, 8, 6), 6);
        compare(Anchor.anchoredX(-1, 400, 1000, 8, 594), 594);
    }

    function test_handles_unknown_screen_width() {
        compare(Anchor.anchoredX(500, 400, 0, 8), 8);
    }

    function test_panel_wider_than_screen_stays_inset() {
        compare(Anchor.anchoredX(700, 1200, 1000, 8), 8);
    }
}
