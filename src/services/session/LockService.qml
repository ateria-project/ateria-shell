pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Ateria.Session

// Fail-closed session lock.
//
// The compositor lock stays requested for every non-idle phase. If the
// compositor never reports `secure`, the state becomes `Failed` and the
// session is NOT released: logind keeps LockedHint set and the shell never
// returns to `Idle` without a successful PAM authentication.
QtObject {
    id: root

    enum Phase {
        Idle,
        Acquiring,
        Locked,
        Failed
    }

    readonly property int acquireTimeoutMs: 5000
    readonly property int authTimeoutMs: 15000

    property int phase: LockService.Idle
    readonly property bool active: root.phase !== LockService.Idle
    readonly property bool secure: root.phase === LockService.Locked
    readonly property bool ready: root.secure
    readonly property bool authenticating: root._authenticating
    readonly property bool unlocking: root._unlocking
    readonly property bool acquiring: root.phase === LockService.Acquiring
    readonly property bool retryPending: false
    readonly property bool builtInActive: root.phase !== LockService.Idle
    readonly property bool fallbackAvailable: root.fallbackCommand.length > 0
    readonly property string errorMessage: root.error
    readonly property bool promptEnabled: root.secure && !root._authenticating && !root._unlocking
    readonly property string phaseName: {
        switch (root.phase) {
        case LockService.Acquiring: return "acquiring";
        case LockService.Locked: return "locked";
        case LockService.Failed: return "failed";
        default: return "idle";
        }
    }

    readonly property string userName: String(SessionMonitor.userName ?? "")
    readonly property string error: root._error
    readonly property string notice: {
        if (root._notice.length > 0)
            return root._notice;
        if (!SessionMonitor.available && SessionMonitor.lastError.length > 0)
            return SessionMonitor.lastError;
        return "";
    }
    readonly property bool guardianLoaded: typeof LockGuardian !== "undefined"
    readonly property string systemPamPath: "/etc/pam.d/ateria-lock"
    readonly property string pamConfigDirectory: root.systemPamAvailable
        ? "/etc/pam.d"
        : Quickshell.shellPath("assets/pam.d")
    property bool systemPamAvailable: false
    readonly property string guardianError: root.guardianLoaded
        ? LockGuardian.lastError
        : "The lock guardian module is not loaded."

    property string passwordBuffer: ""
    property bool revealPassword: false
    property int resultRevision: 0
    property string fallbackCommand: ""

    property bool _initialized: false
    property bool _authenticating: false
    property bool _unlocking: false
    property string _pendingPassword: ""
    property string _pamMessage: ""
    property string _error: ""
    property string _notice: ""

    function initialize() {
        if (root._initialized)
            return;

        root._initialized = true;
        if (root.guardianLoaded)
            LockGuardian.prepare();
        root.detectFallback();
        SessionMonitor.initialize();

        // A shell restarted while the session was locked must re-acquire the
        // compositor lock instead of showing the desktop.
        if (SessionMonitor.lockedHint)
            root.lock();
    }

    function detectFallback() {
        for (const candidate of ["swaylock", "gtklock", "hyprlock"]) {
            const path = String(SessionMonitor.findExecutable(candidate) ?? "");
            if (path.length > 0) {
                root.fallbackCommand = path;
                return;
            }
        }
        root.fallbackCommand = "";
    }

    function lock() {
        root.initialize();
        if (root.phase !== LockService.Idle)
            return;

        root._error = "";
        root._notice = "";
        root._authenticating = false;
        root._unlocking = false;
        root.unlockFallbackTimer.stop();
        root._pendingPassword = "";
        root._pamMessage = "";
        root.passwordBuffer = "";
        root.revealPassword = false;
        root.phase = LockService.Acquiring;
        root._setLockedHint(true);
        acquireTimer.restart();
        root.resultRevision += 1;
    }

    function setSecure(value: bool) {
        if (value) {
            if (root.phase !== LockService.Acquiring
                    && root.phase !== LockService.Locked
                    && root.phase !== LockService.Failed)
                return;

            acquireTimer.stop();
            root.phase = LockService.Locked;
            root._error = "";
            if (root.guardianLoaded)
                LockGuardian.begin(root.fallbackCommand, root.authTimeoutMs);
            root.resultRevision += 1;
            return;
        }

        if (root.phase === LockService.Locked) {
            // The compositor lost the lock. Keep it requested and retry
            // without ever returning to Idle.
            root.phase = LockService.Acquiring;
            acquireTimer.restart();
            root.resultRevision += 1;
            return;
        }

        if (root.phase !== LockService.Acquiring)
            return;

        acquireTimer.stop();
        root.phase = LockService.Failed;
        root._error = "The compositor did not secure the lock. The session remains locked.";
        if (root.guardianLoaded)
            LockGuardian.stop();
        root.resultRevision += 1;
    }

    function submitPassword(password) {
        if (!root.promptEnabled)
            return;

        const value = String(password ?? "");
        if (value.length === 0) {
            root._error = "Enter your password.";
            return;
        }
        if (root.userName.length === 0) {
            root._fail("Could not determine the current user.");
            return;
        }

        root._pendingPassword = value;
        root._authenticating = true;
        root._error = "";
        root._notice = "";
        root._pamMessage = "";
        root.resultRevision += 1;

        if (!pam.start()) {
            root._fail("Authentication is unavailable. Check the PAM configuration.");
            return;
        }
        authTimer.restart();
    }

    function cancelAuthentication() {
        if (!root._authenticating)
            return;
        authTimer.stop();
        if (pam.active)
            pam.abort();
        root._authenticating = false;
        root._pendingPassword = "";
        root.resultRevision += 1;
    }

    function _setLockedHint(locked: bool) {
        if (!SessionMonitor.available)
            return;
        if (!SessionMonitor.setLockedHint(locked))
            root._error = "Could not update logind LockedHint.";
    }

    function finishUnlock() {
        if (root._unlocking)
            root._unlock();
    }

    function _unlock() {
        authTimer.stop();
        acquireTimer.stop();
        root.unlockFallbackTimer.stop();
        root._unlocking = false;
        root._authenticating = false;
        root._pendingPassword = "";
        root._pamMessage = "";
        root.passwordBuffer = "";
        root._error = "";
        root._notice = "";
        if (pam.active)
            pam.abort();
        if (root.guardianLoaded)
            LockGuardian.stop();
        root._setLockedHint(false);
        root.phase = LockService.Idle;
        root.resultRevision += 1;
    }

    function _fail(message) {
        authTimer.stop();
        if (pam.active)
            pam.abort();
        root._authenticating = false;
        root._unlocking = false;
        root.unlockFallbackTimer.stop();
        root._pendingPassword = "";
        root._error = String(message);
        root.resultRevision += 1;
    }

    function appendInput(text) {
        if (!root.promptEnabled)
            return;
        const value = String(text ?? "");
        if (value.length === 0 || root.passwordBuffer.length >= 512)
            return;
        root.passwordBuffer += value.slice(0, 512 - root.passwordBuffer.length);
    }

    function backspace() {
        if (!root.promptEnabled || root.passwordBuffer.length === 0)
            return;
        root.passwordBuffer = root.passwordBuffer.slice(0, -1);
    }

    function clearBuffer() {
        root.passwordBuffer = "";
    }

    function submitBuffer() {
        if (!root.promptEnabled || root.passwordBuffer.length === 0)
            return;
        const value = root.passwordBuffer;
        root.passwordBuffer = "";
        root.submitPassword(value);
    }

    property Timer unlockFallbackTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: {
            if (root._unlocking)
                root._unlock();
        }
    }

    property FileView systemPamView: FileView {
        path: root.systemPamPath
        watchChanges: false
        printErrors: false
        onLoaded: root.systemPamAvailable = true
    }

    property Connections monitorConnections: Connections {
        target: SessionMonitor
        function onLockedHintChanged() {
            // logind may report an externally locked session after async
            // initialization; re-acquire without ever releasing the lock.
            if (SessionMonitor.lockedHint && LockService.phase === LockService.Idle)
                LockService.lock();
        }
    }

    property Timer acquireTimer: Timer {
        interval: root.acquireTimeoutMs
        repeat: false
        onTriggered: {
            if (root.phase !== LockService.Acquiring)
                return;
            root.phase = LockService.Failed;
            root._error = "The lock screen did not become secure. The session remains locked.";
            if (root.guardianLoaded)
                LockGuardian.stop();
            root.resultRevision += 1;
        }
    }

    property Timer authTimer: Timer {
        interval: root.authTimeoutMs
        repeat: false
        onTriggered: {
            if (root._authenticating)
                root._fail("Authentication timed out. Try again.");
        }
    }

    property PamContext pam: PamContext {
        id: pam

        config: "ateria-lock"
        configDirectory: root.pamConfigDirectory
        user: root.userName

        onResponseRequiredChanged: {
            if (!pam.responseRequired)
                return;
            if (root._pendingPassword.length > 0) {
                const pending = root._pendingPassword;
                root._pendingPassword = "";
                pam.respond(pending);
                return;
            }
            root._fail("Authentication requires input this lock screen cannot provide.");
        }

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

            if (result === PamResult.Success) {
                root._authenticating = false;
                root._pendingPassword = "";
                root._unlocking = true;
                root.resultRevision += 1;
                root.unlockFallbackTimer.restart();
                return;
            }

            const message = root._pamMessage.length > 0
                ? root._pamMessage
                : (result === PamResult.MaxTries
                    ? "Maximum authentication attempts reached."
                    : "Incorrect password. Try again.");
            root._pamMessage = "";
            root._fail(message);
        }

        onError: error => {
            if (root._authenticating)
                root._fail("Authentication error: " + PamError.toString(error));
        }
    }
}
