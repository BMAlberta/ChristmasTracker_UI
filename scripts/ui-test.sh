#!/bin/bash
# Run a UI test plan, optionally several times in a row (the flake check).
#
#   scripts/ui-test.sh <plan> [--repeat N] [--only <Class>[/<test>]]... [--workers N]
#
# <plan> is a test plan in the scheme: Smoke (SignInSmokeUITests only), Dashboard, Full (all UI tests) or E2E
# (the real-API tests against the local E2E instance; see Docs/process/ui-test-conventions.md).
# E2E: needs GET ${E2E_BASE_URL:-http://localhost:3011}/livez to answer (else exit 3, no build).
# E2E_BASE_URL and E2E_REGISTRATION_CODE are passed to the tests when set; neither is ever printed.
# E2E exits 3 when every test was skipped.
# --repeat N runs the plan N consecutive times, reports any run that differs from the first,
# and exits non-zero if any run fails. Override the destination with DEST="...".
# --only <Class>[/<test>] (repeatable) narrows the run to those classes/tests of ChristmasTrackerUITests
#   (-only-testing). A selection that matches no test fails (exit 1, "no tests matched"); a malformed or
#   valueless --only is a usage error (exit 2). Re-run one failing test with --only, not the whole plan.
# --workers N (or CT_UI_WORKERS=N; the flag wins) runs N parallel simulator clones; the default is
#   DEFAULT_WORKERS below (see Docs/process/ui-test-timing.md). N must be a positive integer (else exit 2).
#   E2E always runs 1 worker. One sim lock covers the whole run, clones included.
# After each run the script prints and records the 10 slowest tests, totals by class, and overhead
#   (wall minus the sum of test durations; with workers > 1 the sum can exceed wall).
# CT_SCREENSHOT_MATRIX=full makes the screenshot packs run dark, accessibility5 and accessibility5-dark besides light
#   (default: light only). It is forwarded to the test runner as TEST_RUNNER_CT_SCREENSHOT_MATRIX.
# CT_UI_TEST_DRY_RUN=1 prints the resolved options and exits 0 before any lock, simulator or build.
# The unit tests are not run here (scripts/test.sh); UI timing is kept apart from unit timing.
#
# Prints a one-screen summary and writes a commit-stamped result file under
# build/ui-test-results/ (build/ is gitignored).
cd "$(dirname "$0")/.." || exit 1
source "scripts/lib/destination.sh"
source "scripts/lib/sim-lock.sh"
source "scripts/lib/ui-test-lib.sh"

DEFAULT_WORKERS=3   # measured sweet spot, see Docs/process/ui-test-timing.md; CT_UI_WORKERS or --workers 1 gives the old serial run
USAGE="usage: scripts/ui-test.sh <plan> [--repeat N] [--only <Class>[/<test>]]... [--workers N]"
PLAN=""
REPEAT=1
ONLY=()
WORKERS_FLAG=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repeat)
      REPEAT="${2:-}"
      if ! [[ "$REPEAT" =~ ^[1-9][0-9]*$ ]]; then
        echo "$USAGE   (N must be a positive integer)" >&2
        exit 2
      fi
      shift 2
      ;;
    --only)
      if [ "$#" -lt 2 ] || ! ui_valid_selection "$2"; then
        echo "$USAGE   (--only needs <Class> or <Class>/<test>, got: ${2:-nothing})" >&2
        exit 2
      fi
      ONLY+=("$2")
      shift 2
      ;;
    --workers)
      if [ "$#" -lt 2 ] || ! ui_valid_workers "$2"; then
        echo "$USAGE   (--workers must be a positive integer, got: ${2:-nothing})" >&2
        exit 2
      fi
      WORKERS_FLAG="$2"
      shift 2
      ;;
    -*)
      echo "$USAGE" >&2
      exit 2
      ;;
    *)
      if [ -n "$PLAN" ]; then
        echo "$USAGE   (one plan only)" >&2
        exit 2
      fi
      PLAN="$1"
      shift
      ;;
  esac
done
if [ -z "$PLAN" ]; then
  echo "$USAGE   (plans: Smoke, Dashboard, Full, E2E)" >&2
  exit 2
fi

# Workers: flag wins over CT_UI_WORKERS over the default.
WORKERS="${WORKERS_FLAG:-${CT_UI_WORKERS:-$DEFAULT_WORKERS}}"
if ! ui_valid_workers "$WORKERS"; then
  echo "$USAGE   (CT_UI_WORKERS must be a positive integer, got: $WORKERS)" >&2
  exit 2
fi
if [ "$PLAN" = "E2E" ] && [ "$WORKERS" -gt 1 ]; then
  echo "note: E2E runs against one shared backend instance; forcing 1 worker (requested $WORKERS)"
  WORKERS=1
fi
if [ "${#ONLY[@]}" -gt 0 ]; then ONLY_TEXT="${ONLY[*]}"; else ONLY_TEXT="(all)"; fi

PARALLEL_ARGS=(-parallel-testing-enabled NO)
if [ "$WORKERS" -gt 1 ]; then
  PARALLEL_ARGS=(-parallel-testing-enabled YES -parallel-testing-worker-count "$WORKERS")
fi
ONLY_ARGS=()
for sel in "${ONLY[@]}"; do ONLY_ARGS+=("-only-testing:ChristmasTrackerUITests/$sel"); done

# ui-test-speed-b S2c: the screenshot matrix. xcodebuild passes TEST_RUNNER_-prefixed variables to the test process
# (prefix stripped), so the tests read CT_SCREENSHOT_MATRIX. Unset means light only; never inherit a stale prefixed value.
if [ -n "${CT_SCREENSHOT_MATRIX:-}" ]; then
  export TEST_RUNNER_CT_SCREENSHOT_MATRIX="$CT_SCREENSHOT_MATRIX"
  MATRIX_TEXT="$CT_SCREENSHOT_MATRIX"
else
  unset TEST_RUNNER_CT_SCREENSHOT_MATRIX
  MATRIX_TEXT="(default: light only)"
fi

if [ -n "${CT_UI_TEST_DRY_RUN:-}" ]; then
  echo "dry-run: plan=$PLAN repeat=$REPEAT workers=$WORKERS only=$ONLY_TEXT"
  echo "dry-run: args: ${PARALLEL_ARGS[*]} ${ONLY_ARGS[*]}"
  echo "dry-run: screenshot matrix: $MATRIX_TEXT, runner variable: ${TEST_RUNNER_CT_SCREENSHOT_MATRIX:-(unset)}"
  exit 0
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
  echo "workers: $WORKERS"
  echo "only: $ONLY_TEXT"
  echo "screenshot_matrix: $MATRIX_TEXT"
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
    "${PARALLEL_ARGS[@]}" \
    ${ONLY_ARGS[@]+"${ONLY_ARGS[@]}"} \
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
      if [ "${#ONLY[@]}" -gt 0 ]; then
        FAILURES="no tests matched selection ($ONLY_TEXT) or none ran; see $LOG"
      else
        FAILURES="no tests ran; see $LOG"
      fi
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
  if [ -d "$RESULT" ]; then
    TESTS_JSON="/tmp/ct-ui-tests-$i.json"
    if xcrun xcresulttool get test-results tests --path "$RESULT" > "$TESTS_JSON" 2>/dev/null && [ -s "$TESTS_JSON" ]; then
      TIMING="$(ui_timing_report "$TESTS_JSON" "$SECONDS_TAKEN" "$WORKERS" 2>/dev/null)"
      if [ -n "$TIMING" ]; then
        echo "$TIMING" | sed "s/^/  /"
        echo "$TIMING" | sed "s/^/    timing: /" >> "$RESULT_FILE"
      fi
    else
      echo "  (timing unavailable: could not read test results from the bundle)"
    fi
  fi
done

TOTAL=$(( $(date +%s) - TOTAL_START ))
{
  echo "total_seconds: $TOTAL"
  echo "differing_runs:${DIFFERING:- none}"
  if [ "$ANY_FAILED" -ne 0 ]; then echo "overall: fail"; elif [ "$ALL_SKIPPED" -eq 1 ]; then echo "overall: skipped"; else echo "overall: pass"; fi
} >> "$RESULT_FILE"

echo "--- ui test plan $PLAN: $REPEAT run(s), ${TOTAL}s wall, workers $WORKERS, only $ONLY_TEXT ---"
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
