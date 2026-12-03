#!/bin/bash
# scripts/lib/ui-test-lib.sh — pure helpers sourced by scripts/ui-test.sh and scripts/test-ui-test.sh.
# Nothing here touches a simulator, xcodebuild, or the network.

# ui_valid_selection <Class>[/<test>] : 0 when well formed. A test may carry a trailing "()".
ui_valid_selection() {
  [[ "${1:-}" =~ ^[A-Za-z_][A-Za-z0-9_]*(/[A-Za-z_][A-Za-z0-9_]*(\(\))?)?$ ]]
}

# ui_valid_workers <N> : 0 when N is a positive integer.
ui_valid_workers() {
  [[ "${1:-}" =~ ^[1-9][0-9]*$ ]]
}

# ui_timing_report <tests.json> <wall_seconds> <workers>
# Reads `xcrun xcresulttool get test-results tests` JSON. Prints the 10 slowest tests, totals by class,
# and wall time minus the sum of test durations (overhead; with workers > 1 the sum can exceed wall).
ui_timing_report() {
  local json="$1" wall="$2" workers="${3:-1}"
  jq -r --argjson wall "$wall" --argjson workers "$workers" '
    [.. | objects | select(.nodeType? == "Test Case")
      | { id: (.nodeIdentifier // .name), d: (.durationInSeconds // 0) }
      | . + { cls: (.id | split("/")[0]) }] as $t
    | ($t | map(.d) | add // 0) as $sum
    | "slowest 10 tests (seconds):",
      ($t | sort_by(-.d) | .[:10][] | "  \(.d * 10 | round / 10)s  \(.id)"),
      "totals by class (seconds, tests):",
      ($t | group_by(.cls) | map({ cls: .[0].cls, n: length, s: (map(.d) | add) }) | sort_by(-.s)[]
        | "  \(.s * 10 | round / 10)s  \(.n)  \(.cls)"),
      "tests: \($t | length), sum of test durations: \($sum * 10 | round / 10)s",
      "wall time: \($wall)s (workers: \($workers))",
      "overhead (wall minus sum of durations): \(($wall - $sum) * 10 | round / 10)s"
        + (if $workers > 1 then " [workers > 1: durations overlap, so the sum can exceed wall and overhead can be negative]" else "" end)
  ' "$json"
}
