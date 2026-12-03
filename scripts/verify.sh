#!/bin/bash
# Gate: build, unit tests, and no prohibited frameworks in changed lines.
#
# Usage:
#   scripts/verify.sh                       full gate (run before merge)
#   scripts/verify.sh --quick [Class ...]   fast loop for agents while iterating:
#                                           skips the configuration check, the ui smoke run, release
#                                           script tests and destination script tests.
#                                           Optional test classes/tests are passed to
#                                           test.sh, e.g. ChristmasTrackerTests/ListServiceTests
#                                           (no classes = the whole unit suite).
#                                           A --quick pass is NOT a substitute for the
#                                           full gate before merge.
cd "$(dirname "$0")/.." || exit 1
FAIL=0
QUICK=0
if [ "${1:-}" = "--quick" ]; then
  QUICK=1
  shift
fi
TEST_ARGS=("$@")
# Hold the simulator lock for the whole run; test.sh and ui-test.sh see CT_SIM_LOCK_OWNER and skip it.
source "scripts/lib/sim-lock.sh"
acquire_sim_lock "verify.sh"
TOTAL_START=$(date +%s)
TIMINGS=()

# step <label> <command...>: run, record duration, return the command's status.
step() {
  local label="$1"; shift
  local start; start=$(date +%s)
  "$@"
  local status=$?
  TIMINGS+=("$(printf '%4ss  %s' "$(( $(date +%s) - start ))" "$label")")
  return "$status"
}

print_timings() {
  echo "=== verify: step timings ==="
  printf '%s\n' "${TIMINGS[@]}"
  echo "$(printf '%4ss  %s' "$(( $(date +%s) - TOTAL_START ))" "total")"
}

echo "=== verify: derived spec ==="
step "derived spec" scripts/make-client-spec.sh --check || { echo "=== verify: DERIVED SPEC OUT OF DATE — run scripts/make-client-spec.sh ==="; print_timings; exit 1; }

echo "=== verify: build ==="
step "build" scripts/build.sh || { echo "=== verify: BUILD FAILED ==="; print_timings; exit 1; }

if [ "$QUICK" -eq 0 ]; then
  echo "=== verify: configuration check ==="
  step "configuration check" scripts/check-config.sh || { echo "=== verify: CONFIG CHECK FAILED ==="; FAIL=1; }
else
  echo "=== verify: configuration check SKIPPED (--quick) ==="
fi

echo "=== verify: unit tests ==="
step "unit tests" scripts/test.sh "${TEST_ARGS[@]}" || { echo "=== verify: TESTS FAILED ==="; FAIL=1; }

if [ "$QUICK" -eq 0 ]; then
  # Runs after the unit tests, sequentially, on the same destination (ui-test.sh reuses the booted device).
  echo "=== verify: ui smoke ==="
  step "ui smoke" scripts/ui-test.sh Smoke || { echo "=== verify: UI SMOKE FAILED ==="; FAIL=1; }
else
  echo "=== verify: ui smoke SKIPPED (--quick) ==="
fi

echo "=== verify: TrackerAPI package tests ==="
step "TrackerAPI package tests" swift test --package-path "LocalPackages/TrackerAPI" || { echo "=== verify: PACKAGE TESTS FAILED ==="; FAIL=1; }

echo "=== verify: TrackerAPI import audit ==="
step "import audit" scripts/check-package-imports.sh || { echo "=== verify: IMPORT AUDIT FAILED ==="; FAIL=1; }

if [ "$QUICK" -eq 0 ]; then
  echo "=== verify: release script tests ==="
  step "release script tests" scripts/test-release.sh || { echo "=== verify: RELEASE SCRIPT TESTS FAILED ==="; FAIL=1; }

  echo "=== verify: destination script tests ==="
  step "destination script tests" scripts/test-destination.sh || { echo "=== verify: DESTINATION SCRIPT TESTS FAILED ==="; FAIL=1; }

  echo "=== verify: simulator lock script tests ==="
  step "simulator lock script tests" scripts/test-sim-lock.sh || { echo "=== verify: SIM LOCK SCRIPT TESTS FAILED ==="; FAIL=1; }

  echo "=== verify: ui-test script tests ==="
  step "ui-test script tests" scripts/test-ui-test.sh || { echo "=== verify: UI-TEST SCRIPT TESTS FAILED ==="; FAIL=1; }
else
  echo "=== verify: release, destination, simulator lock and ui-test script tests SKIPPED (--quick) ==="
fi

echo "=== verify: prohibited frameworks in changed lines ==="
BASE_REF=""
if git rev-parse --verify main > /dev/null 2>&1; then
  BASE_REF="main"
elif git rev-parse --verify origin/main > /dev/null 2>&1; then
  BASE_REF="origin/main"
fi
if [ -n "$BASE_REF" ]; then
  if git diff "$BASE_REF"...HEAD -U0 -- '*.swift' | grep -E '^\+[^+].*(import Combine|DispatchQueue)'; then
    echo "=== verify: PROHIBITED FRAMEWORK in changed lines ==="
    FAIL=1
  fi
else
  echo "WARNING: no main or origin/main branch; skipped this check"
fi

print_timings
if [ "$FAIL" -eq 0 ]; then
  if [ "$QUICK" -eq 1 ]; then echo "=== verify: OK (quick mode, run the full gate before merge) ==="; else echo "=== verify: OK ==="; fi
else
  echo "=== verify: FAILED ==="
fi
exit "$FAIL"
