#!/usr/bin/env bash
# Plans in stages and checkpoint tasks (spec
# docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md,
# decisions 9 and 10): hp_plan_graph reads "## Stage N: <name>" headings and a
# task's "**Kind:** checkpoint" line, its default output stays as it was, the
# board names a held checkpoint task, and an amendment adds a stage's tasks
# behind a checkpoint. Runs under a temporary cache root and never touches
# the real ~/.cache. No pipefail, as in the sibling suites.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
SDD_STATE="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-state"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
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
run_state() { ( cd "$1" && shift && bash "$SDD_STATE" "$@" ); }
run_sdd_dir() { ( cd "$1" && shift && bash "$SDD_DIR" "$@" ); }
# graph [--meta] <file>: sets GOUT to hp_plan_graph's lines joined with "|", GRC to its
# status and GERR to its stderr. It sets globals rather than printing, because a command
# substitution would run it in a subshell and lose GRC.
graph() { local o; o=$( ( . "$LIB"; hp_plan_graph "$@" ) 2>"$TEST_ROOT/graph.err"); GRC=$?; GERR=$(cat "$TEST_ROOT/graph.err"); GOUT=; [ -z "$o" ] || GOUT=$(printf '%s\n' "$o" | tr '\n' '|'); }
# plan <name> <text>: writes $TEST_ROOT/<name>.md.
plan() { printf '%s' "$2" > "$TEST_ROOT/$1.md"; }

STAGED='# P

**Spec:** docs/spec.md

## Stage 1: Parser

### Task 1: A

**Depends on:** none

### Task 2: B

**Depends on:** Task 1

## Stage 2: Report

### Task 3: Checkpoint: which format?

**Kind:** checkpoint

**Depends on:** Task 2
'

echo "hp_plan_graph: stages and checkpoints"
plan staged "$STAGED"
graph "$TEST_ROOT/staged.md"; out=$GOUT
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none|task=2 depends=1|task=3 depends=2|" ]; then pass "the default output is unchanged by stage headings and kind lines"; else fail "default output (rc=$GRC: $out $GERR)"; fi
graph --meta "$TEST_ROOT/staged.md"; out=$GOUT
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=1|task=2 depends=1 kind=task stage=1|task=3 depends=2 kind=checkpoint stage=2|" ]; then pass "--meta adds each task's kind and stage"; else fail "--meta (rc=$GRC: $out $GERR)"; fi
plan flat '# P

### Task 1: A

**Depends on:** none
'
graph --meta "$TEST_ROOT/flat.md"; out=$GOUT
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=none|" ]; then pass "a plan without stages reads stage=none"; else fail "flat (rc=$GRC: $out)"; fi
plan fenced "$STAGED"'
````markdown
## Stage 9: Example

### Task 9: Checkpoint: example

**Kind:** checkpoint
````
'
graph --meta "$TEST_ROOT/fenced.md"; out=$GOUT
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=1|task=2 depends=1 kind=task stage=1|task=3 depends=2 kind=checkpoint stage=2|" ]; then pass "a fenced stage or checkpoint is text"; else fail "fenced (rc=$GRC: $out $GERR)"; fi
plan prose '# P

## Stages overview

### Task 1: A

**Depends on:** none
'
graph "$TEST_ROOT/prose.md"; out=$GOUT
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none|" ]; then pass "a heading that only starts with Stage is prose"; else fail "prose (rc=$GRC: $out $GERR)"; fi

echo "hp_plan_graph: malformed stages and kinds"
bad() { # <description> <expected stderr fragment> <plan text>
    plan bad "$3"; local o form
    # The default output and --meta read the same plan, so a malformed plan
    # must fail both ways.
    for form in --meta default; do
        if [ "$form" = --meta ]; then graph --meta "$TEST_ROOT/bad.md"; else graph "$TEST_ROOT/bad.md"; fi
        o=$GOUT
        if [ "$GRC" -eq 2 ] && [ -z "$o" ] && printf '%s' "$GERR" | grep -Fq -- "$2"; then pass "$1 ($form)"; else fail "$1 ($form) (rc=$GRC: $o / $GERR)"; fi
    done
}
bad "a stage heading without a colon" "malformed stage heading" '## Stage 2 Report

### Task 1: A

**Depends on:** none
'
bad "a stage heading at the wrong level" "malformed stage heading" '### Stage 2: Report

### Task 1: A

**Depends on:** none
'
bad "a stage heading without a name" "malformed stage heading" '## Stage 2:

### Task 1: A

**Depends on:** none
'
bad "a repeated stage number" "duplicate stage: 1" '## Stage 1: A

### Task 1: A

**Depends on:** none

## Stage 1: B

### Task 2: B

**Depends on:** none
'
bad "an unknown kind" "malformed kind line: task 1: review" '### Task 1: A

**Kind:** review

**Depends on:** none
'
bad "two kind lines" "malformed kind line: task 1" '### Task 1: Checkpoint: x

**Kind:** checkpoint

**Kind:** checkpoint

**Depends on:** none
'
bad "a Checkpoint: heading without a kind line" "checkpoint heading without a kind line: task 1" '### Task 1: Checkpoint: x

**Depends on:** none
'
bad "a kind line on an ordinary heading" "kind checkpoint without a Checkpoint: heading: task 1" '### Task 1: A

**Kind:** checkpoint

**Depends on:** none
'
bad "a kind line between a stage heading and the next task belongs to no task" "checkpoint heading without a kind line: task 2" '## Stage 1: A

### Task 1: A

**Depends on:** none

## Stage 2: B

**Kind:** checkpoint

### Task 2: Checkpoint: x

**Depends on:** Task 1
'

echo "board and amend"
R="$TEST_ROOT/repo"; make_repo "$R"; mkdir -p "$R/docs"; : > "$R/docs/spec.md"
printf '%s' "$STAGED" > "$R/docs/plan.md"
git -C "$R" add docs; git -C "$R" commit -qm plan
WS=$(run_sdd_dir "$R" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$WS/progress.md"
run_state "$R" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$R" claim docs/plan.md 1 --session s1 >/dev/null 2>&1
out=$(run_state "$R" board docs/plan.md 2>/dev/null)
held=$(printf '%s\n' "$out" | grep '^held task=1 ')
if [ -n "$held" ] && [ "${held% kind=checkpoint}" = "$held" ]; then pass "an ordinary held task has no kind field"; else fail "ordinary held line ($held)"; fi
run_state "$R" complete docs/plan.md 1 --commits 1111111..2222222 >/dev/null 2>&1
run_state "$R" complete docs/plan.md 2 --commits 2222222..3333333 >/dev/null 2>&1
out=$(run_state "$R" claim docs/plan.md 3 --session s1 2>/dev/null)
if [ "${out%% *}" = "status=claimed" ]; then pass "the checkpoint is claimed once its prerequisite completes"; else fail "claim checkpoint ($out)"; fi
out=$(run_state "$R" board docs/plan.md 2>/dev/null)
if printf '%s\n' "$out" | grep -Eq '^held task=3 owner=s1 since=[^ ]+ kind=checkpoint$'; then pass "the board names a held checkpoint task"; else fail "board checkpoint ($(printf '%s' "$out" | tr '\n' '|'))"; fi
base=$(git -C "$R" rev-parse main:docs/plan.md)
{ printf '%s' "$STAGED"; printf '\n### Task 4: C\n\n**Depends on:** Task 3\n\n### Task 5: D\n\n**Depends on:** Task 4\n'; } > "$WS/amend-checkpoint-3.md"
out=$(run_state "$R" amend docs/plan.md --from "$WS/amend-checkpoint-3.md" --base "$base" --message "plan: checkpoint Task 3 adds Tasks 4-5" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && git -C "$R" show main:docs/plan.md | grep -q '^### Task 5: D$'; then pass "an amendment adds the stage's tasks behind the checkpoint"; else fail "amend (rc=$rc: $out)"; fi
out=$(run_state "$R" next docs/plan.md --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=held held=3@s1 waiting=4,5" ]; then pass "the stage's tasks wait for the checkpoint"; else fail "Task 4 must wait for the checkpoint (rc=$rc: $out)"; fi
run_state "$R" complete docs/plan.md 3 --commits 3333333..4444444 >/dev/null 2>&1
out=$(run_state "$R" next docs/plan.md --session s2 2>/dev/null)
case "$out" in "status=next tasks=4 "*|"status=next tasks=4") pass "the checkpoint's completion releases the stage's first task" ;; *) fail "release ($out)" ;; esac

echo "split layout: the plan in one repository, the code in another"
SP="$TEST_ROOT/sp"; SC="$TEST_ROOT/sc"; make_repo "$SP"; make_repo "$SC"
# Two repositories made in the same second would share a root commit id, and the root is what identifies the code repository.
git -C "$SC" commit -q --amend --allow-empty -m "code root"
mkdir -p "$SP/docs"; printf '# Spec\n' > "$SP/docs/spec.md"; printf '%s' "$STAGED" > "$SP/docs/plan.md"
git -C "$SP" add docs; git -C "$SP" commit -qm plan; git -C "$SP" switch -q -c plans
git -C "$SC" switch -q -c feat
PF="$SP/docs/plan.md"
WSS=$(run_sdd_dir "$SP" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$WSS/progress.md"
run_state "$SC" register "$PF" --session s1 --integration feat >/dev/null 2>&1
run_state "$SC" complete "$PF" 1 --commits 1111111..2222222 --code-repo "$SC" >/dev/null 2>&1
run_state "$SC" complete "$PF" 2 --commits 2222222..3333333 --code-repo "$SC" >/dev/null 2>&1
out=$(run_state "$SC" claim "$PF" 3 --session s1 --code-repo "$SC" 2>/dev/null)
br=$(printf '%s\n' "$out" | sed -n 's/.* branch=\([^ ]*\).*/\1/p')
if [ "${out%% *}" = "status=claimed" ] && [ -n "$br" ] && git -C "$SC" rev-parse -q --verify "refs/heads/$br" >/dev/null; then pass "the checkpoint's task branch is made in the code repository"; else fail "split claim ($out)"; fi
git -C "$SC" switch -q "$br"; cbase=$(git -C "$SC" rev-parse HEAD)
printf '# Spec\n\n## Stage 2 design\n' > "$SP/docs/spec.md"
git -C "$SP" commit -qm "docs: checkpoint Task 3 design for Report" -- docs/spec.md
pb=$(git -C "$SP" rev-parse plans:docs/plan.md)
{ git -C "$SP" show "$pb"; printf '\n### Task 4: C\n\n**Depends on:** Task 3\n'; } > "$WSS/amend-checkpoint-3.md"
out=$(run_state "$SC" amend "$PF" --from "$WSS/amend-checkpoint-3.md" --base "$pb" --message "plan: checkpoint Task 3 adds Task 4" --code-repo "$SC" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && git -C "$SP" show plans:docs/plan.md | grep -q '^### Task 4: C$' && git -C "$SP" show plans:docs/spec.md | grep -q '^## Stage 2 design$' && [ -z "$(git -C "$SP" status --porcelain)" ]; then pass "the spec commit and the amendment both land on the plan ref"; else fail "split amend (rc=$rc: $out)"; fi
printf 'Task 3: approved %s\n' "$cbase" >> "$WSS/progress.md"
out=$(run_state "$SC" merge-back "$PF" 3 --session s1 --commit "$cbase" --code-repo "$SC" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=3 head=${cbase:0:7} already=1" ] && [ "$(git -C "$SC" rev-parse feat)" = "$cbase" ]; then pass "merge-back of the commitless code task branch moves nothing"; else fail "split merge-back (rc=$rc: $out)"; fi
git -C "$SC" switch -q --detach feat; git -C "$SC" branch -q -d "$br"
out=$(run_state "$SC" complete "$PF" 3 --commits "${cbase:0:7}..${cbase:0:7}" --session s1 --code-repo "$SC" 2>/dev/null); rc=$?
case "$out" in "status=complete task=3 "*) pass "the checkpoint completes with the range BASE..BASE" ;; *) fail "split complete (rc=$rc: $out)" ;; esac
out=$(run_state "$SC" next "$PF" --session s1 --code-repo "$SC" 2>/dev/null)
case "$out" in "status=next tasks=4 "*|"status=next tasks=4") pass "the completion releases the stage's task in the split layout" ;; *) fail "split release ($out)" ;; esac

echo
if [ "$failures" -eq 0 ]; then echo "STATUS: PASSED"; exit 0; else echo "STATUS: FAILED ($failures)"; exit 1; fi
