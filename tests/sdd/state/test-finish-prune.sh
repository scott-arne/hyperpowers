#!/usr/bin/env bash
# SDD state: finish (the verified removal, the receipt) and prune --receipts.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "finish"
mkplan f1 $'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n'
r=$MP_REPO; ws=$MP_WS
fin() { out=$(run_state "$r" finish docs/plan.md 2>"$TEST_ROOT/fin.err"); rc=$?; }
receipt() { printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p'; }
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
