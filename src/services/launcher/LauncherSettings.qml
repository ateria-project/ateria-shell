pragma Singleton

import QtQuick
import Ateria.Search
import qs.src.core.settings

// Launcher usage history. The native search model already understands the
// `key -> { count, lastLaunched }` map; this singleton records launches and
// caps how many entries are retained.
QtObject {
    id: root

    readonly property int maximumHistoryEntries: 200
    readonly property var usageHistory: SettingsStore.value("launcher", "usageHistory") ?? ({})

    function hasOwn(object, key): bool {
        return object !== null && object !== undefined
            && Object.prototype.hasOwnProperty.call(object, key);
    }

    function prunedHistory(history): var {
        const keys = Object.keys(history);
        keys.sort((left, right) => {
            const leftRecord = history[left];
            const rightRecord = history[right];
            if (leftRecord.lastLaunched !== rightRecord.lastLaunched)
                return rightRecord.lastLaunched - leftRecord.lastLaunched;
            return rightRecord.count - leftRecord.count;
        });

        const pruned = {};
        const retained = keys.slice(0, root.maximumHistoryEntries);
        for (const key of retained)
            pruned[key] = history[key];
        return pruned;
    }

    function recordLaunch(desktopEntry): bool {
        if (!desktopEntry || !SettingsStore.ready)
            return false;

        const key = LauncherSearch.applicationKey(desktopEntry);
        if (key.length === 0)
            return false;

        const history = Object.assign({}, root.usageHistory);
        const previous = root.hasOwn(history, key) ? history[key] : null;
        history[key] = {
            count: previous ? Math.min(1000000, Number(previous.count ?? 0) + 1) : 1,
            lastLaunched: Date.now()
        };
        return SettingsStore.setValue("launcher", "usageHistory", root.prunedHistory(history));
    }
}
