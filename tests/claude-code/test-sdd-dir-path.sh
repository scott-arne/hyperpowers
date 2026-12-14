#!/usr/bin/env bash
# Regression check for the SDD scratch-dir derivation.
#
# The scratch dir used to be <git-dir>/sdd (via `git rev-parse --git-path
# sdd`). Because .git/ is a hardcoded protected path in Claude Code, writes
# there prompt in every mode except bypassPermissions, and that check runs
# before permission rules and PreToolUse hooks — so nothing could suppress
# it. scripts/sdd-dir relocates the scratch dir off .git/ into the user
# cache. This test locks in the properties that relocation must preserve.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

SDD_DIR_SCRIPT="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
TASK_BRIEF="$REPO_ROOT/skills/subagent-driven-development/scripts/task-brief"
REVIEW_PACKAGE="$REPO_ROOT/skills/subagent-driven-development/scripts/review-package"

failures=0
TEST_ROOT="$(mktemp -d)"
# Pin the cache root into the sandbox so a run never touches the real
# ~/.cache, and so we can assert on where output lands.
export XDG_CACHE_HOME="$TEST_ROOT/cache"

cleanup() { rm -rf "$TEST_ROOT"; }
trap cleanup EXIT

LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
# shellcheck source=/dev/null
state_key() { ( . "$LIB"; hp_key "$1" ); }

pass() { echo "  [PASS] $1"; }
fail() {
    echo "  [FAIL] $1"
    failures=$((failures + 1))
}

make_repo() {
    local repo="$1"
    git init -q -b main "$repo"
    git -C "$repo" config user.name "Test Bot"
    git -C "$repo" config user.email "test@example.com"
}

run_sdd_dir() { ( cd "$1" && bash "$SDD_DIR_SCRIPT" ); }

echo "=== SDD scratch-dir path test ==="
echo ""

repo_a="$TEST_ROOT/repo-a"
repo_b="$TEST_ROOT/repo-b"
make_repo "$repo_a"
make_repo "$repo_b"

dir_a="$(run_sdd_dir "$repo_a")"
dir_a2="$(run_sdd_dir "$repo_a")"
dir_b="$(run_sdd_dir "$repo_b")"

# 1. Never under a protected path.
case "$dir_a" in
    */.git/*) fail "scratch dir is not under .git/ (got: $dir_a)" ;;
    *) pass "scratch dir is not under .git/" ;;
esac

# 2. Never inside the repo working tree (can't be accidentally committed).
case "$dir_a" in
    "$repo_a"/*) fail "scratch dir is outside the working tree (got: $dir_a)" ;;
    *) pass "scratch dir is outside the working tree" ;;
esac

# 3. Lands under the configured user cache.
case "$dir_a" in
    "$XDG_CACHE_HOME"/hyperpowers/sdd/*) pass "scratch dir is under \$XDG_CACHE_HOME/hyperpowers/sdd" ;;
    *) fail "scratch dir is under \$XDG_CACHE_HOME/hyperpowers/sdd (got: $dir_a)" ;;
esac

# 4. Stable across invocations in the same repo (resume must find the ledger).
if [ "$dir_a" = "$dir_a2" ]; then
    pass "scratch dir is stable across invocations in the same repo"
else
    fail "scratch dir is stable across invocations ($dir_a vs $dir_a2)"
fi

# 5. Distinct across repos (concurrent sessions must not collide).
if [ "$dir_a" != "$dir_b" ]; then
    pass "scratch dir differs across distinct repos"
else
    fail "scratch dir differs across distinct repos (both: $dir_a)"
fi

# 6. The helper creates the directory it prints.
if [ -d "$dir_a" ]; then
    pass "helper creates the scratch directory"
else
    fail "helper creates the scratch directory (missing: $dir_a)"
fi

# 7. Outside a git repo it fails loudly rather than emitting a bogus path.
if ( cd "$TEST_ROOT" && bash "$SDD_DIR_SCRIPT" ) >/dev/null 2>&1; then
    fail "helper fails outside a git repository"
else
    pass "helper fails outside a git repository"
fi

# 8. The callers route their default path through the helper, not .git/ directly.
if grep -Fq 'git rev-parse --git-path sdd' "$TASK_BRIEF" "$REVIEW_PACKAGE"; then
    fail "task-brief/review-package no longer derive the default path from .git/"
else
    pass "task-brief/review-package no longer derive the default path from .git/"
fi
if grep -Fq 'sdd-dir' "$TASK_BRIEF" && grep -Fq 'sdd-dir' "$REVIEW_PACKAGE"; then
    pass "task-brief/review-package both call the sdd-dir helper"
else
    fail "task-brief/review-package both call the sdd-dir helper"
fi

# 9. The explicit OUTFILE override still wins over the helper default.
override="$TEST_ROOT/custom-brief.md"
cat > "$repo_a/plan.md" <<'EOF'
## Task 1: Example

Do the thing.
EOF
( cd "$repo_a" && bash "$TASK_BRIEF" plan.md 1 "$override" ) >/dev/null
if [ -f "$override" ]; then
    pass "task-brief honors an explicit OUTFILE override"
else
    fail "task-brief honors an explicit OUTFILE override"
fi

# 9b. A code fence that never closes hides every Task heading after it. The
# brief for a task that runs into one would carry every later task as well,
# so task-brief refuses it; a fence that hides no heading only warns.
fence_dir="$TEST_ROOT/fence"; mkdir -p "$fence_dir"
fence_out="$TEST_ROOT/fence-brief.md"
printf '%s\n' '# Plan' '' '### Task 1: First' '' 'BODY-1' '' '```bash' 'echo never closed' '' '### Task 2: Second' '' 'BODY-2' > "$fence_dir/unclosed.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/unclosed.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 4 ] && [ ! -e "$fence_out" ] && printf '%s' "$fence_err" | grep -q 'line 7 of .*unclosed.md never closes'; then pass "task-brief refuses a task that runs into an unclosed fence (exit 4, names the line, leaves no brief)"; else fail "task-brief refuses a task that runs into an unclosed fence (rc=$rc: $fence_err)"; fi
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/unclosed.md" 2 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 3 ] && printf '%s' "$fence_err" | grep -q 'never closes' && printf '%s' "$fence_err" | grep -q 'task 2 not found'; then pass "task-brief names the unclosed fence when it hides the requested heading (exit 3)"; else fail "task-brief names the unclosed fence when it hides the requested heading (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' 'CLEAN-MARKER' '' '### Task 2: Second' '' '```bash' 'echo never closed' '' '### Task 3: Third' > "$fence_dir/later.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/later.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ -z "$fence_err" ] && grep -q CLEAN-MARKER "$fence_out" && ! grep -q 'Task 2' "$fence_out"; then pass "an unclosed fence in a later task leaves an earlier task's brief alone"; else fail "an unclosed fence in a later task leaves an earlier task's brief alone (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' 'BODY-1' '' '### Task 2: Second' '' 'BODY-2' '' '```' > "$fence_dir/stray.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/stray.md" 2 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$fence_err" | grep -q 'warning: the code fence opened at line 9 of .*stray.md never closes' && grep -q BODY-2 "$fence_out" && ! grep -q BODY-1 "$fence_out"; then pass "a stray fence that hides no Task heading briefs the task and warns"; else fail "a stray fence that hides no Task heading briefs the task and warns (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' '```bash' 'echo closed' '```' '' '### Task 2: Second' '' 'BODY-2' > "$fence_dir/closed.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/closed.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ -z "$fence_err" ] && grep -q 'echo closed' "$fence_out" && ! grep -q BODY-2 "$fence_out"; then pass "a plan whose fences all close briefs as before, with nothing on stderr"; else fail "a plan whose fences all close briefs as before (rc=$rc: $fence_err)"; fi

# 10. review-package honors an explicit OUTFILE override.
override_review="$TEST_ROOT/custom-review.diff"
git -C "$repo_a" commit --allow-empty -m "initial commit" >/dev/null
git -C "$repo_a" commit --allow-empty -m "second commit" >/dev/null
( cd "$repo_a" && bash "$REVIEW_PACKAGE" plan.md HEAD~1 HEAD "$override_review" ) >/dev/null
if [ -f "$override_review" ]; then
    pass "review-package honors an explicit OUTFILE override"
else
    fail "review-package honors an explicit OUTFILE override"
fi

# 10a. review-package uses default path through sdd-dir when OUTFILE omitted.
default_review_output=$(cd "$repo_a" && bash "$REVIEW_PACKAGE" plan.md HEAD~1 HEAD 2>&1)
expected_sdd_dir=$(cd "$repo_a" && bash "$SDD_DIR_SCRIPT" plan.md)
base_short=$(git -C "$repo_a" rev-parse --short HEAD~1)
head_short=$(git -C "$repo_a" rev-parse --short HEAD)
expected_path="$expected_sdd_dir/review-${base_short}..${head_short}.diff"
if grep -q "$expected_path" < <(printf '%s\n' "$default_review_output") && [ -f "$expected_path" ]; then
    pass "review-package uses default path through sdd-dir when OUTFILE omitted"
else
    fail "review-package uses default path through sdd-dir (expected: $expected_path)"
fi

# 10a1. A lane's range: BASE and HEAD on a branch that is not checked out.
lane_base=$(git -C "$repo_a" rev-parse HEAD)
git -C "$repo_a" checkout -q -b lane-pkg
git -C "$repo_a" commit --allow-empty -m "lane commit one" >/dev/null
git -C "$repo_a" commit --allow-empty -m "lane commit two" >/dev/null
lane_head=$(git -C "$repo_a" rev-parse HEAD)
git -C "$repo_a" checkout -q main
lane_review="$TEST_ROOT/lane-review.diff"
( cd "$repo_a" && bash "$REVIEW_PACKAGE" plan.md "$lane_base" "$lane_head" "$lane_review" ) >/dev/null
lane_commits=$(sed -n '/^## Commits$/,/^## Files changed$/p' "$lane_review" 2>/dev/null | grep -c 'lane commit' || true)
if [ "$lane_commits" = 2 ] && [ "$(git -C "$repo_a" branch --show-current)" = main ]; then
    pass "review-package lists a lane's commits from a branch that is not checked out"
else
    fail "review-package lists a lane's commits from a branch that is not checked out (got $lane_commits)"
fi

# 10b. review-package rejects nonexistent plan file.
if ( cd "$repo_a" && bash "$REVIEW_PACKAGE" nonexistent.md HEAD~1 HEAD ) >/dev/null 2>&1; then
    fail "review-package rejects nonexistent plan file"
else
    pass "review-package rejects nonexistent plan file"
    # Verify it didn't create a workspace for the bad path.
    # Derive the expected path WITHOUT calling sdd-dir (which would create it).
    repo_key=$(printf '%s' "$(git -C "$repo_a" rev-parse --absolute-git-dir)" | git hash-object --stdin)
    rel_path="nonexistent.md"
    hash8=$(printf '%s' "$rel_path" | git hash-object --stdin | cut -c1-8)
    slug="nonexistent"
    expected_nonexistent_dir="$XDG_CACHE_HOME/hyperpowers/sdd/$repo_key/plans/$slug-$hash8"
    expected_nonexistent_state="$XDG_CACHE_HOME/hyperpowers/state/$repo_key/plans/$slug-$hash8"
    if [ -d "$expected_nonexistent_dir" ] || [ -d "$expected_nonexistent_state" ]; then
        fail "review-package should not create workspace for nonexistent plan (found: $expected_nonexistent_dir)"
    else
        pass "review-package did not create workspace for nonexistent plan"
    fi
fi

# 10c. A plan is keyed by its own repository, whatever the cwd. A cross-repo
# plan used to get one workspace per repository it was invoked from.
from_a=$(cd "$repo_a" && bash "$SDD_DIR_SCRIPT" plan.md)
from_b=$(cd "$repo_b" && bash "$SDD_DIR_SCRIPT" "$repo_a/plan.md")
if [ "$from_a" = "$from_b" ]; then
    pass "sdd-dir keys a plan by the plan's repository, not the cwd"
else
    fail "sdd-dir keys a plan by the plan's repository, not the cwd (from A: $from_a, from B: $from_b)"
fi

# 10d. Without a plan argument the cwd still keys, and the two repos differ.
bare_a=$(cd "$repo_a" && bash "$SDD_DIR_SCRIPT")
bare_b=$(cd "$repo_b" && bash "$SDD_DIR_SCRIPT")
if [ "$bare_a" != "$bare_b" ]; then
    pass "sdd-dir without a plan keys by the cwd's repository"
else
    fail "sdd-dir without a plan keys by the cwd's repository (both: $bare_a)"
fi

# 10e. A plan outside any repository is refused. TEST_ROOT is a mktemp -d
# directory, outside any repository, so nowhere/ has no enclosing repo.
plan_nowhere="$TEST_ROOT/nowhere/plan.md"
mkdir -p "$(dirname "$plan_nowhere")"
: > "$plan_nowhere"
if (cd "$repo_b" && bash "$SDD_DIR_SCRIPT" "$plan_nowhere" >/dev/null 2>&1); then
    fail "sdd-dir refuses a plan whose directory is not inside a git repository"
else
    pass "sdd-dir refuses a plan whose directory is not inside a git repository"
fi

# 10f. The key does not depend on the caller's git object format: a plan in a
# SHA-256 repository hashes the same from a SHA-1 cwd as from its own, and a
# SHA-1 plan the same from a SHA-256 cwd.
repo_c="$TEST_ROOT/repo-c"
if git init -q --object-format=sha256 "$repo_c" 2>/dev/null; then
    : > "$repo_c/plan.md"
    from_c=$(cd "$repo_c" && bash "$SDD_DIR_SCRIPT" plan.md)
    from_a_for_c=$(cd "$repo_a" && bash "$SDD_DIR_SCRIPT" "$repo_c/plan.md")
    from_c_for_a=$(cd "$repo_c" && bash "$SDD_DIR_SCRIPT" "$repo_a/plan.md")
    if [ "$from_c" = "$from_a_for_c" ] && [ "$from_c_for_a" = "$from_a" ]; then
        pass "sdd-dir hashes with the plan repository's object format, not the cwd's"
    else
        fail "sdd-dir hashes with the plan repository's object format, not the cwd's (sha256 plan from C: $from_c, from A: $from_a_for_c; sha1 plan from C: $from_c_for_a, from A: $from_a)"
    fi
else
    pass "sdd-dir hashes with the plan repository's object format, not the cwd's (not exercised: this git cannot create a SHA-256 repository)"
fi

# 10g. A cross-repository invocation leaves a pointer under the cwd key, named
# after the workspace with the plan repository's key prefix appended, so a
# reader that only knows the cwd (the compaction notice) still finds the
# ledger. The plan repository's own entry stays a real directory.
pointer_b="$bare_b/plans/$(basename "$from_a")+$(basename "$bare_a" | cut -c1-8)"
if [ -L "$pointer_b" ] && [ "$(cd "$pointer_b" 2>/dev/null && pwd -P)" = "$(cd "$from_a" && pwd -P)" ]; then
    pass "sdd-dir leaves a pointer to a cross-repository plan's workspace under the cwd key"
else
    fail "sdd-dir leaves a pointer to a cross-repository plan's workspace under the cwd key (expected symlink $pointer_b -> $from_a)"
fi
if [ -d "$from_a" ] && [ ! -L "$from_a" ] && [ "$from_a" = "$bare_a/plans/$(basename "$from_a")" ]; then
    pass "the plan repository's workspace is a real directory under its own root"
else
    fail "the plan repository's workspace is a real directory under its own root ($from_a)"
fi

# 10h. A second cross-repository plan leaves a pointer of its own beside the
# first.
: > "$repo_a/plan2.md"
second_b=$(cd "$repo_b" && bash "$SDD_DIR_SCRIPT" "$repo_a/plan2.md")
pointer_b2="$bare_b/plans/$(basename "$second_b")+$(state_key "$repo_a" | cut -c1-8)"
if [ -L "$pointer_b" ] && [ -L "$pointer_b2" ] && [ "$(cd "$pointer_b2" 2>/dev/null && pwd -P)" = "$(cd "$second_b" && pwd -P)" ]; then
    pass "a second cross-repository plan leaves its own pointer beside the first"
else
    fail "a second cross-repository plan leaves its own pointer beside the first"
fi

# 10i. The cwd repository's own plan at the same repo-relative path keeps its
# own real workspace beside the pointer: the two names differ by the plan
# repository's key prefix, so neither shadows the other.
: > "$repo_b/plan.md"
own_b=$(cd "$repo_b" && bash "$SDD_DIR_SCRIPT" plan.md)
if [ "$(basename "$own_b")" = "$(basename "$from_a")" ] && [ "$own_b" != "$from_a" ] && [ -d "$own_b" ] && [ ! -L "$own_b" ] && [ -L "$pointer_b" ]; then
    pass "a same-named plan in the cwd repository gets its own workspace beside the pointer"
else
    fail "a same-named plan in the cwd repository gets its own workspace beside the pointer (own: $own_b, link: $([ -L "$own_b" ] && echo yes || echo no), pointer kept: $([ -L "$pointer_b" ] && echo yes || echo no))"
fi

# 11. Nothing is reclaimed: an idle sibling root and the current repo's root
# both survive an invocation.
sdd_base="$XDG_CACHE_HOME/hyperpowers/sdd"
stale_dir="$sdd_base/stale-run"
mkdir -p "$stale_dir"; touch "$stale_dir/task-1-brief.md"
touch -t 202601010000 "$stale_dir/task-1-brief.md" "$stale_dir" "$dir_a"
dir_a3="$(run_sdd_dir "$repo_a")"
if [ -d "$stale_dir" ] && [ -f "$stale_dir/task-1-brief.md" ] && ! ls -d "$sdd_base"/*.reclaiming-* >/dev/null 2>&1; then
    pass "an idle sibling root is not reclaimed"
else
    fail "an idle sibling root is not reclaimed"
fi
if [ -d "$dir_a" ] && [ "$dir_a3" = "$dir_a" ]; then
    pass "the current repo's root survives when idle"
else
    fail "the current repo's root survives when idle (missing or moved: $dir_a)"
fi

echo "Test: plan-scoped workspaces are distinct for same-basename plans"
make_repo "$TEST_ROOT/repo-plan"
git -C "$TEST_ROOT/repo-plan" commit -q --allow-empty -m "initial"
mkdir -p "$TEST_ROOT/repo-plan/docs/a" "$TEST_ROOT/repo-plan/docs/b"
echo plan > "$TEST_ROOT/repo-plan/docs/a/plan.md"
echo plan > "$TEST_ROOT/repo-plan/docs/b/plan.md"
noarg=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT")
da=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" docs/a/plan.md)
db=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" docs/b/plan.md)
plan_key=$(state_key "$TEST_ROOT/repo-plan")
if [ "$da" != "$db" ]; then pass "same basename, different dirs -> distinct workspaces"; else fail "collision: $da == $db"; fi
case "$da" in "$XDG_CACHE_HOME/hyperpowers/sdd/$plan_key"/plans/plan-*) pass "plan dir nests under sdd/<key>/plans/ with the slug prefix";; *) fail "unexpected plan dir shape: $da";; esac
case "$noarg" in "$XDG_CACHE_HOME/hyperpowers/sdd/$plan_key") pass "the no-argument root stays in the plain cache under the common-directory key";; *) fail "no-argument root shape: $noarg";; esac
wt_cache=$(git -C "$TEST_ROOT/repo-plan" worktree list --porcelain | grep -c "^worktree $XDG_CACHE_HOME" || true)
if [ ! -e "$XDG_CACHE_HOME/hyperpowers/state" ] && ! git -C "$TEST_ROOT/repo-plan" rev-parse -q --verify refs/heads/hyperpowers/state >/dev/null && [ "$wt_cache" = 0 ]; then pass "no state checkout, state branch or cache worktree is created"; else fail "no state checkout, state branch or cache worktree is created"; fi
dabs=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" "$TEST_ROOT/repo-plan/docs/a/plan.md")
if [ "$da" = "$dabs" ]; then pass "relative and absolute plan paths agree"; else fail "path-form sensitivity: $da vs $dabs"; fi
git -C "$TEST_ROOT/repo-plan" worktree add -q "$TEST_ROOT/repo-plan-wt" -b wt >/dev/null 2>&1
dwt=$(cd "$TEST_ROOT/repo-plan-wt" && "$SDD_DIR_SCRIPT" "$TEST_ROOT/repo-plan/docs/a/plan.md")
if [ "$dwt" = "$da" ]; then pass "a linked worktree of the clone resolves to the same workspace"; else fail "a linked worktree of the clone resolves to the same workspace ($dwt vs $da)"; fi

echo "Test: nothing is reclaimed automatically"
stale="$XDG_CACHE_HOME/hyperpowers/sdd/$plan_key/plans/old-plan-deadbeef"
nonplan="$noarg/perf-cache-notaplan"
mkdir -p "$stale" "$nonplan"
OLDSTAMP="$(date -v-20d +%Y%m%d%H%M 2>/dev/null || date -d '20 days ago' +%Y%m%d%H%M)"
touch -mt "$OLDSTAMP" "$stale" "$nonplan"
_=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" docs/a/plan.md)
if [ -d "$stale" ]; then pass "an idle sibling plan dir is kept (only finish removes a workspace)"; else fail "an idle sibling plan dir was removed"; fi
if [ -d "$nonplan" ]; then pass "stale NON-plan content under the plain root preserved"; else fail "reclaim deleted non-plan cache content"; fi
# A workspace whose link scan cannot be read is refused: a traversal that
# fails is not an absence of links.
fakefind="$TEST_ROOT/fakefind"; mkdir -p "$fakefind"
printf '#!/bin/sh\ncase "$1" in "$FINDFAIL") exit 1 ;; esac\nexec %s "$@"\n' "$(command -v find)" > "$fakefind/find"
chmod 755 "$fakefind/find"
rc=0
err=$(cd "$TEST_ROOT/repo-plan" && FINDFAIL="$da" PATH="$fakefind:$PATH" bash "$SDD_DIR_SCRIPT" docs/a/plan.md 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 2 ] && printf '%s\n' "$err" | grep -q 'could not be scanned for symbolic links'; then pass "a workspace whose link scan cannot be read is refused, not resolved"; else fail "a workspace whose link scan cannot be read is refused, not resolved (rc=$rc: $err)"; fi

echo "Test: a plan's workspace survives another plan's invocation"
planA_dir=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" docs/a/plan.md)
touch -mt "$OLDSTAMP" "$planA_dir"
_=$(cd "$TEST_ROOT/repo-plan" && "$SDD_DIR_SCRIPT" docs/b/plan.md)
if [ -d "$planA_dir" ]; then pass "plan A survives plan B's invocation"; else fail "plan A wrongly removed by plan B"; fi

echo "Test: symlinked cwd yields the same workspace as the physical path"
make_repo "$TEST_ROOT/repo-symlink"
mkdir -p "$TEST_ROOT/repo-symlink/docs"
echo plan > "$TEST_ROOT/repo-symlink/docs/plan.md"
ln -s "$TEST_ROOT/repo-symlink" "$TEST_ROOT/symlink-to-repo"
physical_dir=$(cd "$TEST_ROOT/repo-symlink" && "$SDD_DIR_SCRIPT" docs/plan.md)
symlink_dir=$(cd "$TEST_ROOT/symlink-to-repo" && "$SDD_DIR_SCRIPT" docs/plan.md)
if [ "$physical_dir" = "$symlink_dir" ]; then pass "symlinked cwd and physical cwd yield identical workspace paths"; else fail "path-form sensitivity: physical=$physical_dir vs symlink=$symlink_dir"; fi

echo ""
echo "Test: review-package rejects ranges that cannot describe a task's work"
make_repo "$TEST_ROOT/repo-range"
mkdir -p "$TEST_ROOT/repo-range/docs"
echo plan > "$TEST_ROOT/repo-range/docs/plan.md"
git -C "$TEST_ROOT/repo-range" add -A
git -C "$TEST_ROOT/repo-range" commit -qm "base"
range_base=$(git -C "$TEST_ROOT/repo-range" rev-parse HEAD)
echo more >> "$TEST_ROOT/repo-range/docs/plan.md"
git -C "$TEST_ROOT/repo-range" commit -qam "work"
range_head=$(git -C "$TEST_ROOT/repo-range" rev-parse HEAD)

rc=0
( cd "$TEST_ROOT/repo-range" && bash "$REVIEW_PACKAGE" docs/plan.md "$range_head" "$range_head" ) >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 3 ]; then pass "empty commit range exits 3"; else fail "empty commit range exits 3 (got rc=$rc)"; fi

rc=0
( cd "$TEST_ROOT/repo-range" && bash "$REVIEW_PACKAGE" docs/plan.md "$range_head" "$range_base" ) >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 3 ]; then pass "non-descendant HEAD exits 3"; else fail "non-descendant HEAD exits 3 (got rc=$rc)"; fi

# A full 40-hex name passes `rev-parse --verify` even when no such object
# exists, so the ancestry check is the first place it can fail. That failure
# (merge-base exit 128) is not "HEAD is not a descendant"; it must be reported
# as an unresolvable base (exit 2) with git's own diagnostic, or a corrupt or
# mistyped SHA reads as a wrong-branch commit.
rc=0; err=""
err=$( cd "$TEST_ROOT/repo-range" && bash "$REVIEW_PACKAGE" docs/plan.md 0000000000000000000000000000000000000000 "$range_head" 2>&1 >/dev/null ) || rc=$?
if [ "$rc" -eq 2 ]; then pass "an unresolvable ancestry exits 2, not 3"; else fail "an unresolvable ancestry exits 2, not 3 (got rc=$rc)"; fi
case "$err" in *"cannot determine ancestry"*"Not a valid commit name"*) pass "the unresolvable-ancestry message carries git's diagnostic";; *) fail "the unresolvable-ancestry message carries git's diagnostic (got: $err)";; esac

rc=0
( cd "$TEST_ROOT/repo-range" && bash "$REVIEW_PACKAGE" docs/plan.md "$range_base" "$range_head" ) >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 0 ]; then pass "a real range still produces a package"; else fail "a real range still produces a package (got rc=$rc)"; fi

echo ""
echo "Test: review-package reads the objects as they were written, without replace refs or grafts"
raw="$TEST_ROOT/repo-raw"; make_repo "$raw"
mkdir -p "$raw/docs"; echo plan > "$raw/docs/plan.md"; git -C "$raw" add -A; git -C "$raw" commit -qm base
raw_base=$(git -C "$raw" rev-parse HEAD)
printf 'first\n' > "$raw/one.txt"; git -C "$raw" add -A; git -C "$raw" commit -qm "raw work one"
raw_one=$(git -C "$raw" rev-parse HEAD)
printf 'second\n' > "$raw/two.txt"; git -C "$raw" add -A; git -C "$raw" commit -qm "raw work two"
raw_head=$(git -C "$raw" rev-parse HEAD)
raw_tree=$( { git -C "$raw" ls-tree "$raw_head"; printf '100644 blob %s\tunreviewed.txt\n' "$(printf 'unreviewed\n' | git -C "$raw" hash-object -w --stdin)"; } | git -C "$raw" mktree)
git -C "$raw" replace "$raw_head" "$(git -C "$raw" commit-tree "$raw_tree" -p "$raw_one" -m "raw work two")"
rc=0
( cd "$raw" && bash "$REVIEW_PACKAGE" docs/plan.md "$raw_base" "$raw_head" "$TEST_ROOT/raw-replace.diff" ) >/dev/null 2>"$TEST_ROOT/raw-replace.err" || rc=$?
if [ "$rc" -eq 0 ] && grep -q '^+second$' "$TEST_ROOT/raw-replace.diff" && ! grep -q unreviewed "$TEST_ROOT/raw-replace.diff" && ! grep -q 'grafts is deprecated' "$TEST_ROOT/raw-replace.err"; then pass "a replace ref on the head does not change the package"; else fail "a replace ref on the head does not change the package (rc=$rc)"; fi
git -C "$raw" replace -d "$raw_head" >/dev/null
mkdir -p "$raw/.git/info"; printf '%s %s\n' "$raw_head" "$raw_base" > "$raw/.git/info/grafts"
rc=0
( cd "$raw" && bash "$REVIEW_PACKAGE" docs/plan.md "$raw_base" "$raw_head" "$TEST_ROOT/raw-graft.diff" ) >/dev/null 2>"$TEST_ROOT/raw-graft.err" || rc=$?
rm -f "$raw/.git/info/grafts"
if [ "$rc" -eq 0 ] && grep -q ' raw work one$' "$TEST_ROOT/raw-graft.diff" && grep -q ' raw work two$' "$TEST_ROOT/raw-graft.diff" && grep -q '^+first$' "$TEST_ROOT/raw-graft.diff" && ! grep -q 'grafts is deprecated' "$TEST_ROOT/raw-graft.err"; then pass "a graft on the head does not hide commits from the package"; else fail "a graft on the head does not hide commits from the package (rc=$rc)"; fi

echo ""
echo "Test: helpers still work when an extractor has stripped their exec bits"
make_repo "$TEST_ROOT/repo-nomode"
mkdir -p "$TEST_ROOT/repo-nomode/docs"
printf '### Task 1: Thing\n\nbody\n' > "$TEST_ROOT/repo-nomode/docs/plan.md"
nomode="$TEST_ROOT/nomode-scripts"
mkdir -p "$nomode"
cp "$SDD_DIR_SCRIPT" "$TASK_BRIEF" "$REVIEW_PACKAGE" "$(dirname "$SDD_DIR_SCRIPT")/sdd-common.sh" "$(dirname "$SDD_DIR_SCRIPT")/sdd-state" "$nomode/"
chmod -x "$nomode"/*

rc=0
out=$( ( cd "$TEST_ROOT/repo-nomode" && bash "$nomode/task-brief" docs/plan.md 1 ) 2>&1 ) || rc=$?
if [ "$rc" -eq 0 ]; then pass "task-brief survives stripped exec bits"; else fail "task-brief with stripped exec bits (rc=$rc: $out)"; fi

git -C "$TEST_ROOT/repo-nomode" add -A
git -C "$TEST_ROOT/repo-nomode" commit -qm "base"
nomode_base=$(git -C "$TEST_ROOT/repo-nomode" rev-parse HEAD)
echo more >> "$TEST_ROOT/repo-nomode/docs/plan.md"
git -C "$TEST_ROOT/repo-nomode" commit -qam "work"
nomode_head=$(git -C "$TEST_ROOT/repo-nomode" rev-parse HEAD)
rc=0
( cd "$TEST_ROOT/repo-nomode" && bash "$nomode/review-package" docs/plan.md "$nomode_base" "$nomode_head" ) >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 0 ]; then pass "review-package survives stripped exec bits"; else fail "review-package with stripped exec bits (rc=$rc)"; fi

echo ""
echo "Test: helper stdout matches what the skill docs tell controllers to expect"
make_repo "$TEST_ROOT/repo-stdout"
mkdir -p "$TEST_ROOT/repo-stdout/docs"
printf '### Task 1: Thing\n\nbody\n' > "$TEST_ROOT/repo-stdout/docs/plan.md"
git -C "$TEST_ROOT/repo-stdout" add -A
git -C "$TEST_ROOT/repo-stdout" commit -qm "base"
so_base=$(git -C "$TEST_ROOT/repo-stdout" rev-parse HEAD)
echo more >> "$TEST_ROOT/repo-stdout/docs/plan.md"
git -C "$TEST_ROOT/repo-stdout" commit -qam "work"
so_head=$(git -C "$TEST_ROOT/repo-stdout" rev-parse HEAD)

tb_out=$( cd "$TEST_ROOT/repo-stdout" && bash "$TASK_BRIEF" docs/plan.md 1 )
case "$tb_out" in
    "wrote "*": "*" lines") pass "task-brief prints 'wrote <path>: <N> lines'" ;;
    *) fail "task-brief stdout shape (got: $tb_out)" ;;
esac

rp_out=$( cd "$TEST_ROOT/repo-stdout" && bash "$REVIEW_PACKAGE" docs/plan.md "$so_base" "$so_head" )
case "$rp_out" in
    "wrote "*": "*" commit(s), "*" bytes") pass "review-package prints 'wrote <path>: <N> commit(s), <N> bytes'" ;;
    *) fail "review-package stdout shape (got: $rp_out)" ;;
esac

echo ""
echo "Test: refused plan files"
make_repo "$TEST_ROOT/repo-refuse"
git -C "$TEST_ROOT/repo-refuse" commit -q --allow-empty -m "initial"
: > "$TEST_ROOT/repo-refuse/plan.md"
if ( cd "$TEST_ROOT/repo-refuse" && bash "$SDD_DIR_SCRIPT" missing.md ) >/dev/null 2>&1; then fail "a plan file that does not exist is refused"; else pass "a plan file that does not exist is refused"; fi
ln -s plan.md "$TEST_ROOT/repo-refuse/link-plan.md"
rc=0
out=$(cd "$TEST_ROOT/repo-refuse" && bash "$SDD_DIR_SCRIPT" link-plan.md 2>"$TEST_ROOT/link-plan.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'symlink' < <(cat "$TEST_ROOT/link-plan.err"); then pass "a symlinked plan file is refused with exit 2 and a reason"; else fail "a symlinked plan file is refused with exit 2 and a reason (rc=$rc: $out)"; fi
# A repository with a remote gets the same plain workspace as one without:
# nothing is fetched, synced or created outside sdd/<key>.
git -C "$TEST_ROOT/repo-refuse" remote add origin "$TEST_ROOT/nowhere.git"
rc=0
out=$(cd "$TEST_ROOT/repo-refuse" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
case "$out" in
    "$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$TEST_ROOT/repo-refuse")/plans/plan-"*) remote_ok=1 ;;
    *) remote_ok=0 ;;
esac
if [ "$rc" -eq 0 ] && [ "$remote_ok" = 1 ] && [ ! -e "$XDG_CACHE_HOME/hyperpowers/state" ] && ! git -C "$TEST_ROOT/repo-refuse" rev-parse -q --verify refs/heads/hyperpowers/state >/dev/null; then pass "a repository with a remote gets the plain workspace, and no state checkout or branch"; else fail "a repository with a remote gets the plain workspace (rc=$rc: $out)"; fi

echo ""
echo "Test: a workspace path that is a symbolic link is refused"
# plans/<ws>, or plans itself, can be a symbolic link on disk, and
# everything below (the -d test, mkdir -p, the ledger writes) follows links,
# so the workspace would resolve, and Setup would write, outside the cache.
make_repo "$TEST_ROOT/repo-link"
git -C "$TEST_ROOT/repo-link" commit -q --allow-empty -m "initial"
: > "$TEST_ROOT/repo-link/plan.md"
ws_link=$(cd "$TEST_ROOT/repo-link" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null)
ws_name=$(basename "$ws_link"); plans_link=$(dirname "$ws_link")
outside_link="$TEST_ROOT/link-outside"; mkdir -p "$outside_link"; printf 'untouched\n' > "$outside_link/sentinel"
rm -rf "$ws_link"; ln -s "$outside_link" "$ws_link"
rc=0
out=$(cd "$TEST_ROOT/repo-link" && bash "$SDD_DIR_SCRIPT" plan.md 2>"$TEST_ROOT/link-ws.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q "plans/$ws_name" "$TEST_ROOT/link-ws.err"; then pass "a workspace that is a symbolic link is refused, naming the link"; else fail "a workspace that is a symbolic link is refused, naming the link (rc=$rc: $out)"; fi
if grep -q '^sdd-dir: .* is a symbolic link' "$TEST_ROOT/link-ws.err"; then pass "the containment refusal under sdd-dir is prefixed sdd-dir"; else fail "the containment refusal under sdd-dir is prefixed sdd-dir ($(cat "$TEST_ROOT/link-ws.err"))"; fi
if [ -L "$ws_link" ] && [ "$(ls -A "$outside_link" | tr '\n' ' ')" = "sentinel " ]; then pass "nothing is created through the link: its target still holds only the sentinel"; else fail "nothing is created through the link"; fi
rm -f "$ws_link"
rc=0
out=$(cd "$TEST_ROOT/repo-link" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$ws_link" ] && [ -d "$out" ] && [ ! -L "$out" ]; then pass "with the link removed the workspace resolves normally"; else fail "with the link removed the workspace resolves normally (rc=$rc: $out)"; fi
mv "$plans_link" "$plans_link.real"; ln -s "$outside_link" "$plans_link"
rc=0
out=$(cd "$TEST_ROOT/repo-link" && bash "$SDD_DIR_SCRIPT" plan.md 2>"$TEST_ROOT/link-plans.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q "$plans_link" "$TEST_ROOT/link-plans.err"; then pass "plans/ itself as a symbolic link is refused, naming the link"; else fail "plans/ itself as a symbolic link is refused (rc=$rc: $out)"; fi
if [ -L "$plans_link" ] && [ "$(ls -A "$outside_link" | tr '\n' ' ')" = "sentinel " ]; then pass "no workspace is created inside the link's target"; else fail "no workspace is created inside the link's target"; fi
rm -f "$plans_link"; mv "$plans_link.real" "$plans_link"

echo ""
echo "Test: a workspace that holds a symbolic link is refused"
# Setup and the implementers write into the workspace by path: a link
# anywhere inside it would take those writes out of the cache, whoever put
# it there.
make_repo "$TEST_ROOT/repo-wslink"
git -C "$TEST_ROOT/repo-wslink" commit -q --allow-empty -m "initial"
: > "$TEST_ROOT/repo-wslink/plan.md"
ws_link_dir=$(cd "$TEST_ROOT/repo-wslink" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null)
scratch_wslink="$TEST_ROOT/wslink-scratch"; mkdir -p "$scratch_wslink"; printf 'untouched\n' > "$scratch_wslink/victim"
rm -f "$ws_link_dir/progress.md"
ln -s "$scratch_wslink/victim" "$ws_link_dir/progress.md"
rc=0
out=$(cd "$TEST_ROOT/repo-wslink" && bash "$SDD_DIR_SCRIPT" plan.md 2>"$TEST_ROOT/wslink.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'refusing to resolve a workspace that holds a symbolic link' "$TEST_ROOT/wslink.err" && grep -q 'progress.md' "$TEST_ROOT/wslink.err"; then pass "a workspace whose ledger is a symbolic link is refused, naming it"; else fail "a workspace whose ledger is a symbolic link is refused, naming it (rc=$rc, out='$out', err=$(cat "$TEST_ROOT/wslink.err"))"; fi
if [ "$(cat "$scratch_wslink/victim")" = "untouched" ]; then pass "the link's target is left as it was"; else fail "the link's target is left as it was"; fi
rm -f "$ws_link_dir/progress.md"; printf '# SDD ledger — plan: plan.md\n' > "$ws_link_dir/progress.md"
rc=0
out=$(cd "$TEST_ROOT/repo-wslink" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$ws_link_dir" ]; then pass "with the link replaced by a regular file the workspace resolves"; else fail "with the link replaced by a regular file the workspace resolves (rc=$rc: $out)"; fi
echo ""
echo "Test: a plan with a 6.22.0 ledger in the old state checkout is refused when sdd-dir would open a new ledger"
# 6.23.0 stopped reading the state checkout, so a fresh ledger would
# dispatch the plan's finished tasks again.
repo_old="$TEST_ROOT/repo-old"
make_repo "$repo_old"
printf 'plan\n' > "$repo_old/plan.md"
git -C "$repo_old" add plan.md
git -C "$repo_old" commit -q -m "initial"
old_name=$(cd "$repo_old" && . "$LIB" && hp_plan_ws_name plan.md)
old_ws="$XDG_CACHE_HOME/hyperpowers/state/$(state_key "$repo_old")/plans/$old_name"
new_ws="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$repo_old")/plans/$old_name"
old_identity='# SDD ledger — plan: plan.md'
mkdir -p "$old_ws"
printf '%s\n' "$old_identity" > "$old_ws/progress.md"
rc=0
out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>"$TEST_ROOT/old-ledger.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -qF "$old_ws/progress.md" "$TEST_ROOT/old-ledger.err" && grep -q 'finish the plan on the release that started it' "$TEST_ROOT/old-ledger.err" && grep -q 'move that workspace directory aside' "$TEST_ROOT/old-ledger.err"; then pass "an old ledger refuses a new one, naming it and the two ways out"; else fail "an old ledger refuses a new one (rc=$rc, out='$out', err=$(cat "$TEST_ROOT/old-ledger.err"))"; fi
if [ ! -e "$new_ws" ]; then pass "the refusal creates no new workspace"; else fail "the refusal creates no new workspace"; fi
mkdir -p "$new_ws"
printf '%s\n' "$old_identity" > "$new_ws/progress.md"
rc=0
out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$new_ws" ]; then pass "an existing new ledger resolves despite an old one"; else fail "an existing new ledger resolves despite an old one (rc=$rc: $out)"; fi
rm -rf "${new_ws:?}"
rc=0
out=$(cd "$repo_old" && HYPERPOWERS_SDD_DIR_NO_LEDGER=1 bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ]; then pass "the no-ledger mode is not refused"; else fail "the no-ledger mode is not refused (rc=$rc: $out)"; fi
rm -rf "${new_ws:?}"
rm -f "$old_ws/progress.md"
rc=0
out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$new_ws" ] && [ -f "$new_ws/progress.md" ]; then pass "an old workspace without a ledger does not refuse"; else fail "an old workspace without a ledger does not refuse (rc=$rc: $out)"; fi
rm -rf "${new_ws:?}"
printf 'target\n' > "$TEST_ROOT/old-target"
ln -s "$TEST_ROOT/old-target" "$old_ws/progress.md"
rc=0
out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ ! -e "$new_ws" ]; then pass "an old ledger that is a symbolic link refuses"; else fail "an old ledger that is a symbolic link refuses (rc=$rc: $out)"; fi
rm -f "$old_ws/progress.md"
ln -s "$TEST_ROOT/old-missing" "$old_ws/progress.md"
rc=0
out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ ! -e "$new_ws" ]; then pass "an old ledger that is a dangling symbolic link refuses"; else fail "an old ledger that is a dangling symbolic link refuses (rc=$rc: $out)"; fi
rm -f "$old_ws/progress.md"
printf '%s\n' "$old_identity" > "$old_ws/progress.md"
rm -rf "${new_ws:?}"
if [ "$(id -u)" = 0 ]; then
  echo "--- skip: running as root, chmod does not deny access"
else
  chmod 000 "$old_ws"
  rc=0
  out=$(cd "$repo_old" && bash "$SDD_DIR_SCRIPT" plan.md 2>"$TEST_ROOT/old-noperm.err") || rc=$?
  chmod 755 "$old_ws"
  if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -qF "$old_ws" "$TEST_ROOT/old-noperm.err" && [ ! -e "$new_ws" ]; then pass "an old workspace that cannot be searched refuses"; else fail "an old workspace that cannot be searched refuses (rc=$rc, out='$out', err=$(cat "$TEST_ROOT/old-noperm.err"))"; fi
fi

if [ "$failures" -gt 0 ]; then
    echo "STATUS: FAILED ($failures failures)"
    exit 1
fi
echo "STATUS: PASSED"
