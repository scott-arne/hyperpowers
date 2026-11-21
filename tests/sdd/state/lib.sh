#!/usr/bin/env bash
# Shared setup for the SDD state-branch suites in this directory, sourced
# first by each test-*.sh. Two clones of one bare repository at different
# paths stand in for two hosts. Each suite runs under its own temporary root
# and cache and never touches the real ~/.cache, so the suites share nothing
# and can run at once (tests/sdd/test-sdd-state.sh runs them in parallel). No
# pipefail: several checks pipe a producer into grep -q, and under pipefail
# the producer's SIGPIPE would read as a failure.
set -u

STATE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$STATE_LIB_DIR/../../.." && pwd)"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
SDD_STATE="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-state"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
# git prints worktree paths physically; a symlinked temp root (macOS /var) would defeat registrations().
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
# As in the sibling suite: a host-global hyperpowers.stateBranch, or a
# clone.defaultRemoteName other than origin, would fail this suite there and
# nowhere else (GIT_CONFIG_GLOBAL needs git 2.32+).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
STATE_ROOT="$XDG_CACHE_HOME/hyperpowers/state"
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
# A bare origin holding main, cloned twice at different paths (two hosts).
make_pair() { # <name> -> PAIR_REMOTE PAIR_A PAIR_B
    PAIR_REMOTE="$TEST_ROOT/$1.git"
    git init -q --bare -b main "$PAIR_REMOTE"
    PAIR_A="$TEST_ROOT/hostA/$1"; mkdir -p "$(dirname "$PAIR_A")"
    git clone -q "$PAIR_REMOTE" "$PAIR_A" 2>/dev/null
    git -C "$PAIR_A" config user.name "Host A"; git -C "$PAIR_A" config user.email "a@example.com"
    git -C "$PAIR_A" commit -q --allow-empty -m "initial"
    git -C "$PAIR_A" push -q origin main 2>/dev/null
    PAIR_B="$TEST_ROOT/hostB/$1"; mkdir -p "$(dirname "$PAIR_B")"
    git clone -q "$PAIR_REMOTE" "$PAIR_B" 2>/dev/null
    git -C "$PAIR_B" config user.name "Host B"; git -C "$PAIR_B" config user.email "b@example.com"
}
# ensure <repo> [VAR=value...]: hp_ensure_checkout in a fresh bash; prints its line.
ensure() { local repo=$1; shift; env "$@" bash -c '. "$1"; hp_ensure_checkout "$2"' _ "$LIB" "$repo"; }
# materialize <repo> <ws> <dest>: hp_materialize_plain in a subshell.
# shellcheck source=/dev/null
materialize() { ( . "$LIB"; hp_materialize_plain "$@" ); }
# shellcheck source=/dev/null
state_key() { ( . "$LIB"; hp_key "$1" ); }
# fp <repo>: the repository's remote fingerprint as the library computes it.
# shellcheck source=/dev/null
fp() { ( . "$LIB"; hp_remote_fingerprint "$1" ); }
run_state() { ( cd "$1" && shift && bash "$SDD_STATE" "$@" ); }
run_sdd_dir() { ( cd "$1" && shift && bash "$SDD_DIR" "$@" ); }
registrations() { git -C "$1" worktree list --porcelain | grep -c "^worktree $STATE_ROOT/"; }
# ws_path <repo> <plan>: the workspace path inside the repository's checkout,
# created, without going through sdd-dir (Task 5 asserts sdd-dir prints it).
# shellcheck source=/dev/null
ws_path() { ( . "$LIB"; e=$(hp_ensure_checkout "$1") || exit 2; printf '%s/plans/%s\n' "${e#* }" "$(hp_plan_ws_name "$2")" ) ; }
# mkreg <name>: a repository without a remote whose committed plan names a
# spec and three independent tasks, with its ledger, the plan registered on
# main (one repository holds the plan and the code). Sets MR_REPO and MR_WS.
mkreg() {
    MR_REPO="$TEST_ROOT/$1"; make_repo "$MR_REPO"; mkdir -p "$MR_REPO/docs"; : > "$MR_REPO/docs/spec.md"
    printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** none\n' > "$MR_REPO/docs/plan.md"
    git -C "$MR_REPO" add docs; git -C "$MR_REPO" commit -qm plan
    MR_WS=$(run_sdd_dir "$MR_REPO" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$MR_WS/progress.md"
    run_state "$MR_REPO" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
}

# make_plain_repo <path>: a repository kept on the plain backend (one failed
# worktree add selects it, and the backend file keeps it), with an empty
# docs/plan.md committed, for the checks that a command reports plain.
make_plain_repo() {
    make_repo "$1"
    ensure "$1" HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 >/dev/null 2>&1
    mkdir -p "$1/docs"; : > "$1/docs/plan.md"; git -C "$1" add docs; git -C "$1" commit -qm plan
}
mkplan() { # <name> <plan text>: a repository whose ledger has no plan line
  make_repo "$TEST_ROOT/$1"; mkdir -p "$TEST_ROOT/$1/docs"; printf '%s' "$2" > "$TEST_ROOT/$1/docs/plan.md"
  git -C "$TEST_ROOT/$1" add docs; git -C "$TEST_ROOT/$1" commit -qm plan
  MP_WS=$(ws_path "$TEST_ROOT/$1" "$TEST_ROOT/$1/docs/plan.md"); mkdir -p "$MP_WS"; printf '# SDD ledger — plan: docs/plan.md\n' > "$MP_WS/progress.md"
}
# The closing lines of every suite; the exit status is the suite's.
state_suite_status() {
    if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures)"; exit 1; fi
    echo "STATUS: PASSED"
}
