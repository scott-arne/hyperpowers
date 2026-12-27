#!/usr/bin/env bash
# Shared setup for the SDD state suites in this directory, sourced first by
# each test-*.sh. Each suite runs under its own temporary root and cache and
# never touches the real ~/.cache, so the suites share nothing and can run at
# once (tests/sdd/test-sdd-state.sh runs them in parallel). No pipefail:
# several checks pipe a producer into grep -q, and under pipefail the
# producer's SIGPIPE would read as a failure.
# The suites that source this file read its variables.
# shellcheck disable=SC2034
set -u

STATE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$STATE_LIB_DIR/../../.." && pwd)"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
SDD_STATE="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-state"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
# A symlinked temp root (macOS /var) would make printed paths disagree.
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
# A host-global git config must not change a fixture (GIT_CONFIG_GLOBAL needs git 2.32+).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { if [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ]; then rm -rf "$TEST_ROOT"; fi; }
trap cleanup EXIT

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }

make_repo() { # <path>
    git init -q -b main "$1"
    git -C "$1" config user.name "Test Bot"
    git -C "$1" config user.email "test@example.com"
    git -C "$1" commit -q --allow-empty -m "initial"
}
# shellcheck source=/dev/null
state_key() { ( . "$LIB"; hp_key "$1" ); }
run_state() { ( cd "$1" && shift && bash "$SDD_STATE" "$@" ); }
run_sdd_dir() { ( cd "$1" && shift && bash "$SDD_DIR" "$@" ); }
# ws_path <repo> <plan>: the workspace path, computed without sdd-dir, so no
# ledger is opened.
# shellcheck source=/dev/null
ws_path() { ( . "$LIB"; printf '%s/plans/%s\n' "$(hp_plain_root "$1")" "$(hp_plan_ws_name "$2")" ); }
# mkplan <name> <plan text>: a repository whose committed docs/plan.md holds
# the text, with docs/spec.md, and its workspace opened by sdd-dir with no
# record yet. Sets MP_REPO and MP_WS.
mkplan() {
    MP_REPO="$TEST_ROOT/$1"; make_repo "$MP_REPO"; mkdir -p "$MP_REPO/docs"; : > "$MP_REPO/docs/spec.md"
    printf '%s' "$2" > "$MP_REPO/docs/plan.md"
    git -C "$MP_REPO" add docs; git -C "$MP_REPO" commit -qm plan
    MP_WS=$(run_sdd_dir "$MP_REPO" docs/plan.md 2>/dev/null)
}
# Three independent tasks.
PLAN_INDEP=$'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** none\n'
# Task 2 waits on Task 1; Task 3 is independent and has no tier line.
PLAN3='# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** high\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** none\n'
# The same three tasks as a chain, for status: Task 3 waits on Task 2.
CHAIN='# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** high\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** Task 2\n'
# fixture <name> <plan text>: a repository holding docs/plan.md and docs/spec.md, committed. Sets FX.
fixture() {
  FX="$TEST_ROOT/$1"; make_repo "$FX"; mkdir -p "$FX/docs"; : > "$FX/docs/spec.md"
  # shellcheck disable=SC2059
  printf "$2" > "$FX/docs/plan.md"; git -C "$FX" add docs; git -C "$FX" commit -qm plan
}
# todo_line <N> <"in progress"|complete>: the line start and done print after their status.
todo_line() { printf 'todo: mark Task %s %s now, if you keep todos' "$1" "$2"; }
lines() { wc -l < "$1" | tr -d ' '; }
count() { grep -c "$2" "$1"; }
# deps_fixture: the deps suites' repository $dp, whose committed docs/plan.md has
# three tasks, and the flat and deps helpers that read it.
deps_fixture() {
  make_repo "$TEST_ROOT/dp"; dp="$TEST_ROOT/dp"; mkdir -p "$dp/docs"
  # Tasks 1 and 3 share a Test path and an interface without an edge; CHANGELOG.md is merge-expected.
  printf '%s\n' '# Plan' '' '**Spec:** docs/spec.md' '' '## Global Constraints' '' '- **Merge-expected files:** `CHANGELOG.md`' '' \
    '### Task 1: A' '' '**Depends on:** none' '' '**Files:**' '- Create: `src/a.sh`' '- Test: `tests/t.sh`' '' '**Interfaces:**' '- Produces: `a_fn`' '' \
    '### Task 2: B' '' '**Depends on:** Task 1' '' '**Files:**' '- Modify: `src/b.sh`' '- Modify: `CHANGELOG.md`' '' '**Interfaces:**' '- Consumes: `a_fn`' '' \
    '### Task 3: C' '' '**Depends on:** none' '' '**Files:**' '- Modify: `tests/t.sh`' '- Modify: `CHANGELOG.md`' '' '**Interfaces:**' '- Consumes: `a_fn`' > "$dp/docs/plan.md"
  git -C "$dp" add docs; git -C "$dp" commit -qm plan
}
flat() { printf '%s' "$1" | tr '\n' '|'; }
deps() { out=$(run_state "$dp" deps "$@" 2>"$TEST_ROOT/deps.err"); rc=$?; err=$(cat "$TEST_ROOT/deps.err"); }
# The closing lines of every suite; the exit status is the suite's.
state_suite_status() {
    if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures)"; exit 1; fi
    echo "STATUS: PASSED"
}
