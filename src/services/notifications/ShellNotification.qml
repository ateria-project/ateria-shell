import QtQuick
import Quickshell.Services.Notifications

// A notification created by the shell itself, such as a timer or recording
// alert. It mirrors the read-only API of Quickshell's Notification so cards,
// grouping and the toast overlay handle both kinds the same way.
QtObject {
    id: root

    required property int id

    property bool tracked: true
    property bool lastGeneration: false
    property int expireTimeout: 5000
    property string appName: "Ateria"
    property string appIcon: ""
    property string summary: ""
    property string body: ""
    property int urgency: NotificationUrgency.Normal
    property var actions: []
    property bool hasActionIcons: false
    property bool resident: false
    // Shell notifications are never transient. `transient` is a reserved QML
    // keyword and cannot be declared here; consumers read it as undefined,
    // which is falsy, matching the non-transient behavior.
    property string desktopEntry: ""
    property string image: ""
    property bool hasInlineReply: false
    property string inlineReplyPlaceholder: ""
    property var hints: ({})

    // The owning NotificationService drops this object from its list.
    property var owner: null

    signal closed(int reason)

    function expire(): void {
        if (root.owner)
            root.owner.removeShellNotification(root);
    }

    function dismiss(): void {
        if (root.owner)
            root.owner.removeShellNotification(root);
    }

    function sendInlineReply(replyText: string): void {
    }
}
