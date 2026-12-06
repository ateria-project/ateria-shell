pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.src.core.settings

// Notification server and tracked history. Popups and the panel read the same
// tracked model; there is no second copy of notification state.
Singleton {
    id: root

    readonly property bool ready: true
    readonly property var notificationModel: server.trackedNotifications
    readonly property var notifications: root.dismissalBatchActive
        ? root.dismissalBatchSnapshot
        : server.trackedNotifications.values
    readonly property var nonTransientNotifications: root.notifications.filter(notification => {
        return notification && !notification.transient;
    })
    readonly property int count: root.notifications.length
    readonly property int nonTransientCount: root.nonTransientNotifications.length
    readonly property bool hasNotifications: root.count > 0
    readonly property bool hasNonTransientNotifications: root.nonTransientCount > 0
    readonly property bool doNotDisturb: SettingsStore.value("notifications", "doNotDisturb") === true

    property bool dismissalBatchActive: false
    property var dismissalBatchSnapshot: []
    property string lastError: ""
    property var _queue: []
    property bool _sending: false

    signal notificationReceived(var notification)

    function initialize() {
        // Constructing the server claims org.freedesktop.Notifications.
        return server !== null;
    }

    function setDoNotDisturb(value: bool): bool {
        return SettingsStore.setValue("notifications", "doNotDisturb", value);
    }

    function toggleDoNotDisturb(): bool {
        return root.setDoNotDisturb(!root.doNotDisturb);
    }

    // Shell-originated notification. `notify-send` goes through the same
    // server, so it lands in the tracked history and appears as a toast.
    function notify(summary, body, iconName): bool {
        const text = String(summary ?? "").trim();
        if (text.length === 0 || root.doNotDisturb)
            return false;

        root._queue = root._queue.concat([{
            summary: text,
            body: String(body ?? ""),
            icon: String(iconName ?? "")
        }]);
        root.sendNext();
        return true;
    }

    function sendNext(): void {
        if (root._sending || root._queue.length === 0)
            return;

        const next = root._queue[0];
        root._queue = root._queue.slice(1);
        root._sending = true;

        const args = ["--app-name=Ateria", "--urgency=normal"];
        if (next.icon.length > 0)
            args.push("--icon=" + next.icon);
        args.push("--", next.summary, next.body);
        notifyProcess.exec(args);
    }

    function isValidNotification(notification): bool {
        return root.isValid(notification);
    }

    function expire(notification): bool {
        if (!root.isValid(notification) || typeof notification.expire !== "function")
            return false;
        notification.expire();
        return true;
    }

    function dismissMany(notifications): bool {
        const list = notifications ? notifications.slice() : [];
        if (list.length === 0)
            return true;
        if (list.length === 1)
            return root.dismiss(list[0]);

        const dismissedIds = {};
        for (const notification of list) {
            if (notification)
                dismissedIds[String(notification.id)] = true;
        }

        // Keep the model stable while the visible cards run their exit
        // animations. The panel reconciles after the batch ends.
        root.dismissalBatchSnapshot = server.trackedNotifications.values.filter(notification => {
            return !dismissedIds[String(notification.id)];
        });
        root.dismissalBatchActive = true;

        let success = true;
        try {
            for (const notification of list)
                success = root.dismiss(notification) && success;
        } finally {
            root.dismissalBatchActive = false;
            root.dismissalBatchSnapshot = [];
        }
        return success;
    }

    function isValid(notification): bool {
        return notification !== null && notification !== undefined && typeof notification.dismiss === "function";
    }

    function dismiss(notification): bool {
        if (!root.isValid(notification))
            return false;
        notification.dismiss();
        return true;
    }

    function dismissAll(): void {
        root.dismissMany(root.notifications);
    }

    function invokeAction(action): bool {
        if (!action || typeof action.invoke !== "function")
            return false;
        action.invoke();
        return true;
    }

    property Process notifyProcess: Process {
        stderr: StdioCollector {
            id: notifyError
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            root._sending = false;
            if (exitCode !== 0) {
                root.lastError = String(notifyError.text || "").trim()
                    || "Could not send the notification";
            }
            root.sendNext();
        }
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false

        onNotification: notification => {
            notification.tracked = true;
            root.notificationReceived(notification);
            if (notification.transient && root.doNotDisturb)
                notification.expire();
        }
    }
}
