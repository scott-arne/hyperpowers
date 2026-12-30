#!/usr/bin/env bash
# Behavioural check of the plan check in skills/using-git-worktrees/SKILL.md,
# of the command there that names the branch holding a spec, and of the two ways
# the skill starts a worktree at a named commit.
#
# The check and the command each decide which branch the work continues on
# without asking, so they are extracted from the skill and run in a scratch
# repository: the test follows whatever the skill says.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL="$REPO_ROOT/skills/using-git-worktrees/SKILL.md"
PLAN_PATH="docs/hyperpowers/plans/p.md"
SPEC_PATH="docs/hyperpowers/specs/s-design.md"

failures=0
TEST_ROOT=$(mktemp -d) || { echo "mktemp failed" >&2; exit 1; }
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || { echo "no temporary directory" >&2; exit 1; }
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 1
case "$TEST_ROOT" in ""|/|"$REPO_ROOT"|"$REPO_ROOT"/*) echo "refusing temporary root $TEST_ROOT" >&2; exit 1 ;; esac
cleanup() { case "$TEST_ROOT" in ""|/|"$REPO_ROOT"|"$REPO_ROOT"/*) return ;; esac; rm -rf "${TEST_ROOT:?}"; }
trap cleanup EXIT

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }

# Prints the fenced bash block of the skill that holds the marker.
extract_block() {
    awk -v marker="$1" '
    inside == 0 && /^[[:space:]]*```bash[[:space:]]*$/ { inside = 1; block = ""; next }
    inside == 1 && /^[[:space:]]*```[[:space:]]*$/ { inside = 0; if (index(block, marker)) printf "%s", block; next }
    inside == 1 { block = block $0 "\n" }
' "$SKILL"
}

BLOCK_FILE="$TEST_ROOT/block.sh"
extract_block 'git cat-file -e "HEAD:<plan path>"' > "$BLOCK_FILE"
SPEC_BLOCK_FILE="$TEST_ROOT/spec-block.sh"
extract_block 'git branch -a --contains' > "$SPEC_BLOCK_FILE"

echo "=== workspace choice ==="

if [ "$(grep -c 'git cat-file -e "HEAD:<plan path>"' "$BLOCK_FILE")" != "1" ]; then
    fail "could not extract the one plan check block from the skill"
    echo "STATUS: FAILED ($failures)"
    exit 1
fi

if [ "$(grep -c 'git branch -a --contains' "$SPEC_BLOCK_FILE")" != "1" ]; then
    fail "could not extract the one spec branch block from the skill"
    echo "STATUS: FAILED ($failures)"
    exit 1
fi

sed -e "s|<spec path>|$SPEC_PATH|g" "$SPEC_BLOCK_FILE" > "$TEST_ROOT/spec.sh"
sed -e "s|<spec path>|docs/hyperpowers/specs/none-design.md|g" "$SPEC_BLOCK_FILE" > "$TEST_ROOT/spec-none.sh"
sed -e "s|<plan path>|$PLAN_PATH|g" -e "s|<default branch>|main|g" "$BLOCK_FILE" > "$TEST_ROOT/check.sh"
sed -e "s|<plan path>|$PLAN_PATH|g" -e "s|<default branch>|no-such-branch|g" "$BLOCK_FILE" > "$TEST_ROOT/check-no-ref.sh"

REPO="$TEST_ROOT/repo"
git init -q -b main "$REPO"
cd "$REPO"
git config user.name "Test"
git config user.email "test@example.invalid"
git config commit.gpgsign false

echo base > base.txt
git add base.txt
git commit -qm base

git switch -qc topic
mkdir -p "$(dirname "$PLAN_PATH")"
echo plan > "$PLAN_PATH"
git add "$PLAN_PATH"
git commit -qm plan
git branch renamed

git switch -qc other main
echo other > o.txt
git add o.txt
git commit -qm other

check_on() {
    git switch -q "$1"
    bash "$TEST_ROOT/check.sh" >/dev/null 2>&1
}

expect_success() {
    if check_on "$1"; then pass "$2"; else fail "$2"; fi
}

expect_failure() {
    if check_on "$1"; then fail "$2"; else pass "$2"; fi
}

starts_at_main() {
    [ "$(git -C "$1" rev-parse HEAD)" = "$(git rev-parse main)" ] && [ ! -e "$1/o.txt" ]
}

expect_success topic "on topic the check succeeds"
expect_success renamed "on a renamed branch the check succeeds"
expect_failure main "on main the check fails"
expect_failure other "on another feature's branch the check fails"

# A ref that does not resolve holds no plan either, so without its own test
# the check would read that as "the default branch lacks the plan".
git switch -q topic
if bash "$TEST_ROOT/check-no-ref.sh" >/dev/null 2>&1; then
    fail "without the default branch's ref the check fails"
else
    pass "without the default branch's ref the check fails"
fi

git switch -q other
git worktree add -q "$TEST_ROOT/wt" -b t2 main
if starts_at_main "$TEST_ROOT/wt"; then
    pass "a manual worktree starts at the named commit"
else
    fail "a manual worktree starts at the named commit"
fi

git worktree add -q "$TEST_ROOT/wt2" -b t3
git -C "$TEST_ROOT/wt2" reset -q --keep main
if starts_at_main "$TEST_ROOT/wt2"; then
    pass "a worktree started elsewhere is set back"
else
    fail "a worktree started elsewhere is set back"
fi

git switch -qc spec-topic main
mkdir -p "$(dirname "$SPEC_PATH")"
echo spec > "$SPEC_PATH"
git add "$SPEC_PATH"
git commit -qm spec

git switch -q main
named=$(bash "$TEST_ROOT/spec.sh" 2>/dev/null | tr -d '*+ ') || true
if [ "$named" = "spec-topic" ]; then
    pass "on main the command names the branch that holds the spec"
else
    fail "on main the command names the branch that holds the spec"
fi
# The command exits non-zero here, so only its standard output is judged.
named=$(bash "$TEST_ROOT/spec-none.sh" 2>/dev/null) || true
if [ -z "$named" ]; then
    pass "for a spec no branch holds the command names nothing"
else
    fail "for a spec no branch holds the command names nothing"
fi

# The command also lists child branches and remote-tracking copies; the skill
# tells the agent which to take, so the spec's own branch has to be among them.
git branch child spec-topic
git update-ref refs/remotes/origin/spec-topic spec-topic
bash "$TEST_ROOT/spec.sh" 2>/dev/null | tr -d '*+ ' > "$TEST_ROOT/named.txt" || true
if grep -qx spec-topic "$TEST_ROOT/named.txt"; then
    pass "with a child branch and a remote copy the command still lists the spec's branch"
else
    fail "with a child branch and a remote copy the command still lists the spec's branch"
fi
git branch -qD child
git update-ref -d refs/remotes/origin/spec-topic

# git adds a worktree on a detached HEAD when given a remote-tracking ref's full
# name, so the skill says to use the short name. A clone has the branch only as
# such a ref.
git clone -q "$REPO" "$TEST_ROOT/clone"
git -C "$TEST_ROOT/clone" config user.name "Test"
git -C "$TEST_ROOT/clone" config user.email "test@example.invalid"
git -C "$TEST_ROOT/clone" config commit.gpgsign false
git -C "$TEST_ROOT/clone" worktree add -q "$TEST_ROOT/wt3" spec-topic >/dev/null 2>&1 || true
if [ "$(git -C "$TEST_ROOT/wt3" branch --show-current 2>/dev/null)" = "spec-topic" ]; then
    pass "a worktree on the short name is on the branch"
else
    fail "a worktree on the short name is on the branch"
fi

git merge -q --no-ff -m merge topic
expect_failure topic "once the plan is merged into main the check fails"

echo
[ "$failures" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($failures)"; exit 1; }
