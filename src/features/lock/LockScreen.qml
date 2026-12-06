import QtQuick
import Quickshell.Wayland
import qs.src.services.session

// The compositor lock stays requested for every active phase. If the compositor
// cannot secure it, LockService enters `failed` and the session is not released.
WlSessionLock {
    id: root

    locked: LockService.phase === LockService.Acquiring
        || LockService.phase === LockService.Locked
        || LockService.phase === LockService.Failed

    onSecureChanged: LockService.setSecure(root.secure)

    WlSessionLockSurface {
        id: surface

        color: "transparent"

        LockSurface {
            anchors.fill: parent
            screen: surface.screen
        }
    }
}
