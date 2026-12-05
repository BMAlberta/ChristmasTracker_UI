#!/bin/bash
# scripts/test-ui-test.sh — Self-contained tests for scripts/ui-test.sh option handling and
# scripts/lib/ui-test-lib.sh (timing report). Uses CT_UI_TEST_DRY_RUN, which exits before any lock,
# simulator, xcodebuild or network access. Prints "=== test-ui-test.sh: N passed, M failed ===".
# Exit: 0 when all tests pass, 1 on any failure.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UI="${SCRIPT_DIR}/ui-test.sh"
source "${SCRIPT_DIR}/lib/ui-test-lib.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
unset CT_UI_WORKERS
export CT_UI_TEST_DRY_RUN=1

PASS=0
FAIL=0
CURRENT_TEST=""
test_start() { CURRENT_TEST="$1"; }
test_pass() { PASS=$(( PASS + 1 )); echo "  PASS: ${CURRENT_TEST}"; }
test_fail() { FAIL=$(( FAIL + 1 )); echo "  FAIL: ${CURRENT_TEST} — $*" >&2; }

# run_ui <args...>: sets OUT (stdout+stderr) and RC.
run_ui() { OUT="$("$UI" "$@" 2>&1)"; RC=$?; }

expect_usage_error() { # expect_usage_error <name> <args...>
  test_start "$1"; shift
  run_ui "$@"
  if [ "$RC" -eq 2 ] && echo "$OUT" | grep -q "^usage:"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi
}

# --- S1: --only ---
test_start "--only passes one -only-testing per selection"
run_ui Dashboard --only ClassA --only ClassB/testOne
if [ "$RC" -eq 0 ] \
   && echo "$OUT" | grep -q -- "-only-testing:ChristmasTrackerUITests/ClassA " \
   && echo "$OUT" | grep -q -- "-only-testing:ChristmasTrackerUITests/ClassB/testOne" \
   && echo "$OUT" | grep -q "only=ClassA ClassB/testOne"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "--only accepts a trailing () on the test name"
run_ui Smoke --only ClassA/testOne\(\)
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "ClassA/testOne()"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "no --only means no -only-testing and only=(all)"
run_ui Smoke
if [ "$RC" -eq 0 ] && ! echo "$OUT" | grep -q -- "-only-testing" && echo "$OUT" | grep -q "only=(all)"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

expect_usage_error "--only with no value exits 2" Smoke --only
expect_usage_error "--only followed by another flag exits 2" Smoke --only --repeat 2
expect_usage_error "--only with a malformed selection exits 2" Smoke --only "Bad Class"
expect_usage_error "--only with a doubly nested selection exits 2" Smoke --only A/b/c
expect_usage_error "--only with an empty value exits 2" Smoke --only ""
expect_usage_error "unknown flag exits 2" Smoke --nope
expect_usage_error "missing plan exits 2" --only ClassA

# --- S2c: the screenshot matrix variable ---
test_start "CT_SCREENSHOT_MATRIX=full is forwarded as TEST_RUNNER_CT_SCREENSHOT_MATRIX"
OUT="$(CT_SCREENSHOT_MATRIX=full "$UI" Screenshots 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "screenshot matrix: full, runner variable: full"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "without CT_SCREENSHOT_MATRIX the matrix is light only and a stale runner variable is dropped"
OUT="$(env -u CT_SCREENSHOT_MATRIX TEST_RUNNER_CT_SCREENSHOT_MATRIX=full "$UI" Screenshots 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "screenshot matrix: (default: light only), runner variable: (unset)"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

# --- S3: --workers ---
test_start "default worker count is DEFAULT_WORKERS from the script"
run_ui Dashboard
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "workers=$(grep -m1 '^DEFAULT_WORKERS=' "$UI" | sed 's/^DEFAULT_WORKERS=\([0-9]*\).*/\1/')"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "--workers 1 is today's behaviour"
run_ui Dashboard --workers 1
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q -- "-parallel-testing-enabled NO" && echo "$OUT" | grep -q "workers=1"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "--workers 3 enables parallel testing with 3 workers"
run_ui Dashboard --workers 3
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q -- "-parallel-testing-enabled YES -parallel-testing-worker-count 3"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "CT_UI_WORKERS is used when no flag is given"
OUT="$(CT_UI_WORKERS=4 "$UI" Dashboard 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "worker-count 4"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

test_start "the --workers flag wins over CT_UI_WORKERS"
OUT="$(CT_UI_WORKERS=4 "$UI" Dashboard --workers 2 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "worker-count 2" && ! echo "$OUT" | grep -q "worker-count 4"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

for bad in 0 -1 abc 2.5 ""; do
  expect_usage_error "--workers '$bad' exits 2" Dashboard --workers "$bad"
done
test_start "invalid CT_UI_WORKERS exits 2"
OUT="$(CT_UI_WORKERS=zero "$UI" Dashboard 2>&1)"; RC=$?
if [ "$RC" -eq 2 ] && echo "$OUT" | grep -q "^usage:"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi
expect_usage_error "--workers with no value exits 2" Dashboard --workers

test_start "E2E forces 1 worker and prints a note"
run_ui E2E --workers 3
if [ "$RC" -eq 0 ] && echo "$OUT" | grep -q "^note: E2E .*forcing 1 worker (requested 3)" \
   && echo "$OUT" | grep -q "workers=1" && echo "$OUT" | grep -q -- "-parallel-testing-enabled NO"; then test_pass; else test_fail "rc=$RC out=$OUT"; fi

# --- S2: timing report (fixture shaped like `xcresulttool get test-results tests`) ---
cat > "${WORK}/tests.json" <<'EOF'
{"devices":[],"testNodes":[{"nodeType":"Test Plan","name":"P","children":[{"nodeType":"UI test bundle","name":"B","children":[
 {"nodeType":"Test Suite","name":"AUITests","children":[
  {"nodeType":"Test Case","nodeIdentifier":"AUITests/testSlow()","durationInSeconds":20.04},
  {"nodeType":"Test Case","nodeIdentifier":"AUITests/testFast()","durationInSeconds":2.0}]},
 {"nodeType":"Test Suite","name":"BUITests","children":[
  {"nodeType":"Test Case","nodeIdentifier":"BUITests/testMid()","durationInSeconds":10.0}]}]}]}]}
EOF
REPORT="$(ui_timing_report "${WORK}/tests.json" 40 1)"

test_start "timing report lists slowest tests in descending order"
FIRST="$(echo "$REPORT" | sed -n '2p')"
if echo "$FIRST" | grep -q "20s  AUITests/testSlow()"; then test_pass; else test_fail "first line: $FIRST"; fi

test_start "timing report totals by class"
if echo "$REPORT" | grep -q "22s  2  AUITests" && echo "$REPORT" | grep -q "10s  1  BUITests"; then test_pass; else test_fail "$REPORT"; fi

test_start "timing report shows overhead as wall minus the sum (serial)"
if echo "$REPORT" | grep -q "^overhead (wall minus sum of durations): 8s$" && echo "$REPORT" | grep -q "^tests: 3, sum of test durations: 32s"; then test_pass; else test_fail "$REPORT"; fi

test_start "timing report labels overhead when workers > 1"
PAR="$(ui_timing_report "${WORK}/tests.json" 15 3)"
if echo "$PAR" | grep -q "overhead .*: -17s \[workers > 1:"; then test_pass; else test_fail "$PAR"; fi

test_start "timing report on a plan with no tests does not fail"
echo '{"devices":[],"testNodes":[]}' > "${WORK}/empty.json"
EMPTY="$(ui_timing_report "${WORK}/empty.json" 5 1)"; RC=$?
if [ "$RC" -eq 0 ] && echo "$EMPTY" | grep -q "^tests: 0"; then test_pass; else test_fail "rc=$RC $EMPTY"; fi

# --- zero-match guard: the failure branch for a selection that ran nothing is in ui-test.sh ---
test_start "ui-test.sh fails (not passes) when a run executes zero tests"
if grep -q 'no tests matched selection' "$UI" && grep -q 'PASSED + FAILED)) -eq 0' "$UI"; then test_pass; else test_fail "guard missing"; fi

echo "=== test-ui-test.sh: ${PASS} passed, ${FAIL} failed ==="
[ "$FAIL" -eq 0 ]
