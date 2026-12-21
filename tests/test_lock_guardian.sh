#!/bin/sh
# Tests the detached lock guardian's takeover decision. Build the native
# modules first, then run from anywhere:
#   sh tests/test_lock_guardian.sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
helper=${ATERIA_LOCK_GUARD:-"$root/.build/native/session/ateria-lock-guard"}

if [ ! -x "$helper" ]; then
    printf 'skip - %s is not built\n' "$helper"
    exit 0
fi

tmp=$(mktemp -d)
trap 'kill "${fake_pid:-}" "${guard_pid:-}" 2>/dev/null || true; rm -rf "$tmp"' EXIT INT TERM

runtime="$tmp/runtime"
mkdir -p "$runtime/ateria"
chmod 700 "$runtime" "$runtime/ateria"

export XDG_RUNTIME_DIR="$runtime"
unset XDG_SESSION_ID || true

state="$runtime/ateria/lock-guard.state"
heartbeat="$runtime/ateria/lock-guard.heartbeat"
marker="$tmp/locker-ran"

cat > "$tmp/locker" <<EOF
#!/bin/sh
printf 'locked\n' > "$marker"
exit 0
EOF
chmod +x "$tmp/locker"

write_state() {
    printf 'version=1\ntoken=test-token\npid=%s\nlocked=%s\nlocker=%s\ntimeout=3000\n' \
        "$1" "$2" "$tmp/locker" > "$state"
}

passed=0
failed=0

check() {
    description=$1
    actual=$2
    expected=$3
    if [ "$actual" = "$expected" ]; then
        printf 'ok - %s\n' "$description"
        passed=$((passed + 1))
    else
        printf 'not ok - %s\n  expected: %s\n  actual:   %s\n' \
            "$description" "$expected" "$actual"
        failed=$((failed + 1))
    fi
}

# A fresh heartbeat must not trigger a takeover. The guardian compares
# CLOCK_MONOTONIC milliseconds, and /proc/uptime is the same clock on Linux.
sleep 30 &
fake_pid=$!
write_state "$fake_pid" 1
awk '{ printf "%.0f\n", $1 * 1000 }' /proc/uptime > "$heartbeat"
timeout 3 "$helper" --pid "$fake_pid" --token test-token --timeout 3000 \
    --locker "$tmp/locker" >/dev/null 2>&1 || code=$?
check "fresh heartbeat keeps the guardian waiting" "${code:-0}" 124
kill "$fake_pid" 2>/dev/null || true
wait "$fake_pid" 2>/dev/null || true

# A stale heartbeat from a live process means the shell is frozen: terminate it
# and start the external locker.
rm -f "$marker"
sleep 30 &
fake_pid=$!
write_state "$fake_pid" 1
printf '0' > "$heartbeat"
code=0
"$helper" --pid "$fake_pid" --token test-token --timeout 3000 \
    --locker "$tmp/locker" >/dev/null 2>&1 || code=$?
check "stale heartbeat hands off to the fallback locker" "$code" 0
check "fallback locker ran" "$(cat "$marker" 2>/dev/null || true)" "locked"
if kill -0 "$fake_pid" 2>/dev/null; then
    check "unresponsive shell was terminated" alive dead
else
    check "unresponsive shell was terminated" dead dead
fi
fake_pid=""

# A missing or unreadable heartbeat must be given the full timeout before a
# takeover; treating it as instantly stale lets momentary I/O errors kill the
# shell.
rm -f "$marker"
sleep 30 &
fake_pid=$!
write_state "$fake_pid" 1
rm -f "$heartbeat"
"$helper" --pid "$fake_pid" --token test-token --timeout 3000 \
    --locker "$tmp/locker" >/dev/null 2>&1 &
guard_pid=$!
sleep 2.2
if kill -0 "$guard_pid" 2>/dev/null; then
    early_state=alive
else
    early_state=exited
fi
kill "$guard_pid" 2>/dev/null || true
wait "$guard_pid" 2>/dev/null || true
guard_pid=""
check "missing heartbeat waits for the timeout" "$early_state" "alive"
kill "$fake_pid" 2>/dev/null || true
wait "$fake_pid" 2>/dev/null || true
fake_pid=""

# An unlocked state means a normal unlock won; the guardian must exit without
# starting another locker.
rm -f "$marker"
write_state 999999 0
code=0
"$helper" --pid 999999 --token test-token --timeout 3000 \
    --locker "$tmp/locker" >/dev/null 2>&1 || code=$?
check "unlocked state exits quietly" "$code" 0
check "unlocked state does not start a locker" "$([ -e "$marker" ] && echo ran || echo clean)" "clean"

printf '%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
