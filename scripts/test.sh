#!/bin/bash
# Run the unit tests only. Serial by default (PARALLEL=1 opts in; see below and
# Docs/reports/UT0b-parallel-testing.md for why serial stays the default).
# Optional arguments: test classes or tests,
# for example: scripts/test.sh ChristmasTrackerTests/ListServiceTests
# Override the destination with DEST="...".
cd "$(dirname "$0")/.." || exit 1
source "scripts/lib/destination.sh"
source "scripts/lib/sim-lock.sh"
acquire_sim_lock "test.sh"   # one test run per simulator; see scripts/lib/sim-lock.sh
DEST="$(resolve_destination)" || exit 1

# Pre-boot the simulator so Xcode does not cold-boot it inside the test run.
# The device is left booted afterwards so later runs (and UI tests) start fast.
# Set SKIP_PREBOOT=1 to turn this off. Only applies when DEST names a device id.
UDID="$(echo "$DEST" | sed -n 's/.*id=\([0-9A-Fa-f-]\{36\}\).*/\1/p')"
if [ -n "$UDID" ] && [ -z "${SKIP_PREBOOT:-}" ]; then
  PREBOOT_START=$(date +%s)
  xcrun simctl boot "$UDID" 2>/dev/null || true   # already-booted is fine
  if xcrun simctl bootstatus "$UDID" -b > /tmp/ct-bootstatus.log 2>&1; then
    echo "--- simulator $UDID ready in $(( $(date +%s) - PREBOOT_START ))s ---"
  else
    echo "WARNING: bootstatus failed for $UDID (see /tmp/ct-bootstatus.log); continuing"
  fi
fi

# Parallelism: PARALLEL=1 enables parallel testing (PARALLEL_WORKERS=N caps workers);
# default is serial because parallel was slower and failed 2-4 tests on every run
# (UT0b trial: shared state in AutoAttempt/LoginBiometricModel tests).
PAR=(-parallel-testing-enabled NO)
if [ "${PARALLEL:-0}" = "1" ]; then
  PAR=(-parallel-testing-enabled YES)
  [ -n "${PARALLEL_WORKERS:-}" ] && PAR+=(-maximum-parallel-testing-workers "$PARALLEL_WORKERS")
fi

LOG="/tmp/ct-test.log"
RESULT="/tmp/ct-results-$(date +%s).xcresult"
ONLY=()
if [ "$#" -eq 0 ]; then
  ONLY=("-only-testing:ChristmasTrackerTests")
else
  for t in "$@"; do ONLY+=("-only-testing:$t"); done
fi
xcodebuild test \
  -project "ChristmasTracker/ChristmasTracker.xcodeproj" \
  -scheme "ChristmasTracker" \
  -destination "$DEST" \
  -derivedDataPath "/tmp/ct-derived" \
  -resultBundlePath "$RESULT" \
  "${PAR[@]}" \
  -skipPackagePluginValidation \
  "${ONLY[@]}" > "$LOG" 2>&1
STATUS=$?

echo "--- xcodebuild exit status: $STATUS ---"
if [ ! -d "$RESULT" ]; then
  echo "NO RESULT BUNDLE WAS WRITTEN (tests did not start). Last lines of the log:"
  tail -20 "$LOG" | cut -c1-200
  exit 1
fi

SUMMARY=$(xcrun xcresulttool get test-results summary --path "$RESULT" 2>/dev/null)
PASSED=$(echo "$SUMMARY" | jq -r '.passedTests // 0')
FAILED=$(echo "$SUMMARY" | jq -r '.failedTests // 0')
SKIPPED=$(echo "$SUMMARY" | jq -r '.skippedTests // 0')
echo "--- tests: $PASSED passed, $FAILED failed, $SKIPPED skipped ---"
echo "$SUMMARY" | jq -r '"--- test run: \(((.finishTime // 0) - (.startTime // 0)) | floor)s of test execution ---"' 2>/dev/null
echo "$SUMMARY" | jq -r '.testFailures[]? | "FAIL \(.testIdentifierString): \(.failureText)"' | head -30
if [ $((PASSED + FAILED)) -eq 0 ]; then
  echo "WARNING: no tests ran"
  [ "$STATUS" -eq 0 ] && STATUS=1
fi
echo "--- result bundle: $RESULT ---"
exit "$STATUS"