#!/usr/bin/env bash
# SDD state: restart, which gives a lane task that fell back to serial before
# doing any work a fresh base, and done with a lane's own commit range.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "restart"

HEX_A=1111111111111111111111111111111111111111
# restart_fixture <name>: PLAN_INDEP with Task 1 started at base B on main.
# Sets r, ws, L and B.
restart_fixture() {
  mkplan "$1" "$PLAN_INDEP"; r=$MP_REPO; ws=$MP_WS; L="$ws/progress.md"
  B=$(git -C "$r" rev-parse HEAD)
  run_state "$r" start docs/plan.md 1 >/dev/null 2>&1
}
# commit_file <file> <text>: one commit on the checked-out branch; prints its sha.
commit_file() {
  printf '%s\n' "$2" > "$r/$1"; git -C "$r" add "$1"; git -C "$r" commit -qm "$1"
  git -C "$r" rev-parse HEAD
}
restart() { out=$(run_state "$r" restart docs/plan.md "$@" 2>"$TEST_ROOT/restart.err"); rc=$?; err=$(cat "$TEST_ROOT/restart.err"); }
tline() { run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p; }

# 1. A task with only its start line takes the code repository's new HEAD as
# its base, and status, a resumed start and done's default range all read it.
restart_fixture fresh
new=$(commit_file moved.txt moved)
restart 1
if [ "$rc" -eq 0 ] && [ "$out" = "status=restarted task=1 base=$new" ] && grep -qxF "Task 1: restart base=$new" "$L"; then
  pass "restart records the new HEAD as the task's base"
else fail "restart (rc=$rc out=$out err=$err)"; fi
t=$(tline)
if [ "$t" = "task 1: base=$new tier=none newest=start" ]; then pass "status shows the restart base"; else fail "status ($t)"; fi
s=$(run_state "$r" start docs/plan.md 1 2>&1)
if [ "$s" = "status=started task=1 base=$new resumed=1"$'\n'"$(todo_line 1 'in progress')" ]; then pass "a resumed start prints the restart base"; else fail "resumed start ($s)"; fi
h=$(commit_file work.txt work)
d=$(run_state "$r" "done" docs/plan.md 1 2>&1)
if [ "$d" = "status=done task=1"$'\n'"$(todo_line 1 complete)" ] && grep -qxF "Task 1: complete (commits ${new:0:7}..${h:0:7})" "$L"; then
  pass "done without --commits ranges from the restart base"
else fail "done ($d | $(grep '^Task 1: complete' "$L"))"; fi

# 2. A task that has done work is refused, and the ledger is left as it was.
# refused <label>: the last restart printed has-work, exited 2 and appended nothing.
refused() {
  if [ "$rc" -eq 2 ] && [ "$out" = "status=has-work task=1" ] && [ "$(cat "$L")" = "$before" ]; then pass "$1"; else fail "$1 (rc=$rc out=$out err=$err)"; fi
}
restart_fixture report
printf 'Task 1: report DONE head=%s x\n' "$HEX_A" >> "$L"; before=$(cat "$L")
restart 1; refused "a task with a report is refused"
restart_fixture headword
printf 'Task 1: trivial fix head=%s x\n' "$HEX_A" >> "$L"; before=$(cat "$L")
restart 1; refused "a task with a head= word is refused"
restart_fixture impl
printf 'Task 1: implementer a1 (model m, session s1, worktree /w/lane1, branch worktree-agent-a1)\n' >> "$L"; before=$(cat "$L")
restart 1; refused "an implementer line with a worktree is refused, without lanes=2 too"
restart_fixture reg
mkdir -p "$ws/reports"; printf 'worktree=/w/x\nbranch=worktree-agent-x\n' > "$ws/reports/task-1-report.md"
printf 'Task 1: dispatch implementer report=%s\n' "$ws/reports/task-1-report.md" >> "$L"; before=$(cat "$L")
restart 1; refused "a dispatch whose report file holds a registration is refused"
# A later dispatch or implementer line with no lane does not hide an earlier one.
restart_fixture regearlier
mkdir -p "$ws/reports"; printf 'worktree=/w/x\nbranch=worktree-agent-x\n' > "$ws/reports/task-1-report.md"
printf 'Task 1: dispatch implementer report=%s\n' "$ws/reports/task-1-report.md" "$ws/reports/task-1-report-2.md" >> "$L"; before=$(cat "$L")
restart 1; refused "an earlier registered dispatch is refused"
restart_fixture implearlier
printf 'Task 1: implementer %s\n' 'a1 (model m, session s1, worktree /w/lane1, branch worktree-agent-a1)' 'a2 (model m, session s1)' >> "$L"; before=$(cat "$L")
restart 1; refused "an earlier implementer line with a worktree is refused"

# 3. A dispatch whose report file holds no registration did no work.
restart_fixture unreg
printf 'Task 1: dispatch implementer report=%s\n' "$ws/reports/task-1-report.md" >> "$L"
restart 1
if [ "$rc" -eq 0 ] && [ "$out" = "status=restarted task=1 base=$B" ]; then pass "a dispatch with no registration does not block a restart"; else fail "unregistered (rc=$rc out=$out err=$err)"; fi

# 3b. A restart ends the fallen-back dispatch: status reads the task as
# started again, not as a dispatch in flight.
t=$(tline)
if [ "${t##* }" = "newest=start" ]; then pass "a restart after a dispatch line reads as newest=start"; else fail "newest after restart ($t)"; fi

# 3c. The report path runs to the end of the dispatch line, spaces and all;
# a report file that is a symbolic link is not read, wherever it points.
restart_fixture regspace
mkdir -p "$ws/reports"; printf 'worktree=/w/x\nbranch=worktree-agent-x\n' > "$ws/reports/task 1 report.md"
printf 'Task 1: dispatch implementer report=%s\n' "$ws/reports/task 1 report.md" "$ws/reports/task-1-report-2.md" >> "$L"; before=$(cat "$L")
restart 1; refused "an earlier registered dispatch with a space in its report path is refused"
restart_fixture regsymlink
mkdir -p "$ws/reports"; printf 'worktree=/w/x\nbranch=worktree-agent-x\n' > "$TEST_ROOT/outside-report.md"
ln -s "$TEST_ROOT/outside-report.md" "$ws/reports/task-1-report.md"
printf 'Task 1: dispatch implementer report=%s\n' "$ws/reports/task-1-report.md" >> "$L"
restart 1
if [ "$rc" -eq 0 ] && [ "$out" = "status=restarted task=1 base=$B" ]; then pass "a symlinked report file is not read"; else fail "symlinked report (rc=$rc out=$out err=$err)"; fi

# 4. A task never started is refused with exit 4.
restart_fixture unstarted
before=$(cat "$L")
restart 2
if [ "$rc" -eq 4 ] && [ "$out" = "status=not-started task=2" ] && [ "$(cat "$L")" = "$before" ]; then pass "a task never started is refused"; else fail "not-started (rc=$rc out=$out err=$err)"; fi

# 4b. Off the integration branch, restart is refused as merge refuses it,
# and the ledger is left as it was.
restart_fixture branch
before=$(cat "$L")
git -C "$r" checkout -q -b other
restart 1
if [ "$rc" -eq 2 ] && [ "$out" = "status=wrong-branch expected=main actual=other" ] && [ "$(cat "$L")" = "$before" ]; then
  pass "another branch is refused"
else fail "other branch (rc=$rc out=$out err=$err)"; fi
git -C "$r" checkout -q --detach main
restart 1
if [ "$rc" -eq 2 ] && [ "$out" = "status=wrong-branch expected=main actual=detached" ] && [ "$(cat "$L")" = "$before" ]; then
  pass "a detached HEAD is refused"
else fail "detached (rc=$rc out=$out err=$err)"; fi
git -C "$r" checkout -q main

# 5. The lane range: with Task 1 merged and main past Task 2's base, done
# takes Task 2's own lane range.
restart_fixture range
run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
git -C "$r" checkout -q -b lane1 "$B"; h1=$(commit_file a.txt one)
git -C "$r" checkout -q -b lane2 "$B"; h2=$(commit_file b.txt two)
git -C "$r" checkout -q main
m=$(run_state "$r" merge docs/plan.md 1 --head "$h1" 2>&1)
d=$(run_state "$r" "done" docs/plan.md 2 --commits "${B:0:7}..${h2:0:7}" 2>&1)
if [ "$m" = "status=merged task=1 head=$h1 mode=ff" ] && [ "$(git -C "$r" rev-parse main)" != "$B" ] && [ "$d" = "status=done task=2"$'\n'"$(todo_line 2 complete)" ] \
  && grep -qxF "Task 2: complete (commits ${B:0:7}..${h2:0:7})" "$L"; then
  pass "done records a lane's range after main moved past its base"
else fail "lane range ($m | $d)"; fi

state_suite_status
