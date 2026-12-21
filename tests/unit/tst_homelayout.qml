import QtQuick
import QtTest
import "../../src/services/home/HomeLayout.js" as HomeLayout

TestCase {
    name: "HomeLayout"

    function widget(id, x, y, w, h, screen) {
        return {
            id: id,
            type: "test",
            screen: screen ?? "eDP-1",
            x: x,
            y: y,
            w: w,
            h: h,
            config: {}
        };
    }

    function rects(list) {
        return list.map(item => [item.id, item.x, item.y, item.w, item.h]);
    }

    // --- Rectangles ---------------------------------------------------------

    function test_overlap_uses_half_open_cells() {
        compare(HomeLayout.overlaps({ x: 0, y: 0, w: 2, h: 2 }, { x: 1, y: 1, w: 2, h: 2 }), true);
        // Touching edges are not an overlap.
        compare(HomeLayout.overlaps({ x: 0, y: 0, w: 2, h: 2 }, { x: 2, y: 0, w: 2, h: 2 }), false);
        compare(HomeLayout.overlaps({ x: 0, y: 0, w: 2, h: 2 }, { x: 0, y: 2, w: 2, h: 2 }), false);
    }

    function test_normalize_rect_fits_inside_the_grid() {
        compare(HomeLayout.normalizeRect({ x: -3, y: 9, w: 30, h: 30 }, 12, 8),
            { x: 0, y: 0, w: 12, h: 8 });
        compare(HomeLayout.normalizeRect({ x: 11, y: 7, w: 4, h: 3 }, 12, 8),
            { x: 8, y: 5, w: 4, h: 3 });
        compare(HomeLayout.normalizeRect(null, 12, 8), null);
    }

    function test_normalize_rect_rounds_fractional_cells() {
        compare(HomeLayout.normalizeRect({ x: 1.6, y: 2.2, w: 2.4, h: 1.5 }, 12, 8),
            { x: 2, y: 2, w: 2, h: 2 });
    }

    // --- Adding -------------------------------------------------------------

    function test_add_keeps_the_preferred_cell_when_free() {
        const next = HomeLayout.addWidget([], widget("a", 3, 2, 2, 2), 12, 8);
        compare(rects(next), [["a", 3, 2, 2, 2]]);
    }

    function test_add_keeps_the_preferred_cell_when_occupied() {
        const existing = [widget("a", 0, 0, 2, 2)];
        const next = HomeLayout.addWidget(existing, widget("b", 0, 0, 2, 2), 12, 8);
        // Widgets may stack: the taken cell is used as requested.
        compare(next.find(item => item.id === "b").x, 0);
        compare(next.find(item => item.id === "b").y, 0);
    }

    function test_add_allows_a_full_screen_to_stack() {
        const full = [widget("a", 0, 0, 4, 2)];
        const next = HomeLayout.addWidget(full, widget("b", 0, 0, 2, 2), 4, 2);
        compare(next.length, 2);
        compare([next[1].x, next[1].y], [0, 0]);
    }

    function test_add_rejects_duplicate_ids() {
        const existing = [widget("a", 0, 0, 2, 2)];
        compare(HomeLayout.addWidget(existing, widget("a", 4, 0, 2, 2), 12, 8), null);
    }

    function test_add_rejects_invalid_widgets() {
        compare(HomeLayout.addWidget([], widget("", 0, 0, 2, 2), 12, 8), null);
        compare(HomeLayout.addWidget([], { id: "a", x: 0, y: 0, w: 2, h: 2 }, 12, 8), null);
    }

    function test_screens_have_independent_grids() {
        const existing = [widget("a", 0, 0, 2, 2, "eDP-1")];
        const next = HomeLayout.addWidget(existing, widget("b", 0, 0, 2, 2, "DP-1"), 12, 8);
        compare(next.length, 2);
        compare(next.find(item => item.id === "b").x, 0);
        compare(next.find(item => item.id === "b").y, 0);
    }

    // --- Moving -------------------------------------------------------------

    function test_move_keeps_the_target_when_free() {
        const list = [widget("a", 0, 0, 2, 2)];
        const next = HomeLayout.placeWidget(list, "a", { x: 5, y: 3 }, 12, 8);
        compare(rects(next), [["a", 5, 3, 2, 2]]);
        // The input list is untouched.
        compare(rects(list), [["a", 0, 0, 2, 2]]);
    }

    function test_move_keeps_the_target_on_top_of_another_widget() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 4, 0, 2, 2)];
        const next = HomeLayout.placeWidget(list, "a", { x: 4, y: 0 }, 12, 8);
        const moved = next.find(item => item.id === "a");
        compare([moved.x, moved.y], [4, 0]);
        // The widget already there never moves.
        compare(next.find(item => item.id === "b").x, 4);
    }

    function test_move_is_clamped_to_the_screen() {
        const list = [widget("a", 0, 0, 2, 2)];
        const next = HomeLayout.placeWidget(list, "a", { x: 99, y: -4 }, 12, 8);
        compare(rects(next), [["a", 10, 0, 2, 2]]);
    }

    function test_move_rejects_a_widget_that_does_not_exist() {
        compare(HomeLayout.placeWidget([], "missing", { x: 0, y: 0 }, 12, 8), null);
    }

    function test_preview_matches_the_committed_placement() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 2, 0, 2, 2)];
        const preview = HomeLayout.previewPlacement(list, "a", { x: 2, y: 0 }, 12, 8);
        const committed = HomeLayout.placeWidget(list, "a", { x: 2, y: 0 }, 12, 8)
            .find(item => item.id === "a");
        compare([preview.x, preview.y, preview.w, preview.h],
            [committed.x, committed.y, committed.w, committed.h]);
        compare([preview.x, preview.y], [2, 0]);
    }

    // --- Resizing -----------------------------------------------------------

    function test_resize_clamps_to_type_limits() {
        const list = [widget("a", 0, 0, 2, 2)];
        const next = HomeLayout.resizeWidget(list, "a", { w: 99, h: 0 }, 12, 8,
            { w: 2, h: 1 }, { w: 4, h: 3 });
        compare(rects(next), [["a", 0, 0, 4, 1]]);
    }

    function test_resize_allows_a_collision() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 2, 0, 2, 2)];
        compare(rects(HomeLayout.resizeWidget(list, "a", { w: 4, h: 2 }, 12, 8)),
            [["a", 0, 0, 4, 2], ["b", 2, 0, 2, 2]]);
    }

    function test_resize_keeps_the_widget_on_screen() {
        const list = [widget("a", 10, 6, 2, 2)];
        const next = HomeLayout.resizeWidget(list, "a", { w: 4, h: 3 }, 12, 8);
        compare(rects(next), [["a", 8, 5, 4, 3]]);
    }

    // --- Removing -----------------------------------------------------------

    function test_remove_drops_only_the_requested_widget() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 2, 0, 2, 2)];
        compare(rects(HomeLayout.removeWidget(list, "a")), [["b", 2, 0, 2, 2]]);
        compare(HomeLayout.removeWidget(list, "missing").length, 2);
    }

    function test_raise_moves_a_widget_to_the_top_of_the_stack() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 2, 0, 2, 2), widget("c", 4, 0, 2, 2)];
        compare(HomeLayout.raiseWidget(list, "a").map(item => item.id), ["b", "c", "a"]);
        // Already on top stays put, and the input is untouched.
        compare(HomeLayout.raiseWidget(list, "c").map(item => item.id), ["a", "b", "c"]);
        compare(list.map(item => item.id), ["a", "b", "c"]);
        compare(HomeLayout.raiseWidget(list, "missing"), null);
    }

    // --- Normalizing --------------------------------------------------------

    function test_normalize_clamps_to_a_smaller_grid() {
        const list = [widget("a", 10, 6, 2, 2)];
        const next = HomeLayout.normalize(list, 8, 5);
        compare(rects(next), [["a", 6, 3, 2, 2]]);
    }

    function test_normalize_keeps_overlapping_widgets_and_their_order() {
        const list = [widget("a", 0, 0, 2, 2), widget("b", 0, 0, 2, 2)];
        const next = HomeLayout.normalize(list, 12, 8);
        compare(HomeLayout.overlaps(next[0], next[1]), true);
        compare(next.map(item => item.id), ["a", "b"]);
    }

    function test_normalize_keeps_screens_independent() {
        const list = [
            widget("a", 0, 0, 2, 2, "eDP-1"),
            widget("b", 0, 0, 2, 2, "DP-1")
        ];
        const next = HomeLayout.normalize(list, 12, 8);
        compare(next.find(item => item.id === "a").x, 0);
        compare(next.find(item => item.id === "b").x, 0);
    }

    // --- Hit testing --------------------------------------------------------

    function test_widget_at_finds_the_containing_widget() {
        const list = [widget("a", 0, 0, 4, 3), widget("b", 5, 0, 2, 2)];
        compare(HomeLayout.widgetAt(list, 0, 0).id, "a");
        compare(HomeLayout.widgetAt(list, 3, 2).id, "a");
        // Half-open: the right/bottom edge belongs to the next cell.
        compare(HomeLayout.widgetAt(list, 4, 0), null);
        compare(HomeLayout.widgetAt(list, 5, 1).id, "b");
        compare(HomeLayout.widgetAt(list, 9, 9), null);
    }

    function test_widget_at_returns_the_topmost_overlap() {
        const list = [widget("a", 0, 0, 4, 3), widget("b", 1, 1, 2, 2)];
        // Later entries stack above earlier ones.
        compare(HomeLayout.widgetAt(list, 1, 1).id, "b");
        compare(HomeLayout.widgetAt(list, 0, 0).id, "a");
        // The widget raised by the view wins over the stack.
        compare(HomeLayout.widgetAt(list, 1, 1, "a").id, "a");
        compare(HomeLayout.widgetAt(list, 1, 1, "missing").id, "b");
    }

    function test_widget_at_handles_invalid_points() {
        const list = [widget("a", 0, 0, 2, 2)];
        compare(HomeLayout.widgetAt(list, -1, 0), null);
        compare(HomeLayout.widgetAt(list, 0, -1), null);
        compare(HomeLayout.widgetAt(list, NaN, 0), null);
        compare(HomeLayout.widgetAt([], 0, 0), null);
    }

    function test_for_screen_filters_by_output() {
        const list = [
            widget("a", 0, 0, 2, 2, "eDP-1"),
            widget("b", 2, 0, 2, 2, "DP-1")
        ];
        compare(HomeLayout.forScreen(list, "eDP-1").map(item => item.id), ["a"]);
        compare(HomeLayout.forScreen(list, "DP-1").map(item => item.id), ["b"]);
        compare(HomeLayout.forScreen(list, "HDMI-1").length, 0);
    }

    function test_sanitize_drops_invalid_and_duplicate_entries() {
        const list = [
            widget("a", 0, 0, 2, 2),
            widget("a", 4, 0, 2, 2),
            { id: "b", x: 0, y: 0 },
            null,
            { id: "c", type: "test", config: { mode: 2, empty: null } }
        ];
        const clean = HomeLayout.sanitize(list);
        compare(clean.map(item => item.id), ["a", "c"]);
        compare(clean[1].config, { mode: "2" });
    }

    function test_sanitize_handles_non_lists() {
        compare(HomeLayout.sanitize(null), []);
        compare(HomeLayout.sanitize({}), []);
    }

    function test_canonical_ignores_order_and_config_key_order() {
        const left = [widget("a", 0, 0, 2, 2), {
            id: "b", type: "test", screen: "eDP-1", x: 2, y: 0, w: 2, h: 2,
            config: { one: "1", two: "2" }
        }];
        const right = [{
            id: "b", type: "test", screen: "eDP-1", x: 2, y: 0, w: 2, h: 2,
            config: { two: "2", one: "1" }
        }, widget("a", 0, 0, 2, 2)];
        compare(HomeLayout.layoutsEqual(left, right), true);
        compare(HomeLayout.layoutsEqual(left, [widget("a", 0, 0, 2, 2)]), false);
    }
}
