#!/bin/bash
# scripts/lib/sim-lock.sh — sourced by scripts/test.sh, scripts/ui-test.sh and scripts/verify.sh.
# Defines acquire_sim_lock <name>: a mutual-exclusion lock so two test runs never use the
# same simulator at once (a second run SIGKILLs the first: "Test crashed with signal kill").
#
#   CT_SIM_LOCK_DIR    Lock directory (default /tmp/ct-sim.lock). Tests point it at a temp dir.
#   CT_SIM_LOCK_WAIT   Seconds to wait (polling every 2s) before failing (default 0 = fail fast).
#   CT_SIM_LOCK_OWNER  Exported by the holder. A child whose claimed owner PID is alive and
#                      actually holds the lock dir skips acquiring and releasing (nested use,
#                      for example verify.sh calling test.sh). A stale value never bypasses.
#
# The lock is a directory created with an atomic mkdir; it holds "pid" and "name" files.
# A lock whose owner PID is dead is cleared as stale. If a live process holds it, prints
# "another test run (<script>, pid <pid>) is using the simulator; ..." on stderr and exits 4.
# The lock is released by an EXIT trap (INT and TERM exit, which runs it), only by its owner.

_sim_lock_dir() { printf '%s' "${CT_SIM_LOCK_DIR:-/tmp/ct-sim.lock}"; }

_sim_lock_release() {
  local dir; dir="$(_sim_lock_dir)"
  if [ "${_SIM_LOCK_MINE:-0}" = "1" ] && [ "$(cat "$dir/pid" 2>/dev/null)" = "$$" ]; then
    rm -rf "$dir"
  fi
}

acquire_sim_lock() {
  local name="${1:-unknown}"
  local dir; dir="$(_sim_lock_dir)"
  local wait_secs="${CT_SIM_LOCK_WAIT:-0}"
  [[ "$wait_secs" =~ ^[0-9]+$ ]] || wait_secs=0

  # Nested: the claimed owner must be alive and must really hold the lock.
  local claimed="${CT_SIM_LOCK_OWNER:-}"
  if [[ "$claimed" =~ ^[0-9]+$ ]] && kill -0 "$claimed" 2>/dev/null \
     && [ "$(cat "$dir/pid" 2>/dev/null)" = "$claimed" ]; then
    return 0
  fi

  local waited=0 holder holder_name tries
  while true; do
    if mkdir "$dir" 2>/dev/null; then
      printf '%s\n' "$$" > "$dir/pid"
      printf '%s\n' "$name" > "$dir/name"
      _SIM_LOCK_MINE=1
      export CT_SIM_LOCK_OWNER="$$"
      trap '_sim_lock_release' EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM
      return 0
    fi

    # The holder writes its pid just after mkdir; give it a moment before judging.
    holder=""
    for tries in 1 2 3 4 5; do
      holder="$(cat "$dir/pid" 2>/dev/null)"
      [ -n "$holder" ] && break
      sleep 0.2
    done

    if [ -z "$holder" ] || ! kill -0 "$holder" 2>/dev/null; then
      # Stale (owner dead, or the dir never got a pid): clear it and retry.
      rm -rf "$dir"
      continue
    fi

    if [ "$waited" -ge "$wait_secs" ]; then
      holder_name="$(cat "$dir/name" 2>/dev/null)"
      echo "another test run (${holder_name:-unknown}, pid ${holder}) is using the simulator; wait for it to finish (UI test plans must never run concurrently)" >&2
      exit 4
    fi
    sleep 2
    waited=$(( waited + 2 ))
  done
}
