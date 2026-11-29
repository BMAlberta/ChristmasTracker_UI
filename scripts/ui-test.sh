#!/bin/bash
# Run a UI test plan, optionally several times in a row (the flake check).
#
#   scripts/ui-test.sh <plan> [--repeat N]
#
# <plan> is a test plan in the scheme: Smoke (SignInSmokeUITests only), Full (all UI tests) or E2E
# (the real-API tests against the local E2E instance; see Docs/process/ui-test-conventions.md).
# E2E: needs GET ${E2E_BASE_URL:-http://localhost:3011}/livez to answer (else exit 3, no build).
# E2E_BASE_URL and E2E_REGISTRATION_CODE are passed to the tests when set; neither is ever printed.
# E2E exits 3 when every test was skipped.
# --repeat N runs the plan N consecutive times, reports any run that differs from the first,
# and exits non-zero if any run fails. Override the destination with DEST="...".
# The unit tests are not run here (scripts/test.sh); UI timing is kept apart from unit timing.
#
# Prints a one-screen summary and writes a commit-stamped result file under
# build/ui-test-results/ (build/ is gitignored).
cd "$(dirname "$0")/.." || exit 1
source "scripts/lib/destination.sh"
source "scripts/lib/sim-lock.sh"

PLAN=""
REPEAT=1
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repeat)
      REPEAT="${2:-}"
      if ! [[ "$REPEAT" =~ ^[1-9][0-9]*$ ]]; then
        echo "usage: scripts/ui-test.sh <plan> [--repeat N]   (N must be a positive integer)" >&2
        exit 2
      fi
      shift 2
      ;;
    -*)
      echo "usage: scripts/ui-test.sh <plan> [--repeat N]" >&2
      exit 2
      ;;
    *)
      if [ -n "$PLAN" ]; then
        echo "usage: scripts/ui-test.sh <plan> [--repeat N]   (one plan only)" >&2
        exit 2
      fi
      PLAN="$1"
      shift
      ;;
  esac
done
if [ -z "$PLAN" ]; then
  echo "usage: scripts/ui-test.sh <plan> [--repeat N]   (plans: Smoke, Full, E2E)" >&2
  exit 2
fi

E2E_URL=""
E2E_COMMIT="n/a"
E2E_CODE_PROVIDED="n/a"
if [ "$PLAN" = "E2E" ]; then
  E2E_URL="${E2E_BASE_URL:-http://localhost:3011}"
  E2E_URL="${E2E_URL%/}"
  if ! curl -s -f -o /dev/null -m 3 "$E2E_URL/livez"; then
    echo "E2E: instance not reachable at $E2E_URL (GET /livez failed); start it with API_rewrite/scripts/e2e-up.sh up"
    exit 3
  fi
  E2E_COMMIT="$(curl -s -m 3 "$E2E_URL/tracker/v2/health" 2>/dev/null | jq -r '.commit // .data.commit // "unknown"' 2>/dev/null)"
  [ -z "$E2E_COMMIT" ] && E2E_COMMIT="unknown"
  if [ -n "${E2E_REGISTRATION_CODE:-}" ]; then E2E_CODE_PROVIDED="yes"; else E2E_CODE_PROVIDED="no"; fi
  # xcodebuild forwards TEST_RUNNER_-prefixed variables to the test runner. Values are never printed.
  export TEST_RUNNER_E2E_BASE_URL="$E2E_URL"
  if [ -n "${E2E_REGISTRATION_CODE:-}" ]; then export TEST_RUNNER_E2E_REGISTRATION_CODE="$E2E_REGISTRATION_CODE"; fi
fi

acquire_sim_lock "ui-test.sh $PLAN"   # one test run per simulator; see scripts/lib/sim-lock.sh
DEST="$(resolve_destination)" || exit 1

# Pre-boot the simulator so the first run is not slowed by a cold boot.
UDID="$(echo "$DEST" | sed -n 's/.*id=\([0-9A-Fa-f-]\{36\}\).*/\1/p')"
if [ -n "$UDID" ] && [ -z "${SKIP_PREBOOT:-}" ]; then
  xcrun simctl boot "$UDID" 2>/dev/null || true
  xcrun simctl bootstatus "$UDID" -b > /tmp/ct-bootstatus.log 2>&1 || echo "WARNING: bootstatus failed for $UDID; continuing"
fi

COMMIT="$(git rev-parse HEAD 2>/dev/null || echo unknown)"
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then DIRTY="true"; else DIRTY="false"; fi
STAMP="$(date +%Y%m%d-%H%M%S)"
RESULTS_DIR="build/ui-test-results"
mkdir -p "$RESULTS_DIR"
RESULT_FILE="$RESULTS_DIR/${COMMIT:0:10}-${PLAN}-${STAMP}.txt"

{
  echo "commit: $COMMIT"
  echo "dirty: $DIRTY"
  echo "plan: $PLAN"
  echo "repeat: $REPEAT"
  echo "destination: $DEST"
  echo "started: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  if [ "$PLAN" = "E2E" ]; then
    echo "e2e_base_url: $E2E_URL"
    echo "e2e_api_commit: $E2E_COMMIT"
    echo "e2e_registration_code_provided: $E2E_CODE_PROVIDED"
  fi
  echo "runs:"
} > "$RESULT_FILE"

ANY_FAILED=0
ALL_SKIPPED=0
FIRST_SIGNATURE=""
DIFFERING=""
FIRST_FAILURES=""
TOTAL_START=$(date +%s)

for i in $(seq 1 "$REPEAT"); do
  LOG="/tmp/ct-ui-test-$i.log"
  RESULT="/tmp/ct-ui-results-${PLAN}-$(date +%s)-$i.xcresult"
  RUN_START=$(date +%s)
  xcodebuild test \
    -project "ChristmasTracker/ChristmasTracker.xcodeproj" \
    -scheme "ChristmasTracker" \
    -testPlan "$PLAN" \
    -destination "$DEST" \
    -derivedDataPath "/tmp/ct-derived" \
    -resultBundlePath "$RESULT" \
    -parallel-testing-enabled NO \
    -skipPackagePluginValidation > "$LOG" 2>&1
  STATUS=$?
  SECONDS_TAKEN=$(( $(date +%s) - RUN_START ))

  PASSED=0; FAILED=0; SKIPPED=0; FAILURES=""
  if [ -d "$RESULT" ]; then
    SUMMARY=$(xcrun xcresulttool get test-results summary --path "$RESULT" 2>/dev/null)
    PASSED=$(echo "$SUMMARY" | jq -r '.passedTests // 0')
    FAILED=$(echo "$SUMMARY" | jq -r '.failedTests // 0')
    SKIPPED=$(echo "$SUMMARY" | jq -r '.skippedTests // 0')
    FAILURES=$(echo "$SUMMARY" | jq -r '.testFailures[]? | .testIdentifierString' | head -5)
  fi

  VERDICT="pass"
  if [ "$PLAN" = "E2E" ] && [ "$STATUS" -eq 0 ] && [ $((PASSED + FAILED)) -eq 0 ] && [ "$SKIPPED" -gt 0 ]; then
    VERDICT="skipped"
    ALL_SKIPPED=1
  elif [ "$STATUS" -ne 0 ] || [ "$FAILED" -gt 0 ] || [ $((PASSED + FAILED)) -eq 0 ]; then
    VERDICT="fail"
    ANY_FAILED=1
    if [ ! -d "$RESULT" ]; then
      FAILURES="no result bundle (tests did not start); see $LOG"
    elif [ $((PASSED + FAILED)) -eq 0 ]; then
      FAILURES="no tests ran; see $LOG"
    fi
    [ -z "$FIRST_FAILURES" ] && FIRST_FAILURES="$FAILURES"
  fi

  SIGNATURE="$VERDICT/$PASSED/$FAILED/$SKIPPED"
  if [ -z "$FIRST_SIGNATURE" ]; then
    FIRST_SIGNATURE="$SIGNATURE"
  elif [ "$SIGNATURE" != "$FIRST_SIGNATURE" ]; then
    DIFFERING="$DIFFERING $i"
  fi

  echo "run $i: $VERDICT, $PASSED passed, $FAILED failed, $SKIPPED skipped, ${SECONDS_TAKEN}s, exit $STATUS, bundle $RESULT"
  echo "  run $i: $VERDICT passed=$PASSED failed=$FAILED skipped=$SKIPPED seconds=$SECONDS_TAKEN exit=$STATUS" >> "$RESULT_FILE"
  if [ -n "$FAILURES" ]; then
    echo "$FAILURES" | sed 's/^/    first failures: /' >> "$RESULT_FILE"
  fi
done

TOTAL=$(( $(date +%s) - TOTAL_START ))
{
  echo "total_seconds: $TOTAL"
  echo "differing_runs:${DIFFERING:- none}"
  if [ "$ANY_FAILED" -ne 0 ]; then echo "overall: fail"; elif [ "$ALL_SKIPPED" -eq 1 ]; then echo "overall: skipped"; else echo "overall: pass"; fi
} >> "$RESULT_FILE"

echo "--- ui test plan $PLAN: $REPEAT run(s), ${TOTAL}s wall ---"
if [ -n "$DIFFERING" ]; then echo "--- runs that differ from run 1:$DIFFERING ---"; fi
if [ -n "$FIRST_FAILURES" ]; then
  echo "--- first failures ---"
  echo "$FIRST_FAILURES" | head -5
fi
if [ "$PLAN" = "E2E" ]; then
  echo "--- e2e: $E2E_URL, api commit $E2E_COMMIT, registration code provided: $E2E_CODE_PROVIDED ---"
fi
if [ "$ALL_SKIPPED" -eq 1 ] && [ "$ANY_FAILED" -eq 0 ]; then
  echo "E2E: all tests skipped (nothing executed)"
  echo "--- result file: $RESULT_FILE ---"
  exit 3
fi
if [ "$ANY_FAILED" -eq 0 ]; then echo "--- overall: pass ---"; else echo "--- overall: FAIL ---"; fi
echo "--- result file: $RESULT_FILE ---"
exit "$ANY_FAILED"
