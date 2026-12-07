#!/usr/bin/env bash
# tracked-job: stop on a live job, a finished one, a raced one and under a held lock.
# Shared setup and helpers: tracked-job/lib.sh. Runs alone, or beside the
# other tracked-job suites under tests/run-quick.sh.
# shellcheck source=tests/sdd/tracked-job/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/tracked-job/lib.sh"
# A finished job, for the not-running case. It is waited on, so its terminal
# line is already in the ledger and stop takes the already-recorded path (j28
# below covers the unwaited one).
j4=$(newjob failing); tj run "$j4" -- bash -c 'exit 3' >/dev/null 2>&1
tj wait "$j4" --max-ms 1000 >/dev/null

echo "=== tracked-job stop ==="
# The grace that matters here is the supervisor's (its sweep waits GRACE
# before the KILL), so it goes to run; given to stop alone, it left the
# supervisor on its default 5 s. stop returns 0 only after it has seen the job
# end within TRACKED_JOB_STOP_WAIT_S, so rc 0 proves the stop did not hang; a
# wall-clock bound here failed at load 20 (15.4 s) and the default 10-poll
# window gave stop-timeout there too.
j13=$(newjob stubborn); ( TRACKED_JOB_GRACE_S=1 tj run "$j13" -- bash -c 'trap "" TERM; sleep 60' >/dev/null 2>&1 ) &
if ! wait_launched "$j13"; then fail "stop ends a TERM-resistant command through the supervisor, records 137 and the line once (the launch did not open: $(launch_why "$j13"))"
else
  t0=$(date +%s); out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$j13"); rc=$?; t1=$(date +%s)
  if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ "$(cat "$j13/exit" 2>/dev/null)" = 137 ] && [ "$(meta "$j13" state)" = stopped ] && [ "$(grep -c "^job s1 .*: stubborn stopped jobdir=$j13\$" "$ws/progress.md")" = 1 ]; then pass "stop ends a TERM-resistant command through the supervisor, records 137 and the line once"; else fail "stop ends a TERM-resistant command through the supervisor (rc=$rc: $out, exit=$(cat "$j13/exit" 2>/dev/null), state=$(meta "$j13" state), elapsed=$((t1 - t0))s, ledger lines=$(grep -c "^job s1 .*: stubborn stopped jobdir=$j13\$" "$ws/progress.md"))"; fi
fi
j14=$(newjob parent); ( tj run "$j14" -- bash -c 'sleep 300 & echo $! > child.pid; wait' >/dev/null 2>&1 ) &
if ! wait_launched "$j14"; then fail "stop ends the command's children with it (the launch did not open: $(launch_why "$j14"))"
else
  wait_file "$repo/child.pid"; childpid=$(cat "$repo/child.pid" 2>/dev/null)
  out=$(TRACKED_JOB_GRACE_S=1 TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$j14"); rc=$?; [ "$rc" -ne 0 ] || wait_gone "$childpid"
  if [ "$rc" -eq 0 ] && [ -n "$childpid" ] && ! kill -0 "$childpid" 2>/dev/null; then pass "stop ends the command's children with it"; else fail "stop ends the command's children with it (rc=$rc: $out, child=$childpid)"; fi
fi
# the leader exits on TERM while a descendant ignores it: KILL still reaches the group.
j19=$(newjob orphaning); ( TRACKED_JOB_GRACE_S=1 tj run "$j19" -- bash -c '(trap "" TERM; exec sleep 300) & echo $! > inner.pid; trap "exit 0" TERM; wait' >/dev/null 2>&1 ) &
if ! wait_launched "$j19"; then fail "stop ends a TERM-ignoring descendant after its leader exits on TERM (the launch did not open: $(launch_why "$j19"))"
else
  wait_file "$repo/inner.pid"; inner=$(cat "$repo/inner.pid" 2>/dev/null)
  out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$j19"); rc=$?; [ "$rc" -ne 0 ] || wait_gone "$inner"
  if [ "$rc" -eq 0 ] && [ -n "$inner" ] && ! kill -0 "$inner" 2>/dev/null && [ "$(meta "$j19" state)" = stopped ]; then pass "stop ends a TERM-ignoring descendant after its leader exits on TERM"; else fail "stop ends a TERM-ignoring descendant after its leader exits on TERM (rc=$rc: $out, inner=$inner)"; fi
fi
out=$(tj stop "$j4"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=not-running" ]; then pass "stop on a finished job is not-running"; else fail "stop on a finished job is not-running (rc=$rc: $out)"; fi
# run writes no terminal line — wait and stop do — so a job nobody waited on
# still owes one when stop reads it, and the once-key keeps a repeat silent.
j28=$(newjob unwaited); tj run "$j28" -- bash -c 'exit 4' >/dev/null 2>&1
out=$(tj stop "$j28"); rc=$?
out2=$(tj stop "$j28"); rc2=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=not-running" ] && [ "$rc2" -eq 0 ] && [ "$out2" = "status=not-running" ] && [ "$(grep -c "^job s1 .*: unwaited exited code=4 jobdir=$j28\$" "$ws/progress.md")" = 1 ]; then pass "stop on a job that exited unwaited records the terminal line once"; else fail "stop on a job that exited unwaited records the terminal line once (rc=$rc: $out, rc2=$rc2: $out2, lines=$(grep -c "unwaited exited" "$ws/progress.md"))"; fi
# a line that does not land leaves the job unrecorded, so nothing may be
# claimed for it: stop is busy, and the next stop writes the line once and
# whole.
j29=$(newjob faulted); tj run "$j29" -- bash -c 'exit 0' >/dev/null 2>&1
out=$(HYPERPOWERS_TEST_FAIL_APPEND=1 tj stop "$j29"); rc=$?
mid=$(grep -c "^job s1 .*: faulted exited code=0 jobdir=$j29\$" "$ws/progress.md")
out2=$(tj stop "$j29"); rc2=$?
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && [ "$mid" = 0 ] && [ "$rc2" -eq 0 ] && [ "$out2" = "status=not-running" ] && [ "$(grep -c "^job s1 .*: faulted exited code=0 jobdir=$j29\$" "$ws/progress.md")" = 1 ]; then pass "a terminal line that fails to land is busy, and the next stop writes it once"; else fail "a terminal line that fails to land is busy, and the next stop writes it once (rc=$rc: $out, after the fault=$mid, rc2=$rc2: $out2, lines=$(grep -c "^job s1 .*: faulted exited code=0 jobdir=$j29\$" "$ws/progress.md"))"; fi
# concurrent wait and stop on a lost job: whichever writes first wins, the job never ends lost with survivors, no outcome line repeats.
j20=$(newjob raced); ( tj run "$j20" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
if ! wait_launched "$j20"; then fail "concurrent wait and stop on a lost job never leave it lost and never repeat a line (the launch did not open: $(launch_why "$j20"))"
else
  kill_supervisor "$j20"
  ( tj wait "$j20" --max-ms 8000 > "$TEST_ROOT/raced-wait.out" 2>&1 ) & rw=$!
  ( TRACKED_JOB_GRACE_S=1 tj stop "$j20" > "$TEST_ROOT/raced-stop.out" 2>&1 ) & rs=$!
  wait "$rw" "$rs"
  final=$(meta "$j20" state)
  # The timestamp carries colons, so the outcome is cut by field, not to the
  # first colon: a dedup that leaves the timestamp in finds no duplicate ever.
  dups=$(grep -F "jobdir=$j20" "$ws/progress.md" | sed -E 's/ ?jobdir=.*//; s/^job [^ ]+ [^ ]+: raced ?//' | sort | uniq -d | grep -c .)
  if { [ "$final" = stopped ] || [ "$final" = lost-unswept ]; } && [ "$dups" = 0 ]; then pass "concurrent wait and stop on a lost job never leave it lost and never repeat a line"; else fail "concurrent wait and stop on a lost job never leave it lost and never repeat a line (final=$final dups=$dups; wait: $(cat "$TEST_ROOT/raced-wait.out"); stop: $(cat "$TEST_ROOT/raced-stop.out"))"; fi
  kill -KILL -- "-$(meta "$j20" pgid)" 2>/dev/null
fi
# a held workspace lock: no terminal record is written and no success is claimed; the record repairs once the lock is free.
j22=$(newjob locked); j23=$(newjob lockedexit); j25=$(newjob lockedstop)
( tj run "$j22" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
if ! wait_launched "$j22"; then
  fail "stop under a held lock is busy and records nothing (the launch did not open: $(launch_why "$j22"))"
  fail "wait under a held lock reads running at its bound and records nothing (the launch did not open: $(launch_why "$j22"))"
  fail "a supervisor that cannot take the lock still writes exit and says so in out.log (the launch did not open: $(launch_why "$j22"))"
  fail "wait repairs the state from the exit file once the lock is free (the launch did not open: $(launch_why "$j22"))"
  fail "stop on the lost job proceeds once the lock is free (the launch did not open: $(launch_why "$j22"))"
  fail "stop repairs a job that concluded under the lock instead of calling it lost (the launch did not open: $(launch_why "$j22"))"
else
  kill_supervisor "$j22"
  mkdir -p "$lockdir"; printf 'pid=1\n' > "$lockdir/owner"
  out=$(HYPERPOWERS_LOCK_WAIT_STEPS=2 tj stop "$j22"); rc=$?
  if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && [ "$(meta "$j22" state)" = running ]; then pass "stop under a held lock is busy and records nothing"; else fail "stop under a held lock is busy and records nothing (rc=$rc: $out, state=$(meta "$j22" state))"; fi
  out=$(HYPERPOWERS_LOCK_WAIT_STEPS=2 tj wait "$j22" --max-ms 3000); rc=$?
  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ] && [ "$(meta "$j22" state)" = running ]; then pass "wait under a held lock reads running at its bound and records nothing"; else fail "wait under a held lock reads running at its bound and records nothing (rc=$rc: $out, state=$(meta "$j22" state))"; fi
  # Two jobs in the same shape, so that wait's repair and stop's are both
  # tried against a job that concluded with its state left behind.
  ( HYPERPOWERS_LOCK_WAIT_STEPS=2 tj run "$j23" -- bash -c 'exit 0' >/dev/null 2>&1 ) &
  ( HYPERPOWERS_LOCK_WAIT_STEPS=2 tj run "$j25" -- bash -c 'exit 0' >/dev/null 2>&1 ) &
  # The supervisor retries the record five times a second apart before it
  # gives up and publishes the exit anyway.
  wait_file "$j23/exit"; wait_file "$j25/exit"
  if [ "$(cat "$j23/exit" 2>/dev/null)" = 0 ] && [ "$(meta "$j23" state)" = running ] && grep -q 'terminal state exited not recorded' "$j23/out.log"; then pass "a supervisor that cannot take the lock still writes exit and says so in out.log"; else fail "a supervisor that cannot take the lock still writes exit and says so in out.log (exit=$(cat "$j23/exit" 2>/dev/null), state=$(meta "$j23" state))"; fi
  rm -rf "$lockdir"
  out=$(tj wait "$j23" --max-ms 1000); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "status=exited code=0" ] && [ "$(meta "$j23" state)" = exited ]; then pass "wait repairs the state from the exit file once the lock is free"; else fail "wait repairs the state from the exit file once the lock is free (rc=$rc: $out, state=$(meta "$j23" state))"; fi
  # the same repair from stop: a job that exited while the lock was held is
  # finished, not lost, and its ledger line says so.
  out=$(tj stop "$j25"); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "status=not-running" ] && [ "$(meta "$j25" state)" = exited ] && [ "$(grep -c "^job s1 .*: lockedstop exited code=0 jobdir=$j25\$" "$ws/progress.md")" = 1 ] && [ "$(grep -c "lockedstop lost jobdir=$j25\$" "$ws/progress.md")" = 0 ]; then pass "stop repairs a job that concluded under the lock instead of calling it lost"; else fail "stop repairs a job that concluded under the lock instead of calling it lost (rc=$rc: $out, state=$(meta "$j25" state))"; fi
  out=$(TRACKED_JOB_GRACE_S=1 tj stop "$j22"); rc=$?
  case "$rc" in 0|7) pass "stop on the lost job proceeds once the lock is free" ;; *) fail "stop on the lost job proceeds once the lock is free (rc=$rc: $out)" ;; esac
  kill -KILL -- "-$(meta "$j22" pgid)" 2>/dev/null
fi
# a stale leader whose group has no fenced member: not-running (ps only).
if [ "$HAVE_PS" -eq 1 ]; then
  # The command ends once the suite releases it after killing the supervisor,
  # and stop runs once the whole group is gone.
  j16=$(newjob stale); ( tj run "$j16" -- bash -c "$release_wait" "$TEST_ROOT/stale.release" >/dev/null 2>&1 ) &
  if ! wait_launched "$j16"; then fail "a lost job whose group is already gone is not-running (the launch did not open: $(launch_why "$j16"))"
  else
    pg16=$(meta "$j16" pgid); kill_supervisor "$j16"; : > "$TEST_ROOT/stale.release"
    end=$((SECONDS + WAIT_CEILING_S)); while kill -0 -- "-$pg16" 2>/dev/null && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done
    out=$(tj stop "$j16"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "status=not-running" ] && [ "$(meta "$j16" state)" = stopped ]; then pass "a lost job whose group is already gone is not-running"; else fail "a lost job whose group is already gone is not-running (rc=$rc: $out)"; fi
  fi
else
  skip "a lost job whose group is already gone is not-running (ps unavailable)"
fi
tj_suite_status
