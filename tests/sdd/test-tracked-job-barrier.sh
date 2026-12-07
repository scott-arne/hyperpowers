#!/usr/bin/env bash
# tracked-job: run: the launch barrier, the stop windows around it, a command's own 97, the
# finish window and path trust.
# Shared setup and helpers: tracked-job/lib.sh. Runs alone, or beside the
# other tracked-job suites under tests/run-quick.sh.
# shellcheck source=tests/sdd/tracked-job/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/tracked-job/lib.sh"
# A finished job with a code of its own, for the path-trust cases below.
j4=$(newjob failing); tj run "$j4" -- bash -c 'exit 3' >/dev/null 2>&1
echo "=== tracked-job run: the launch barrier ==="
# The launch barrier: the supervisor releases the command through a FIFO the
# child must open first. An env shim on the supervisor's PATH stands in for a
# slow process start (the child is `exec env TRACKED_JOB_DIR=... bash -c ...`).
# Its cancel mode delays the real child rather than imitating it: it takes the
# barrier, waits until the supervisor has left the barrier loop and the job's
# stop-request exists, then puts a readable go file back and execs the real
# `bash -c`, whose own pre-exec test finds the request, writes the cancelled
# acknowledgement and exits 97.
envshim="$TEST_ROOT/envshim"; mkdir -p "$envshim"
printf '%s\n' \
  '#!/usr/bin/env bash' \
  'case "$1" in' \
  '  TRACKED_JOB_DIR=*)' \
  '    case "${TJ_TEST_ENV_MODE:-}" in' \
  '      late) /bin/sleep 7 ;;' \
  '      die) [ -z "${TJ_TEST_CHILD_DIED:-}" ] || : > "$TJ_TEST_CHILD_DIED"; exit 1 ;;' \
  '      hang) /bin/sleep 120 ;;' \
  '      cancel)' \
  '        d=${1#TRACKED_JOB_DIR=}' \
  '        exec 3< "$d/go"; read -r _ <&3; : > "$TJ_TEST_CHILD_READ"' \
  '        end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && { [ -e "$d/go" ] || [ ! -e "$d/stop-request" ]; }; do /bin/sleep 0.1; done' \
  '        exec 3<&-; printf '\''go\n'\'' > "$d/go" ;;' \
  '    esac ;;' \
  'esac' \
  'exec /usr/bin/env "$@"' > "$envshim/env"
chmod +x "$envshim/env"
jl=$(newjob late-barrier); out=""
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=late tj run "$jl" -- bash -c 'echo ran > late-ran.txt' >/dev/null 2>&1 ) &
if wait_launched "$jl" && wait_file "$repo/late-ran.txt" && out=$(tj wait "$jl" --max-ms 120000) && [ "$out" = "status=exited code=0" ]; then pass "a child that opens the barrier late is still launched and its command runs"; else fail "a child that opens the barrier late is still launched and its command runs ($(launch_why "$jl"), wait: ${out:-none})"; fi
# Each rc file is renamed into place, so its appearance means its value is there.
jd=$(newjob dead-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=die tj run "$jd" -- bash -c 'echo ran > dead-ran.txt' > "$TEST_ROOT/jd.out" 2>&1; echo $? > "$TEST_ROOT/jd.rc.tmp"; mv "$TEST_ROOT/jd.rc.tmp" "$TEST_ROOT/jd.rc" ) &
wait_file "$TEST_ROOT/jd.rc"
if [ "$(cat "$TEST_ROOT/jd.rc")" = 2 ] && [ "$(meta "$jd" state)" = allocated ] && case "$(meta "$jd" launch_error)" in "barrier not taken"*) true ;; *) false ;; esac && [ ! -e "$repo/dead-ran.txt" ]; then pass "a child that dies before the barrier aborts the launch and the command never runs"; else fail "a child that dies before the barrier aborts the launch and the command never runs (rc=$(cat "$TEST_ROOT/jd.rc"), $(launch_why "$jd"))"; fi
jw=$(newjob hung-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=hang TRACKED_JOB_BARRIER_S=2 tj run "$jw" -- bash -c 'echo ran > hung-ran.txt' > "$TEST_ROOT/jw.out" 2>&1; echo $? > "$TEST_ROOT/jw.rc.tmp"; mv "$TEST_ROOT/jw.rc.tmp" "$TEST_ROOT/jw.rc" ) &
wait_file "$TEST_ROOT/jw.rc"
if [ "$(cat "$TEST_ROOT/jw.rc")" = 2 ] && [ "$(meta "$jw" state)" = allocated ] && case "$(meta "$jw" launch_error)" in "barrier not taken"*) true ;; *) false ;; esac && [ ! -e "$repo/hung-ran.txt" ]; then pass "a live child that never opens the barrier is aborted at the barrier bound and its command never runs"; else fail "a live child that never opens the barrier is aborted at the barrier bound and its command never runs (rc=$(cat "$TEST_ROOT/jw.rc"), $(launch_why "$jw"))"; fi
# A stop during the barrier wait has to land past the cancellation check that
# precedes it, or it exercises the pre-barrier path instead. The hold seam
# keeps the launch before that check, and a sleep shim on the supervisor's
# PATH releases it: the suite asks for the release with a file, and a sleep
# of the hold loop makes it. That loop therefore takes no sleep after the
# release, and the first sleep that finds it made is the barrier loop's first
# poll. That sleep marks the barrier wait, and the stop is issued only once
# the mark exists. The marking sleep then holds the supervisor until the
# job's stop-request exists. The loop tests for a stop before its bounds, and
# the writer is still blocked with no reader, so its next pass cancels in the
# loop however long the stop took: neither the barrier bound nor the grace
# after the child's death can run out first. Every other sleep passes through.
sleepshim="$TEST_ROOT/barrier-sleepshim"; mkdir -p "$sleepshim"
printf '%s\n' \
  '#!/usr/bin/env bash' \
  'if [ ! -e "$TJ_TEST_HOLD_GO" ]; then' \
  '  [ ! -e "$TJ_TEST_RELEASE" ] || : > "$TJ_TEST_HOLD_GO"' \
  'elif [ ! -e "$TJ_TEST_AT_BARRIER" ]; then' \
  '  : > "$TJ_TEST_AT_BARRIER"' \
  '  end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && [ ! -e "$TJ_TEST_STOP_FILE" ]; do /bin/sleep 0.1; done' \
  'fi' \
  'exec /bin/sleep "$@"' > "$sleepshim/sleep"
chmod +x "$sleepshim/sleep"
jxb=$(newjob stop-at-barrier)
( PATH="$sleepshim:$envshim:$PATH" TJ_TEST_ENV_MODE=hang TRACKED_JOB_BARRIER_S=30 TJ_TEST_RELEASE="$TEST_ROOT/release-x" TJ_TEST_HOLD_GO="$TEST_ROOT/go-x" TJ_TEST_AT_BARRIER="$TEST_ROOT/at-barrier-x" TJ_TEST_STOP_FILE="$jxb/stop-request" HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-x" tj run "$jxb" -- bash -c 'echo ran > stopx-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jxb" run_pid; then fail "a stop while the child is still starting cancels the launch, and the job ends stopped (no run_pid: $(launch_why "$jxb"))"
else
  touch "$TEST_ROOT/release-x"
  if ! wait_file "$TEST_ROOT/at-barrier-x"; then fail "a stop while the child is still starting cancels the launch, and the job ends stopped (the supervisor never reached the barrier wait: $(launch_why "$jxb"))"
  else
    out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jxb"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jxb" state)" = stopped ] && [ ! -e "$repo/stopx-ran.txt" ]; then pass "a stop while the child is still starting cancels the launch, and the job ends stopped"; else fail "a stop while the child is still starting cancels the launch, and the job ends stopped (rc=$rc: $out, $(launch_why "$jxb"), ran=$([ -e "$repo/stopx-ran.txt" ] && echo yes || echo no))"; fi
  fi
fi
# The same shims cover a stop that arrives after the child has died with the
# writer still out: the child dies before the hold is released, so the barrier
# wait finds it dead and is in its grace (or, unreaped, in its first pass).
jy=$(newjob stop-after-death)
( PATH="$sleepshim:$envshim:$PATH" TJ_TEST_ENV_MODE=die TJ_TEST_CHILD_DIED="$TEST_ROOT/died-y" TJ_TEST_RELEASE="$TEST_ROOT/release-y" TJ_TEST_HOLD_GO="$TEST_ROOT/go-y" TJ_TEST_AT_BARRIER="$TEST_ROOT/at-barrier-y" TJ_TEST_STOP_FILE="$jy/stop-request" HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-y" tj run "$jy" -- bash -c 'echo ran > stopy-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jy" run_pid || ! wait_file "$TEST_ROOT/died-y"; then fail "a stop after the child died at the barrier ends the job stopped and the command never runs (the launch did not reach the hold with a dead child: $(launch_why "$jy"))"
else
  touch "$TEST_ROOT/release-y"
  if ! wait_file "$TEST_ROOT/at-barrier-y"; then fail "a stop after the child died at the barrier ends the job stopped and the command never runs (the supervisor never reached the barrier wait: $(launch_why "$jy"))"
  else
    out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jy"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jy" state)" = stopped ] && [ ! -e "$repo/stopy-ran.txt" ]; then pass "a stop after the child died at the barrier ends the job stopped and the command never runs"; else fail "a stop after the child died at the barrier ends the job stopped and the command never runs (rc=$rc: $out, $(launch_why "$jy"), ran=$([ -e "$repo/stopy-ran.txt" ] && echo yes || echo no))"; fi
  fi
fi
# A stop that lands after the barrier loop's last test reaches the command
# first: its own test before exec finds the stop-request and exits 97, and the
# command never runs. When that exit comes before the supervision loop's first
# look, the supervisor has swept nothing, so it has to read the 97 and the
# pre-exec test's acknowledgement as the stop they are. The cancel shim takes
# the barrier and waits for the request; the post-barrier hold keeps the
# supervisor out of the supervision loop until the command has gone and been
# reaped.
jz=$(newjob stop-after-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=cancel TJ_TEST_CHILD_READ="$TEST_ROOT/read-z" HYPERPOWERS_TEST_HOLD_AFTER_BARRIER="$TEST_ROOT/release-z" tj run "$jz" -- bash -c 'echo ran > stopz-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jz" run_pid || ! wait_file "$TEST_ROOT/read-z"; then fail "a stop the command catches after the barrier ends the job stopped and the command never runs (the shim never took the barrier: $(launch_why "$jz"))"
else
  # The supervisor removes the barrier FIFO just before the post-barrier hold,
  # so the FIFO's absence means it has left the barrier loop.
  end=$((SECONDS + WAIT_CEILING_S)); while [ -e "$jz/go" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done
  [ ! -e "$jz/go" ] || fail "precondition: the supervisor left the barrier loop before the stop"
  ( TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jz" > "$TEST_ROOT/jz.out" 2>&1; echo $? > "$TEST_ROOT/jz.rc.tmp"; mv "$TEST_ROOT/jz.rc.tmp" "$TEST_ROOT/jz.rc" ) &
  wait_gone "$(meta "$jz" pid)" || fail "precondition: the command exited on the stop-request while the supervisor was held"
  [ ! -e "$jz/exit" ] || fail "precondition: the supervisor was still held when the command had gone"
  touch "$TEST_ROOT/release-z"; wait_file "$TEST_ROOT/jz.rc"
  out=$(cat "$TEST_ROOT/jz.out" 2>/dev/null); rc=$(cat "$TEST_ROOT/jz.rc" 2>/dev/null)
  if [ "$rc" = 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jz" state)" = stopped ] && [ "$(cat "$jz/exit" 2>/dev/null)" = 97 ] && [ "$(grep -c "^job s1 .*: stop-after-barrier stopped jobdir=$jz\$" "$ws/progress.md")" = 1 ] && [ ! -e "$repo/stopz-ran.txt" ]; then pass "a stop the command catches after the barrier ends the job stopped and the command never runs"; else fail "a stop the command catches after the barrier ends the job stopped and the command never runs (rc=$rc: $out, $(launch_why "$jz"), exit=$(cat "$jz/exit" 2>/dev/null), ledger=$(grep -c "jobdir=$jz\$" "$ws/progress.md"), ran=$([ -e "$repo/stopz-ran.txt" ] && echo yes || echo no))"; fi
fi
# A command's own 97 is not a cancellation even when a stop-request lands after
# the supervision loop's last look: only the pre-exec test's acknowledgement
# marks a cancellation. No env shim here, so the real command runs and exits 97
# by itself while the post-barrier hold keeps the supervisor out of the loop.
j97s=$(newjob own-97-late-stop)
( HYPERPOWERS_TEST_HOLD_AFTER_BARRIER="$TEST_ROOT/release-97s" tj run "$j97s" -- bash -c 'exit 97' >/dev/null 2>&1 ) &
if ! wait_meta "$j97s" run_pid; then fail "a command's own 97 stays an exit when a stop-request lands after the supervisor's last look (no run_pid: $(launch_why "$j97s"))"
else
  wait_gone "$(meta "$j97s" pid)" || fail "precondition: the command exited on its own while the supervisor was held"
  [ ! -e "$j97s/exit" ] || fail "precondition: the supervisor was still held when the command had gone"
  # The request must land after the barrier loop's last pass, which removes the
  # FIFO on leaving, or the loop could cancel the launch before the hold.
  end=$((SECONDS + WAIT_CEILING_S)); while [ -e "$j97s/go" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done
  [ ! -e "$j97s/go" ] || fail "precondition: the supervisor left the barrier loop before the stop"
  : > "$j97s/stop-request"
  touch "$TEST_ROOT/release-97s"
  out=$(tj wait "$j97s" --max-ms 120000)
  if [ "$out" = "status=exited code=97" ] && [ "$(meta "$j97s" state)" = exited ] && [ ! -e "$j97s/cancelled" ] && [ "$(grep -c "^job s1 .*: own-97-late-stop exited code=97 jobdir=$j97s\$" "$ws/progress.md")" = 1 ]; then pass "a command's own 97 stays an exit when a stop-request lands after the supervisor's last look"; else fail "a command's own 97 stays an exit when a stop-request lands after the supervisor's last look ($out, state=$(meta "$j97s" state), cancelled=$([ -e "$j97s/cancelled" ] && echo yes || echo no), ledger=$(grep -c "jobdir=$j97s\$" "$ws/progress.md"))"; fi
fi
# Exit 97 alone is not a stop: with no stop-request, a command's own 97 is
# recorded as the exit it is.
j97=$(newjob own-97)
tj run "$j97" -- bash -c 'exit 97' >/dev/null 2>&1
out=$(tj wait "$j97" --max-ms 120000); rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "status=exited code=97" ] && [ "$(meta "$j97" state)" = exited ] && [ "$(grep -c "^job s1 .*: own-97 exited code=97 jobdir=$j97\$" "$ws/progress.md")" = 1 ]; then pass "a command that exits 97 with no stop requested is recorded as an exit, not a stop"; else fail "a command that exits 97 with no stop requested is recorded as an exit, not a stop (rc=$rc: $out, state=$(meta "$j97" state))"; fi
# A command that writes its own cancelled acknowledgement and exits 97 is
# recorded as a stop: the job directory is the command's to write (tracked-job
# documents this above its reclassification).
jc=$(newjob own-cancelled)
tj run "$jc" -- bash -c ': > "$TRACKED_JOB_DIR/cancelled"; exit 97' >/dev/null 2>&1
out=$(tj wait "$jc" --max-ms 120000); rc=$?
if [ "$(meta "$jc" state)" = stopped ] && [ "$(cat "$jc/exit")" = 97 ] && [ "$(grep -c "^job s1 .*: own-cancelled stopped jobdir=$jc\$" "$ws/progress.md")" = 1 ]; then pass "a command that writes its own cancelled acknowledgement and exits 97 is recorded as a stop"; else fail "a command that writes its own cancelled acknowledgement and exits 97 is recorded as a stop (rc=$rc: $out, state=$(meta "$jc" state), exit=$(cat "$jc/exit" 2>/dev/null), ledger=$(grep -c "^job s1 .*: own-cancelled stopped jobdir=$jc\$" "$ws/progress.md"))"; fi
# the finish window: the command is already gone, so a signal must not cost the
# record. The workspace lock is held while the supervisor tries to write it.
# The supervisor's first look at that lock is hp_lock_stale's find on it,
# made only after the command has ended and the finish has set its signals
# to ignore; a find shim on the supervisor's PATH notes that call, and the
# TERM goes then rather than after a fixed sleep the launch may outlast.
jf=$(newjob finishwin)
find_shim="$TEST_ROOT/find-shim"; mkdir -p "$find_shim"
printf '#!/usr/bin/env bash\n[ "$1" != "%s" ] || : > "%s"\nexec %s "$@"\n' "$lockdir" "$TEST_ROOT/finish-at-lock" "$(command -v find)" > "$find_shim/find"; chmod +x "$find_shim/find"
mkdir -p "$lockdir"; printf 'pid=1\n' > "$lockdir/owner"
( PATH="$find_shim:$PATH" HYPERPOWERS_LOCK_WAIT_STEPS=2 tj run "$jf" -- bash -c 'exit 7' >/dev/null 2>&1 ) &
if ! wait_file "$TEST_ROOT/finish-at-lock"; then fail "a TERM during a lock-held finish does not cost the record (the finish did not reach the lock within ${WAIT_CEILING_S}s: $(launch_why "$jf"))"; rm -rf "$lockdir"
else
  # The sleep stays: the TERM is ignored, so no state follows it to poll, and the
  # sleep holds the lock across the window under test.
  kill -TERM "$(meta "$jf" run_pid)" 2>/dev/null; sleep 1; rm -rf "$lockdir"; wait_file "$jf/exit"
  if [ "$(cat "$jf/exit" 2>/dev/null)" = 7 ] && [ "$(meta "$jf" state)" = exited ]; then pass "a TERM during a lock-held finish does not cost the record"; else fail "a TERM during a lock-held finish does not cost the record (exit=$(cat "$jf/exit" 2>/dev/null), state=$(meta "$jf" state))"; fi
fi
# path trust: a directory outside the workspace, and a symlinked job directory, are refused.
mkdir -p "$TEST_ROOT/outside"; cp "$j4/meta.json" "$TEST_ROOT/outside/"
out=$(tj run "$TEST_ROOT/outside" -- bash -c 'exit 0'); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "run refuses a job directory outside the workspace"; else fail "run refuses a job directory outside the workspace (rc=$rc: $out)"; fi
ln -s "$j4" "$ws/jobs/link-x-0000"
out=$(tj run "$ws/jobs/link-x-0000" -- bash -c 'exit 0'); rc=$?; rm -f "$ws/jobs/link-x-0000"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "run refuses a symlinked job directory"; else fail "run refuses a symlinked job directory (rc=$rc: $out)"; fi
# a job directory under the retired state/ root, consistent in every other respect, is refused.
jst=$(newjob statedir); sws="$XDG_CACHE_HOME/hyperpowers/state/$( . "$LIB"; hp_key "$repo" )/plans/$(basename "$ws")"
mkdir -p "$sws/jobs"; cp "$ws/progress.md" "$sws/progress.md"; mv "$jst" "$sws/jobs/"; jst="$sws/jobs/$(basename "$jst")"
node -e 'const fs=require("fs"),p=process.argv[1]+"/meta.json",m=JSON.parse(fs.readFileSync(p,"utf8"));m.ledger=process.argv[2];fs.writeFileSync(p,JSON.stringify(m))' "$jst" "$sws/progress.md"
out=$(tj run "$jst" -- bash -c 'exit 0'); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(meta "$jst" state)" = allocated ]; then pass "run refuses a job directory under the retired state/ root"; else fail "run refuses a job directory under the retired state/ root (rc=$rc: $out)"; fi
# a legitimate job directory whose metadata names another repository: refused before any lock or write.
repo2="$TEST_ROOT/repo2"; git init -q -b main "$repo2"
j4b=$(newjob forged)
node -e 'const fs=require("fs"),p=process.argv[1]+"/meta.json",m=JSON.parse(fs.readFileSync(p,"utf8"));m.plan_dir=process.argv[2];fs.writeFileSync(p,JSON.stringify(m))' "$j4b" "$repo2"
out=$(tj run "$j4b" -- bash -c 'exit 0'); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(meta "$j4b" state)" = allocated ] && [ ! -e "$j4b/exit" ]; then pass "run refuses a job whose metadata names another repository"; else fail "run refuses a job whose metadata names another repository (rc=$rc: $out)"; fi
tj_suite_status
