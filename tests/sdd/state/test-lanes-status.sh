#!/usr/bin/env bash
# SDD state: the status fields lanes read back after a compaction (head=,
# worktree= and the lane record kinds in newest=).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "lanes status fields"

HEX_A=1111111111111111111111111111111111111111
HEX_B=2222222222222222222222222222222222222222
# lane_fixture <name> [serial]: PLAN_INDEP with Task 2 started and, unless
# serial, the lanes=2 setup line appended. Sets r, ws, L and base.
lane_fixture() {
  mkplan "$1" "$PLAN_INDEP"; r=$MP_REPO; ws=$MP_WS; L="$ws/progress.md"
  base=$(git -C "$r" rev-parse HEAD)
  run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
  [ "${2:-}" = serial ] || printf 'session s1: setup complete lanes=2\n' >> "$L"
}
tline() { run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p; }

# 1. Each lane record kind names itself in newest=.
lane_fixture kinds
got=""
while IFS='|' read -r rec kind; do
  printf '%s\n' "$rec" >> "$L"; t=$(tline)
  [ "${t##* }" = "newest=$kind" ] || got="$got [$rec -> $t]"
done < <(printf '%s\n' \
  "Task 2: dispatch implementer report=$ws/reports/task-2-report.md|dispatch" \
  'Task 2: merged aaaaaaa into bbbbbbb (ff)|merged' \
  'Task 2: merge conflict aaaaaaa onto bbbbbbb|conflict' \
  "Task 2: question report=$ws/reports/task-2-report.md which currency|question" \
  'Task 2: answer EUR|answer' \
  'Task 2: BLOCKED at cap — x|blocked' \
  'Task 2: BLOCKED the plan is wrong|blocked' \
  'Task 2: ruling split it|ruling')
if [ -z "$got" ]; then pass "dispatch, merged, conflict, question, answer, blocked and ruling name their kinds"; else fail "lane kinds:$got"; fi

# 2. head= is the newest head word; the implementer line of a lanes=2 ledger
# gives worktree=, and the fields keep the documented order.
lane_fixture heads
printf 'Task 2: report DONE head=%s all green\n' "$HEX_A" >> "$L"; a=$(tline)
printf 'Task 2: fix round 1/5 head=%s (1 addressed, 0 declined, 0 open — x; commits aaaaaaa..bbbbbbb)\n' "$HEX_B" >> "$L"; b=$(tline)
case "$a|$b" in *" head=$HEX_A "*"|"*" head=$HEX_B "*) pass "head= follows the newest report and fix round" ;; *) fail "head ($a | $b)" ;; esac
printf 'Task 2: implementer a1 (model m, session s1, worktree /w/lane2, branch worktree-agent-a1)\n' >> "$L"; t=$(tline)
case "$t" in *" worktree=/w/lane2 "*) pass "a lanes=2 implementer line gives worktree=" ;; *) fail "implementer worktree ($t)" ;; esac
want="task 2: base=$base tier=none head=$HEX_B worktree=/w/lane2 newest=fix-round"
if [ "$t" = "$want" ]; then pass "the task line holds base, tier, head, worktree and newest in order"; else fail "order ($t)"; fi

# 3. Without lanes=2 the implementer line gives no worktree=.
lane_fixture serial serial
printf 'Task 2: implementer a1 (model m, session s1, worktree /w/lane2, branch worktree-agent-a1)\n' >> "$L"; t=$(tline)
case "$t" in *worktree=*) fail "serial worktree ($t)" ;; *" newest=start") pass "a ledger without lanes=2 prints no worktree=" ;; *) fail "serial line ($t)" ;; esac

# 3b. The newest setup complete or fallback line sets the lane mode: a
# fallback, or a later session's lanes=1, turns worktree= off, and a later
# lanes=2 turns it on again.
lane_fixture fallback
printf 'Task 2: implementer a1 (model m, session s1, worktree /w/lane2, branch worktree-agent-a1)\n' >> "$L"
printf 'session s1: lanes=1 fallback no worktree\n' >> "$L"; a=$(tline)
lane_fixture later
printf 'Task 2: implementer a1 (model m, session s1, worktree /w/lane2, branch worktree-agent-a1)\n' >> "$L"
printf 'session s2: setup complete lanes=1\n' >> "$L"; b=$(tline)
printf 'session s3: setup complete lanes=2\n' >> "$L"; c=$(tline)
case "$a|$b" in *worktree=*) fail "worktree after lanes=1 ($a | $b)" ;; *" newest=start|"*" newest=start") pass "a fallback or a later lanes=1 line turns worktree= off" ;; *) fail "lanes=1 lines ($a | $b)" ;; esac
case "$c" in *" worktree=/w/lane2 "*) pass "a later lanes=2 line turns worktree= on again" ;; *) fail "lanes=2 again ($c)" ;; esac

# 4. With no implementer line, the registration in the report file the newest
# dispatch line names gives worktree=, only from inside the workspace.
lane_fixture reg
mkdir -p "$ws/reports"; printf 'worktree=/w/lane2b\nbranch=worktree-agent-b\n' > "$ws/reports/task-2-report.md"
printf 'Task 2: dispatch implementer report=%s\n' "$ws/reports/task-2-report.md" >> "$L"; t=$(tline)
case "$t" in *" worktree=/w/lane2b newest=dispatch") pass "a dispatch's registration gives worktree= and newest=dispatch" ;; *) fail "registration ($t)" ;; esac
printf 'worktree=/w/elsewhere\nbranch=worktree-agent-c\n' > "$TEST_ROOT/elsewhere.md"
printf 'Task 2: dispatch implementer report=%s\n' "$TEST_ROOT/elsewhere.md" >> "$L"; t=$(tline)
cp "$TEST_ROOT/elsewhere.md" "$ws/../../elsewhere.md" # the traversal target exists, so only containment refuses it
printf 'Task 2: dispatch implementer report=%s\n' "$ws/reports/../../../elsewhere.md" >> "$L"; u=$(tline)
case "$t|$u" in *worktree=*) fail "outside registration ($t | $u)" ;; *" newest=dispatch|"*" newest=dispatch") pass "a registration outside the workspace is not read" ;; *) fail "outside lines ($t | $u)" ;; esac

state_suite_status
