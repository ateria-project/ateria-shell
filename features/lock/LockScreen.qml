import QtQuick
import Quickshell.Wayland
import qs.platform.session

/*
 * Built-in session lock. WlSessionLock implements the standard Wayland
 * ext-session-lock protocol and creates one surface per output.
 *
 * LockService owns the state machine. retryPending briefly releases the attempt
 * so the compositor can hand the lock back when it was refused or lost.
 */
WlSessionLock {
    id: root

    locked: LockService.builtInActive && !LockService.retryPending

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
