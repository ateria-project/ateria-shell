pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Ateria.Session

/*
 * Session lock coordinator.
 *
 * This is the only owner of lock state. It covers:
 *  - the built-in WlSessionLock acquire/retry lifecycle,
 *  - PAM authentication with a hard timeout,
 *  - the detached LockGuardian that covers shell crashes/freezes,
 *  - handing off to an external locker when the built-in path cannot work,
 *  - logind's LockedHint.
 *
 * SessionService only owns idle policy and suspend; it calls lock() here and
 * watches ready/active for its own decisions.
 */
Singleton {
    id: root

    enum Phase {
        Idle,
        Acquiring,
        Locked,
        Unlocking,
        External
    }

    readonly property int maxAcquireAttempts: 3
    readonly property int acquireTimeoutMs: 4000
    readonly property int authTimeoutMs: 15000
    readonly property int externalStartTimeoutMs: 5000

    property int phase: LockService.Idle
    readonly property bool active: root.phase !== LockService.Idle
    readonly property bool builtInActive: root.phase === LockService.Acquiring
        || root.phase === LockService.Locked
        || root.phase === LockService.Unlocking
    readonly property bool secure: root.phase === LockService.Locked
    readonly property bool acquiring: root.phase === LockService.Acquiring
    readonly property bool unlocking: root.phase === LockService.Unlocking
    readonly property bool ready: root.secure || root.phase === LockService.External
    readonly property bool retryPending: root._retryPending
    readonly property bool authenticating: root._authenticating
    readonly property bool promptEnabled: root.phase === LockService.Locked
        && !root._authenticating
        && !root._retryPending
    readonly property string errorMessage: root._error
    readonly property string notice: root._unavailable ? root._notice : ""
    readonly property bool guardianLoaded: typeof LockGuardian !== "undefined"
    readonly property string guardianError: root.guardianLoaded
        ? LockGuardian.lastError
        : qsTr("The lock guardian module is not loaded. Restart the shell to enable crash recovery.")
    readonly property bool fallbackAvailable: root.fallbackCommand.length > 0
    readonly property string userName: String(Quickshell.env("USER") ?? "").trim()

    // Shared by every output.
    property string passwordBuffer: ""
    property bool revealPassword: false
    property int resultRevision: 0

    property string fallbackCommand: ""
    property bool _started: false
    property bool _retryPending: false
    property bool _authenticating: false
    property bool _unavailable: false
    property bool _startupRecovery: false
    property bool _fallbackAttempted: false
    property bool _externalStarted: false
    property bool _hintSet: false
    property int _acquireAttempts: 0
    property int _authTimeouts: 0
    property string _error: ""
    property string _notice: ""
    property string _pendingPassword: ""
    property bool _pendingResponse: false
    property string _pamMessage: ""

    Component.onCompleted: root.initialize()

    function _guardianPrepare(): void {
        if (root.guardianLoaded)
            LockGuardian.prepare();
    }

    function _guardianBegin(): void {
        if (root.guardianLoaded)
            LockGuardian.begin(root.fallbackCommand, root.authTimeoutMs);
    }

    function _guardianStop(): void {
        if (root.guardianLoaded)
            LockGuardian.stop();
    }

    function initialize(): void {
        if (root._started)
            return;

        root._started = true;
        root._guardianPrepare();
        root.detectFallback();
        // The shell environment can still be settling during singleton
        // construction; re-check once the event loop starts.
        Qt.callLater(root.detectFallback);

        // A shell restarted while logind still reports a locked session must
        // re-acquire the compositor lock instead of showing the desktop.
        if (SessionMonitor.lockedHint)
            root._startAcquire(true);
    }

    function detectFallback(): void {
        for (const candidate of ["swaylock", "gtklock", "hyprlock"]) {
            const path = SessionMonitor.findExecutable(candidate);
            if (path.length > 0) {
                root.fallbackCommand = path;
                return;
            }
        }
        root.fallbackCommand = "";
    }

    function lock(): void {
        root.initialize();
        if (root.phase !== LockService.Idle)
            return;

        root._startAcquire(false);
    }

    function setSecure(value: bool): void {
        if (value) {
            if (root.phase !== LockService.Acquiring && root.phase !== LockService.Locked)
                return;

            acquireTimer.stop();
            retryTimer.stop();
            root._retryPending = false;
            root._acquireAttempts = 0;
            root._startupRecovery = false;
            root._unavailable = false;
            root._notice = "";
            root._setPhase(LockService.Locked);
            return;
        }

        if (root.phase !== LockService.Locked || root._retryPending)
            return;

        root._setPhase(LockService.Acquiring);
        root._handleLockLost();
    }

    function finishUnlock(): void {
        if (root.phase !== LockService.Unlocking)
            return;

        unlockFallback.stop();
        root._setPhase(LockService.Idle);
    }

    function appendInput(text): void {
        if (!root.promptEnabled)
            return;

        const value = String(text ?? "");
        if (value.length === 0 || root.passwordBuffer.length >= 512)
            return;

        root._error = "";
        root.passwordBuffer += value.slice(0, 512 - root.passwordBuffer.length);
    }

    function backspace(): void {
        if (!root.promptEnabled || root.passwordBuffer.length === 0)
            return;

        root._error = "";
        root.passwordBuffer = root.passwordBuffer.slice(0, -1);
    }

    function clearBuffer(): void {
        root.passwordBuffer = "";
        root._error = "";
    }

    function submitBuffer(): void {
        if (!root.promptEnabled)
            return;

        root._pendingPassword = root.passwordBuffer;
        root._pendingResponse = true;
        root.passwordBuffer = "";
        root._error = "";
        root._pamMessage = "";
        root._startAuthentication();
    }

    function _startAcquire(startupRecovery: bool): void {
        root._resetPrompt();
        root._resetSessionState();
        root._guardianStop();
        root._startupRecovery = startupRecovery;
        // Do not hand off during startup recovery: another locker may already
        // own the compositor lock.
        root._fallbackAttempted = startupRecovery;
        root._setPhase(LockService.Acquiring);
        acquireTimer.restart();
    }

    function _setPhase(next: int): void {
        if (root.phase === next)
            return;

        root.phase = next;

        if (next === LockService.Locked || next === LockService.External)
            root._setLockedHint(true);
        else if (next === LockService.Idle)
            root._setLockedHint(false);

        if (next === LockService.Locked) {
            root.detectFallback();
            root._guardianBegin();
        } else if (next === LockService.Idle || next === LockService.External) {
            root._guardianStop();
        }

        // Acquiring and Unlocking keep the guardian alive: a lock loss or a
        // crash during either transition must not leave the session stranded.
    }

    function _setLockedHint(locked: bool): void {
        if (locked) {
            if (SessionMonitor.setLockedHint(true))
                root._hintSet = true;
            return;
        }

        if (!root._hintSet)
            return;

        SessionMonitor.setLockedHint(false);
        root._hintSet = false;
    }

    function _resetSessionState(): void {
        acquireTimer.stop();
        retryTimer.stop();
        unlockFallback.stop();
        root._retryPending = false;
        root._acquireAttempts = 0;
        root._authTimeouts = 0;
        root._unavailable = false;
        root._notice = "";
        root._error = "";
    }

    function _resetPrompt(): void {
        authTimer.stop();
        root._authenticating = false;
        root._pendingPassword = "";
        root._pendingResponse = false;
        root._pamMessage = "";
        root._error = "";
        root.passwordBuffer = "";
        root.revealPassword = false;

        if (pam.active)
            pam.abort();
    }

    function _handleLockLost(): void {
        if (++root._acquireAttempts > root.maxAcquireAttempts) {
            root._fallbackOrFail();
            return;
        }

        root._retryPending = true;
        retryTimer.restart();
    }

    function _retryAcquire(): void {
        if (root.phase !== LockService.Acquiring)
            return;

        root._retryPending = false;
        acquireTimer.restart();
    }

    function _fallbackOrFail(): void {
        acquireTimer.stop();
        retryTimer.stop();
        root._retryPending = false;

        if (root._startupRecovery) {
            // Something else already owns the session lock. Leave it alone.
            root._setPhase(LockService.Idle);
            return;
        }

        if (!root._fallbackAttempted && root._startExternalLocker())
            return;

        root._unavailable = true;
        root._notice = root.fallbackAvailable
            ? qsTr("The built-in and external lockers both failed.")
            : qsTr("The lock screen could not start and no external locker was found. Install swaylock, gtklock or hyprlock as a fallback.");
        root._error = root._notice;
        root._setPhase(LockService.Idle);
    }

    function _startExternalLocker(): bool {
        root.detectFallback();
        if (!root.fallbackAvailable || externalProcess.running)
            return false;

        root._fallbackAttempted = true;
        root._externalStarted = false;
        root._unavailable = false;
        root._notice = "";
        root._setPhase(LockService.External);
        externalProcess.exec([root.fallbackCommand]);
        externalStartTimer.restart();
        return true;
    }

    function _relockBuiltIn(): void {
        if (root.phase === LockService.Acquiring || root.phase === LockService.Locked)
            return;

        root._acquireAttempts = 0;
        root._retryPending = false;
        root._unavailable = false;
        root._notice = "";
        root._error = "";
        root._resetPrompt();
        root._setPhase(LockService.Acquiring);
        acquireTimer.restart();
    }

    function _beginUnlock(): void {
        if (root.phase !== LockService.Locked)
            return;

        root._unavailable = false;
        root._notice = "";
        root._resetPrompt();
        root._setPhase(LockService.Unlocking);
        unlockFallback.restart();
    }

    function _startAuthentication(): void {
        if (root.phase !== LockService.Locked)
            return;

        if (root._authenticating)
            return;

        if (pam.active)
            pam.abort();

        root._authenticating = true;
        if (!pam.start()) {
            root._authFailed(qsTr("Authentication is unavailable. Install a working PAM configuration or use an external locker."));
            return;
        }

        authTimer.restart();
    }

    function _authFailed(message: string): void {
        authTimer.stop();
        if (pam.active)
            pam.abort();
        root._authenticating = false;
        root._pendingPassword = "";
        root._pendingResponse = false;
        root._error = message;
        root.resultRevision += 1;

        if (!root._fallbackAttempted && root._startExternalLocker())
            return;

        root._unavailable = true;
        root._notice = root.fallbackAvailable
            ? qsTr("Authentication failed and the external locker also failed.")
            : qsTr("Authentication failed and no external locker was found. Install swaylock, gtklock or hyprlock as a fallback.");
    }

    PamContext {
        id: pam

        config: "ateria-lock"
        configDirectory: Quickshell.shellPath("assets/pam.d")
        user: root.userName

        onResponseRequiredChanged: {
            if (!pam.responseRequired)
                return;

            if (root._pendingResponse) {
                const pending = root._pendingPassword;
                root._pendingPassword = "";
                root._pendingResponse = false;
                pam.respond(pending);
                return;
            }

            root._authFailed(qsTr("Authentication requires input this lock screen cannot provide."));
            if (pam.active)
                pam.abort();
        }

        // Non-prompt messages, such as a faillock lockout notice.
        onPamMessage: {
            const message = String(pam.message ?? "").trim();
            if (!pam.responseRequired && message.length > 0) {
                root._pamMessage = root._pamMessage.length > 0
                    ? root._pamMessage + "\n" + message
                    : message;
                root._error = root._pamMessage;
            }
        }

        onCompleted: result => {
            authTimer.stop();
            if (!root._authenticating || root.phase !== LockService.Locked)
                return;

            root.resultRevision += 1;
            root._authenticating = false;
            root._pendingPassword = "";
            root._pendingResponse = false;
            root._authTimeouts = 0;

            const pamMessage = root._pamMessage;
            root._pamMessage = "";

            switch (result) {
            case PamResult.Success:
                root._beginUnlock();
                break;
            case PamResult.Failed:
                root._error = pamMessage.length > 0 ? pamMessage : qsTr("Incorrect password. Try again.");
                break;
            case PamResult.MaxTries:
                root._error = pamMessage.length > 0 ? pamMessage : qsTr("Maximum attempts reached.");
                break;
            case PamResult.Error:
                root._error = pamMessage.length > 0 ? pamMessage : qsTr("Authentication failed.");
                break;
            }
        }

        onError: error => {
            if (!root._authenticating)
                return;

            root._authFailed(qsTr("Authentication error: %1").arg(PamError.toString(error)));
        }
    }

    Process {
        id: externalProcess

        onStarted: {
            externalStartTimer.stop();
            root._externalStarted = true;
        }

        onExited: (exitCode, exitStatus) => {
            externalStartTimer.stop();
            const started = root._externalStarted;
            root._externalStarted = false;

            if (exitCode === 0) {
                root._setPhase(LockService.Idle);
                return;
            }

            if (started)
                console.warn("LockService: external locker exited with code", exitCode);

            // Never leave the session open because the fallback failed.
            root._relockBuiltIn();
        }
    }

    Timer {
        id: acquireTimer

        interval: root.acquireTimeoutMs
        repeat: false
        onTriggered: {
            if (root.phase !== LockService.Acquiring || root._retryPending)
                return;

            if (++root._acquireAttempts > root.maxAcquireAttempts) {
                root._fallbackOrFail();
                return;
            }

            root._retryPending = true;
            retryTimer.restart();
        }
    }

    Timer {
        id: retryTimer

        interval: 350
        repeat: false
        onTriggered: root._retryAcquire()
    }

    Timer {
        id: authTimer

        interval: root.authTimeoutMs
        repeat: false
        onTriggered: {
            if (!root._authenticating)
                return;

            if (pam.active)
                pam.abort();

            root._authenticating = false;
            root._pendingPassword = "";
            root._pendingResponse = false;
            root._authTimeouts += 1;
            root.resultRevision += 1;

            if (root._authTimeouts >= 2) {
                root._authFailed(qsTr("Authentication timed out repeatedly. Switching to the external locker."));
                return;
            }

            root._error = qsTr("Authentication timed out. Try again.");
        }
    }

    Timer {
        id: unlockFallback

        interval: 3000
        repeat: false
        onTriggered: root.finishUnlock()
    }

    Timer {
        id: externalStartTimer

        interval: root.externalStartTimeoutMs
        repeat: false
        onTriggered: {
            if (root.phase !== LockService.External || root._externalStarted)
                return;

            if (externalProcess.running) {
                // Let onExited() re-establish the built-in lock after the
                // failed external process is gone.
                externalProcess.signal(9);
                return;
            }

            root._relockBuiltIn();
        }
    }
}
