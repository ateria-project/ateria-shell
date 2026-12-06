import QtQuick
import QtTest
import "../../src/features/bar/workspace/WorkspaceLayout.js" as WorkspaceLayout

TestCase {
    name: "WorkspaceLayout"

    function view() {
        return {
            "visibleWorkspaces": [
                { "id": 1, "active": true, "occupied": true },
                { "id": 2, "active": false, "occupied": true }
            ],
            "windowsByWorkspace": {
                "1": [{ "id": 10 }, { "id": 11 }],
                "2": [{ "id": 20 }]
            },
            "activeWindowId": 11
        };
    }

    function test_builds_geometry_and_active_window() {
        const source = view();
        const layout = WorkspaceLayout.build(source, true, 4, 8);
        compare(layout.workspaceLayouts.length, 2);
        compare(layout.totalWidth > 0, true);
        compare(layout.activeWindowLayout.windowData.id, 11);
    }

    function test_reuses_layout_for_same_view() {
        const source = view();
        const first = WorkspaceLayout.build(source, true, 4, 8);
        const second = WorkspaceLayout.build(source, true, 4, 8);
        compare(first, second);
    }
}
