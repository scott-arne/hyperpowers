#!/usr/bin/env bash
# tracked-job: new, and run up to the launch barrier.
# Shared setup and helpers: tracked-job/lib.sh. Runs alone, or beside the
# other tracked-job suites under tests/run-quick.sh.
# shellcheck source=tests/sdd/tracked-job/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/tracked-job/lib.sh"
echo "=== tracked-job new ==="
j1=$(newjob soak); j2=$(newjob soak)
if [ -d "$j1" ] && [ -d "$j2" ] && [ "$j1" != "$j2" ] && [ "$(meta "$j1" state)" = allocated ] && [ "$(meta "$j1" session)" = s1 ]; then pass "new allocates a distinct directory per launch, state allocated"; else fail "new allocates a distinct directory per launch ($j1 / $j2)"; fi
if [ "$(grep -c "^job s1 .*: soak jobdir=$j1\$" "$ws/progress.md")" = 1 ]; then pass "new appends the allocation line to the ledger"; else fail "new appends the allocation line to the ledger"; fi
case "$j1" in "$ws/jobs/soak-"*) pass "the job directory lives under the workspace's jobs/" ;; *) fail "the job directory lives under the workspace's jobs/ ($j1)" ;; esac
mkdir -p "$lockdir"; printf 'pid=1\n' > "$lockdir/owner"
before=$(wc -l < "$ws/progress.md"); n3=$(ls "$ws/jobs" | wc -l)
out=$(HYPERPOWERS_LOCK_WAIT_STEPS=2 tj new docs/plan.md held --budget-ms 1000 --session s1); rc=$?
rm -rf "$lockdir"
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && [ "$(wc -l < "$ws/progress.md")" = "$before" ] && [ "$(ls "$ws/jobs" | wc -l)" = "$n3" ]; then pass "a new that cannot take the lock is busy, leaves no directory and appends nothing"; else fail "a new that cannot take the lock is busy, leaves no directory and appends nothing (rc=$rc: $out)"; fi
# a workspace Finish has removed (the ledger gone under the lock): nothing is created and no ledger comes back.
mv "$ws/progress.md" "$ws/progress.md.away"
out=$(tj new docs/plan.md gone --budget-ms 1000 --session s1 2>"$err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -s "$err" ] && [ ! -e "$ws/progress.md" ] && [ "$(ls "$ws/jobs" | wc -l)" = "$n3" ]; then pass "a new after the ledger is gone creates nothing and resurrects nothing"; else fail "a new after the ledger is gone creates nothing and resurrects nothing (rc=$rc: $out; stderr: $(cat "$err"))"; fi
mv "$ws/progress.md.away" "$ws/progress.md"
out=$(tj new docs/plan.md 'bad name' --budget-ms 1000 --session s1 2>"$err"); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ -s "$err" ]; then pass "a name outside [A-Za-z0-9._-] is a usage error"; else fail "a name outside [A-Za-z0-9._-] is a usage error (rc=$rc: $out; stderr: $(cat "$err"))"; fi
# the session id lands verbatim in a ledger line, so a value that is not one token is refused.
out=$(tj new docs/plan.md hostile --budget-ms 1000 --session 's Task 2: complete' 2>"$err"); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ -s "$err" ] && [ "$(wc -l < "$ws/progress.md")" = "$before" ] && [ "$(ls "$ws/jobs" | wc -l)" = "$n3" ]; then pass "a session id outside [A-Za-z0-9._-] is refused before anything is written"; else fail "a session id outside [A-Za-z0-9._-] is refused before anything is written (rc=$rc: $out; stderr: $(cat "$err"))"; fi
# a leading dot would finalize a job directory that the stop guard and the
# Finish receipt both skip as allocation staging, so it is refused.
lines=$(wc -l < "$ws/progress.md"); n5=$(ls -A "$ws/jobs" | wc -l)
out=$(tj new docs/plan.md .soak --budget-ms 1000 --session s1 2>"$err"); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(wc -l < "$err" | tr -d ' ')" = 1 ] && [ "$(ls -A "$ws/jobs" | wc -l)" = "$n5" ] && [ "$(wc -l < "$ws/progress.md")" = "$lines" ]; then pass "a name beginning with '.' is a usage error that leaves no job directory"; else fail "a name beginning with '.' is a usage error that leaves no job directory (rc=$rc: $out; stderr: $(cat "$err"); jobs: $(ls -A "$ws/jobs" | tr '\n' ' '))"; fi
jdot=$(newjob a.b)
case "$jdot" in "$ws/jobs/a.b-"*) [ -d "$jdot" ] && pass "a name with a dot inside is accepted" || fail "a name with a dot inside is accepted ($jdot)" ;; *) fail "a name with a dot inside is accepted ($jdot)" ;; esac

echo "=== tracked-job run ==="
tj run "$j1" -- bash -c 'echo hello; exit 0' >/dev/null 2>&1
if [ "$(cat "$j1/exit")" = 0 ] && [ "$(meta "$j1" state)" = exited ] && [ "$(meta "$j1" code)" = 0 ] && grep -q hello "$j1/out.log" && [ -n "$(meta "$j1" launched)" ] && [ -n "$(meta "$j1" ended)" ]; then pass "run records exit 0, the output and the times"; else fail "run records exit 0, the output and the times"; fi
pid1=$(meta "$j1" pid)
out=$(tj run "$j1" -- bash -c 'exit 0'); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=already-launched" ] && [ "$(meta "$j1" pid)" = "$pid1" ]; then pass "a second run on one directory is already-launched and changes nothing"; else fail "a second run on one directory is already-launched (rc=$rc: $out)"; fi
j4=$(newjob failing); tj run "$j4" -- bash -c 'exit 3' >/dev/null 2>&1
if [ "$(cat "$j4/exit")" = 3 ] && [ "$(meta "$j4" state)" = exited ]; then pass "a failing command records its code"; else fail "a failing command records its code"; fi
j5=$(newjob sig); tj run "$j5" -- bash -c 'kill -TERM $$' >/dev/null 2>&1
if [ "$(cat "$j5/exit")" = 143 ]; then pass "a command killed by TERM records 143"; else fail "a command killed by TERM records 143 ($(cat "$j5/exit" 2>/dev/null))"; fi
j6=$(newjob fence); tj run "$j6" -- bash -c 'printf "%s" "$TRACKED_JOB_DIR" > fence.txt' >/dev/null 2>&1
if [ "$(cat "$repo/fence.txt" 2>/dev/null)" = "$j6" ]; then pass "the command runs with TRACKED_JOB_DIR set to its job directory"; else fail "the command runs with TRACKED_JOB_DIR set to its job directory"; fi
# the launch barrier: a metadata write that fails kills the waiting child and leaves the job allocated.
j7=$(newjob barrier)
out=$(HYPERPOWERS_TEST_FAIL_META=1 tj run "$j7" -- bash -c 'echo ran > ran.txt'); rc=$?; sleep 1
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(meta "$j7" state)" = allocated ] && [ -n "$(meta "$j7" launch_error)" ] && [ ! -d "$j7/launch.lock" ] && [ ! -f "$repo/ran.txt" ]; then pass "a failed launch kills the barrier-held child and leaves the job allocated"; else fail "a failed launch kills the barrier-held child and leaves the job allocated (rc=$rc: $out)"; fi
tj run "$j7" -- bash -c 'exit 0' >/dev/null 2>&1
if [ "$(cat "$j7/exit" 2>/dev/null)" = 0 ]; then pass "a later run on the same directory succeeds"; else fail "a later run on the same directory succeeds"; fi
# a barrier that cannot be created is a failed launch like any other: the job
# stays allocated, says why, and keeps no launch lock to block the retry.
jg=$(newjob fifo); mkdir "$jg/go"
out=$(tj run "$jg" -- bash -c 'echo nope > fifo-ran.txt' 2>"$err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(meta "$jg" state)" = allocated ] && [ -n "$(meta "$jg" launch_error)" ] && [ ! -d "$jg/launch.lock" ] && [ ! -f "$repo/fifo-ran.txt" ]; then pass "a barrier that cannot be created leaves the job allocated and says why"; else fail "a barrier that cannot be created leaves the job allocated and says why (rc=$rc: $out, launch_error=$(meta "$jg" launch_error))"; fi
rmdir "$jg/go"; tj run "$jg" -- bash -c 'echo yes > fifo-ran.txt' >/dev/null 2>&1
if [ "$(cat "$jg/exit" 2>/dev/null)" = 0 ] && [ "$(cat "$repo/fifo-ran.txt" 2>/dev/null)" = yes ]; then pass "the job runs once the obstruction is cleared"; else fail "the job runs once the obstruction is cleared (exit=$(cat "$jg/exit" 2>/dev/null))"; fi
# an exit file that cannot be published (the command put a directory in its
# place) is reported, never faked: the code stays readable in meta.json.
jx=$(newjob exitdir)
tj run "$jx" -- bash -c 'mkdir "$TRACKED_JOB_DIR/exit"; exit 5' >/dev/null 2>&1
if [ "$(meta "$jx" state)" = exited ] && [ "$(meta "$jx" code)" = 5 ] && [ ! -f "$jx/exit" ] && grep -q 'exit file not written' "$jx/out.log"; then pass "an exit file that cannot be published is reported, not faked"; else fail "an exit file that cannot be published is reported, not faked (state=$(meta "$jx" state), code=$(meta "$jx" code), exit file=$([ -f "$jx/exit" ] && echo yes || echo no))"; fi
# a leader that exits while a backgrounded descendant is still in its group:
# the record says exited with the leader's code, and nothing of the job is
# left running behind it.
jb=$(newjob bgleaf)
tj run "$jb" -- bash -c 'sleep 30 & echo $! > bg.pid; exit 0' >/dev/null 2>&1
wait_file "$jb/exit"; bgpid=$(cat "$repo/bg.pid" 2>/dev/null)
if [ "$(cat "$jb/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$jb" state)" = exited ] && [ "$(meta "$jb" survivors)" = 0 ] && [ -n "$bgpid" ] && ! kill -0 "$bgpid" 2>/dev/null && ! kill -0 -- "-$(meta "$jb" pgid)" 2>/dev/null && grep -q 'outlived its leader' "$jb/out.log"; then pass "a group that outlives its leader is swept before the exit is published"; else fail "a group that outlives its leader is swept before the exit is published (exit=$(cat "$jb/exit" 2>/dev/null), state=$(meta "$jb" state), survivors=$(meta "$jb" survivors), descendant=$(kill -0 "${bgpid:-0}" 2>/dev/null && echo alive || echo gone), swept=$(grep -c 'outlived its leader' "$jb/out.log"))"; fi
# the same with a descendant that ignores TERM, so the sweep's KILL half runs;
# a one-second grace keeps the case to a couple of seconds.
jk=$(newjob bgkill)
TRACKED_JOB_GRACE_S=1 tj run "$jk" -- bash -c '(trap "" TERM; exec sleep 30) & echo $! > bg2.pid; exit 0' >/dev/null 2>&1
wait_file "$jk/exit"; bgpid2=$(cat "$repo/bg2.pid" 2>/dev/null)
if [ "$(cat "$jk/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$jk" state)" = exited ] && [ "$(meta "$jk" survivors)" = 0 ] && [ -n "$bgpid2" ] && ! kill -0 "$bgpid2" 2>/dev/null && ! kill -0 -- "-$(meta "$jk" pgid)" 2>/dev/null && grep -q 'outlived its leader' "$jk/out.log"; then pass "a descendant that ignores TERM is killed before the exit is published"; else fail "a descendant that ignores TERM is killed before the exit is published (exit=$(cat "$jk/exit" 2>/dev/null), state=$(meta "$jk" state), survivors=$(meta "$jk" survivors), descendant=$(kill -0 "${bgpid2:-0}" 2>/dev/null && echo alive || echo gone))"; fi
# the supervisor's own TERM: the group is swept, the result recorded, state stopped.
# Wait for the command itself: run_pid precedes the barrier, and a TERM there cancels the launch (exit 97).
j8=$(newjob trapped); ( tj run "$j8" -- bash -c ': > j8-started; sleep 60' >/dev/null 2>&1 ) &
if ! wait_file "$repo/j8-started"; then fail "a TERM to the supervisor sweeps the command and records the result (the command did not start within ${WAIT_CEILING_S}s: $(launch_why "$j8"))"
else
  kill -TERM "$(meta "$j8" run_pid)"; wait_file "$j8/exit"
  if [ "$(cat "$j8/exit" 2>/dev/null)" = 143 ] && [ "$(meta "$j8" state)" = stopped ] && ! kill -0 "$(meta "$j8" pid)" 2>/dev/null; then pass "a TERM to the supervisor sweeps the command and records the result"; else fail "a TERM to the supervisor sweeps the command and records the result (exit=$(cat "$j8/exit" 2>/dev/null), state=$(meta "$j8" state))"; fi
fi
# the launch window, pinned with the hold seam: the metadata is published and
# the command is still blocked on the barrier, which is where a stop has to be
# honoured — after it, an irreversible command has already run.
jh=$(newjob heldstop)
( HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-1" tj run "$jh" -- bash -c 'echo ran > held-ran.txt; sleep 30' >/dev/null 2>&1 ) &
if ! wait_meta "$jh" run_pid; then fail "a stop during the launch cancels the command before it runs (no run_pid within ${WAIT_CEILING_S}s: $(launch_why "$jh"))"
else
  kill -TERM "$(meta "$jh" run_pid)"
  wait_file "$jh/stop-request" || fail "precondition: the held supervisor's TERM trap wrote its stop-request before the barrier was released"
  touch "$TEST_ROOT/go-1"; wait_file "$jh/exit"
  if [ "$(cat "$jh/exit" 2>/dev/null)" = 143 ] && [ "$(meta "$jh" state)" = stopped ] && [ ! -f "$repo/held-ran.txt" ] && ! kill -0 "$(meta "$jh" pid)" 2>/dev/null && [ -e "$jh/stop-request" ]; then pass "a stop during the launch cancels the command before it runs"; else fail "a stop during the launch cancels the command before it runs (exit=$(cat "$jh/exit" 2>/dev/null), state=$(meta "$jh" state), ran=$([ -f "$repo/held-ran.txt" ] && echo yes || echo no))"; fi
fi
# the same window, reached by a file rather than a signal: a stop-request that
# already stands when the launch would release the command (Task 4's stop
# writes one, and so does the supervisor's deferring trap).
js=$(newjob heldreq)
( HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-3" tj run "$js" -- bash -c 'echo ran > req-ran.txt; sleep 30' >/dev/null 2>&1 ) &
if ! wait_meta "$js" run_pid; then fail "a stop-request standing at the barrier cancels the command (no run_pid within ${WAIT_CEILING_S}s: $(launch_why "$js"))"
else
  : > "$js/stop-request"; touch "$TEST_ROOT/go-3"; wait_file "$js/exit"
  if [ "$(cat "$js/exit" 2>/dev/null)" = 143 ] && [ "$(meta "$js" state)" = stopped ] && [ ! -f "$repo/req-ran.txt" ]; then pass "a stop-request standing at the barrier cancels the command"; else fail "a stop-request standing at the barrier cancels the command (exit=$(cat "$js/exit" 2>/dev/null), state=$(meta "$js" state), ran=$([ -f "$repo/req-ran.txt" ] && echo yes || echo no))"; fi
fi
# a stop-request the trap left behind during a launch that then failed must not
# cancel the retry on sight: the job goes back to allocated without the marker,
# and the next run reaches the command.
jr=$(newjob reqretry); : > "$jr/stop-request"
out=$(HYPERPOWERS_TEST_FAIL_META=1 tj run "$jr" -- bash -c 'echo ran > retry-ran.txt'); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(meta "$jr" state)" = allocated ] && [ ! -e "$jr/stop-request" ] && [ ! -d "$jr/launch.lock" ]; then pass "an aborted launch takes the stop-request with it"; else fail "an aborted launch takes the stop-request with it (rc=$rc: $out, state=$(meta "$jr" state), marker=$([ -e "$jr/stop-request" ] && echo yes || echo no), lock=$([ -d "$jr/launch.lock" ] && echo yes || echo no))"; fi
tj run "$jr" -- bash -c 'echo ran > retry-ran.txt' >/dev/null 2>&1
if [ "$(cat "$jr/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$jr" state)" = exited ] && [ "$(cat "$repo/retry-ran.txt" 2>/dev/null)" = ran ]; then pass "the retry after an aborted launch runs the command"; else fail "the retry after an aborted launch runs the command (exit=$(cat "$jr/exit" 2>/dev/null), state=$(meta "$jr" state), ran=$([ -f "$repo/retry-ran.txt" ] && echo yes || echo no))"; fi
# a marker that is already standing when a launch takes its lock cannot have
# come from this launch: the job was allocated, where there is no supervisor to
# stop. It must not cancel the command.
jsr=$(newjob stalereq); : > "$jsr/stop-request"
tj run "$jsr" -- bash -c 'echo ran > stale-ran.txt' >/dev/null 2>&1; rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$jsr/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$jsr" state)" = exited ] && [ "$(cat "$repo/stale-ran.txt" 2>/dev/null)" = ran ]; then pass "a stale stop-request does not cancel the launch that finds it"; else fail "a stale stop-request does not cancel the launch that finds it (rc=$rc, exit=$(cat "$jsr/exit" 2>/dev/null), state=$(meta "$jsr" state), ran=$([ -f "$repo/stale-ran.txt" ] && echo yes || echo no))"; fi
jh2=$(newjob heldgo); held=0
( HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-2" tj run "$jh2" -- bash -c 'echo released > held-go.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jh2" run_pid; then fail "a launch held at the barrier runs as usual once it is released (no run_pid within ${WAIT_CEILING_S}s: $(launch_why "$jh2"))"
else
  sleep 1; [ -f "$repo/held-go.txt" ] || held=1
  touch "$TEST_ROOT/go-2"; wait_file "$jh2/exit"
  if [ "$held" -eq 1 ] && [ "$(cat "$jh2/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$jh2" state)" = exited ] && [ "$(cat "$repo/held-go.txt" 2>/dev/null)" = released ]; then pass "a launch held at the barrier runs as usual once it is released"; else fail "a launch held at the barrier runs as usual once it is released (held=$held, exit=$(cat "$jh2/exit" 2>/dev/null), state=$(meta "$jh2" state))"; fi
fi
tj_suite_status
