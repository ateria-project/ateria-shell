pragma Singleton

import QtQuick
import Quickshell.Io
import Quickshell.Wayland
import Ateria.Session
import qs.platform.compositor
import qs.platform.media
import qs.platform.screenrecording
import qs.platform.settings

/*
 * Idle policy, suspend handling and the logind Lock bridge.
 *
 * Lock ownership lives in LockService. This service only decides *when* to
 * lock and suspends the machine; it never tracks a second lock state.
 */
QtObject {
    id: root

    enum IdleAction {
        DisplayOff,
        Lock,
        Suspend
    }

    readonly property bool initialized: root._initialized
    readonly property bool login1Available: SessionMonitor.available
    readonly property bool locked: LockService.active || SessionMonitor.lockedHint
    readonly property bool lockReady: LockService.ready || SessionMonitor.lockedHint
    readonly property bool sleeping: SessionMonitor.sleeping
    readonly property bool suspending: root._suspendRequested || SessionMonitor.sleeping
    readonly property string notice: LockService.notice

    readonly property bool playbackInhibited: SessionSettings.inhibitDuringPlayback && MprisService.isPlaying
    readonly property bool recordingInhibited: SessionSettings.inhibitDuringRecording && ScreenRecorderService.recording
    readonly property bool actionsInhibited: root.playbackInhibited || root.recordingInhibited

    property bool _initialized: false
    property bool _suspendRequested: false
    property bool _suspendInFlight: false
    property bool _suspendAfterLock: false
    property bool _resumeGuard: false
    property var pendingActions: ({})

    readonly property int actionDisplayOff: SessionService.DisplayOff
    readonly property int actionLock: SessionService.Lock
    readonly property int actionSuspend: SessionService.Suspend

    function initialize(): void {
        if (root._initialized)
            return;

        root._initialized = true;
        SessionMonitor.initialize();
        LockService.initialize();
        LockService.detectFallback();
    }

    function lock(): bool {
        root.initialize();

        if (root.locked)
            return true;

        // Show the built-in lock immediately. loginctl broadcasts the request
        // to other clients for session-wide lock semantics.
        LockService.lock();

        if (root.login1Available && !login1LockProcess.running)
            login1LockProcess.exec(["loginctl", "lock-session"]);

        return true;
    }

    function suspend(): bool {
        root.initialize();

        if (root.suspending || root._suspendInFlight)
            return false;

        root._suspendRequested = true;
        root.suspendFallbackTimer.restart();

        if (!root.lockReady) {
            root._suspendAfterLock = true;
            suspendLockTimeout.restart();
            root.lock();
            return true;
        }

        root.performSuspend();
        return true;
    }

    function performSuspend(): void {
        if (root._suspendInFlight)
            return;

        root._suspendInFlight = true;
        root._suspendRequested = true;
        root.suspendFallbackTimer.restart();
        suspendProcess.exec(["systemctl", "suspend"]);
    }

    function finishSuspendAfterLock(): void {
        if (!root._suspendAfterLock)
            return;

        suspendLockTimeout.stop();
        root._suspendAfterLock = false;
        // One frame for the lock surface to reach the compositor before sleep.
        suspendAfterLockTimer.restart();
    }

    function turnOffDisplay(): bool {
        if (NiriService.available) {
            NiriService.powerOffMonitors();
            return true;
        }

        displayOffFallback.exec(["niri", "msg", "action", "power-off-monitors"]);
        return true;
    }

    function markPending(action: int): void {
        const next = Object.assign({}, root.pendingActions);
        next[String(action)] = true;
        root.pendingActions = next;
    }

    function clearPending(action: int): void {
        if (!root.pendingActions[String(action)])
            return;

        const next = Object.assign({}, root.pendingActions);
        delete next[String(action)];
        root.pendingActions = next;
    }

    function isPending(action: int): bool {
        return root.pendingActions[String(action)] === true;
    }

    function handleIdle(action: int): void {
        if (root.actionsInhibited) {
            root.markPending(action);
            return;
        }

        root.clearPending(action);
        root.performIdleAction(action);
    }

    function performIdleAction(action: int): void {
        switch (action) {
        case root.actionDisplayOff:
            root.turnOffDisplay();
            break;
        case root.actionLock:
            root.lock();
            break;
        case root.actionSuspend:
            root.suspend();
            break;
        }
    }

    function evaluatePendingActions(): void {
        if (root.actionsInhibited)
            return;

        if (root.isPending(root.actionDisplayOff) && displayOffMonitor.isIdle) {
            root.clearPending(root.actionDisplayOff);
            root.turnOffDisplay();
        }

        if (root.isPending(root.actionLock) && lockMonitor.isIdle) {
            root.clearPending(root.actionLock);
            root.lock();
        }

        if (root.isPending(root.actionSuspend) && suspendMonitor.isIdle) {
            root.clearPending(root.actionSuspend);
            root.suspend();
        }
    }

    function resetIdleTimers(): void {
        // Do not count suspended time as idle time and re-run the policy
        // immediately after resume.
        root._resumeGuard = true;
        resumeGuardTimer.restart();
    }

    function reportSuspendFailure(): void {
        const message = qsTr("The system could not suspend.");
        console.warn("SessionService: " + message);
        failureNotifier.exec(["notify-send", "-u", "critical", "-a", "Ateria", qsTr("Suspend failed"), message]);
    }

    Component.onCompleted: root.initialize()

    onActionsInhibitedChanged: {
        if (!root.actionsInhibited)
            root.evaluatePendingActions();
    }

    onLockedChanged: {
        if (!root.locked)
            root.resetIdleTimers();
    }

    // Idle policy -----------------------------------------------------------
    property IdleMonitor displayOffMonitor: IdleMonitor {
        id: displayOffMonitor

        enabled: root.initialized
            && SessionSettings.displayOffMinutes > 0
            && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.displayOffMinutes) * 60
        respectInhibitors: true

        onIsIdleChanged: {
            if (isIdle)
                root.handleIdle(root.actionDisplayOff);
            else
                root.clearPending(root.actionDisplayOff);
        }
    }

    property IdleMonitor lockMonitor: IdleMonitor {
        id: lockMonitor

        enabled: root.initialized
            && SessionSettings.lockMinutes > 0
            && !root.locked
            && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.lockMinutes) * 60
        respectInhibitors: true

        onIsIdleChanged: {
            if (isIdle)
                root.handleIdle(root.actionLock);
            else
                root.clearPending(root.actionLock);
        }
    }

    property IdleMonitor suspendMonitor: IdleMonitor {
        id: suspendMonitor

        enabled: root.initialized
            && SessionSettings.suspendEnabled
            && SessionSettings.suspendMinutes > 0
            && !root.suspending
            && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.suspendMinutes) * 60
        respectInhibitors: true

        onIsIdleChanged: {
            if (isIdle)
                root.handleIdle(root.actionSuspend);
            else
                root.clearPending(root.actionSuspend);
        }
    }

    property Timer resumeGuardTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: root._resumeGuard = false
    }

    // Process helpers -------------------------------------------------------
    property Process login1LockProcess: Process {
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("SessionService: loginctl lock-session failed; the built-in lock is unaffected");
        }
    }

    property Process suspendProcess: Process {
        onExited: (exitCode, exitStatus) => {
            root._suspendInFlight = false;

            if (exitCode !== 0) {
                root._suspendRequested = false;
                root.suspendFallbackTimer.stop();
                root.reportSuspendFailure();
            }
        }
    }

    property Process displayOffFallback: Process {}

    property Process failureNotifier: Process {}

    property Timer suspendAfterLockTimer: Timer {
        interval: 500
        repeat: false
        onTriggered: root.performSuspend()
    }

    property Timer suspendLockTimeout: Timer {
        // A manual suspend must still complete when locking fails silently.
        interval: 6000
        repeat: false
        onTriggered: {
            if (root._suspendAfterLock)
                root.finishSuspendAfterLock();
        }
    }

    property Timer suspendFallbackTimer: Timer {
        // logind's PrepareForSleep signal clears this on resume. The timeout is
        // only for systems without logind integration.
        interval: 60000
        repeat: false
        onTriggered: {
            if (!SessionMonitor.sleeping) {
                root._suspendRequested = false;
                root._suspendInFlight = false;
            }
        }
    }

    property Connections sessionConnections: Connections {
        target: SessionMonitor

        function onLockRequested(): void {
            if (!root.locked)
                LockService.lock();
        }

        function onPrepareForSleep(sleeping): void {
            if (sleeping) {
                root._suspendRequested = true;

                // Lid-close and external suspend requests must not resume into
                // an unlocked session.
                if (!root.locked)
                    LockService.lock();
                return;
            }

            root._suspendRequested = false;
            root._suspendInFlight = false;
            root._suspendAfterLock = false;
            root.suspendAfterLockTimer.stop();
            root.suspendLockTimeout.stop();
            root.suspendFallbackTimer.stop();
            root.resetIdleTimers();
        }
    }

    property Connections lockServiceConnections: Connections {
        target: LockService

        function onReadyChanged(): void {
            if (LockService.ready && root._suspendAfterLock)
                root.finishSuspendAfterLock();
        }
    }
}
