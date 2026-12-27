#!/usr/bin/env bash
# SDD state: status, and two concurrent starts.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "status and concurrent starts"

# 10. status: done, started, next, final and each started task's newest record.
fixture st "$CHAIN"; r=$FX; ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"
hs=$(git -C "$r" rev-parse HEAD)
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 1 --commits aaaaaaa..bbbbbbb >/dev/null 2>&1
run_state "$r" start docs/plan.md 2 >/dev/null 2>&1; printf 'Task 2: review blocking r1 x\n' >> "$L"
out=$(run_state "$r" status docs/plan.md 2>/dev/null); rc=$?
want=$(printf 'status=ok done=1 started=2 next=2 final=open\ntask 2: base=%s tier=high newest=review' "$hs")
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then pass "status lists done, started, next and the newest record"; else fail "status open (rc=$rc: $out)"; fi
printf 'Task 2: fix round 1\n' >> "$L"; a=$(run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p)
printf 'Task 2: codex gate round 1\n' >> "$L"; b=$(run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p)
if [ "${a##* }" = newest=fix-round ] && [ "${b##* }" = newest=codex-gate ]; then pass "a fix round and a codex gate round name their kinds"; else fail "newest kinds ($a | $b)"; fi
# A skip your human partner asked for is written before its task starts; it moves no step.
printf 'Task 3: skip review, your human partner'"'"'s decision: "skip it"\n' >> "$L"; a=$(run_state "$r" status docs/plan.md 2>/dev/null)
for what in 'review' 'task reviewer' 'codex gate'; do printf 'Task 2: skip %s, your human partner'"'"'s decision: "skip it"\n' "$what" >> "$L"; done
b=$(run_state "$r" status docs/plan.md 2>/dev/null)
if [ "$(printf '%s\n' "$a" | sed -n 1p)" = "status=ok done=1 started=2 next=2 final=open" ] && [ "$a" = "$b" ]; then pass "a skip-review line starts no task and leaves newest= alone"; else fail "skip-review line ($a | $b)"; fi
run_state "$r" "done" docs/plan.md 2 >/dev/null 2>&1; run_state "$r" start docs/plan.md 3 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 3 >/dev/null 2>&1
out=$(run_state "$r" status docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=ok done=1,2,3 started=none next=none final=ready" ]; then pass "status reads final=ready once every task is done"; else fail "status ready (rc=$rc: $out)"; fi

# 11. Two starts at once: one records, the other resumes.
fixture cc "$PLAN3"; r=$FX; ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"; hc=$(git -C "$r" rev-parse HEAD)
run_state "$r" start docs/plan.md 1 > "$TEST_ROOT/cc1" 2>/dev/null &
run_state "$r" start docs/plan.md 1 > "$TEST_ROOT/cc2" 2>/dev/null &
wait
got=$(cat "$TEST_ROOT/cc1" "$TEST_ROOT/cc2" | LC_ALL=C sort)
todo=$(todo_line 1 'in progress')
want=$(printf 'status=started task=1 base=%s\nstatus=started task=1 base=%s resumed=1\n%s\n%s' "$hc" "$hc" "$todo" "$todo")
if [ "$got" = "$want" ] && [ "$(count "$L" '^Task 1: start ')" = 1 ] && [ "$(count "$L" '^plan: ')" = 1 ]; then pass "two concurrent starts record the task once"; else fail "concurrent starts ($got)"; cat "$L"; fi

state_suite_status
