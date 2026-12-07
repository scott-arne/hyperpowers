#!/usr/bin/env bash
# Shared setup for the tracked-job suites (tests/sdd/test-tracked-job*.sh),
# sourced first by each. Every suite builds its own repository, workspace and
# cache under its own temporary root, so the suites share nothing and run in
# parallel under tests/run-quick.sh. No pipefail: a producer's SIGPIPE under
# grep -q would read as a failure. Cases that need process identity run only
# where ps works (deviation 2) and print [SKIP] otherwise; the controller runs
# the suites once unsandboxed per task.
# The suites that source this file read its variables.
# shellcheck disable=SC2034
set -u
TJ_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$TJ_LIB_DIR/../../.." && pwd)"
TJ="$REPO_ROOT/skills/subagent-driven-development/scripts/tracked-job"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
failures=0; skips=0
TEST_ROOT=$(mktemp -d) || exit 2
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] && rm -rf "$TEST_ROOT"; }
trap cleanup EXIT
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }
skip() { echo "  [SKIP] $1"; skips=$((skips + 1)); }
HAVE_PS=0; ps -o pid= -p $$ >/dev/null 2>&1 && HAVE_PS=1

repo="$TEST_ROOT/repo"; git init -q -b main "$repo"
git -C "$repo" config user.name t; git -C "$repo" config user.email t@example.com
mkdir -p "$repo/docs"; printf '# Plan\n\n### Task 1: one\n' > "$repo/docs/plan.md"
git -C "$repo" add docs/plan.md; git -C "$repo" commit -q -m plan
ws=$(cd "$repo" && bash "$SDD_DIR" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s1: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
tj() { (cd "$repo" && bash "$TJ" "$@"); }
meta() { node -e 'const m=JSON.parse(require("fs").readFileSync(process.argv[1]+"/meta.json","utf8"));const v=m[process.argv[2]];console.log(v===undefined||v===null?"":(typeof v==="object"?JSON.stringify(v):String(v)))' "$1" "$2"; }
newjob() { tj new docs/plan.md "$1" --budget-ms 60000 --session s1 | sed -n 's/^jobdir=//p'; }
# A launch runs several node starts before its metadata is durable, and on a
# loaded host (the parallel state runner beside this suite) a launch has
# outlasted a fixed 10 s wait. Every wait here is therefore for a state,
# polled until it arrives. The ceiling is generous because it is reached only
# when the state never comes, and a case that times out fails on its own
# assertion. The metadata is written in one rename, so any key of it means
# the supervisor is past its launch window; the exit file is written last,
# after the terminal state, so its appearance means the record is complete.
WAIT_CEILING_S=120
wait_meta() { local end=$((SECONDS + WAIT_CEILING_S)); until [ -n "$(meta "$1" "$2")" ]; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
wait_file() { local end=$((SECONDS + WAIT_CEILING_S)); until [ -e "$1" ]; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
# wait_gone <pid>: the process is dead and reaped. kill -0 succeeds on a
# zombie, so a process killed a moment ago reads as alive, to this suite and
# to tracked-job's own liveness test, until its parent reaps it.
wait_gone() { local end=$((SECONDS + WAIT_CEILING_S)); while kill -0 "$1" 2>/dev/null; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
# Command text that holds a job's command until the file named by its first
# argument exists, bounded at 120 s so a run that never releases it still ends.
release_wait='end=$((SECONDS + 120)); while [ ! -e "$0" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done'
# A case that kills the supervisor, suspends it or signals the command needs
# the launch barrier open first: until it is, the child is blocked in open(2)
# on the FIFO, and a supervisor killed before it writes leaves that child
# blocked for ever. run removes the FIFO as soon as the barrier is taken, so
# its absence, once the job has left allocated, is the ready signal. A launch
# that aborts also removes the FIFO and keeps its run_pid, but puts the job
# back in allocated with a launch_error, so the state is read, not the pid.
wait_launched() {
  local end=$((SECONDS + WAIT_CEILING_S)) st
  while :; do
    st=$(meta "$1" state)
    if [ -n "$st" ] && [ "$st" != allocated ] && [ ! -e "$1/go" ]; then return 0; fi
    if [ "$st" = allocated ] && [ -n "$(meta "$1" launch_error)" ]; then return 1; fi
    [ "$SECONDS" -lt "$end" ] || return 1
    sleep 0.1
  done
}
# launch_why <jobdir>: what a launch that did not open left behind.
launch_why() { printf 'state=%s launch_error=%s' "$(meta "$1" state)" "$(meta "$1" launch_error)"; }
# kill_supervisor <jobdir>: KILL the supervisor and wait until it is reaped,
# so the next wait or stop reads it as dead rather than as a zombie.
kill_supervisor() { local rp; rp=$(meta "$1" run_pid); kill -KILL "$rp" 2>/dev/null; wait_gone "$rp"; }
err="$TEST_ROOT/stderr.txt"
# The workspace lock a case holds by hand to make tracked-job wait on it.
# shellcheck source=/dev/null
lockdir="$( . "$LIB"; hp_plain_root "$repo" ).lock"
# The closing lines of every suite; the exit status is the suite's.
tj_suite_status() {
  echo ""
  if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures, $skips skipped)"; exit 1; fi
  echo "STATUS: PASSED ($skips skipped)"
}
