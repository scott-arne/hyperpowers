#!/usr/bin/env bash
# The documented offline set (docs/testing.md, "Plugin tests"), one suite per
# bash call. Prints FAILED lines and a count; exit 0 only when everything
# passed. Logs go to $OUT (default: a fresh temporary directory). Never runs
# the live suites: those spawn the real claude CLI.
#
# Usage: run-offline.sh [--list]
#   --list  print the suites of the set, one path per line, and run nothing.
#           The brainstorm-server suite is listed as its package.json, the
#           name tests/quick-map.tsv gives it.
set -u
cd "$(dirname "$0")/.." || exit 2
LIST=0
case "${1:-}" in
  '') ;;
  --list) LIST=1 ;;
  *) echo "usage: run-offline.sh [--list]" >&2; exit 2 ;;
esac
if [ "$LIST" -eq 0 ]; then
  OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/offline-logs.XXXXXX")}
  [ -n "$OUT" ] && mkdir -p "$OUT" || { echo "run-offline: no log directory" >&2; exit 2; }
  # Absolute from here on: one step changes directory before it redirects. The
  # resolution lands in a temporary first, so a failure can still name the path.
  resolved=$(cd "$OUT" && pwd -P) || { echo "run-offline: cannot resolve $OUT" >&2; exit 2; }
  OUT=$resolved
fi
fails=0
run() {
  local name
  if [ "$LIST" -eq 1 ]; then echo "$1"; return 0; fi
  name=$(printf '%s' "$1" | tr '/' '_')
  if ! bash "$1" > "$OUT/$name.log" 2>&1; then echo "FAILED: $1 (log: $OUT/$name.log)"; fails=$((fails + 1)); fi
}
for t in tests/hooks/test-*.sh tests/codex-review-gate/test-*.sh tests/sdd/test-*.sh tests/packaging/test-*.sh tests/writing-skills/test-*.sh tests/communication/test-*.sh tests/systematic-debugging/test-*.sh tests/shell-lint/test-*.sh tests/docs/test-*.sh tests/skill-size/test-*.sh tests/opencode/test-*.sh tests/kimi/test-*.sh tests/antigravity/test-*.sh; do
  case "$t" in tests/opencode/test-tools.sh|tests/opencode/test-priority.sh) continue ;; esac
  [ -f "$t" ] && run "$t"
done
for t in tests/claude-code/test-sdd-dir-path.sh tests/claude-code/test-codex-review-dir-path.sh tests/claude-code/test-delivery-resolution.sh tests/claude-code/test-worktree-path-policy.sh tests/claude-code/test-docs-allowlist.sh tests/claude-code/test-wait-exit.sh tests/claude-code/test-plan-removal.sh tests/claude-code/test-workspace-choice.sh; do run "$t"; done
for t in tests/run-quick/test-*.sh; do [ -f "$t" ] && run "$t"; done
if [ "$LIST" -eq 1 ]; then
  echo tests/brainstorm-server/package.json
else
  ( cd tests/brainstorm-server && npm test > "$OUT/brainstorm-npm.log" 2>&1 ) || { echo "FAILED: tests/brainstorm-server npm test (log: $OUT/brainstorm-npm.log)"; fails=$((fails + 1)); }
fi
run tests/brainstorm-server/windows-lifecycle.test.sh
if [ "$LIST" -eq 1 ]; then
  echo tests/pi/test-pi-extension.mjs
else
  node tests/pi/test-pi-extension.mjs > "$OUT/pi.log" 2>&1 || { echo "FAILED: tests/pi/test-pi-extension.mjs (log: $OUT/pi.log)"; fails=$((fails + 1)); }
fi
[ "$LIST" -eq 1 ] && exit 0
echo "offline set: $fails failed (logs: $OUT)"
[ "$fails" -eq 0 ]
