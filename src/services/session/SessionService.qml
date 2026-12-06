pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Ateria.Session
import qs.src.services.brightness
import qs.src.services.media
import qs.src.services.screenrecording

// Idle policy, suspend gating and the logind lock bridge. Lock ownership lives
// in LockService; this service only decides when to lock and suspend.
QtObject {
    id: root

    enum Action {
        DisplayOff,
        Lock,
        Suspend
    }

    readonly property bool initialized: root._initialized
    readonly property bool locked: LockService.active || SessionMonitor.lockedHint
    readonly property bool lockReady: LockService.ready || SessionMonitor.lockedHint
    readonly property bool sleeping: SessionMonitor.sleeping
    readonly property bool suspending: root._suspendRequested || SessionMonitor.sleeping
    readonly property string notice: root._notice.length > 0 ? root._notice : LockService.notice

    readonly property bool playbackInhibited: SessionSettings.inhibitDuringPlayback && MediaService.playing
    readonly property bool recordingInhibited: SessionSettings.inhibitDuringRecording && ScreenRecorderService.recording
    readonly property bool actionsInhibited: root.playbackInhibited || root.recordingInhibited

    property bool _initialized: false
    property bool _suspendRequested: false
    property bool _suspendInFlight: false
    property bool _suspendAfterLock: false
    property bool _resumeGuard: false
    property string _notice: ""
    property var _pending: ({})
    property bool _dimActive: false
    property int _dimAction: -1
    property var _dimSavedBrightness: ({})

    function initialize() {
        if (root._initialized)
            return;
        root._initialized = true;
        SessionMonitor.initialize();
        LockService.initialize();
        if (SessionMonitor.lockedHint && LockService.phase === LockService.Idle)
            LockService.lock();
    }

    function lock(): bool {
        root.initialize();
        if (root.locked)
            return true;

        LockService.lock();
        if (!login1LockProcess.running)
            login1LockProcess.exec(["loginctl", "lock-session"]);
        return true;
    }

    function suspend(): bool {
        root.initialize();
        if (root.suspending || root._suspendInFlight)
            return false;

        root._suspendRequested = true;
        root._notice = "";
        if (!root.lockReady) {
            root._suspendAfterLock = true;
            root.lock();
            suspendLockTimeout.restart();
            return true;
        }

        root.performSuspend();
        return true;
    }

    function performSuspend() {
        if (root._suspendInFlight)
            return;
        root._suspendInFlight = true;
        root._suspendRequested = true;
        suspendProcess.exec(["systemctl", "suspend"]);
    }

    function finishSuspendAfterLock() {
        if (!root._suspendAfterLock)
            return;

        suspendLockTimeout.stop();
        root._suspendAfterLock = false;

        // Fail closed: never suspend into an unlocked session.
        if (!root.lockReady) {
            root._suspendRequested = false;
            root._notice = "Suspend cancelled: the session lock did not become ready.";
            return;
        }

        suspendAfterLockTimer.restart();
    }

    function turnOffDisplay(): bool {
        if (displayOffProcess.running)
            return false;
        displayOffProcess.exec(["niri", "msg", "action", "power-off-monitors"]);
        return true;
    }

    function isPending(action: int): bool {
        return root._pending[String(action)] === true;
    }

    function markPending(action: int) {
        root._pending[String(action)] = true;
    }

    function clearPending(action: int) {
        if (root._pending[String(action)] === true) {
            const next = Object.assign({}, root._pending);
            delete next[String(action)];
            root._pending = next;
        }
    }

    function handleIdle(action: int) {
        if (root.actionsInhibited) {
            root.markPending(action);
            return;
        }
        root.clearPending(action);
        root.performAction(action);
    }

    function performAction(action: int) {
        if (action === SessionService.DisplayOff || action === SessionService.Suspend)
            root.beginIdleDim(action);
        else
            root.performActionNow(action);
    }

    function performActionNow(action: int) {
        switch (action) {
        case SessionService.DisplayOff: root.turnOffDisplay(); break;
        case SessionService.Lock: root.lock(); break;
        case SessionService.Suspend: root.suspend(); break;
        }
    }

    function beginIdleDim(action: int) {
        const seconds = Math.max(0, Number(SessionSettings.idleDimSeconds));
        if (seconds === 0 || !BrightnessService.available) {
            root.performActionNow(action);
            return;
        }

        if (Object.keys(root._dimSavedBrightness).length === 0) {
            const saved = {};
            for (const display of BrightnessService.displays) {
                if (!display || display.available === false)
                    continue;
                const id = String(display.id ?? "");
                if (id.length === 0)
                    continue;
                saved[id] = Number(display.brightness);
                const minimum = display.type === "internal"
                    ? BrightnessService.minimumInternalBrightness
                    : BrightnessService.minimumExternalBrightness;
                BrightnessService.setBrightness(id, minimum);
            }
            if (Object.keys(saved).length === 0) {
                root.performActionNow(action);
                return;
            }
            root._dimSavedBrightness = saved;
        }

        root._dimActive = true;
        root._dimAction = action;
        idleDimTimer.interval = Math.max(1, Math.round(seconds)) * 1000;
        idleDimTimer.restart();
    }

    function cancelIdleDim() {
        idleDimTimer.stop();
        root._dimActive = false;
        root._dimAction = -1;
        root.restoreIdleBrightness();
    }

    function restoreIdleBrightness() {
        const saved = root._dimSavedBrightness;
        if (!saved || Object.keys(saved).length === 0)
            return;

        root._dimSavedBrightness = ({});
        for (const id of Object.keys(saved))
            BrightnessService.setBrightness(id, Number(saved[id]));
    }

    function evaluatePending() {
        if (root.actionsInhibited)
            return;
        if (root.isPending(SessionService.DisplayOff) && displayOffMonitor.isIdle) {
            root.clearPending(SessionService.DisplayOff);
            root.performAction(SessionService.DisplayOff);
        }
        if (root.isPending(SessionService.Lock) && lockMonitor.isIdle) {
            root.clearPending(SessionService.Lock);
            root.performAction(SessionService.Lock);
        }
        if (root.isPending(SessionService.Suspend) && suspendMonitor.isIdle) {
            root.clearPending(SessionService.Suspend);
            root.performAction(SessionService.Suspend);
        }
    }

    function resetIdleTimers() {
        root.cancelIdleDim();
        root._resumeGuard = true;
        resumeGuardTimer.restart();
    }

    onActionsInhibitedChanged: {
        if (root.actionsInhibited) {
            if (root._dimAction >= 0)
                root.markPending(root._dimAction);
            root.cancelIdleDim();
        } else {
            root.evaluatePending();
        }
    }

    onLockedChanged: {
        if (!root.locked)
            root.resetIdleTimers();
    }

    property IdleMonitor displayOffMonitor: IdleMonitor {
        id: displayOffMonitor
        enabled: root.initialized && SessionSettings.displayOffMinutes > 0 && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.displayOffMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle) {
                root.handleIdle(SessionService.DisplayOff);
            } else {
                root.clearPending(SessionService.DisplayOff);
                root.cancelIdleDim();
            }
        }
    }

    property IdleMonitor lockMonitor: IdleMonitor {
        id: lockMonitor
        enabled: root.initialized && SessionSettings.lockMinutes > 0 && !root.locked && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.lockMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle)
                root.handleIdle(SessionService.Lock);
            else
                root.clearPending(SessionService.Lock);
        }
    }

    property IdleMonitor suspendMonitor: IdleMonitor {
        id: suspendMonitor
        enabled: root.initialized && SessionSettings.suspendEnabled
            && SessionSettings.suspendMinutes > 0 && !root.suspending && !root._resumeGuard
        timeout: Math.max(1, SessionSettings.suspendMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle) {
                root.handleIdle(SessionService.Suspend);
            } else {
                root.clearPending(SessionService.Suspend);
                root.cancelIdleDim();
            }
        }
    }

    property Timer idleDimTimer: Timer {
        repeat: false
        onTriggered: {
            const action = root._dimAction;
            root._dimActive = false;
            root._dimAction = -1;
            if (action >= 0)
                root.performActionNow(action);
        }
    }

    property Timer resumeGuardTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: root._resumeGuard = false
    }

    property Timer suspendAfterLockTimer: Timer {
        interval: 400
        repeat: false
        onTriggered: root.performSuspend()
    }

    property Timer suspendLockTimeout: Timer {
        interval: 6000
        repeat: false
        onTriggered: {
            if (!root._suspendAfterLock)
                return;
            root._suspendAfterLock = false;
            root._suspendRequested = false;
            root._notice = "Suspend cancelled: the session lock did not become ready.";
        }
    }

    property Process login1LockProcess: Process {
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("SessionService: loginctl lock-session failed; the built-in lock is unaffected");
        }
    }

    property Process suspendProcess: Process {
        stderr: StdioCollector {
            id: suspendError
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            root._suspendInFlight = false;
            if (exitCode !== 0) {
                root._suspendRequested = false;
                root.restoreIdleBrightness();
                root._notice = String(suspendError.text || "").trim() || "The system could not suspend.";
                console.warn("SessionService:", root._notice);
            }
        }
    }

    property Process displayOffProcess: Process {}

    property Connections sessionConnections: Connections {
        target: SessionMonitor

        function onLockRequested() {
            if (!root.locked)
                LockService.lock();
        }

        function onPrepareForSleep(sleeping) {
            if (sleeping) {
                root.idleDimTimer.stop();
                root._dimActive = false;
                root._dimAction = -1;
                root._suspendRequested = true;
                if (!root.locked)
                    LockService.lock();
                return;
            }

            root._suspendRequested = false;
            root._suspendInFlight = false;
            root._suspendAfterLock = false;
            suspendAfterLockTimer.stop();
            suspendLockTimeout.stop();
            root.restoreIdleBrightness();
            root.resetIdleTimers();
        }
    }

    property Connections lockConnections: Connections {
        target: LockService

        function onReadyChanged() {
            if (LockService.ready && root._suspendAfterLock)
                root.finishSuspendAfterLock();
        }
    }
}
