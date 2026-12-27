#!/usr/bin/env bash
# SDD state: start, done and status, the controller's task records.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "start, done and status: the task records"

# 1. sdd-dir writes the identity line into a new ledger, and nothing else:
# the ledger is that one line, and no temporary file is left beside it.
fixture sd "$PLAN3"; r=$FX
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"
if [ "$(cat "$L" 2>/dev/null)" = "# SDD ledger — plan: docs/plan.md" ] && [ "$(lines "$L")" = 1 ] && [ -z "$(find "$ws" -mindepth 1 -maxdepth 1 -name 'progress.md?*')" ]; then pass "sdd-dir opens a new ledger with exactly its identity line"; else fail "identity line ($(cat "$L" 2>/dev/null) | $(find "$ws" -mindepth 1 -maxdepth 1))"; fi

# 2. The first start records the plan line and the start line.
head1=$(git -C "$r" rev-parse HEAD); root7=$(git -C "$r" rev-list --max-parents=0 HEAD | cut -c1-7)
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$head1"$'\n'"$(todo_line 1 'in progress')" ] && [ "$(count "$L" '^plan: integration ')" = 1 ] \
  && grep -qxF "plan: integration main code-root $root7 plan-ref main plan-root $root7 spec docs/spec.md" "$L" \
  && [ "$(grep -cxF "Task 1: start base=$head1 tier=standard brief=$ws/task-1-brief.md" "$L")" = 1 ]; then
  pass "start records the plan line once and the task's base, tier and brief"
else fail "first start (rc=$rc: $out)"; cat "$L"; fi

# 3. A second start resumes and appends nothing.
n=$(lines "$L")
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$head1 resumed=1"$'\n'"$(todo_line 1 'in progress')" ] && [ "$(lines "$L")" = "$n" ]; then pass "a started task resumes with its recorded base"; else fail "resume (rc=$rc: $out)"; fi

# 4. A task whose predecessor is not done is blocked.
out=$(run_state "$r" start docs/plan.md 2 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "$out" = "status=blocked waiting=1" ] && [ "$(lines "$L")" = "$n" ]; then pass "start refuses a task whose predecessor is not done"; else fail "blocked (rc=$rc: $out)"; fi
if [ "$out" = "status=blocked waiting=1" ]; then pass "a refused start prints no todo line"; else fail "refused start ($out)"; fi

# 5. No tier line records tier=none.
out=$(run_state "$r" start docs/plan.md 3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -qxF "Task 3: start base=$head1 tier=none brief=$ws/task-3-brief.md" "$L"; then pass "a task without a tier line records tier=none"; else fail "tier none (rc=$rc: $out)"; fi

# 6. done appends the completion line once.
out=$(run_state "$r" "done" docs/plan.md 1 --commits aaaaaaa..bbbbbbb 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=1"$'\n'"$(todo_line 1 complete)" ] && [ "$(grep -cxF 'Task 1: complete (commits aaaaaaa..bbbbbbb)' "$L")" = 1 ]; then pass "done appends the completion line"; else fail "done (rc=$rc: $out)"; fi
n=$(lines "$L")
out=$(run_state "$r" "done" docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=1 already=1"$'\n'"$(todo_line 1 complete)" ] && [ "$(lines "$L")" = "$n" ]; then pass "a second done appends nothing"; else fail "done again (rc=$rc: $out)"; fi

# 7. done on a task never started.
out=$(run_state "$r" "done" docs/plan.md 2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=not-started task=2" ] && [ "$(lines "$L")" = "$n" ]; then pass "done refuses a task that was never started"; else fail "not started (rc=$rc: $out)"; fi
if [ "$out" = "status=not-started task=2" ]; then pass "a refused done prints no todo line"; else fail "refused done ($out)"; fi

# 8. Without --commits the range runs from the recorded base to HEAD.
git -C "$r" commit -q --allow-empty -m work; head2=$(git -C "$r" rev-parse HEAD)
out=$(run_state "$r" "done" docs/plan.md 3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -qxF "Task 3: complete (commits ${head1:0:7}..${head2:0:7})" "$L"; then pass "done defaults the range to the recorded base and HEAD"; else fail "default range (rc=$rc: $out)"; fi

# 9. start on a done task.
n=$(lines "$L")
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=already-done task=1"$'\n'"$(todo_line 1 complete)" ] && [ "$(lines "$L")" = "$n" ]; then pass "start reports a done task and appends nothing"; else fail "already done (rc=$rc: $out)"; fi

# 10. Each todo line names the task of its own call.
fixture two "$PLAN_INDEP"; t=$FX
run_sdd_dir "$t" docs/plan.md >/dev/null 2>&1
got=$( { run_state "$t" start docs/plan.md 1; run_state "$t" start docs/plan.md 2; } 2>/dev/null | grep '^todo:')
if [ "$got" = "$(todo_line 1 'in progress')"$'\n'"$(todo_line 2 'in progress')" ]; then pass "two starts in one call each name their own task"; else fail "two starts ($got)"; fi

# 12. A session id with a space is refused, by the session check rather than
# by usage (an unknown subcommand exits 2 too), and nothing is appended.
cp "$L" "$TEST_ROOT/sd-before"
err=$(run_state "$r" start docs/plan.md 1 --session 'a b' 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${err#*--session must be a single token}" != "$err" ] && cmp -s "$L" "$TEST_ROOT/sd-before"; then pass "start refuses a session id with a space"; else fail "session id (rc=$rc: $err)"; fi

# 14. Each subcommand the one-host cut removed answers the usage text, exits 2
# and appends nothing.
for sub in claim lease board sync merge-back; do
  cp "$L" "$TEST_ROOT/rm-before"
  err=$(run_state "$r" "$sub" docs/plan.md 1 2>&1 >/dev/null); rc=$?
  if [ "$rc" -eq 2 ] && [ "${err#usage: sdd-state <subcommand>}" != "$err" ] && cmp -s "$L" "$TEST_ROOT/rm-before"; then pass "the removed subcommand $sub is a usage error"; else fail "removed $sub (rc=$rc: $err)"; fi
done
state_suite_status
