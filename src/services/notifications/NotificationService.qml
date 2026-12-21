pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.src.core.settings

// Notification server and tracked history. Popups and the panel read the same
// notification list, which holds server-received and shell-originated entries.
Singleton {
    id: root

    readonly property bool ready: true
    readonly property var notificationModel: server.trackedNotifications
    readonly property var notifications: root.dismissalBatchActive
        ? root.dismissalBatchSnapshot
        : server.trackedNotifications.values.concat(root.shellNotifications)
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
    // Notifications created by the shell itself, newest last.
    property var shellNotifications: []
    property int _nextShellNotificationId: -1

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

    // Shell-originated notification. It is created in-process and merged into
    // the notification list, so it appears as a toast and in history without
    // spawning notify-send or round-tripping through D-Bus.
    function notify(summary, body, iconName): bool {
        const text = String(summary ?? "").trim();
        if (text.length === 0 || root.doNotDisturb)
            return false;

        const notification = shellNotificationComponent.createObject(root, {
            id: root._nextShellNotificationId,
            summary: text,
            body: String(body ?? ""),
            appIcon: String(iconName ?? ""),
            owner: root
        });
        if (notification === null)
            return false;
        root._nextShellNotificationId -= 1;
        root.shellNotifications = root.shellNotifications.concat([notification]);
        root.notificationReceived(notification);
        return true;
    }

    function isShellNotification(notification): bool {
        return notification !== null && notification !== undefined
            && root.shellNotifications.indexOf(notification) >= 0;
    }

    function removeShellNotification(notification): bool {
        const index = root.shellNotifications.indexOf(notification);
        if (index < 0)
            return false;
        const next = root.shellNotifications.slice();
        next.splice(index, 1);
        root.shellNotifications = next;
        Qt.callLater(() => notification.destroy());
        return true;
    }

    function isValidNotification(notification): bool {
        return root.isValid(notification);
    }

    function expire(notification): bool {
        if (!root.isValid(notification))
            return false;
        if (root.isShellNotification(notification))
            return root.removeShellNotification(notification);
        if (typeof notification.expire !== "function")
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
        root.dismissalBatchSnapshot = root.notifications.filter(notification => {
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
        if (root.isShellNotification(notification))
            return root.removeShellNotification(notification);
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

    Component {
        id: shellNotificationComponent

        ShellNotification {}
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
