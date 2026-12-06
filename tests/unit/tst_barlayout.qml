import QtQuick
import QtTest
import "../../src/features/bar/BarLayout.js" as BarLayout

TestCase {
    name: "BarLayout"

    function test_original_is_default_layout() {
        const layout = BarLayout.resolve("original");
        compare(layout.left, ["launcher", "wallpaper", "tasks"]);
        compare(layout.center, ["clockWeather"]);
        compare(layout.right, ["tray", "media", "notifications", "status"]);
    }

    function test_unknown_layout_falls_back_to_original() {
        compare(BarLayout.resolve("missing"), BarLayout.resolve("original"));
        compare(BarLayout.resolve(undefined), BarLayout.resolve("original"));
    }

    function test_clock_left_moves_tasks_to_center() {
        const layout = BarLayout.resolve("clockLeft");
        compare(layout.left.includes("clockWeather"), true);
        compare(layout.center, ["tasks"]);
    }

    function test_tasks_left_keeps_clock_right() {
        const layout = BarLayout.resolve("tasksCenter");
        compare(layout.left, ["launcher", "wallpaper", "tasks"]);
        compare(layout.center.length, 0);
        compare(layout.right[0], "clockWeather");
    }

    function test_compact_has_no_center_zone() {
        const layout = BarLayout.resolve("compact");
        compare(layout.center.length, 0);
        compare(layout.left.includes("clockWeather"), true);
    }

    function test_zone_lookup() {
        const original = BarLayout.resolve("original");
        compare(BarLayout.zoneFor(original, "tasks"), "left");
        compare(BarLayout.zoneFor(original, "clockWeather"), "center");
        compare(BarLayout.zoneFor(original, "status"), "right");

        const clockLeft = BarLayout.resolve("clockLeft");
        compare(BarLayout.zoneFor(clockLeft, "clockWeather"), "left");
        compare(BarLayout.zoneFor(clockLeft, "tasks"), "center");
    }

    function test_widget_order_covers_every_widget() {
        compare(BarLayout.widgetOrder.length, 8);
        for (const id of BarLayout.widgetOrder)
            verify(id.length > 0);
    }
}
