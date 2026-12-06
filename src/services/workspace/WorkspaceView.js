.pragma library

// Pure workspace view builder for the bar. It never mutates the workspace
// service, so bindings stay side-effect free.
function windowSort(left, right) {
    const leftPosition = left.layoutPosition;
    const rightPosition = right.layoutPosition;
    if (leftPosition === null && rightPosition === null)
        return Number(left.id) - Number(right.id);
    if (leftPosition === null)
        return 1;
    if (rightPosition === null)
        return -1;
    if (Number(leftPosition[0]) !== Number(rightPosition[0]))
        return Number(leftPosition[0]) - Number(rightPosition[0]);
    return Number(leftPosition[1]) - Number(rightPosition[1]);
}

function build(workspaces, windows, outputName, pageSize) {
    const workspaceSource = workspaces ?? [];
    const windowSource = windows ?? [];
    const normalizedOutput = String(outputName ?? "");
    const normalizedPageSize = Math.max(1, Number(pageSize) || 1);

    const outputWorkspaces = workspaceSource.filter(workspace => {
        return String(workspace.output ?? "") === normalizedOutput;
    });
    const source = outputWorkspaces.length > 0 ? outputWorkspaces : workspaceSource;
    const activeWorkspace = outputWorkspaces.length > 0
        ? (outputWorkspaces.find(workspace => Boolean(workspace.active)) ?? null)
        : (source.find(workspace => Boolean(workspace.active)) ?? null);
    const activeWorkspaceId = activeWorkspace ? Number(activeWorkspace.id) : 0;
    const activeWindowId = activeWorkspace ? activeWorkspace.activeWindowId : null;
    const activePosition = activeWorkspace ? source.indexOf(activeWorkspace) : -1;
    const pageStart = activePosition >= 0
        ? Math.floor(activePosition / normalizedPageSize) * normalizedPageSize
        : 0;
    const visibleWorkspaces = source.slice(pageStart, pageStart + normalizedPageSize);

    function preview(workspace) {
        return Object.assign({}, workspace, {
            "active": false,
            "occupied": false,
            "urgent": false,
            "pagePreview": true
        });
    }

    if (pageStart > 0)
        visibleWorkspaces.unshift(preview(source[pageStart - 1]));
    if (source[pageStart + normalizedPageSize])
        visibleWorkspaces.push(preview(source[pageStart + normalizedPageSize]));

    const windowsByWorkspace = {};
    for (const workspace of visibleWorkspaces) {
        const workspaceKey = String(Number(workspace.id));
        windowsByWorkspace[workspaceKey] = windowSource
            .filter(window => Number(window.workspaceId) === Number(workspace.id))
            .sort(windowSort);
    }

    const visibleWindows = windowsByWorkspace[String(activeWorkspaceId)] ?? [];
    return {
        "activeWorkspace": activeWorkspace,
        "activeWorkspaceId": activeWorkspaceId,
        "activeWorkspacePosition": activePosition < 0
            ? -1
            : activePosition - pageStart + (pageStart > 0 ? 1 : 0),
        "activeWindowId": activeWindowId,
        "activeVisibleWindowPosition": activeWindowId === null || activeWindowId === undefined
            ? -1
            : visibleWindows.findIndex(windowData => Number(windowData.id) === Number(activeWindowId)),
        "visibleWindows": visibleWindows,
        "visibleWorkspaces": visibleWorkspaces,
        "windowsByWorkspace": windowsByWorkspace
    };
}
