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

    // --- Deleting -----------------------------------------------------------

    function test_replacement_after_delete_prefers_the_next_card() {
        compare(Switcher.replacementIndexAfterDelete(2, 5), 3);
        compare(Switcher.replacementIndexAfterDelete(0, 5), 1);
    }

    function test_replacement_after_delete_last_card_uses_the_previous_card() {
        compare(Switcher.replacementIndexAfterDelete(4, 5), 3);
    }

    function test_replacement_after_delete_without_remaining_cards_is_invalid() {
        compare(Switcher.replacementIndexAfterDelete(0, 1), -1);
        compare(Switcher.replacementIndexAfterDelete(0, 0), -1);
    }

    function test_replacement_after_delete_clamps_invalid_rank() {
        compare(Switcher.replacementIndexAfterDelete(99, 5), 3);
        compare(Switcher.replacementIndexAfterDelete(-4, 5), 1);
        compare(Switcher.replacementIndexAfterDelete(NaN, 5), 1);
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

    // --- Fan spacing --------------------------------------------------------

    function test_fan_offset_is_linear_without_falloff() {
        compare(Switcher.fanOffset(0, 160, 0, 0), 0);
        fuzzyCompare(Switcher.fanOffset(2, 160, 0, 0), 320, 0.0001);
        fuzzyCompare(Switcher.fanOffset(-3, 160, 0, 0), -480, 0.0001);
    }

    function test_fan_offset_is_symmetric() {
        for (let slot = 0.5; slot <= 7; slot += 0.5) {
            fuzzyCompare(Switcher.fanOffset(slot, 164, 0.12, 0.35),
                -Switcher.fanOffset(-slot, 164, 0.12, 0.35), 0.0001);
        }
    }

    function test_fan_offset_stacks_cards_toward_the_ends() {
        const spacing = slot => Switcher.fanOffset(slot + 1, 164, 0.12, 0.35)
            - Switcher.fanOffset(slot, 164, 0.12, 0.35);
        verify(spacing(0) > spacing(2));
        verify(spacing(2) > spacing(5));
        // The floor keeps the outermost gap from collapsing to nothing.
        verify(spacing(8) > 0);
    }

    function test_fan_offset_is_monotonic() {
        let previous = -Infinity;
        for (let slot = -8; slot <= 8; slot += 0.25) {
            const value = Switcher.fanOffset(slot, 164, 0.12, 0.35);
            verify(value > previous);
            previous = value;
        }
    }

    function test_fan_offset_handles_invalid_values() {
        compare(Switcher.fanOffset(NaN, 164, 0.12, 0.35), 0);
        compare(Switcher.fanOffset(Infinity, 164, 0.12, 0.35), 0);
        compare(Switcher.fanOffset(2, 0, 0.12, 0.35), 0);
        // Invalid tuning falls back to plain linear spacing.
        compare(Switcher.fanOffset(2, 164, NaN, NaN), 328);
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

    // --- Entrance stagger ---------------------------------------------------

    function test_stagger_delay_grows_then_accelerates() {
        // The first neighbour gets a real beat; later cards follow more
        // quickly, so the wave speeds up instead of ticking uniformly.
        const first = Switcher.staggerDelay(1, 0.14, 0.34);
        const second = Switcher.staggerDelay(2, 0.14, 0.34);
        const third = Switcher.staggerDelay(3, 0.14, 0.34);
        const fourth = Switcher.staggerDelay(4, 0.14, 0.34);
        verify(first > 0);
        verify(second > first);
        verify(third > second);
        verify(fourth > third);
        verify(second - first > third - second);
        verify(third - second > fourth - third);
    }

    function test_stagger_delay_caps_and_handles_invalid_values() {
        compare(Switcher.staggerDelay(0, 0.14, 0.34), 0);
        compare(Switcher.staggerDelay(100, 0.14, 0.34), 0.34);
        compare(Switcher.staggerDelay(-2, 0.14, 0.34), 0);
        compare(Switcher.staggerDelay(NaN, 0.14, 0.34), 0);
        compare(Switcher.staggerDelay(2, 0, 0.34), 0);
    }

    function test_stagger_in_waits_for_the_card_delay() {
        compare(Switcher.staggerIn(0, 0, 0.62), 0);
        compare(Switcher.staggerIn(0.05, 0.2, 0.62), 0);
        compare(Switcher.staggerIn(0.2, 0.2, 0.62), 0);
    }

    function test_stagger_in_is_complete_after_its_window() {
        compare(Switcher.staggerIn(0.62, 0, 0.62), 1);
        compare(Switcher.staggerIn(1, 0, 0.62), 1);
        compare(Switcher.staggerIn(1, 0.38, 0.62), 1);
    }

    function test_stagger_in_starts_at_the_middle_and_waves_outward() {
        // The centred card (delay 0) is already ahead of its neighbours at the
        // same instant, and each further slot starts later still.
        verify(Switcher.staggerIn(0.2, 0, 0.62)
            > Switcher.staggerIn(0.2, 0.12, 0.62));
        verify(Switcher.staggerIn(0.4, 0.12, 0.62)
            > Switcher.staggerIn(0.4, 0.24, 0.62));
    }

    function test_stagger_in_is_snappy_at_the_start_and_soft_on_landing() {
        // The ease-out leaves the bottom edge quickly and settles gently,
        // instead of starting from a dead stop.
        verify(Switcher.staggerIn(0.12 + 0.0062, 0.12, 0.62) > 0.01);
        verify(Switcher.staggerIn(0.12 + 0.31, 0.12, 0.62) > 0.5);
        verify(Switcher.staggerIn(0.12 + 0.6199, 0.12, 0.62) > 0.999);
    }

    function test_stagger_in_handles_invalid_values() {
        compare(Switcher.staggerIn(NaN, 0, 0.62), 0);
        compare(Switcher.staggerIn(0.5, NaN, 0.62), 0);
        compare(Switcher.staggerIn(0.5, 0, 0), 0);
        compare(Switcher.staggerIn(0.5, 0, -1), 0);
    }

    function test_stagger_enter_is_faster_than_the_exit_curve() {
        // The slide up reaches the slot sooner than the soft retraction curve.
        verify(Switcher.staggerEnter(0.3, 0, 0.5, 0.6)
            > Switcher.staggerIn(0.3, 0, 0.5));
    }

    function test_stagger_enter_seats_with_a_whisper_of_overshoot() {
        compare(Switcher.staggerEnter(0, 0, 0.5, 0.6), 0);
        compare(Switcher.staggerEnter(0.5, 0, 0.5, 0.6), 1);
        const peak = Switcher.staggerEnter(0.4, 0, 0.5, 0.6);
        verify(peak > 1);
        verify(peak < 1.02);
    }

    function test_stagger_enter_without_spring_never_overshoots() {
        for (let progress = 0; progress <= 0.5; progress += 0.025)
            verify(Switcher.staggerEnter(progress, 0, 0.5, 0) <= 1);
        compare(Switcher.staggerEnter(0.4, 0, 0.5, 0),
            Switcher.staggerIn(0.4, 0, 0.5));
    }

    function test_stagger_enter_handles_invalid_values() {
        compare(Switcher.staggerEnter(NaN, 0, 0.5, 0.6), 0);
        compare(Switcher.staggerEnter(0.5, NaN, 0.5, 0.6), 0);
        compare(Switcher.staggerEnter(0.5, 0, 0, 0.6), 0);
        // A missing or invalid spring falls back to the plain ease-out.
        compare(Switcher.staggerEnter(0.4, 0, 0.5, NaN),
            Switcher.staggerIn(0.4, 0, 0.5));
    }

    function test_stagger_span_grows_with_distance() {
        // Outer cards animate for longer than inner ones, so their slide up
        // is slower.
        verify(Switcher.staggerSpan(3, 0.5, 0.05, 1)
            > Switcher.staggerSpan(1, 0.5, 0.05, 1));
        fuzzyCompare(Switcher.staggerSpan(2, 0.5, 0.05, 1), 0.6, 0.0000001);
    }

    function test_stagger_span_respects_remaining_progress() {
        // Never runs past the end of the master clock.
        fuzzyCompare(Switcher.staggerSpan(6, 0.5, 0.05, 0.4), 0.4, 0.0000001);
    }

    function test_stagger_span_handles_invalid_values() {
        compare(Switcher.staggerSpan(NaN, 0.5, 0.05, 1), 0);
        compare(Switcher.staggerSpan(2, 0, 0.05, 1), 0);
        fuzzyCompare(Switcher.staggerSpan(2, 0.5, NaN, 1), 0.5, 0.0000001);
        fuzzyCompare(Switcher.staggerSpan(2, 0.5, 0.05, NaN), 0.6, 0.0000001);
    }

    function test_stagger_in_keeps_the_soft_exit_curve() {
        fuzzyCompare(Switcher.staggerIn(0.5, 0, 1), 0.875, 0.0000001);
    }

    // --- Exit mirrors the entrance ------------------------------------------

    function test_exit_runs_the_entrance_stagger_backwards() {
        // As progress falls toward zero, outer cards (larger delay) are
        // already further through their retraction than the centred card, so
        // the last cards to arrive are the first to leave.
        const outer = Switcher.staggerIn(0.5, 0.28, 0.62);
        const inner = Switcher.staggerIn(0.5, 0.12, 0.62);
        const centre = Switcher.staggerIn(0.5, 0, 0.62);
        verify(outer < inner);
        verify(inner < centre);

        // The centred card is the last one still on its way down.
        compare(Switcher.staggerIn(0.2, 0.28, 0.62), 0);
        verify(Switcher.staggerIn(0.2, 0, 0.62) > 0);
    }

    function test_exit_finishes_below_the_edge() {
        compare(Switcher.staggerIn(0, 0, 0.62), 0);
        compare(Switcher.staggerIn(0, 0.28, 0.62), 0);
    }

    // --- Wheel scrolling ---------------------------------------------------

    function test_wheel_notch_pushes_one_card() {
        // 120 angle units is one notch; with a card-sized notch distance it
        // pushes exactly one card, so one tick always advances the fan.
        const delta = Switcher.wheelScrollDelta(120, 0, 120, 144, 1.15);
        fuzzyCompare(delta, -144, 0.0001);
    }

    function test_wheel_impulses_add_up_in_the_target() {
        let target = Switcher.pushScrollTarget(0, 144, 0, 1440);
        compare(target, 144);
        target = Switcher.pushScrollTarget(target, 144, 0, 1440);
        compare(target, 288);
        // A harder spin leaves a longer gap to the target, which the hand
        // covers faster; input is never collapsed to one card per event.
        verify(target > 144);
    }

    function test_wheel_pushes_the_other_way() {
        const target = Switcher.pushScrollTarget(720, -144, 0, 1440);
        compare(target, 576);
    }

    function test_wheel_target_is_clamped_to_the_travel() {
        compare(Switcher.pushScrollTarget(10, 500, 0, 100), 100);
        compare(Switcher.pushScrollTarget(90, -500, 0, 100), 0);
    }

    function test_touchpad_pixels_map_almost_one_to_one() {
        fuzzyCompare(Switcher.wheelScrollDelta(0, 40, 120, 144, 1.15), -46,
            0.0001);
        // A small push moves a small amount; it is not rounded up to a card.
        fuzzyCompare(Switcher.wheelScrollDelta(0, 3, 120, 144, 1.15), -3.45,
            0.0001);
    }

    function test_wheel_prefers_the_discrete_notch() {
        // Compositors attach a tiny pixel delta to a real notch. The angle must
        // win, otherwise one notch would need dozens of events.
        const fromAngle = Switcher.wheelScrollDelta(120, -1, 120, 144, 1.15);
        const fromPixels = Switcher.wheelScrollDelta(0, -1, 120, 144, 1.15);
        verify(Math.abs(fromAngle) > Math.abs(fromPixels) * 10);
    }

    function test_wheel_delta_handles_invalid_values() {
        compare(Switcher.wheelScrollDelta(0, 0, 120, 144, 1.15), 0);
        compare(Switcher.wheelScrollDelta(NaN, NaN, 120, 144, 1.15), 0);
        compare(Switcher.wheelScrollDelta(120, 0, 0, 144, 1.15), 0);
        compare(Switcher.wheelScrollDelta(120, 0, 120, NaN, 1.15), 0);
        compare(Switcher.wheelScrollDelta(0, 40, 120, 144, 0), 0);
    }

    // --- Wheel follow ------------------------------------------------------

    function test_scroll_follows_the_target_smoothly() {
        const first = Switcher.approachScroll(0, 100, 0.016, 0.07);
        verify(first > 0);
        verify(first < 100);
        const second = Switcher.approachScroll(first, 100, 0.016, 0.07);
        verify(second > first);
        verify(second < 100);
    }

    function test_scroll_starts_immediately() {
        // The first frame already moves a visible amount; a light push must
        // not disappear into a dead zone.
        const first = Switcher.approachScroll(0, 144, 0.016, 0.07);
        verify(first > 144 * 0.15);
    }

    function test_scroll_follow_is_frame_rate_independent() {
        const once = Switcher.approachScroll(0, 100, 0.04, 0.07);
        const twice = Switcher.approachScroll(
            Switcher.approachScroll(0, 100, 0.02, 0.07), 100, 0.02, 0.07);
        fuzzyCompare(once, twice, 0.0001);
    }

    function test_scroll_follow_handles_invalid_values() {
        compare(Switcher.approachScroll(NaN, 100, 0.016, 0.07), 0);
        compare(Switcher.approachScroll(0, NaN, 0.016, 0.07), 0);
        compare(Switcher.approachScroll(0, 100, 0, 0.07), 0);
        compare(Switcher.approachScroll(0, 100, -1, 0.07), 0);
        compare(Switcher.approachScroll(0, 100, 0.016, 0), 0);
        compare(Switcher.approachScroll(50, 100, 0.016, 0), 50);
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
