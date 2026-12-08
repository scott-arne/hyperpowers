#!/usr/bin/env bash
# SDD state: finish: the refusals, the removal and the receipt.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "finish"
mkplan f1 $'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n'
r=$MP_REPO; ws=$MP_WS
fin() { out=$(run_state "$r" finish docs/plan.md "$@" 2>"$TEST_ROOT/fin.err"); rc=$?; }
receipt() { printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p'; }
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 1 >/dev/null 2>&1
run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
fin --session s1
if [ "$rc" -eq 6 ] && [ "$out" = "status=open-tasks tasks=2" ] && [ -f "$ws/progress.md" ]; then pass "finish refuses while a started task has no completion line"; else fail "open tasks (rc=$rc: $out)"; fi
mkdir -p "$ws/jobs/soak-x-0001"; printf '{"name":"soak","state":"running"}\n' > "$ws/jobs/soak-x-0001/meta.json"
run_state "$r" "done" docs/plan.md 2 >/dev/null 2>&1
fin
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && [ -f "$ws/progress.md" ]; then pass "finish refuses while a tracked job is live, and needs no --session"; else fail "live jobs (rc=$rc: $out)"; fi
printf '0\n' > "$ws/jobs/soak-x-0001/exit"
make_repo "$TEST_ROOT/foreign"; git -C "$TEST_ROOT/foreign" commit -q --amend --allow-empty -m foreign
fin --code-repo "$TEST_ROOT/foreign"
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ -f "$ws/progress.md" ]; then pass "finish refuses a foreign --code-repo and keeps the workspace"; else fail "foreign code repo (rc=$rc: $out)"; fi
fin --session s1; rec=$(receipt)
case "$out" in "status=finished backend=plain receipt=/"*) ok=1 ;; *) ok=0 ;; esac
if [ "$rc" -eq 0 ] && [ "$ok" = 1 ] && [ ! -e "$ws" ] && grep -q '^Task 2: complete' "$rec/progress.md" && [ -f "$rec/FINISHED" ] && [ -f "$rec/jobs/soak-x-0001/exit" ]; then pass "finish removes the workspace and the receipt holds the ledger and the job records"; else fail "finished (rc=$rc: $out)"; fi
fin
if [ "$rc" -eq 0 ] && [ "$out" = "status=none" ]; then pass "finishing twice reports none"; else fail "twice (rc=$rc: $out)"; fi
state_suite_status
