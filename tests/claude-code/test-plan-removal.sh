#!/usr/bin/env bash
# Behavioural check of the plan-removal command block in
# skills/finishing-a-development-branch/SKILL.md.
#
# `git rm` deletes a directory it leaves empty, so a removal commit run from
# the plan's own directory fails when the plan is the last file there. The
# block is extracted from the skill (located by the sentence before it) and
# run in a scratch repository, so the test follows whatever the skill says.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL="$REPO_ROOT/skills/finishing-a-development-branch/SKILL.md"

failures=0
TEST_ROOT=$(mktemp -d) || { echo "mktemp failed" >&2; exit 1; }
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || { echo "no temporary directory" >&2; exit 1; }
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 1
case "$TEST_ROOT" in ""|/|"$REPO_ROOT"|"$REPO_ROOT"/*) echo "refusing temporary root $TEST_ROOT" >&2; exit 1 ;; esac
cleanup() { case "$TEST_ROOT" in ""|/|"$REPO_ROOT"|"$REPO_ROOT"/*) return ;; esac; rm -rf "${TEST_ROOT:?}"; }
trap cleanup EXIT

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }

# The block is the first fenced bash block after the sentence that ends
# "in the repository that holds it:".
BLOCK_FILE="$TEST_ROOT/block.sh"
awk '
    found == 0 && /in the repository that holds it:/ { found = 1; next }
    found == 1 && /^[[:space:]]*```bash[[:space:]]*$/ { found = 2; next }
    found == 2 && /^[[:space:]]*```[[:space:]]*$/ { exit }
    found == 2 { sub(/^   /, ""); print }
' "$SKILL" > "$BLOCK_FILE"

echo "=== plan removal ==="

if [ ! -s "$BLOCK_FILE" ]; then
    fail "could not extract the removal block from the skill"
    echo "STATUS: FAILED"
    exit 1
fi

# run_case <name> <with-sibling: yes|no>
run_case() {
    local name="$1" sibling="$2"
    local repo="$TEST_ROOT/$name" plan_name="2026-01-01-example-plan.md"
    mkdir -p "$repo/docs/hyperpowers/plans"
    git -C "$repo" init -q
    git -C "$repo" config user.email test@example.invalid
    git -C "$repo" config user.name test
    git -C "$repo" config commit.gpgsign false
    printf 'plan\n' > "$repo/docs/hyperpowers/plans/$plan_name"
    if [ "$sibling" = yes ]; then printf 'other\n' > "$repo/docs/hyperpowers/plans/other.md"; fi
    git -C "$repo" add -A
    git -C "$repo" commit -q -m "add plan"

    local plan="$repo/docs/hyperpowers/plans/$plan_name"
    local script="$TEST_ROOT/$name.sh"
    sed -e "s|<plan file name>|$plan_name|g" -e "s|<plan>|$plan|g" "$BLOCK_FILE" > "$script"

    local rc=0 out
    out=$(cd "$repo" && bash "$script" 2>&1) || rc=$?
    if [ "$rc" -eq 0 ]; then pass "$name: the block exits 0"; else fail "$name: the block exits $rc ($out)"; fi

    if [ -z "$(git -C "$repo" status --porcelain)" ]; then pass "$name: the tree is clean afterwards"; else fail "$name: the tree is not clean: $(git -C "$repo" status --porcelain)"; fi

    if git -C "$repo" cat-file -e "HEAD:docs/hyperpowers/plans/$plan_name" 2>/dev/null; then fail "$name: the plan is still in HEAD"; else pass "$name: the plan is absent from HEAD"; fi

    local subject lines
    subject=$(git -C "$repo" log -1 --format=%s)
    lines=$(git -C "$repo" log -1 --format=%B | sed '/^$/d' | wc -l | tr -d ' ')
    if [ "$subject" = "docs: remove finished plan $plan_name" ] && [ "$lines" = 1 ]; then
        pass "$name: the removal commit is one line with the expected subject"
    else
        fail "$name: subject '$subject', $lines message lines"
    fi
}

run_case only-file no
run_case with-sibling yes

if [ "$failures" -eq 0 ]; then
    echo "STATUS: PASSED"
else
    echo "STATUS: FAILED ($failures)"
    exit 1
fi
