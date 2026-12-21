pragma Singleton

import QtQuick
import Ateria.Niri
import "WorkspaceView.js" as WorkspaceView

// Canonical workspace/window state for the shell. The Niri transport is a
// native module; this service normalizes its event stream into plain objects
// so the UI never depends on Niri's wire format.
QtObject {
    id: root

    readonly property bool available: NiriIpc.available
    readonly property bool connected: NiriIpc.connected
    readonly property string lastError: NiriIpc.lastError

    property var workspaces: []
    property var windows: []
    // Layout-only windows keep title changes from invalidating bar geometry.
    property var layoutWindows: []
    property var windowDetailsById: ({})
    property bool initialized: false

    // Revisions let consumers depend on the data they actually use.
    property int workspaceRevision: 0
    property int layoutRevision: 0
    property int detailsRevision: 0
    property var _viewCache: ({})

    readonly property var focusedWorkspace: root.workspaces.find(workspace => workspace.focused) ?? null
    readonly property string focusedOutputName: root.focusedWorkspace ? String(root.focusedWorkspace.output ?? "") : ""
    readonly property var activeWorkspaceByOutput: {
        const result = {};
        for (const workspace of root.workspaces) {
            if (workspace.active)
                result[String(workspace.output ?? "")] = workspace;
        }
        return result;
    }

    function initialize() {
        if (root.initialized)
            return;
        root.initialized = true;
        NiriIpc.initialize();
    }

    function workspacesForOutput(outputName: string): var {
        const output = String(outputName ?? "");
        const result = root.workspaces.filter(workspace => String(workspace.output ?? "") === output);
        return result.length > 0 ? result : root.workspaces;
    }

    function windowsForWorkspace(workspaceId): var {
        const id = Number(workspaceId);
        return root.layoutWindows.filter(window => Number(window.workspaceId) === id);
    }

    function viewForOutput(outputName: string, pageSize: int): var {
        const output = String(outputName ?? "");
        const page = Math.max(1, Number(pageSize) || 1);
        const key = output + "|" + page;
        const cached = root._viewCache[key];
        if (cached
                && cached.workspaceRevision === root.workspaceRevision
                && cached.layoutRevision === root.layoutRevision)
            return cached.view;

        const view = WorkspaceView.build(root.workspaces, root.layoutWindows, output, page);
        // Mutate the cache object instead of replacing it. This function is
        // called from bindings and must not emit a change notification.
        root._viewCache[key] = {
            "workspaceRevision": root.workspaceRevision,
            "layoutRevision": root.layoutRevision,
            "view": view
        };
        return view;
    }

    function focusWorkspace(index: int, outputName: string): bool {
        if (index < 1)
            return false;
        return NiriIpc.focusWorkspace(index, String(outputName ?? ""), root.focusedOutputName);
    }

    function focusWindow(windowId: double): bool {
        if (windowId < 1)
            return false;
        return NiriIpc.focusWindow(windowId);
    }

    function normalizeWorkspace(value): var {
        if (!value || typeof value !== "object")
            return null;
        const activeWindowId = value.active_window_id === null || value.active_window_id === undefined
            ? null
            : Number(value.active_window_id);
        return {
            "id": Number(value.id ?? 0),
            "index": Number(value.idx ?? 0),
            "name": String(value.name ?? ""),
            "output": String(value.output ?? ""),
            "active": Boolean(value.is_active),
            "focused": Boolean(value.is_focused),
            "urgent": Boolean(value.is_urgent),
            "occupied": activeWindowId !== null,
            "activeWindowId": activeWindowId
        };
    }

    function normalizeWindow(value): var {
        if (!value || typeof value !== "object")
            return null;
        const layout = value.layout ?? {};
        return {
            "id": Number(value.id ?? 0),
            "title": String(value.title ?? ""),
            "appId": String(value.app_id ?? ""),
            "workspaceId": value.workspace_id === null || value.workspace_id === undefined
                ? null : Number(value.workspace_id),
            "focused": Boolean(value.is_focused),
            "floating": Boolean(value.is_floating),
            "urgent": Boolean(value.is_urgent),
            "layoutPosition": layout.pos_in_scrolling_layout ?? null,
            "tileSize": layout.tile_size ?? null
        };
    }

    function layoutWindow(window): var {
        return {
            "id": Number(window.id ?? 0),
            "workspaceId": window.workspaceId === null || window.workspaceId === undefined
                ? null : Number(window.workspaceId),
            "floating": Boolean(window.floating),
            "layoutPosition": window.layoutPosition ?? null,
            "tileSize": window.tileSize ?? null
        };
    }

    function detailWindow(window): var {
        return {
            "id": Number(window.id ?? 0),
            "title": String(window.title ?? ""),
            "appId": String(window.appId ?? ""),
            "focused": Boolean(window.focused),
            "urgent": Boolean(window.urgent)
        };
    }

    function pairEqual(first, second): bool {
        if (first === second)
            return true;
        if (!Array.isArray(first) || !Array.isArray(second) || first.length !== second.length)
            return false;
        for (let i = 0; i < first.length; ++i) {
            if (first[i] !== second[i])
                return false;
        }
        return true;
    }

    function workspaceEqual(first, second): bool {
        if (first === second)
            return true;
        if (!first || !second)
            return false;
        return first.id === second.id
            && first.index === second.index
            && first.name === second.name
            && first.output === second.output
            && first.active === second.active
            && first.focused === second.focused
            && first.urgent === second.urgent
            && first.activeWindowId === second.activeWindowId;
    }

    function layoutWindowEqual(first, second): bool {
        if (!first || !second)
            return first === second;
        return Number(first.id) === Number(second.id)
            && (first.workspaceId === null) === (second.workspaceId === null)
            && Number(first.workspaceId) === Number(second.workspaceId)
            && Boolean(first.floating) === Boolean(second.floating)
            && root.pairEqual(first.layoutPosition, second.layoutPosition)
            && root.pairEqual(first.tileSize, second.tileSize);
    }

    function detailWindowEqual(first, second): bool {
        if (!first || !second)
            return first === second;
        return Number(first.id) === Number(second.id)
            && String(first.title) === String(second.title)
            && String(first.appId) === String(second.appId)
            && Boolean(first.focused) === Boolean(second.focused)
            && Boolean(first.urgent) === Boolean(second.urgent);
    }

    function windowEqual(first, second): bool {
        return first.id === second.id
            && first.title === second.title
            && first.appId === second.appId
            && first.workspaceId === second.workspaceId
            && first.focused === second.focused
            && first.floating === second.floating
            && first.urgent === second.urgent
            && root.pairEqual(first.layoutPosition, second.layoutPosition)
            && root.pairEqual(first.tileSize, second.tileSize);
    }

    function layoutWindowsEqual(first, second): bool {
        if (first.length !== second.length)
            return false;
        for (let index = 0; index < first.length; ++index) {
            if (!root.layoutWindowEqual(first[index], second[index]))
                return false;
        }
        return true;
    }

    function detailMapsEqual(first, second): bool {
        const firstKeys = Object.keys(first);
        const secondKeys = Object.keys(second);
        if (firstKeys.length !== secondKeys.length)
            return false;
        for (const key of firstKeys) {
            if (!Object.prototype.hasOwnProperty.call(second, key)
                    || !root.detailWindowEqual(first[key], second[key]))
                return false;
        }
        return true;
    }

    function publishWindowList(next): void {
        root.windows = next;

        const nextLayout = next.map(window => root.layoutWindow(window));
        if (!root.layoutWindowsEqual(root.layoutWindows, nextLayout)) {
            root.layoutWindows = nextLayout;
            root.layoutRevision += 1;
        }

        const nextDetails = {};
        for (const window of next)
            nextDetails[String(Number(window.id))] = root.detailWindow(window);
        if (!root.detailMapsEqual(root.windowDetailsById, nextDetails)) {
            root.windowDetailsById = nextDetails;
            root.detailsRevision += 1;
        }
    }

    function applyWorkspaceList(values) {
        const next = [];
        for (const value of values ?? []) {
            const workspace = root.normalizeWorkspace(value);
            if (workspace)
                next.push(workspace);
        }
        next.sort((a, b) => a.output === b.output ? a.index - b.index : a.output.localeCompare(b.output));
        if (next.length === root.workspaces.length) {
            let same = true;
            for (let i = 0; i < next.length; ++i) {
                if (!root.workspaceEqual(root.workspaces[i], next[i])) {
                    same = false;
                    break;
                }
            }
            if (same)
                return;
        }
        root.workspaces = next;
        root.workspaceRevision += 1;
    }

    function applyWindowList(values) {
        const next = [];
        for (const value of values ?? []) {
            const window = root.normalizeWindow(value);
            if (window)
                next.push(window);
        }
        root.publishWindowList(next);
    }

    function patchWorkspace(id, changes) {
        let changed = false;
        const next = root.workspaces.map(workspace => {
            if (workspace.id !== id)
                return workspace;
            const updated = Object.assign({}, workspace, changes);
            if (root.workspaceEqual(updated, workspace))
                return workspace;
            changed = true;
            return updated;
        });
        if (changed) {
            root.workspaces = next;
            root.workspaceRevision += 1;
        }
    }

    function activateWorkspace(id, focused) {
        let changed = false;
        const targetOutput = root.workspaceOutput(id);
        const next = root.workspaces.map(workspace => {
            const active = workspace.output === targetOutput
                ? workspace.id === id
                : workspace.active;
            const isFocused = focused ? workspace.id === id : workspace.focused;
            if (active === workspace.active && isFocused === workspace.focused)
                return workspace;
            changed = true;
            return Object.assign({}, workspace, { "active": active, "focused": isFocused });
        });
        if (changed) {
            root.workspaces = next;
            root.workspaceRevision += 1;
        }
    }

    function workspaceOutput(id): string {
        const workspace = root.workspaces.find(item => item.id === id);
        return workspace ? workspace.output : "";
    }

    function windowIndex(id): int {
        return root.windows.findIndex(item => item.id === Number(id));
    }

    function updateWindowAt(index, window): void {
        if (index < 0 || index >= root.windows.length)
            return;

        const previous = root.windows[index];
        if (root.windowEqual(previous, window))
            return;

        const nextWindows = root.windows.slice();
        nextWindows[index] = window;
        root.windows = nextWindows;

        const nextLayout = root.layoutWindows.slice();
        const newLayout = root.layoutWindow(window);
        if (!root.layoutWindowEqual(nextLayout[index], newLayout)) {
            nextLayout[index] = newLayout;
            root.layoutWindows = nextLayout;
            root.layoutRevision += 1;
        }

        const nextDetails = Object.assign({}, root.windowDetailsById);
        const key = String(Number(window.id));
        const newDetails = root.detailWindow(window);
        if (!root.detailWindowEqual(nextDetails[key], newDetails)) {
            nextDetails[key] = newDetails;
            root.windowDetailsById = nextDetails;
            root.detailsRevision += 1;
        }
    }

    function upsertWindow(value) {
        const window = root.normalizeWindow(value);
        if (!window)
            return;

        const index = root.windowIndex(window.id);
        if (index >= 0) {
            root.updateWindowAt(index, window);
            return;
        }

        const nextWindows = root.windows.slice();
        nextWindows.push(window);
        root.windows = nextWindows;

        const nextLayout = root.layoutWindows.slice();
        nextLayout.push(root.layoutWindow(window));
        root.layoutWindows = nextLayout;
        root.layoutRevision += 1;

        const nextDetails = Object.assign({}, root.windowDetailsById);
        nextDetails[String(Number(window.id))] = root.detailWindow(window);
        root.windowDetailsById = nextDetails;
        root.detailsRevision += 1;
    }

    function removeWindow(id) {
        const numericId = Number(id);
        const index = root.windowIndex(numericId);
        if (index < 0)
            return;

        const nextWindows = root.windows.slice();
        nextWindows.splice(index, 1);
        root.windows = nextWindows;

        const nextLayout = root.layoutWindows.slice();
        nextLayout.splice(index, 1);
        root.layoutWindows = nextLayout;
        root.layoutRevision += 1;

        const nextDetails = Object.assign({}, root.windowDetailsById);
        delete nextDetails[String(numericId)];
        root.windowDetailsById = nextDetails;
        root.detailsRevision += 1;
    }

    function patchWindow(id, changes) {
        const index = root.windowIndex(id);
        if (index < 0)
            return;
        root.updateWindowAt(index, Object.assign({}, root.windows[index], changes));
    }

    function patchWindowLayouts(changes) {
        const indexById = new Map();
        for (let index = 0; index < root.windows.length; ++index)
            indexById.set(root.windows[index].id, index);

        let nextWindows = null;
        let nextLayout = null;
        for (const change of changes ?? []) {
            const index = indexById.get(Number(change[0]));
            if (index === undefined)
                continue;
            const windowData = (nextWindows ?? root.windows)[index];
            const layout = change[1] ?? {};
            const layoutPosition = layout.pos_in_scrolling_layout ?? null;
            const tileSize = layout.tile_size ?? null;
            if (root.pairEqual(windowData.layoutPosition, layoutPosition)
                    && root.pairEqual(windowData.tileSize, tileSize))
                continue;

            if (nextWindows === null) {
                nextWindows = root.windows.slice();
                nextLayout = root.layoutWindows.slice();
            }
            nextWindows[index] = Object.assign({}, windowData, {
                "layoutPosition": layoutPosition,
                "tileSize": tileSize
            });
            nextLayout[index] = root.layoutWindow(nextWindows[index]);
        }

        if (nextWindows !== null) {
            root.windows = nextWindows;
            root.layoutWindows = nextLayout;
            root.layoutRevision += 1;
        }
    }

    function focusWindowState(id) {
        const targetId = id !== null ? Number(id) : null;
        let changed = false;
        const next = root.windows.map(window => {
            const focused = targetId !== null && window.id === targetId;
            if (window.focused === focused)
                return window;
            changed = true;
            return Object.assign({}, window, { "focused": focused });
        });
        if (!changed)
            return;

        root.windows = next;
        const nextDetails = Object.assign({}, root.windowDetailsById);
        for (const window of next) {
            const key = String(Number(window.id));
            const detail = root.detailWindow(window);
            if (!root.detailWindowEqual(nextDetails[key], detail))
                nextDetails[key] = detail;
        }
        root.windowDetailsById = nextDetails;
        root.detailsRevision += 1;
    }

    property Connections niriConnections: Connections {
        target: NiriIpc

        function onEventReceived(event) {
            if (!event || typeof event !== "object")
                return;
            const type = Object.keys(event)[0];
            const payload = event[type];
            switch (type) {
            case "WorkspacesChanged":
                root.applyWorkspaceList(payload?.workspaces);
                break;
            case "WorkspaceActivated":
                root.activateWorkspace(Number(payload?.id ?? 0), Boolean(payload?.focused));
                break;
            case "WorkspaceUrgencyChanged":
                root.patchWorkspace(Number(payload?.id ?? 0), { "urgent": Boolean(payload?.urgent) });
                break;
            case "WorkspaceActiveWindowChanged": {
                const activeWindowId = payload?.active_window_id === null || payload?.active_window_id === undefined
                    ? null : Number(payload.active_window_id);
                root.patchWorkspace(Number(payload?.workspace_id ?? 0), {
                    "activeWindowId": activeWindowId,
                    "occupied": activeWindowId !== null
                });
                break;
            }
            case "WindowsChanged":
                root.applyWindowList(payload?.windows);
                break;
            case "WindowOpenedOrChanged":
                root.upsertWindow(payload?.window);
                break;
            case "WindowClosed":
                root.removeWindow(payload?.id);
                break;
            case "WindowUrgencyChanged":
                root.patchWindow(Number(payload?.id ?? 0), { "urgent": Boolean(payload?.urgent) });
                break;
            case "WindowLayoutsChanged":
                root.patchWindowLayouts(payload?.changes);
                break;
            case "WindowFocusChanged":
                root.focusWindowState(payload?.id === null || payload?.id === undefined ? null : Number(payload.id));
                break;
            default:
                break;
            }
        }
    }
}
