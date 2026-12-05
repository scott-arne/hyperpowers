#!/usr/bin/env bash
# SDD state: finish (the refusals, the verified removal, the receipt) and prune --receipts.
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

# The removal renames the workspace aside and compares the ledger's size before deleting it.
fresh() { ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); }
fresh
out=$(cd "$r" && HYPERPOWERS_TEST_WRITER_AT="remove-after-rename-changed:task-2-report.md" bash "$SDD_STATE" finish docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && grep -q '^concurrent write$' "$ws/progress.md" && ! ls -d "$(dirname "$ws")"/.removing-* >/dev/null 2>&1 && [ "$(cat "$ws".reappeared-*/task-2-report.md 2>/dev/null)" = "written after rename" ]; then pass "a ledger that grew after the size was read makes finish busy, the workspace restored and the intruder set aside"; else fail "changed during removal (rc=$rc: $out)"; fi
rm -rf "$ws".reappeared-*
out=$(cd "$r" && HYPERPOWERS_TEST_WRITER_AT="finish-after-stage:progress.md" bash "$SDD_STATE" finish docs/plan.md 2>/dev/null); rc=$?; rec=$(receipt)
if [ "$rc" -eq 0 ] && grep -q '^concurrent write$' "$rec/progress.md" 2>/dev/null && [ ! -e "$ws" ]; then pass "the receipt holds a line appended after the staging"; else fail "late append in receipt (rc=$rc: $out)"; fi
fresh; mkdir "$ws/held"; : > "$ws/held/f"; chmod 555 "$ws/held"
fin; chmod 755 "$ws/held" "$(dirname "$ws")"/.removing-*/held 2>/dev/null
staged=$(sed -n 's/.*the record is at \([^ ,]*\).*/\1/p' "$TEST_ROOT/fin.err")
case "$(basename "$staged")" in .staging-*) unmarked=1 ;; *) unmarked=0 ;; esac
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'could not delete' "$TEST_ROOT/fin.err" && [ -f "$ws/held/f" ] && [ "$unmarked" = 1 ] && [ -f "$staged/progress.md" ] && [ ! -e "$staged/FINISHED" ]; then pass "a deletion that fails after it began restores what remains and keeps the ledger copy as an unmarked staging"; else fail "failed deletion (rc=$rc: $out | $(cat "$TEST_ROOT/fin.err"))"; fi
rm -rf "$ws"

echo "prune"
RECEIPTS="$XDG_CACHE_HOME/hyperpowers/receipts"
old="$RECEIPTS/old-ws-20200101T000000Z"; mkdir -p "$old"; printf 'x\n' > "$old/progress.md"; touch -t 202001010000 "$old"
stale="$RECEIPTS/.staging-gone-20200101T000000Z"; mkdir -p "$stale"; touch -t 202001010000 "$stale"
out=$(run_state "$r" prune --receipts --days 30); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^receipt=.*old-ws-20200101T000000Z age_days=' && printf '%s\n' "$out" | grep -q 'staging-gone.* stale=1$' && [ "$(printf '%s\n' "$out" | tail -n 1)" = "status=listed receipts=2" ] && [ -d "$old" ]; then pass "prune --receipts lists receipts older than --days and removes nothing"; else fail "prune list (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$r" prune --receipts --days 30 --apply); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | tail -n 1)" = "status=pruned receipts=2" ] && [ ! -e "$old" ] && [ ! -e "$stale" ] && [ -n "$(ls "$RECEIPTS")" ]; then pass "prune --receipts --apply removes them and keeps the young ones"; else fail "prune apply (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$r" prune --days 30 2>/dev/null); rc=$?
out2=$(run_state "$r" prune --receipts --repo "$r" 2>/dev/null); rc2=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$rc2" -eq 2 ] && [ -z "$out2" ]; then pass "prune without --receipts, or with --repo, is a usage error"; else fail "prune usage (rc=$rc: $out | rc=$rc2: $out2)"; fi
state_suite_status
