#!/usr/bin/env bash
# SDD state: next, the started tasks and then the frontier.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "next: started tasks, then the frontier"
# 2 waits on 1, 4 on 3, 5 on 2 and 4.
mkplan nx $'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** none\n\n### Task 4: D\n\n**Depends on:** Task 3\n\n### Task 5: E\n\n**Depends on:** Task 2, Task 4\n'
r=$MP_REPO; L="$MP_WS/progress.md"
nx() { out=$(run_state "$r" next docs/plan.md "$@" 2>/dev/null); rc=$?; }
nx
if [ "$rc" -eq 0 ] && [ "$out" = "status=next tasks=1,3" ]; then pass "the frontier is the tasks with no undone predecessor, in plan order"; else fail "frontier (rc=$rc: $out)"; fi
run_state "$r" start docs/plan.md 3 >/dev/null 2>&1
nx --session s1
if [ "$rc" -eq 0 ] && [ "$out" = "status=next tasks=3,1" ]; then pass "a started task is listed first, and --session is accepted"; else fail "started first (rc=$rc: $out)"; fi
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 1 --commits 1111111..2222222 >/dev/null 2>&1
nx
if [ "$rc" -eq 0 ] && [ "$out" = "status=next tasks=3,2" ]; then pass "a completed predecessor opens its dependent"; else fail "dependent opens (rc=$rc: $out)"; fi
# A claims/ directory an older build left in the workspace is not read.
mkdir -p "$MP_WS/claims/task-2"; printf 'session=other\n' > "$MP_WS/claims/task-2/owner"; ln -s "$TEST_ROOT" "$MP_WS/claims/task-4"
nx
if [ "$rc" -eq 0 ] && [ "$out" = "status=next tasks=3,2" ]; then pass "a claims/ directory left in the workspace changes nothing"; else fail "claims ignored (rc=$rc: $out)"; fi
for t in 3 2 4 5; do run_state "$r" start docs/plan.md "$t" >/dev/null 2>&1; run_state "$r" "done" docs/plan.md "$t" >/dev/null 2>&1; done
nx
if [ "$rc" -eq 0 ] && [ "$out" = "status=complete" ]; then pass "every task done reads complete"; else fail "complete (rc=$rc: $out)"; fi

# Split repositories: a foreign --code-repo is refused against the recorded code root.
make_repo "$TEST_ROOT/foreign"; git -C "$TEST_ROOT/foreign" commit -q --amend --allow-empty -m foreign
root7=$(git -C "$r" rev-list --max-parents=0 HEAD | cut -c1-7)
nx --code-repo "$TEST_ROOT/foreign"
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=$root7" ]; then pass "next refuses a foreign --code-repo"; else fail "wrong-repo (rc=$rc: $out)"; fi

# An unreadable ledger is an error, never "not done".
mkplan ur "$PLAN_INDEP"; r=$MP_REPO
chmod a-r "$MP_WS/progress.md"; nx; chmod u+r "$MP_WS/progress.md"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "an unreadable ledger is status=error"; else fail "unreadable ledger (rc=$rc: $out)"; fi
rm -f "$MP_WS/progress.md"; nx
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace" ]; then pass "a workspace without a ledger is no-workspace"; else fail "no ledger (rc=$rc: $out)"; fi

# A heading that carries shell text is a parse error, and nothing runs it.
mark="$TEST_ROOT/nx.pwned"
mkplan inj "$(printf '# P\n\n### Task 1: A\n\n### Task 2:x$(touch %s)\n' "$mark")"; r=$MP_REPO
err=$(run_state "$r" next docs/plan.md 2>&1 >"$TEST_ROOT/inj.out"); rc=$?
if [ "$rc" -eq 2 ] && [ "$(sed 's/ plan=.*//' "$TEST_ROOT/inj.out")" = "status=invalid" ] && [ ! -e "$mark" ] && printf '%s' "$err" | grep -q 'malformed task heading'; then pass "a task heading carrying shell text is invalid and runs nothing"; else fail "heading injection (rc=$rc: $(cat "$TEST_ROOT/inj.out"): $err)"; fi
# A plan with no task headings is a plan whose headings were not read, never a finished one.
mkplan none $'# P\n\nNo tasks.\n'; r=$MP_REPO; nx
if [ "$rc" -eq 2 ] && [ "${out%% plan=*}" = "status=invalid" ]; then pass "a plan with no task headings is invalid, not complete"; else fail "no headings (rc=$rc: $out)"; fi
state_suite_status
