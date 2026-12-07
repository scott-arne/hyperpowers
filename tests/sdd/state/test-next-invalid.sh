#!/usr/bin/env bash
# SDD state: next on a ledger or a plan it cannot read.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "next: unreadable ledgers and invalid plans"
nx() { out=$(run_state "$r" next docs/plan.md 2>/dev/null); rc=$?; }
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
