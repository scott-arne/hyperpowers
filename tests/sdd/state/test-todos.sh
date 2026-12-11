#!/usr/bin/env bash
# SDD state: todos, the plan's tasks in run order with their titles.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "todos: run order and titles"
# 2 waits on 4, 3 and 4 on 1, 5 on 2 and 3: the run order differs from the plan order.
FWD=$'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 4\n\n### Task 3: C\n\n**Depends on:** Task 1\n\n### Task 4: D\n\n**Depends on:** Task 1\n\n### Task 5: E\n\n**Depends on:** Task 2, Task 3\n'
mkplan fw "$FWD"; r=$MP_REPO; L="$MP_WS/progress.md"
td() { out=$(run_state "$r" todos docs/plan.md "$@" 2>/dev/null); rc=$?; body=${out#*$'\n'}; }
blob7=$(git -C "$r" rev-parse HEAD:docs/plan.md | cut -c1-7)
td
want=$'task=1 state=open subject=Task 1: A\ntask=3 state=open subject=Task 3: C\ntask=4 state=open subject=Task 4: D\ntask=2 state=open subject=Task 2: B\ntask=5 state=open subject=Task 5: E'
if [ "$rc" -eq 0 ] && [ "${out%%$'\n'*}" = "status=todos plan=$blob7 tasks=5" ] && [ "$body" = "$want" ]; then pass "run order differs from plan order"; else fail "run order (rc=$rc: $out)"; fi
fin() { run_state "$r" start docs/plan.md "$1" >/dev/null 2>&1; run_state "$r" "done" docs/plan.md "$1" >/dev/null 2>&1; }
fin 1; fin 4; fin 3; run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
td
want=$'task=1 state=done subject=Task 1: A\ntask=4 state=done subject=Task 4: D\ntask=3 state=done subject=Task 3: C\ntask=2 state=started subject=Task 2: B\ntask=5 state=open subject=Task 5: E'
if [ "$rc" -eq 0 ] && [ "$body" = "$want" ]; then pass "done in completion order, then started, then open"; else fail "completion order (rc=$rc: $out)"; fi
out=$(run_state "$r" status docs/plan.md 2>/dev/null)
case "$out" in "status=ok done=1,3,4 "*) pass "status keeps plan order" ;; *) fail "status order ($out)" ;; esac

mkplan tt $'# P\n\n### Task 1: Add `split()`: words, lines  \n\n**Depends on:** none\n\n### Task 2:\n\n**Depends on:** Task 1\n'; r=$MP_REPO
td
want=$'task=1 state=open subject=Task 1: Add `split()`: words, lines\ntask=2 state=open subject=Task 2'
if [ "$rc" -eq 0 ] && [ "$body" = "$want" ]; then pass "titles verbatim and an empty title"; else fail "titles (rc=$rc: $out)"; fi

mkplan ck $'# P\n\n**Spec:** docs/spec.md\n\n## Stage 1: First\n\n### Task 1: A\n\n**Depends on:** none\n\n## Stage 2: Rest\n\n### Task 2: Checkpoint: Which format?\n\n**Kind:** checkpoint\n\n**Depends on:** Task 1\n'; r=$MP_REPO
fin 1; run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
printf '\n### Task 3: C\n\n**Depends on:** Task 2\n\n### Task 4: D\n\n**Depends on:** Task 2\n' >> "$r/docs/plan.md"
git -C "$r" commit -qam "add tasks"
td
want=$'task=1 state=done subject=Task 1: A\ntask=2 state=started subject=Task 2: Checkpoint: Which format?\ntask=3 state=open subject=Task 3: C\ntask=4 state=open subject=Task 4: D'
if [ "$rc" -eq 0 ] && [ "$body" = "$want" ]; then pass "a checkpoint's added tasks join the list"; else fail "checkpoint tasks (rc=$rc: $out)"; fi

mkplan fm $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n'; r=$MP_REPO; L="$MP_WS/progress.md"
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
printf -- '- Task 2: complete (formatted)\n**Task 1: complete**\n' >> "$L"
td
want=$'task=2 state=done subject=Task 2: B\ntask=1 state=done subject=Task 1: A'
if [ "$rc" -eq 0 ] && [ "$body" = "$want" ]; then pass "formatted completion lines keep the ledger's order"; else fail "formatted completion order (rc=$rc: $out)"; fi

mkplan nw "$FWD"; r=$MP_REPO; rm -rf "$MP_WS"; td
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace" ]; then pass "no workspace is no-workspace"; else fail "no workspace (rc=$rc: $out)"; fi

mkplan bad $'# P\n\n### Task 1: A\n\n### Task 2x: B\n'; r=$MP_REPO; td
bad7=$(git -C "$r" rev-parse HEAD:docs/plan.md | cut -c1-7)
if [ "$rc" -eq 2 ] && [ "$out" = "status=invalid plan=$bad7" ]; then pass "an invalid plan prints no task line"; else fail "invalid plan (rc=$rc: $out)"; fi

mkplan fr "$FWD"; r=$MP_REPO; run_state "$r" start docs/plan.md 1 >/dev/null 2>&1
make_repo "$TEST_ROOT/foreign"; git -C "$TEST_ROOT/foreign" commit -q --amend --allow-empty -m foreign
root7=$(git -C "$r" rev-list --max-parents=0 HEAD | cut -c1-7)
td --code-repo "$TEST_ROOT/foreign"
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=$root7" ]; then pass "todos refuses a foreign --code-repo"; else fail "wrong-repo (rc=$rc: $out)"; fi

lock="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$r").lock"; mkdir -p "$lock"; printf 'pid=1\n' > "$lock/owner"
out=$(cd "$r" && HYPERPOWERS_LOCK_WAIT_STEPS=2 bash "$SDD_STATE" todos docs/plan.md 2>/dev/null); rc=$?
rm -rf "$lock"
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ]; then pass "todos under a held lock is busy"; else fail "busy (rc=$rc: $out)"; fi

chmod a-r "$MP_WS/progress.md"; td; chmod u+r "$MP_WS/progress.md"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "an unreadable ledger is status=error"; else fail "unreadable ledger (rc=$rc: $out)"; fi

out=$(run_state "$r" todos docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "--session is a usage error"; else fail "--session (rc=$rc: $out)"; fi
state_suite_status
