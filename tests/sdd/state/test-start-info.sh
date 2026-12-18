#!/usr/bin/env bash
# SDD state: start_info prints seven tab-separated fields.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "start-info"

sed -n '/^start_info() {/,/^}/p' "$SDD_STATE" > "$TEST_ROOT/start_info.sh"
ledger=$'session s1: setup complete lanes=2\nTask 1: start base=aaaaaaa tier=low\nTask 1: implementer a1 (model m, session s1, worktree /w/a, branch b)\nTask 1: dispatch implementer report=/r/1.md'
info=$( . "$TEST_ROOT/start_info.sh"; start_info "$ledger" 1 )
nf=$(printf '%s\n' "$info" | awk -F'\t' '{print NF}')
f1=$(printf '%s\n' "$info" | cut -f 1); f5=$(printf '%s\n' "$info" | cut -f 5)
if [ "$nf" = 7 ] && [ "$f1" = aaaaaaa ] && [ "$f5" = /w/a ]; then
  pass "start_info prints seven fields with base first and worktree fifth"
else fail "start_info (fields=$nf base=$f1 worktree=$f5 info=$info)"; fi

state_suite_status
