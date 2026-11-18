#!/usr/bin/env bash
# Runs the SDD state-branch suites (tests/sdd/state/test-*.sh) in parallel.
# Each suite builds its fixtures under its own temporary root and cache, so
# they share no file, lock or port; their cost is git process starts, so the
# default job count is the CPU count. Prints each suite's log in file-name
# order, one result line per suite, then the overall STATUS.
#
# Usage: bash tests/sdd/test-sdd-state.sh [suite ...]
#   A suite is named without its test- prefix and .sh: sync, final.
#   HYPERPOWERS_STATE_JOBS=<n> runs n suites at once.
set -u
SUITE_DIR="$(cd "$(dirname "$0")" && pwd)/state"
jobs=${HYPERPOWERS_STATE_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
case "$jobs" in ''|*[!0-9]*|0) echo "test-sdd-state: HYPERPOWERS_STATE_JOBS must be a positive integer" >&2; exit 2 ;; esac
OUT=$(mktemp -d) || exit 2
trap 'rm -rf "$OUT"' EXIT
if [ "$#" -gt 0 ]; then
  for n in "$@"; do
    f="$SUITE_DIR/test-${n#test-}"; f="${f%.sh}.sh"
    [ -f "$f" ] || { echo "test-sdd-state: no suite named $n in $SUITE_DIR" >&2; exit 2; }
    printf '%s\n' "$f"
  done > "$OUT/list"
else
  for f in "$SUITE_DIR"/test-*.sh; do [ -f "$f" ] && printf '%s\n' "$f"; done > "$OUT/list"
fi
[ -s "$OUT/list" ] || { echo "test-sdd-state: no suites in $SUITE_DIR" >&2; exit 2; }
# File-name order whatever order the names came in; a suite named twice runs once.
LC_ALL=C sort -u -o "$OUT/list" "$OUT/list"
# One record per suite: its exit status and seconds, read below; xargs's own
# status is not used, so a suite that dies without a record reads as failed.
xargs -P "$jobs" -I{} bash -c 'n=$(basename "$1" .sh); s=$(date +%s); bash "$1" > "$2/$n.log" 2>&1; rc=$?; echo "$rc $(( $(date +%s) - s ))" > "$2/$n.rc"' _ {} "$OUT" < "$OUT/list"
total=0; failed=0
while IFS= read -r f; do n=$(basename "$f" .sh); echo "--- ${n#test-}"; cat "$OUT/$n.log" 2>/dev/null; done < "$OUT/list"
while IFS= read -r f; do
  n=$(basename "$f" .sh); total=$((total + 1)); rc=missing; secs='?'
  [ -f "$OUT/$n.rc" ] && read -r rc secs < "$OUT/$n.rc"
  if [ "$rc" = 0 ] && [ "$(tail -n 1 "$OUT/$n.log" 2>/dev/null)" = "STATUS: PASSED" ]; then
    echo "suite ${n#test-}: PASSED (${secs}s)"
  else
    echo "suite ${n#test-}: FAILED (exit $rc, ${secs}s)"; failed=$((failed + 1))
  fi
done < "$OUT/list"
if [ "$failed" -gt 0 ]; then echo "STATUS: FAILED ($failed of $total suites)"; exit 1; fi
echo "STATUS: PASSED"
