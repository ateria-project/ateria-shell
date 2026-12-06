import QtQuick
import QtTest
import "../../src/services/workspace/WorkspaceView.js" as WorkspaceView

TestCase {
    name: "WorkspaceView"

    function workspace(id, index, output, active) {
        return {
            "id": id,
            "index": index,
            "output": output,
            "active": active === true,
            "occupied": false,
            "urgent": false,
            "activeWindowId": active === true ? 2 : null
        };
    }

    function window(id, workspaceId, column, row) {
        return {
            "id": id,
            "workspaceId": workspaceId,
            "floating": false,
            "layoutPosition": [column, row],
            "tileSize": [800, 600]
        };
    }

    function test_filters_output_and_sorts_windows() {
        const workspaces = [
            workspace(1, 1, "DP-1", false),
            workspace(2, 2, "DP-1", true),
            workspace(3, 1, "HDMI-A-1", true)
        ];
        const windows = [
            window(2, 2, 1, 0),
            window(1, 2, 0, 1)
        ];

        const view = WorkspaceView.build(workspaces, windows, "DP-1", 9);
        compare(view.activeWorkspaceId, 2);
        compare(view.visibleWorkspaces.length, 2);
        compare(view.visibleWindows.length, 2);
        compare(view.visibleWindows[0].id, 1);
        compare(view.visibleWindows[1].id, 2);
    }

    function test_page_keeps_previous_and_next_preview() {
        const workspaces = [];
        for (let index = 1; index <= 5; ++index)
            workspaces.push(workspace(index, index, "DP-1", index === 5));

        const view = WorkspaceView.build(workspaces, [], "DP-1", 2);
        compare(view.activeWorkspacePosition, 1);
        compare(view.visibleWorkspaces.length, 2);
        compare(view.visibleWorkspaces[0].id, 4);
        compare(view.visibleWorkspaces[0].pagePreview, true);
        compare(view.visibleWorkspaces[1].id, 5);
    }
}
