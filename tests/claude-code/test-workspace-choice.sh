#!/usr/bin/env bash
# Behavioural check of the commands in skills/using-git-worktrees/SKILL.md: the
# plan check, the two lookups that find work which already has a branch, the
# commands that go to a remote's branch or bring a local one up to it, the
# exclude entry, and the two ways the skill starts a worktree at a named commit.
#
# The agent runs these without asking, so they are extracted from the skill and
# run in scratch repositories: the test follows whatever the skill says.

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

# Prints the inline code of the skill that starts with the prefix, once each.
extract_inline() {
    { grep -oE '`[^`]+`' "$SKILL" || true; } | tr -d '`' |
        awk -v prefix="$1" 'index($0, prefix) == 1 && !seen[$0]++'
}

# fill NAME VALUE [NAME VALUE]... replaces each <NAME> on standard input.
fill() {
    local edits=()
    while [ $# -gt 0 ]; do
        edits+=(-e "s|<$1>|$2|g")
        shift 2
    done
    sed "${edits[@]}"
}

echo "=== workspace choice ==="

# Every later assertion runs one of these. An empty command prints nothing and
# would pass some of them, so a missing one ends the test here.
require_block() {
    local marker="$1" file="$2" label="$3"
    extract_block "$marker" > "$file"
    if [ "$(grep -cF -- "$marker" "$file")" != "1" ]; then
        fail "could not extract the one $label block from the skill"
    fi
}

require_inline() {
    local prefix="$1" file="$2"
    extract_inline "$prefix" > "$file"
    if [ "$(grep -c . "$file")" != "1" ]; then
        fail "could not extract the one inline command that starts with: $prefix"
    fi
}

BLOCK_FILE="$TEST_ROOT/block.sh"
LOOKUP_FILE="$TEST_ROOT/lookup-block.sh"
WORKTREE_LOOKUP_FILE="$TEST_ROOT/worktree-lookup-block.sh"
EXCLUDE_FILE="$TEST_ROOT/exclude-block.sh"
START_WORKTREE_FILE="$TEST_ROOT/start-worktree.sh"
SET_BACK_FILE="$TEST_ROOT/set-back.sh"
TRACK_SWITCH_FILE="$TEST_ROOT/track-switch.sh"
TRACK_WORKTREE_FILE="$TEST_ROOT/track-worktree.sh"
SWITCH_FILE="$TEST_ROOT/switch.sh"
FAST_FORWARD_FILE="$TEST_ROOT/fast-forward.sh"
require_block 'git cat-file -e "HEAD:<plan path>"' "$BLOCK_FILE" "plan check"
require_block "git for-each-ref --format='%(refname)'" "$LOOKUP_FILE" "branch lookup"
require_block 'git worktree list --porcelain' "$WORKTREE_LOOKUP_FILE" "worktree lookup"
require_block 'info/exclude' "$EXCLUDE_FILE" "exclude"
require_inline 'git worktree add <path>' "$START_WORKTREE_FILE"
require_inline 'git reset --keep' "$SET_BACK_FILE"
require_inline 'git switch -c <branch> --track' "$TRACK_SWITCH_FILE"
require_inline 'git worktree add --track' "$TRACK_WORKTREE_FILE"
require_inline 'git switch <branch>' "$SWITCH_FILE"
require_inline 'git merge --ff-only' "$FAST_FORWARD_FILE"
if [ "$failures" -ne 0 ]; then
    echo "STATUS: FAILED ($failures)"
    exit 1
fi

fill path "$SPEC_PATH" < "$LOOKUP_FILE" > "$TEST_ROOT/lookup.sh"
fill path "docs/hyperpowers/specs/none-design.md" < "$LOOKUP_FILE" > "$TEST_ROOT/lookup-none.sh"
fill path "$SPEC_PATH" < "$WORKTREE_LOOKUP_FILE" > "$TEST_ROOT/worktree-lookup.sh"
fill "worktree directory" ".claude/worktrees" < "$EXCLUDE_FILE" > "$TEST_ROOT/exclude.sh"
fill "plan path" "$PLAN_PATH" "default branch" main < "$BLOCK_FILE" > "$TEST_ROOT/check.sh"
fill "plan path" "$PLAN_PATH" "default branch" no-such-branch < "$BLOCK_FILE" > "$TEST_ROOT/check-no-ref.sh"

configure() {
    git -C "$1" config user.name "Test"
    git -C "$1" config user.email "test@example.invalid"
    git -C "$1" config commit.gpgsign false
}

# expect_output EXPECTED SCRIPT DESCRIPTION [SHELL...]: the script, run with
# bash or the shell command given, exits 0 and prints exactly EXPECTED and
# nothing on stderr. An agent reads a nonzero status as a failed command.
expect_output() {
    local expected="$1" script="$2" description="$3" printed status=0
    shift 3
    [ $# -gt 0 ] || set -- bash
    printed=$("$@" "$script" 2> "$TEST_ROOT/stderr.txt") || status=$?
    if [ "$status" -eq 0 ] && [ "$printed" = "$expected" ] && [ ! -s "$TEST_ROOT/stderr.txt" ]; then
        pass "$description"
    else
        fail "$description"
        echo "    expected: $expected"
        echo "    printed: $printed"
        echo "    exit status: $status"
        echo "    stderr: $(cat "$TEST_ROOT/stderr.txt")"
    fi
}

REPO="$TEST_ROOT/repo"
git init -q -b main "$REPO"
cd "$REPO"
configure "$REPO"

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
fill path "$TEST_ROOT/wt" topic t2 start "$(git rev-parse main)" < "$START_WORKTREE_FILE" > "$TEST_ROOT/run.sh"
bash "$TEST_ROOT/run.sh" >/dev/null 2>&1 || true
if starts_at_main "$TEST_ROOT/wt"; then
    pass "a manual worktree starts at the named commit"
else
    fail "a manual worktree starts at the named commit"
fi

git worktree add -q "$TEST_ROOT/wt2" -b t3
fill start "$(git rev-parse main)" < "$SET_BACK_FILE" > "$TEST_ROOT/run.sh"
(cd "$TEST_ROOT/wt2" && bash "$TEST_ROOT/run.sh") >/dev/null 2>&1 || true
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
expect_output "refs/heads/spec-topic" "$TEST_ROOT/lookup.sh" "the lookup prints the branch that holds the spec by its full name"
mkdir -p "$REPO/sub"
cd "$REPO/sub"
expect_output "refs/heads/spec-topic" "$TEST_ROOT/lookup.sh" "the lookup works from a subdirectory"
cd "$REPO"
expect_output "" "$TEST_ROOT/lookup-none.sh" "the lookup prints nothing for a file no branch holds"

git switch -qc deleted spec-topic
git rm -q "$SPEC_PATH"
git commit -qm "delete spec"
git switch -q main
expect_output "refs/heads/spec-topic" "$TEST_ROOT/lookup.sh" "the lookup leaves out a branch that deleted the file"

# Claude Code runs the user's shell. zsh reads the `:s` or `:t` that follows an
# unbraced variable as a modifier, even inside double quotes.
modifier_test="the lookup finds a path that zsh would read as a modifier"
if command -v zsh >/dev/null 2>&1; then
    git switch -qc modifier main
    mkdir -p specs tasks
    echo spec > specs/x.md
    echo task > tasks/x.md
    git add specs/x.md tasks/x.md
    git commit -qm modifier
    git switch -q main
    for modifier_path in specs/x.md tasks/x.md; do
        fill path "$modifier_path" < "$LOOKUP_FILE" > "$TEST_ROOT/run.sh"
        expect_output "refs/heads/modifier" "$TEST_ROOT/run.sh" "$modifier_test ($modifier_path)" zsh -f
    done
else
    echo "  [SKIP] $modifier_test: no zsh on this machine"
fi

git switch -qc child spec-topic
echo child > c.txt
git add c.txt
git commit -qm child
git switch -q main
git update-ref refs/remotes/origin/spec-topic spec-topic
expect_output "refs/heads/child
refs/heads/spec-topic
refs/remotes/origin/spec-topic" "$TEST_ROOT/lookup.sh" "the lookup lists a child branch and a remote copy beside the spec's branch"
git branch -qD child
git update-ref -d refs/remotes/origin/spec-topic

git branch same-commit spec-topic
expect_output "refs/heads/same-commit
refs/heads/spec-topic" "$TEST_ROOT/lookup.sh" "the lookup lists two branches at one commit"
git branch -qD same-commit

# Real clones, so that the upstream of a branch made from one resolves.
ORIGIN="$TEST_ROOT/origin"
FORK="$TEST_ROOT/fork"
TWO_REMOTES="$TEST_ROOT/two-remotes"
git clone -q --single-branch --branch main "$REPO" "$ORIGIN"
configure "$ORIGIN"
git -C "$ORIGIN" switch -qc shared
mkdir -p "$ORIGIN/$(dirname "$SPEC_PATH")"
echo spec > "$ORIGIN/$SPEC_PATH"
git -C "$ORIGIN" add "$SPEC_PATH"
git -C "$ORIGIN" commit -qm spec
git clone -q "$ORIGIN" "$FORK"
configure "$FORK"
git -C "$ORIGIN" switch -q main
git -C "$FORK" switch -qc main origin/main
git clone -q "$ORIGIN" "$TWO_REMOTES"
configure "$TWO_REMOTES"
cd "$TWO_REMOTES"
git remote add fork "$FORK"
git fetch -q fork
two_copies="refs/remotes/fork/shared
refs/remotes/origin/shared"
expect_output "$two_copies" "$TEST_ROOT/lookup.sh" "the lookup keeps two remotes with one branch name apart (one commit)"
git -C "$FORK" switch -q shared
echo fork > "$FORK/f.txt"
git -C "$FORK" add f.txt
git -C "$FORK" commit -qm fork
git -C "$FORK" switch -q main
git fetch -q fork
expect_output "$two_copies" "$TEST_ROOT/lookup.sh" "the lookup keeps two remotes with one branch name apart (different commits)"

# expect_on_fork DIR DESCRIPTION: DIR is on the local branch, at the fork's
# commit and not at origin's, with the fork's branch as its upstream.
expect_on_fork() {
    if [ "$(git -C "$1" branch --show-current 2>/dev/null)" = "shared" ] &&
        [ "$(git -C "$1" rev-parse HEAD)" = "$(git -C "$FORK" rev-parse shared)" ] &&
        [ "$(git -C "$1" rev-parse HEAD)" != "$(git -C "$ORIGIN" rev-parse shared)" ] &&
        [ "$(git -C "$1" rev-parse --abbrev-ref '@{upstream}' 2>/dev/null)" = "fork/shared" ]; then
        pass "$2"
    else
        fail "$2"
    fi
}

fill branch shared remote fork < "$TRACK_SWITCH_FILE" > "$TEST_ROOT/run.sh"
bash "$TEST_ROOT/run.sh" >/dev/null 2>&1 || true
expect_on_fork "$TWO_REMOTES" "a branch switched to from a named remote has its commit and upstream"
git switch -q main
git branch -qD shared 2>/dev/null || true
fill branch shared remote fork "worktree path" "$TEST_ROOT/tracked" < "$TRACK_WORKTREE_FILE" > "$TEST_ROOT/run.sh"
bash "$TEST_ROOT/run.sh" >/dev/null 2>&1 || true
expect_on_fork "$TEST_ROOT/tracked" "a worktree added from a named remote has its commit and upstream"

# origin/shared is one commit ahead of main, and that commit adds the spec.
BEHIND="$TEST_ROOT/behind"
git clone -q "$ORIGIN" "$BEHIND"
configure "$BEHIND"
cd "$BEHIND"
git branch -q --no-track shared main
fill branch shared < "$SWITCH_FILE" > "$TEST_ROOT/switch-shared.sh"
fill branch shared remote origin < "$FAST_FORWARD_FILE" > "$TEST_ROOT/fast-forward-shared.sh"
expect_output "refs/remotes/origin/shared" "$TEST_ROOT/lookup.sh" "the lookup leaves out a local branch that is behind"
if bash "$TEST_ROOT/switch-shared.sh" >/dev/null 2>&1 && [ ! -e "$SPEC_PATH" ] &&
    bash "$TEST_ROOT/fast-forward-shared.sh" >/dev/null 2>&1 &&
    [ "$(git branch --show-current)" = "shared" ] && [ -f "$SPEC_PATH" ] &&
    [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/shared)" ]; then
    pass "a local branch that is behind gets the remote's commit"
else
    fail "a local branch that is behind gets the remote's commit"
fi

git switch -q main
git branch -qf shared main
git switch -q shared
echo local > l.txt
git add l.txt
git commit -qm local
diverged_at=$(git rev-parse HEAD)
if bash "$TEST_ROOT/fast-forward-shared.sh" >/dev/null 2>&1; then
    fail "a local branch that has diverged is not moved"
elif [ "$(git rev-parse HEAD)" = "$diverged_at" ]; then
    pass "a local branch that has diverged is not moved"
else
    fail "a local branch that has diverged is not moved"
fi

cd "$REPO"
expect_output "" "$TEST_ROOT/worktree-lookup.sh" "the worktree lookup prints nothing when no worktree holds the file"
git worktree add -q --detach "$TEST_ROOT/detached one" spec-topic
expect_output "$TEST_ROOT/detached one" "$TEST_ROOT/worktree-lookup.sh" "the worktree lookup prints the detached worktree that holds the file"
git worktree add -q --detach "$TEST_ROOT/detached-two" spec-topic
expect_output "$TEST_ROOT/detached one
$TEST_ROOT/detached-two" "$TEST_ROOT/worktree-lookup.sh" "the worktree lookup prints both detached worktrees that hold the file"

# The host's own ignore file could cover the directory and hide a missing entry.
EXCLUDING="$TEST_ROOT/excluding"
INFO="$EXCLUDING/.git/info"
ENTRY="/.claude/worktrees/"
git clone -q "$REPO" "$EXCLUDING"
git -C "$EXCLUDING" config core.excludesFile /dev/null
git -C "$EXCLUDING" worktree add -q "$EXCLUDING/.claude/worktrees/inside" -b inside
exclude_in_worktree() { (cd "$EXCLUDING/.claude/worktrees/inside" && bash "$TEST_ROOT/exclude.sh"); }

# expect_excluded DESCRIPTION [LINE]: the entry is in the file once, LINE is
# still a line of its own, and the first checkout shows nothing untracked.
expect_excluded() {
    if [ "$(grep -cxF -- "$ENTRY" "$INFO/exclude" 2>/dev/null)" = "1" ] &&
        { [ $# -eq 1 ] || grep -qxF -- "$2" "$INFO/exclude"; } &&
        [ -z "$(git -C "$EXCLUDING" status --porcelain)" ]; then
        pass "$1"
    else
        fail "$1"
    fi
}

exclude_in_worktree || true
exclude_in_worktree || true
expect_excluded "the exclude entry is written once"
printf '*.local' > "$INFO/exclude"
exclude_in_worktree || true
expect_excluded "the exclude entry gets its own line" '*.local'
rm -rf "${INFO:?}"
exclude_in_worktree || true
expect_excluded "the exclude file is made when its directory is missing"

cd "$REPO"
git merge -q --no-ff -m merge topic
expect_failure topic "once the plan is merged into main the check fails"

echo
[ "$failures" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($failures)"; exit 1; }
