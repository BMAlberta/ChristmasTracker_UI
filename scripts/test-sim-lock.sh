#!/bin/bash
# scripts/test-sim-lock.sh — Self-contained tests for scripts/lib/sim-lock.sh.
# Uses CT_SIM_LOCK_DIR in a temp dir. Never touches a simulator, xcodebuild, or the network.
# Prints "=== test-sim-lock.sh: N passed, M failed ===".
# Exit: 0 when all tests pass, 1 on any failure.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LIB="${SCRIPT_DIR}/lib/sim-lock.sh"

WORK="$(mktemp -d)"
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$WORK"' EXIT

# Isolate from any lock the calling verify.sh holds.
unset CT_SIM_LOCK_OWNER CT_SIM_LOCK_WAIT
export CT_SIM_LOCK_DIR="${WORK}/lock"

PASS=0
FAIL=0
CURRENT_TEST=""

test_start() { CURRENT_TEST="$1"; }
test_pass() { PASS=$(( PASS + 1 )); echo "  PASS: ${CURRENT_TEST}"; }
test_fail() { FAIL=$(( FAIL + 1 )); echo "  FAIL: ${CURRENT_TEST} — $*" >&2; }

# Holder: takes the lock, signals ready, then holds for $HOLD seconds (default 30).
cat > "${WORK}/holder.sh" <<'EOF'
#!/bin/bash
source "$LIB"
acquire_sim_lock "holder-script"
touch "$READY"
sleep "${HOLD:-30}" &
wait $!
EOF

# Contender: just tries to acquire, prints OK and exits 0 when it got through.
cat > "${WORK}/contender.sh" <<'EOF'
#!/bin/bash
source "$LIB"
acquire_sim_lock "contender-script"
echo GOT
EOF
chmod +x "${WORK}/holder.sh" "${WORK}/contender.sh"

wait_for() { # wait_for FILE: up to 10s
  local i
  for i in $(seq 1 100); do [ -e "$1" ] && return 0; sleep 0.1; done
  return 1
}

start_holder() { # start_holder [HOLD]; sets HPID; READY file is fresh
  rm -f "${WORK}/ready"
  READY="${WORK}/ready" HOLD="${1:-30}" "${WORK}/holder.sh" > /dev/null 2>&1 &
  HPID=$!
  wait_for "${WORK}/ready" || { test_fail "holder never became ready"; return 1; }
}

stop_holder() { kill -TERM "$HPID" 2>/dev/null; wait "$HPID" 2>/dev/null; }

# 1. acquire and release on normal exit
test_start "acquire then release on normal exit"
OUT="$("${WORK}/contender.sh" 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && [ "$OUT" = "GOT" ] && [ ! -e "$CT_SIM_LOCK_DIR" ]; then test_pass; else test_fail "rc=$RC out=$OUT lock_exists=$([ -e "$CT_SIM_LOCK_DIR" ] && echo yes || echo no)"; fi

# 2. lock records owner pid and name
test_start "lock stores owner pid and script name"
if start_holder; then
  if [ "$(cat "$CT_SIM_LOCK_DIR/pid")" = "$HPID" ] && [ "$(cat "$CT_SIM_LOCK_DIR/name")" = "holder-script" ]; then test_pass; else test_fail "pid=$(cat "$CT_SIM_LOCK_DIR/pid" 2>/dev/null) name=$(cat "$CT_SIM_LOCK_DIR/name" 2>/dev/null)"; fi

  # 3. second acquire fails with exit 4 and the message
  test_start "second acquire exits 4 with the clear message"
  OUT="$("${WORK}/contender.sh" 2>&1)"; RC=$?
  EXPECT="another test run (holder-script, pid ${HPID}) is using the simulator; wait for it to finish (UI test plans must never run concurrently)"
  if [ "$RC" -eq 4 ] && [ "$OUT" = "$EXPECT" ]; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

  # 4. the failed contender must not remove the holder's lock
  test_start "failed contender leaves the holder's lock in place"
  if [ "$(cat "$CT_SIM_LOCK_DIR/pid" 2>/dev/null)" = "$HPID" ]; then test_pass; else test_fail "lock changed or gone"; fi

  # 5. SIGTERM releases
  test_start "owner trap releases on SIGTERM"
  stop_holder
  if [ ! -e "$CT_SIM_LOCK_DIR" ]; then test_pass; else test_fail "lock still present after SIGTERM"; fi
fi

# 6. normal exit of a holder releases
test_start "owner trap releases when the holder finishes"
if start_holder 1; then
  wait "$HPID" 2>/dev/null
  if [ ! -e "$CT_SIM_LOCK_DIR" ]; then test_pass; else test_fail "lock still present after holder exit"; fi
fi

# 7. stale lock (dead pid) is taken
test_start "stale lock with a dead pid is taken"
sleep 0.01 & DEAD=$!; wait "$DEAD" 2>/dev/null
mkdir "$CT_SIM_LOCK_DIR"; printf '%s\n' "$DEAD" > "$CT_SIM_LOCK_DIR/pid"; printf 'ghost\n' > "$CT_SIM_LOCK_DIR/name"
OUT="$("${WORK}/contender.sh" 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && [ "$OUT" = "GOT" ] && [ ! -e "$CT_SIM_LOCK_DIR" ]; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

# 8. nested child with a valid CT_SIM_LOCK_OWNER proceeds and does not release the parent's lock
test_start "nested child with a valid CT_SIM_LOCK_OWNER proceeds without releasing"
if start_holder; then
  OUT="$(CT_SIM_LOCK_OWNER="$HPID" "${WORK}/contender.sh" 2>&1)"; RC=$?
  if [ "$RC" -eq 0 ] && [ "$OUT" = "GOT" ] && [ "$(cat "$CT_SIM_LOCK_DIR/pid" 2>/dev/null)" = "$HPID" ]; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

  # 9. a live pid that does not hold the lock does not bypass
  test_start "CT_SIM_LOCK_OWNER naming a live pid that is not the holder does not bypass"
  OUT="$(CT_SIM_LOCK_OWNER="$$" "${WORK}/contender.sh" 2>&1)"; RC=$?
  if [ "$RC" -eq 4 ]; then test_pass; else test_fail "rc=$RC out=$OUT"; fi
  stop_holder
fi

# 10. bogus / dead owner does not bypass a held lock
test_start "bogus or dead CT_SIM_LOCK_OWNER does not bypass the lock"
if start_holder; then
  OUT1="$(CT_SIM_LOCK_OWNER="999999" "${WORK}/contender.sh" 2>&1)"; RC1=$?
  OUT2="$(CT_SIM_LOCK_OWNER="$DEAD" "${WORK}/contender.sh" 2>&1)"; RC2=$?
  OUT3="$(CT_SIM_LOCK_OWNER="abc" "${WORK}/contender.sh" 2>&1)"; RC3=$?
  if [ "$RC1" -eq 4 ] && [ "$RC2" -eq 4 ] && [ "$RC3" -eq 4 ]; then test_pass; else test_fail "rc=$RC1/$RC2/$RC3"; fi
  stop_holder
fi

# 11. a dead owner value with no lock still acquires normally (and takes ownership)
test_start "dead CT_SIM_LOCK_OWNER with no lock acquires normally"
OUT="$(CT_SIM_LOCK_OWNER="$DEAD" "${WORK}/contender.sh" 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && [ "$OUT" = "GOT" ] && [ ! -e "$CT_SIM_LOCK_DIR" ]; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

# 12. CT_SIM_LOCK_WAIT waits and succeeds when the holder exits in time
test_start "CT_SIM_LOCK_WAIT waits then succeeds when the holder exits"
if start_holder 3; then
  START=$(date +%s)
  OUT="$(CT_SIM_LOCK_WAIT=20 "${WORK}/contender.sh" 2>&1)"; RC=$?
  ELAPSED=$(( $(date +%s) - START ))
  if [ "$RC" -eq 0 ] && [ "$OUT" = "GOT" ] && [ "$ELAPSED" -ge 1 ] && [ "$ELAPSED" -lt 15 ]; then test_pass; else test_fail "rc=$RC out=$OUT elapsed=${ELAPSED}s"; fi
  wait "$HPID" 2>/dev/null
fi

# 13. CT_SIM_LOCK_WAIT times out when the holder does not exit
test_start "CT_SIM_LOCK_WAIT times out with exit 4 when the holder stays"
if start_holder; then
  START=$(date +%s)
  OUT="$(CT_SIM_LOCK_WAIT=2 "${WORK}/contender.sh" 2>&1)"; RC=$?
  ELAPSED=$(( $(date +%s) - START ))
  if [ "$RC" -eq 4 ] && [ "$ELAPSED" -ge 2 ] && [ "$ELAPSED" -lt 10 ]; then test_pass; else test_fail "rc=$RC elapsed=${ELAPSED}s"; fi
  stop_holder
fi

echo "=== test-sim-lock.sh: ${PASS} passed, ${FAIL} failed ==="
[ "$FAIL" -eq 0 ]
