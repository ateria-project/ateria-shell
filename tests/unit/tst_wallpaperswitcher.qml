import QtQuick
import QtTest
import "../../src/features/wallpaper/WallpaperSwitcher.js" as Switcher

TestCase {
    name: "WallpaperSwitcher"

    readonly property int stride: 168
    readonly property int margin: 844

    function origin(index) {
        return Switcher.contentXForIndex(index, stride, margin);
    }

    // --- Card ranks ---------------------------------------------------------

    function test_clamp_index_keeps_valid_rank() {
        compare(Switcher.clampIndex(0, 20), 0);
        compare(Switcher.clampIndex(7, 20), 7);
        compare(Switcher.clampIndex(19, 20), 19);
    }

    function test_clamp_index_handles_edges_and_invalid_values() {
        compare(Switcher.clampIndex(-5, 20), 0);
        compare(Switcher.clampIndex(25, 20), 19);
        compare(Switcher.clampIndex(NaN, 20), 0);
        compare(Switcher.clampIndex(3.4, 20), 3);
    }

    function test_clamp_index_without_wallpapers() {
        compare(Switcher.clampIndex(3, 0), -1);
        compare(Switcher.clampIndex(3, -4), -1);
        compare(Switcher.clampIndex(3, NaN), -1);
    }

    // --- Scroll geometry ----------------------------------------------------

    function test_content_offset_puts_each_card_under_the_middle() {
        // The first card needs a negative offset because its margin already
        // shifts it to the middle; the last card must be reachable too.
        compare(Switcher.contentXForIndex(0, stride, margin), -margin);
        compare(Switcher.contentXForIndex(1, stride, margin), stride - margin);
        compare(Switcher.contentXForIndex(19, stride, margin), 19 * stride - margin);
    }

    function test_content_offset_and_nearest_index_round_trip() {
        for (let index = 0; index < 20; ++index) {
            compare(Switcher.indexForContentX(origin(index), stride, margin, 20),
                index);
        }
    }

    function test_nearest_index_rounds_at_the_halfway_point() {
        compare(Switcher.indexForContentX(origin(4) + stride * 0.49, stride, margin, 20), 4);
        compare(Switcher.indexForContentX(origin(4) + stride * 0.51, stride, margin, 20), 5);
        compare(Switcher.indexForContentX(origin(4) + stride * 0.5, stride, margin, 20), 5);
    }

    function test_nearest_index_clamps_outside_the_hand() {
        compare(Switcher.indexForContentX(-100000, stride, margin, 20), 0);
        compare(Switcher.indexForContentX(100000, stride, margin, 20), 19);
    }

    function test_nearest_index_handles_invalid_geometry() {
        compare(Switcher.indexForContentX(origin(3), stride, margin, 0), -1);
        compare(Switcher.indexForContentX(origin(3), 0, margin, 20), 0);
        compare(Switcher.indexForContentX(NaN, stride, margin, 20), 0);
    }

    // --- Reloads ------------------------------------------------------------

    function test_focus_follows_the_file_when_a_wallpaper_is_inserted_before_it() {
        // The user is on "b" at rank 2, then "new" is discovered first.
        const files = ["new", "a", "b", "c"];
        compare(Switcher.resolveFocusIndex(files, "b", 0), 2);
    }

    function test_focus_follows_the_file_when_a_wallpaper_is_removed_before_it() {
        const files = ["b", "c", "d"];
        compare(Switcher.resolveFocusIndex(files, "c", 0), 1);
    }

    function test_focus_falls_back_to_the_applied_wallpaper_when_the_file_is_gone() {
        const files = ["a", "b", "c"];
        compare(Switcher.resolveFocusIndex(files, "removed", 2), 2);
    }

    function test_focus_falls_back_to_the_first_card_without_a_valid_selection() {
        compare(Switcher.resolveFocusIndex(["a", "b"], "", -1), 0);
        compare(Switcher.resolveFocusIndex(["a", "b"], "", NaN), 0);
    }

    function test_focus_fallback_selection_is_clamped() {
        compare(Switcher.resolveFocusIndex(["a", "b"], "", 99), 1);
    }

    function test_focus_without_wallpapers_is_invalid() {
        compare(Switcher.resolveFocusIndex([], "a", 0), -1);
        compare(Switcher.resolveFocusIndex(null, "a", 0), -1);
    }

    function test_focus_uses_the_first_duplicate() {
        compare(Switcher.resolveFocusIndex(["a", "b", "b"], "b", 0), 1);
    }

    function test_index_of_file_handles_empty_and_missing_keys() {
        const files = ["a", "", "c"];
        compare(Switcher.indexOfFile(files, "a"), 0);
        compare(Switcher.indexOfFile(files, "c"), 2);
        compare(Switcher.indexOfFile(files, ""), -1);
        compare(Switcher.indexOfFile(files, "missing"), -1);
        compare(Switcher.indexOfFile(files, undefined), -1);
        compare(Switcher.indexOfFile([], "a"), -1);
    }

    function test_model_like_objects_use_get_and_count() {
        const model = {
            count: 3,
            get: (index, role) => {
                compare(role, "fileUrl");
                return ["a", "b", "c"][index];
            }
        };
        compare(Switcher.indexOfFile(model, "b"), 1);
        compare(Switcher.resolveFocusIndex(model, "c", 0), 2);
    }

    // --- Keyboard stepping --------------------------------------------------

    function test_step_moves_one_card_and_clamps_at_the_edges() {
        compare(Switcher.stepIndex(3, 1, 20), 4);
        compare(Switcher.stepIndex(3, -1, 20), 2);
        compare(Switcher.stepIndex(0, -1, 20), 0);
        compare(Switcher.stepIndex(19, 1, 20), 19);
    }

    function test_step_handles_single_card_and_empty_hand() {
        compare(Switcher.stepIndex(0, 1, 1), 0);
        compare(Switcher.stepIndex(0, -1, 1), 0);
        compare(Switcher.stepIndex(0, 1, 0), -1);
    }

    function test_step_handles_invalid_and_multi_card_deltas() {
        compare(Switcher.stepIndex(3, 0, 20), 3);
        compare(Switcher.stepIndex(3, 2, 20), 5);
        compare(Switcher.stepIndex(3, NaN, 20), 3);
        compare(Switcher.stepIndex(99, 1, 5), 4);
        compare(Switcher.stepIndex(-99, 1, 5), 1);
    }

    // --- Drop snapping ------------------------------------------------------

    function test_small_forward_drag_still_advances_one_card() {
        // A short drag must never spring back to the same card.
        compare(Switcher.resolveDropIndex(3, origin(3) + 12, stride, margin, 20), 4);
    }

    function test_small_backward_drag_still_moves_one_card() {
        compare(Switcher.resolveDropIndex(3, origin(3) - 12, stride, margin, 20), 2);
    }

    function test_small_drag_at_the_edges_stays_put() {
        compare(Switcher.resolveDropIndex(0, origin(0) - 12, stride, margin, 20), 0);
        compare(Switcher.resolveDropIndex(19, origin(19) + 12, stride, margin, 20), 19);
    }

    function test_tiny_jitter_does_not_navigate() {
        compare(Switcher.resolveDropIndex(3, origin(3) + 0.5, stride, margin, 20), 3);
        compare(Switcher.resolveDropIndex(3, origin(3) - 0.5, stride, margin, 20), 3);
    }

    function test_drag_below_half_a_card_advances_exactly_one() {
        compare(Switcher.resolveDropIndex(3, origin(3) + stride * 0.4, stride, margin, 20), 4);
    }

    function test_drag_at_half_a_card_uses_the_nearest_card() {
        compare(Switcher.resolveDropIndex(3, origin(3) + stride * 0.5, stride, margin, 20), 4);
    }

    function test_long_drag_settles_on_the_nearest_card() {
        compare(Switcher.resolveDropIndex(3, origin(3) + stride * 1.2, stride, margin, 20), 4);
        compare(Switcher.resolveDropIndex(3, origin(3) + stride * 1.6, stride, margin, 20), 5);
    }

    function test_long_backward_drag_settles_on_the_nearest_card() {
        compare(Switcher.resolveDropIndex(10, origin(10) - stride * 1.6, stride, margin, 20), 8);
    }

    function test_drag_with_invalid_values_returns_to_the_starting_card() {
        compare(Switcher.resolveDropIndex(3, NaN, stride, margin, 20), 3);
        compare(Switcher.resolveDropIndex(3, origin(3) + 12, 0, margin, 20), 3);
        compare(Switcher.resolveDropIndex(3, origin(3) + 12, stride, margin, 0), -1);
    }

    function test_drag_start_is_clamped_to_the_hand() {
        compare(Switcher.resolveDropIndex(-99, origin(0) + 12, stride, margin, 20), 1);
        compare(Switcher.resolveDropIndex(99, origin(19) - 12, stride, margin, 20), 18);
    }

    // --- Selection easing ---------------------------------------------------

    function test_selection_is_full_at_the_centre_and_rests_by_a_slot() {
        compare(Switcher.selectionStrength(0), 1);
        compare(Switcher.selectionStrength(0.7), 0);
        compare(Switcher.selectionStrength(1), 0);
        compare(Switcher.selectionStrength(3.5), 0);
    }

    function test_selection_is_symmetric_and_monotonic() {
        for (let distance = 0; distance <= 1; distance += 0.05) {
            fuzzyCompare(Switcher.selectionStrength(distance),
                Switcher.selectionStrength(-distance), 0.0000001);
            verify(Switcher.selectionStrength(distance)
                >= Switcher.selectionStrength(distance + 0.05));
        }
    }

    function test_selection_has_no_jump_at_either_end() {
        // Smoothstep is continuous: neighbouring distances must not differ by
        // a visible amount even at the boundaries.
        verify(Switcher.selectionStrength(0) - Switcher.selectionStrength(0.01) < 0.05);
        verify(Switcher.selectionStrength(0.69) - Switcher.selectionStrength(0.7) < 0.01);
    }

    function test_selection_handles_invalid_distances() {
        compare(Switcher.selectionStrength(NaN), 0);
        compare(Switcher.selectionStrength(Infinity), 0);
    }

    // --- Tap versus swipe ---------------------------------------------------

    function test_stationary_pointer_is_a_tap() {
        verify(Switcher.isTap(100, 100, 100, 100, 8));
        verify(Switcher.isTap(100, 100, 105, 100, 8));
        verify(Switcher.isTap(100, 100, 100, 105, 8));
    }

    function test_pointer_at_the_threshold_is_still_a_tap() {
        verify(Switcher.isTap(100, 100, 108, 100, 8));
        verify(Switcher.isTap(100, 100, 105.6, 105.6, 8));
    }

    function test_moved_pointer_is_a_swipe() {
        verify(!Switcher.isTap(100, 100, 109, 100, 8));
        verify(!Switcher.isTap(100, 100, 106, 106, 8));
    }

    function test_invalid_or_negative_threshold_never_activates() {
        verify(!Switcher.isTap(NaN, 100, 100, 100, 8));
        verify(!Switcher.isTap(100, 100, 100, 100, -1));
        verify(Switcher.isTap(100, 100, 100, 100, 0));
        verify(!Switcher.isTap(100, 100, 101, 100, 0));
    }
}
