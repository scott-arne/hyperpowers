#!/usr/bin/env bash
# Behavior tests for tracked-job (stop guard, 2026-10-23). No pipefail: a
# producer's SIGPIPE under grep -q would read as a failure. Cases that need
# process identity run only where ps works (deviation 2) and print [SKIP]
# otherwise; the controller runs the suite once unsandboxed per task.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TJ="$REPO_ROOT/skills/subagent-driven-development/scripts/tracked-job"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
failures=0; skips=0
TEST_ROOT=$(mktemp -d) || exit 2
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] && rm -rf "$TEST_ROOT"; }
trap cleanup EXIT
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }
skip() { echo "  [SKIP] $1"; skips=$((skips + 1)); }
HAVE_PS=0; ps -o pid= -p $$ >/dev/null 2>&1 && HAVE_PS=1

repo="$TEST_ROOT/repo"; git init -q -b main "$repo"
git -C "$repo" config user.name t; git -C "$repo" config user.email t@example.com
mkdir -p "$repo/docs"; printf '# Plan\n\n### Task 1: one\n' > "$repo/docs/plan.md"
git -C "$repo" add docs/plan.md; git -C "$repo" commit -q -m plan
ws=$(cd "$repo" && bash "$SDD_DIR" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s1: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
tj() { (cd "$repo" && bash "$TJ" "$@"); }
meta() { node -e 'const m=JSON.parse(require("fs").readFileSync(process.argv[1]+"/meta.json","utf8"));const v=m[process.argv[2]];console.log(v===undefined||v===null?"":(typeof v==="object"?JSON.stringify(v):String(v)))' "$1" "$2"; }
newjob() { tj new docs/plan.md "$1" --budget-ms 60000 --session s1 | sed -n 's/^jobdir=//p'; }
# A launch runs several node starts before its metadata is durable, and on a
# loaded host (the parallel state runner beside this suite) a launch has
# outlasted a fixed 10 s wait. Every wait here is therefore for a state,
# polled until it arrives. The ceiling is generous because it is reached only
# when the state never comes, and a case that times out fails on its own
# assertion. The metadata is written in one rename, so any key of it means
# the supervisor is past its launch window; the exit file is written last,
# after the terminal state, so its appearance means the record is complete.
WAIT_CEILING_S=120
wait_meta() { local end=$((SECONDS + WAIT_CEILING_S)); until [ -n "$(meta "$1" "$2")" ]; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
wait_file() { local end=$((SECONDS + WAIT_CEILING_S)); until [ -e "$1" ]; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
# wait_gone <pid>: the process is dead and reaped. kill -0 succeeds on a
# zombie, so a process killed a moment ago reads as alive, to this suite and
# to tracked-job's own liveness test, until its parent reaps it.
wait_gone() { local end=$((SECONDS + WAIT_CEILING_S)); while kill -0 "$1" 2>/dev/null; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 0.1; done; }
# Command text that holds a job's command until the file named by its first
# argument exists, bounded at 120 s so a run that never releases it still ends.
release_wait='end=$((SECONDS + 120)); while [ ! -e "$0" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done'
# A case that kills the supervisor, suspends it or signals the command needs
# the launch barrier open first: until it is, the child is blocked in open(2)
# on the FIFO, and a supervisor killed before it writes leaves that child
# blocked for ever. run removes the FIFO as soon as the barrier is taken, so
# its absence, once the job has left allocated, is the ready signal. A launch
# that aborts also removes the FIFO and keeps its run_pid, but puts the job
# back in allocated with a launch_error, so the state is read, not the pid.
wait_launched() {
  local end=$((SECONDS + WAIT_CEILING_S)) st
  while :; do
    st=$(meta "$1" state)
    if [ -n "$st" ] && [ "$st" != allocated ] && [ ! -e "$1/go" ]; then return 0; fi
    if [ "$st" = allocated ] && [ -n "$(meta "$1" launch_error)" ]; then return 1; fi
    [ "$SECONDS" -lt "$end" ] || return 1
    sleep 0.1
  done
}
# launch_why <jobdir>: what a launch that did not open left behind.
launch_why() { printf 'state=%s launch_error=%s' "$(meta "$1" state)" "$(meta "$1" launch_error)"; }
# kill_supervisor <jobdir>: KILL the supervisor and wait until it is reaped,
# so the next wait or stop reads it as dead rather than as a zombie.
kill_supervisor() { local rp; rp=$(meta "$1" run_pid); kill -KILL "$rp" 2>/dev/null; wait_gone "$rp"; }
err="$TEST_ROOT/stderr.txt"

echo "=== tracked-job new ==="
j1=$(newjob soak); j2=$(newjob soak)
if [ -d "$j1" ] && [ -d "$j2" ] && [ "$j1" != "$j2" ] && [ "$(meta "$j1" state)" = allocated ] && [ "$(meta "$j1" session)" = s1 ]; then pass "new allocates a distinct directory per launch, state allocated"; else fail "new allocates a distinct directory per launch ($j1 / $j2)"; fi
if [ "$(grep -c "^job s1 .*: soak jobdir=$j1\$" "$ws/progress.md")" = 1 ]; then pass "new appends the allocation line to the ledger"; else fail "new appends the allocation line to the ledger"; fi
case "$j1" in "$ws/jobs/soak-"*) pass "the job directory lives under the workspace's jobs/" ;; *) fail "the job directory lives under the workspace's jobs/ ($j1)" ;; esac
lockdir="$( . "$LIB"; hp_plain_root "$repo" ).lock"; mkdir -p "$lockdir"; printf 'pid=1\n' > "$lockdir/owner"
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
# The launch barrier: the supervisor releases the command through a FIFO the
# child must open first. An env shim on the supervisor's PATH stands in for a
# slow process start (the child is `exec env TRACKED_JOB_DIR=... bash -c ...`).
# Its cancel mode delays the real child rather than imitating it: it takes the
# barrier, waits until the supervisor has left the barrier loop and the job's
# stop-request exists, then puts a readable go file back and execs the real
# `bash -c`, whose own pre-exec test finds the request, writes the cancelled
# acknowledgement and exits 97.
envshim="$TEST_ROOT/envshim"; mkdir -p "$envshim"
cat > "$envshim/env" <<'SHIM'
#!/usr/bin/env bash
case "$1" in
  TRACKED_JOB_DIR=*)
    case "${TJ_TEST_ENV_MODE:-}" in
      late) /bin/sleep 7 ;;
      die) [ -z "${TJ_TEST_CHILD_DIED:-}" ] || : > "$TJ_TEST_CHILD_DIED"; exit 1 ;;
      hang) /bin/sleep 120 ;;
      cancel)
        d=${1#TRACKED_JOB_DIR=}
        exec 3< "$d/go"; read -r _ <&3; : > "$TJ_TEST_CHILD_READ"
        end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && { [ -e "$d/go" ] || [ ! -e "$d/stop-request" ]; }; do /bin/sleep 0.1; done
        exec 3<&-; printf 'go\n' > "$d/go" ;;
    esac ;;
esac
exec /usr/bin/env "$@"
SHIM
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
cat > "$sleepshim/sleep" <<'SHIM'
#!/usr/bin/env bash
if [ ! -e "$TJ_TEST_HOLD_GO" ]; then
  [ ! -e "$TJ_TEST_RELEASE" ] || : > "$TJ_TEST_HOLD_GO"
elif [ ! -e "$TJ_TEST_AT_BARRIER" ]; then
  : > "$TJ_TEST_AT_BARRIER"
  end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && [ ! -e "$TJ_TEST_STOP_FILE" ]; do /bin/sleep 0.1; done
fi
exec /bin/sleep "$@"
SHIM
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

echo "=== tracked-job conclude ==="
# The terminal state and its ledger line are one transaction under the lock:
# a state the hook can see but the ledger cannot name is a job that never
# happened as far as a later session is concerned. The suite calls conclude
# directly (the library seam), because run's own transitions carry no line.
records() { HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; hp_ledger_records "$1"' "$TJ" "$ws/progress.md" 2>/dev/null; }
cj=$(newjob ordering)
node -e 'const fs=require("fs"),p=process.argv[1]+"/meta.json",m=JSON.parse(fs.readFileSync(p,"utf8"));m.state="running";fs.writeFileSync(p,JSON.stringify(m))' "$cj"
out=$(HYPERPOWERS_TEST_FAIL_APPEND=1 HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; conclude "$1" running exited "exited code=0" "code:=0" >/dev/null; echo "rc=$?"' "$TJ" "$cj" 2>/dev/null)
if [ "$out" = "rc=1" ] && [ "$(meta "$cj" state)" = running ] && [ "$(records | grep -c 'ordering exited')" = 0 ]; then pass "a ledger line that fails to land leaves the terminal state unwritten"; else fail "a ledger line that fails to land leaves the terminal state unwritten ($out, state=$(meta "$cj" state), records=$(records | grep -c 'ordering exited'))"; fi
out=$(HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; conclude "$1" running exited "exited code=0" "code:=0" >/dev/null; echo "rc=$?"' "$TJ" "$cj" 2>/dev/null)
if [ "$out" = "rc=0" ] && [ "$(meta "$cj" state)" = exited ] && [ "$(records | grep -c 'ordering exited')" = 1 ]; then pass "the retry appends the line once and writes the state with it"; else fail "the retry appends the line once and writes the state with it ($out, state=$(meta "$cj" state), records=$(records | grep -c 'ordering exited'))"; fi
# The finish holds the workspace lock, and hp_lock arms INT and TERM handlers
# that unlock and exit. A supervisor whose command has already gone must not
# take them, so it asks the lock to leave its dispositions alone.
keep=$(HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; trap "" TERM; HP_LOCK_KEEP_DISPOSITIONS=1 hp_lock "$1" >/dev/null 2>&1; trap -p TERM; hp_unlock' "$TJ" "$repo" 2>/dev/null)
arm=$(HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; trap "" TERM; hp_lock "$1" >/dev/null 2>&1; trap -p TERM; hp_unlock' "$TJ" "$repo" 2>/dev/null)
case "$keep" in "trap -- '' SIGTERM"|"trap -- '' TERM") pass "the lock keeps the caller's signal dispositions when it is asked to" ;; *) fail "the lock keeps the caller's signal dispositions when it is asked to (got: $keep)" ;; esac
case "$arm" in *"hp_unlock; exit 143"*) pass "the lock otherwise arms its own TERM handler" ;; *) fail "the lock otherwise arms its own TERM handler (got: $arm)" ;; esac

echo "=== tracked-job process identity ==="
# process relationships (deviation 1), where ps works.
if [ "$HAVE_PS" -eq 1 ]; then
  # The command outlives the readiness wait by a wide margin: ps must read a
  # live child, and under load the launch itself can take seconds.
  j9=$(newjob groups); ( tj run "$j9" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
  if ! wait_meta "$j9" pid; then
    fail "the child leads its own process group inside the supervisor's session (no pid within ${WAIT_CEILING_S}s: $(launch_why "$j9"))"
    fail "a KILL to the child's group leaves the supervisor alive to record 137 (no pid within ${WAIT_CEILING_S}s: $(launch_why "$j9"))"
  else
    cpid=$(meta "$j9" pid); rpid=$(meta "$j9" run_pid)
    cpg=$(ps -o pgid= -p "$cpid" | tr -d ' '); rpg=$(ps -o pgid= -p "$rpid" | tr -d ' '); csid=$(ps -o sess= -p "$cpid" | tr -d ' '); rsid=$(ps -o sess= -p "$rpid" | tr -d ' ')
    # csid = rsid alone does not discriminate: macOS prints 0 for any process
    # that is not a session leader, so two zeros say nothing. The child must
    # also not be a session leader, which is exactly what setsid would make it
    # (sess becomes the leader's pid on macOS and on Linux).
    if [ "$cpg" = "$cpid" ] && [ "$cpg" != "$rpg" ] && [ "$csid" = "$rsid" ] && [ "$csid" != "$cpid" ]; then pass "the child leads its own process group inside the supervisor's session"; else fail "the child leads its own process group inside the supervisor's session (child $cpid pgid $cpg sid $csid; run $rpid pgid $rpg sid $rsid)"; fi
    printf '%s\n' "child=$cpid pgid=$cpg sid=$csid run=$rpid pgid=$rpg sid=$rsid" > "$TEST_ROOT/groups.txt"; cat "$TEST_ROOT/groups.txt"
    kill -KILL -- "-$cpg" 2>/dev/null; wait_file "$j9/exit"
    if [ "$(cat "$j9/exit" 2>/dev/null)" = 137 ] && [ "$(meta "$j9" state)" = exited ]; then pass "a KILL to the child's group leaves the supervisor alive to record 137"; else fail "a KILL to the child's group leaves the supervisor alive to record 137 (exit=$(cat "$j9/exit" 2>/dev/null))"; fi
  fi
else
  skip "the child leads its own process group inside the supervisor's session (ps unavailable)"
  skip "a KILL to the child's group leaves the supervisor alive to record 137 (ps unavailable)"
fi

echo "=== tracked-job wait ==="
# an exited job: exited code=0, the terminal line once, repeats append nothing.
out=$(tj wait "$j1" --max-ms 1000); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=exited code=0" ] && [ "$(grep -c "^job s1 .*: soak exited code=0 jobdir=$j1\$" "$ws/progress.md")" = 1 ]; then pass "wait reports exited code=0 and appends the terminal line once"; else fail "wait reports exited code=0 and appends the terminal line once (rc=$rc: $out)"; fi
tj wait "$j1" --max-ms 1000 >/dev/null; tj wait "$j1" --max-ms 1000 >/dev/null
if [ "$(grep -c "^job s1 .*: soak exited code=0 jobdir=$j1\$" "$ws/progress.md")" = 1 ]; then pass "repeated waits append nothing"; else fail "repeated waits append nothing"; fi
out=$(tj wait "$j4" --max-ms 1000); rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "status=exited code=3" ]; then pass "a nonzero exit is reported with exit 1"; else fail "a nonzero exit is reported with exit 1 (rc=$rc: $out)"; fi
# the exit file that could not be published (jx above, whose command put a
# directory in its place): the code is in meta.json, which a terminal state
# makes trustworthy, so wait still reports the command's status.
out=$(tj wait "$jx" --max-ms 1000); rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "status=exited code=5" ]; then pass "wait falls back to the code in meta.json when the exit file could not be published"; else fail "wait falls back to the code in meta.json when the exit file could not be published (rc=$rc: $out)"; fi
out=$(tj wait "$j2" --max-ms 1500); rc=$?
if [ "$rc" -eq 5 ] && [ "$out" = "status=not-started" ]; then pass "wait on an allocated job is not-started at the bound"; else fail "wait on an allocated job is not-started at the bound (rc=$rc: $out)"; fi
# The command runs until the suite releases it, so the bounded wait can only
# return running by honouring its bound: one that blocked until the job ended
# could not return before the release. The command's own 120 s ceiling ends a
# run in which the wait never returns, and the 30 s term below is loose enough
# that only a wait ignoring --max-ms for some larger bound trips it.
j10=$(newjob slow); ( tj run "$j10" -- bash -c "$release_wait; exit 0" "$TEST_ROOT/slow.release" >/dev/null 2>&1 ) &
if ! wait_launched "$j10"; then
  fail "wait returns running within its bound while the command runs (the launch did not open: $(launch_why "$j10"))"
  fail "the same job is exited once the command ends (the launch did not open: $(launch_why "$j10"))"
else
  # The bound itself is proved by the total sleep the wait requests, not by the
  # clock: while the job runs, each pass of the wait loop ends in one `sleep 1`
  # until the deadline (one second for --max-ms 1000), so a wait honouring its
  # bound requests at most 2 s in all. Summing the requested durations catches
  # a longer sleep as well as more of them. A slow host makes passes longer and
  # the total smaller, never larger, so the ceiling holds under load where a
  # short wall-clock limit would not. The supervisor is alive and no lock is
  # held, so neither the dead-supervisor `sleep 2` nor the lock helper's sleep
  # runs on this path. The check detects a longer-sleep regression only when the
  # first wait pass beats the 1 s deadline, and it cannot false-fail; `ended=0`
  # and the 30 s bound still enforce the limit.
  # The sum can read only one plain number of seconds per call, so the shim logs
  # any other argument list (`-- 10`, `0.1m`, two operands) as bad, and a bad
  # line fails the check. The shim sees only the sleeps that resolve through
  # PATH, so the precondition allows only the bare command word in a command
  # position. Quote and backslash characters are deleted from every non-comment
  # line first, so `/bin/s\leep` and `/bin/sl""eep` read as the path they run.
  # Then each `sleep` must follow line start, `;`, `&`, `|`, `(`, `{`, `do`,
  # `then` or `else` and precede whitespace; a path, an assignment prefix
  # (`PATH=/bin sleep`) or a wrapper (`command -p sleep`) leaves it in place, and
  # any line that still names sleep fails. A name built from an expansion
  # (`/bin/${s}eep`) has no literal `sleep` for any source check to find.
  ! grep -n '' "$TJ" "$LIB" | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | tr -d "\\\\'\"" | sed -E 's/(^[^:]+:[0-9]+:[[:space:]]*|[;&|({][[:space:]]*|[[:space:]](do|then|else)[[:space:]]+)sleep[[:space:]]/\1/g' | grep 'sleep' || fail "precondition: tracked-job and sdd-common.sh request every sleep by bare name, so the shim sees it"
  mkdir -p "$TEST_ROOT/sleepshim"; : > "$TEST_ROOT/sleep.log"
  cat > "$TEST_ROOT/sleepshim/sleep" <<'SHIM'
#!/usr/bin/env bash
re='^[0-9]+([.][0-9]+)?$'
if [ "$#" -eq 1 ] && [[ "$1" =~ $re ]]; then echo "$1"; else echo "bad $*"; fi >> "$TJ_TEST_SLEEP_LOG"
exec /bin/sleep "$@"
SHIM
  chmod +x "$TEST_ROOT/sleepshim/sleep"
  t0=$SECONDS; out=$(PATH="$TEST_ROOT/sleepshim:$PATH" TJ_TEST_SLEEP_LOG="$TEST_ROOT/sleep.log" tj wait "$j10" --max-ms 1000); rc=$?; t1=$SECONDS
  sleepsum=$(awk '{ s += $1 } END { print s + 0 }' "$TEST_ROOT/sleep.log")
  badsleeps=$(grep '^bad' "$TEST_ROOT/sleep.log" | tr '\n' ';')
  if [ -e "$j10/exit" ]; then ended=1; else ended=0; fi
  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ] && [ "$ended" = 0 ] && [ $((t1 - t0)) -le 30 ] && [ -z "$badsleeps" ] && [ "$(awk -v s="$sleepsum" 'BEGIN { print (s <= 2) }')" = 1 ]; then pass "wait returns running within its bound while the command runs"; else fail "wait returns running within its bound while the command runs (rc=$rc: $out, ended before the release=$ended, $((t1 - t0))s, requested sleep=${sleepsum}s, at most 2s allowed, unreadable sleeps: ${badsleeps:-none})"; fi
  : > "$TEST_ROOT/slow.release"
  out=$(tj wait "$j10" --max-ms 120000); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "status=exited code=0" ]; then pass "the same job is exited once the command ends"; else fail "the same job is exited once the command ends (rc=$rc: $out)"; fi
fi
# a suspended supervisor is running, never lost (deviation 2).
j11=$(newjob frozen); ( tj run "$j11" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
if ! wait_launched "$j11"; then
  fail "a stopped supervisor keeps the job running (the launch did not open: $(launch_why "$j11"))"
  fail "a supervisor that does not answer yields stop-timeout and the job stays running (the launch did not open: $(launch_why "$j11"))"
else
  # The 3 s is a hold duration (how long the process stays stopped), not a wait
  # for a state.
  rp=$(meta "$j11" run_pid); kill -STOP "$rp"; sleep 3
  out=$(tj wait "$j11" --max-ms 1000); rc=$?
  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ]; then pass "a stopped supervisor keeps the job running"; else fail "a stopped supervisor keeps the job running (rc=$rc: $out)"; fi
  out=$(TRACKED_JOB_STOP_WAIT_S=2 tj stop "$j11"); rc=$?
  if [ "$rc" -eq 6 ] && [ "$out" = "status=stop-timeout" ] && [ "$(meta "$j11" state)" = running ]; then pass "a supervisor that does not answer yields stop-timeout and the job stays running"; else fail "a supervisor that does not answer yields stop-timeout (rc=$rc: $out)"; fi
  kill -CONT "$rp"; TRACKED_JOB_GRACE_S=1 tj stop "$j11" >/dev/null 2>&1
fi
# lost: the supervisor killed with KILL; its pid answers ESRCH; wait says lost once.
j12=$(newjob lost); ( tj run "$j12" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
if ! wait_launched "$j12"; then fail "a killed supervisor leaves a lost job that wait reports once (the launch did not open: $(launch_why "$j12"))"
else
  kill_supervisor "$j12"
  out=$(tj wait "$j12" --max-ms 1000); rc=$?
  if [ "$rc" -eq 4 ] && [ "$out" = "status=lost" ] && [ "$(meta "$j12" state)" = lost ] && [ "$(grep -c "^job s1 .*: lost lost jobdir=$j12\$" "$ws/progress.md")" = 1 ]; then pass "a killed supervisor leaves a lost job that wait reports once"; else fail "a killed supervisor leaves a lost job that wait reports once (rc=$rc: $out)"; fi
  kill -KILL -- "-$(meta "$j12" pgid)" 2>/dev/null
fi
# a reused supervisor pid: alive, but not the process recorded at launch (ps only).
if [ "$HAVE_PS" -eq 1 ]; then
  j18=$(newjob reused); ( tj run "$j18" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
  if ! wait_launched "$j18"; then
    fail "a supervisor pid now owned by another process reads as lost (the launch did not open: $(launch_why "$j18"))"
    fail "stop on the reused pid does not wait on the stranger (the launch did not open: $(launch_why "$j18"))"
  else
    realrun=$(meta "$j18" run_pid)
    node -e 'const fs=require("fs"),p=process.argv[1]+"/meta.json",m=JSON.parse(fs.readFileSync(p,"utf8"));m.run_pid=Number(process.argv[2]);fs.writeFileSync(p,JSON.stringify(m))' "$j18" "$$"
    out=$(tj wait "$j18" --max-ms 1000); rc=$?
    if [ "$rc" -eq 4 ] && [ "$out" = "status=lost" ] && [ "$(meta "$j18" state)" = lost ]; then pass "a supervisor pid now owned by another process reads as lost"; else fail "a supervisor pid now owned by another process reads as lost (rc=$rc: $out)"; fi
    out=$(TRACKED_JOB_STOP_WAIT_S=2 TRACKED_JOB_GRACE_S=1 tj stop "$j18"); rc=$?
    if [ "$rc" -ne 6 ]; then pass "stop on the reused pid does not wait on the stranger"; else fail "stop on the reused pid does not wait on the stranger (rc=$rc: $out)"; fi
    kill -TERM "$realrun" 2>/dev/null; wait_gone "$realrun"
  fi
else
  skip "a supervisor pid now owned by another process reads as lost (ps unavailable)"
  skip "stop on the reused pid does not wait on the stranger (ps unavailable)"
fi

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
# the fence's two halves, read straight against a supplied proc tree, which
# needs no ps: the variable, the descriptor on the job's out.log, both dropped,
# and a process with nothing to read.
fp="$TEST_ROOT/fenceproc"; mkdir -p "$fp/11" "$fp/12/fd" "$fp/13/fd"
printf 'TRACKED_JOB_DIR=%s\0HOME=/x\0' "$j1" > "$fp/11/environ"
ln -s "$j1/out.log" "$fp/12/fd/1"
printf 'OTHER=1\0' > "$fp/13/environ"; ln -s /dev/null "$fp/13/fd/1"
out=$(TRACKED_JOB_PROC_ROOT="$fp" HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; for p in 11 12 13 14; do if fenced "$p" "$1"; then printf "%s=yes " "$p"; else printf "%s=no " "$p"; fi; done' "$TJ" "$j1" 2>/dev/null)
if [ "$out" = "11=yes 12=yes 13=no 14=no " ]; then pass "the fence is the TRACKED_JOB_DIR variable or an out.log descriptor, and nothing else"; else fail "the fence is the TRACKED_JOB_DIR variable or an out.log descriptor, and nothing else (got: $out)"; fi
# the readability gate asks whether the reader that will be used can see this
# job's processes: a tree that holds none of them, or a host where lsof cannot
# list a *child's* descriptors, is no fence at all. The answer is the function's
# own status, so a function that went missing reads as 127 and not as a false no.
canfence() { TRACKED_JOB_PROC_ROOT="$1" PATH="$2" HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; can_read_fence "$1" "$2"; echo "rc=$?"' "$TJ" "$j1" "$3" 2>/dev/null; }
# A PATH without lsof has to keep what the gate needs to run at all: bash to
# start the seam, dirname for the helper's own directory, node for the metadata
# reader, sleep and grep for the lsof probe. A missing one of those reads as an
# empty answer below rather than as a false rc.
mkdir -p "$TEST_ROOT/emptyproc" "$TEST_ROOT/nolsof"
for b in bash dirname node sleep grep; do ln -sf "$(command -v "$b")" "$TEST_ROOT/nolsof/$b"; done
# the tree is the reader wherever one is supplied, so lsof must not answer
# behind it: this PATH has lsof and the answer must still be no.
out=$(canfence "$TEST_ROOT/emptyproc" "$PATH" "4241 4242")
if [ "$out" = "rc=1" ]; then pass "a proc tree that holds none of the group is an unreadable fence, and lsof is not consulted behind it"; else fail "a proc tree that holds none of the group is an unreadable fence, and lsof is not consulted behind it (got: $out)"; fi
# one live member is enough, and it need not be the leader: 4241 stands for a
# leader that has exited and left 4242 running.
mkdir -p "$TEST_ROOT/treeproc/4242"
out=$(canfence "$TEST_ROOT/treeproc" "$TEST_ROOT/nolsof" "4241 4242")
if [ "$out" = "rc=0" ]; then pass "a proc tree that holds any live member of the group is a readable fence, with no lsof on the host"; else fail "a proc tree that holds any live member of the group is a readable fence, with no lsof on the host (got: $out)"; fi
out=$(canfence /proc "$TEST_ROOT/nolsof" "4241 4242")
if [ "$out" = "rc=1" ]; then pass "a host with neither a tree that holds the group nor lsof has no readable fence"; else fail "a host with neither a tree that holds the group nor lsof has no readable fence (got: $out)"; fi
if [ -d /proc ]; then skip "lsof answers the gate for a child where there is no proc tree (this host has /proc)"
elif ! command -v lsof >/dev/null 2>&1; then skip "lsof answers the gate for a child where there is no proc tree (lsof unavailable)"
else
  out=$(canfence /proc "$PATH" "4241 4242")
  if [ "$out" = "rc=0" ]; then pass "lsof answers the gate for a child where there is no proc tree"; else fail "lsof answers the gate for a child where there is no proc tree (got: $out)"; fi
fi
# the process table is tri-state: a listing that could not be read must not
# read as an empty group, because that is what stop decides a clean stop from.
# The shim answers the self probe and the start-time query, and refuses the
# full table, which is the shape a restricted host gives.
psfail="$TEST_ROOT/psfail"; mkdir -p "$psfail"
printf '#!/usr/bin/env bash\ncase "$*" in *-eo*) exit 1 ;; esac\nexec %s "$@"\n' "$(command -v ps)" > "$psfail/ps"
chmod 755 "$psfail/ps"
out=$(PATH="$psfail:$PATH" HYPERPOWERS_TEST_LIB_ONLY=1 bash -c '. "$0"; m=$(group_pids 1); echo "rc=$? out=$m"' "$TJ" 2>/dev/null)
if [ "$out" = "rc=1 out=" ]; then pass "a process table that cannot be read is a failed listing, not an empty group"; else fail "a process table that cannot be read is a failed listing, not an empty group (got: $out)"; fi
# lost-job sweep: fenced survivors ended one by one; a fenceless process in the group left alone (ps only).
j15=$(newjob survivors); ( tj run "$j15" -- bash -c 'sleep 60 & env -u TRACKED_JOB_DIR sleep 300 >/dev/null 2>&1 & echo $! > stranger.pid; wait' >/dev/null 2>&1 ) &
stranger=""; out=""; rc=99
if ! wait_launched "$j15"; then fail "the lost job's sweep has no launch to sweep (the launch did not open: $(launch_why "$j15"))"
else
  wait_file "$repo/stranger.pid"; stranger=$(cat "$repo/stranger.pid" 2>/dev/null)
  kill_supervisor "$j15"
  out=$(TRACKED_JOB_GRACE_S=1 tj stop "$j15"); rc=$?; [ "$rc" -ne 0 ] || wait_gone "$(meta "$j15" pid)"
fi
if [ "$HAVE_PS" -eq 1 ]; then
  if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && ! kill -0 "$(meta "$j15" pid)" 2>/dev/null && kill -0 "$stranger" 2>/dev/null && [ "$(meta "$j15" skipped)" = 1 ] && [ "$(meta "$j15" state)" = stopped ]; then pass "stop on a lost job ends the fenced survivors and leaves the fenceless process, counting it as skipped"; else fail "stop on a lost job ends the fenced survivors and leaves the fenceless process (rc=$rc: $out, skipped=$(meta "$j15" skipped))"; fi
  if [ "$(grep -c "^job s1 .*: survivors stopped jobdir=$j15\$" "$ws/progress.md")" = 1 ]; then pass "the lost job's stopped line is written once"; else fail "the lost job's stopped line is written once"; fi
  out=$(tj stop "$j15"); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "status=not-running" ]; then pass "a second stop on the swept job is not-running"; else fail "a second stop on the swept job is not-running (rc=$rc: $out)"; fi
  out=$(tj wait "$j15" --max-ms 1000); rc=$?
  if [ "$rc" -eq 4 ] && [ "$out" = "status=lost" ]; then pass "wait on a swept lost job reports lost"; else fail "wait on a swept lost job reports lost (rc=$rc: $out)"; fi
  # the fence through a supplied proc tree: only the processes one of whose halves carries it are signalled.
  j21=$(newjob procfence); ( tj run "$j21" -- bash -c 'sleep 60 & echo $! > a.pid; sleep 300 & echo $! > b.pid; env -u TRACKED_JOB_DIR sleep 300 & echo $! > c.pid; wait' >/dev/null 2>&1 ) &
  if ! wait_launched "$j21"; then fail "the supplied proc tree signals only the fenced processes (the launch did not open: $(launch_why "$j21"))"
  else
    wait_file "$repo/c.pid"
    pa=$(cat "$repo/a.pid" 2>/dev/null); pb=$(cat "$repo/b.pid" 2>/dev/null); pc=$(cat "$repo/c.pid" 2>/dev/null); leader=$(meta "$j21" pid)
    kill_supervisor "$j21"
    # the group holds four processes, one per fence shape: the leader fenced by
    # its environment, pa by a descriptor on out.log alone, pb with no entry at
    # all (unreadable), pc with both halves dropped.
    proc="$TEST_ROOT/proc"; mkdir -p "$proc/$leader" "$proc/$pa/fd" "$proc/$pc/fd"
    printf 'TRACKED_JOB_DIR=%s\0HOME=/x\0' "$j21" > "$proc/$leader/environ"
    ln -s "$j21/out.log" "$proc/$pa/fd/1"
    printf 'OTHER=1\0' > "$proc/$pc/environ"; ln -s /dev/null "$proc/$pc/fd/1"
    out=$(TRACKED_JOB_PROC_ROOT="$proc" TRACKED_JOB_GRACE_S=1 tj stop "$j21"); rc=$?; [ "$rc" -ne 0 ] || { wait_gone "$leader"; wait_gone "$pa"; }
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && ! kill -0 "$leader" 2>/dev/null && ! kill -0 "$pa" 2>/dev/null && kill -0 "$pb" 2>/dev/null && kill -0 "$pc" 2>/dev/null && [ "$(meta "$j21" skipped)" = 2 ] && [ "$(meta "$j21" survivors)" = 0 ]; then pass "the supplied proc tree signals the environment-fenced and the descriptor-fenced process; the unreadable one and the fenceless one are skipped and counted"; else fail "the supplied proc tree signals only the fenced processes (rc=$rc: $out, skipped=$(meta "$j21" skipped), survivors=$(meta "$j21" survivors))"; fi
    kill -KILL "$pb" "$pc" 2>/dev/null; rm -rf "$proc"
  fi
  # a proc tree that holds none of the job's processes: the sweep would find
  # nothing to signal and record a clean stop, so the gate refuses instead.
  j26=$(newjob blindtree); ( tj run "$j26" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
  if ! wait_launched "$j26"; then fail "a lost job read against a tree that cannot see it is lost-unswept, and nothing is signalled (the launch did not open: $(launch_why "$j26"))"
  else
    leader26=$(meta "$j26" pid); kill_supervisor "$j26"
    out=$(TRACKED_JOB_PROC_ROOT="$TEST_ROOT/emptyproc" tj stop "$j26"); rc=$?
    if [ "$rc" -eq 7 ] && [ "$out" = "status=lost-unswept pgid=$(meta "$j26" pgid)" ] && [ "$(meta "$j26" state)" = lost-unswept ] && kill -0 "$leader26" 2>/dev/null; then pass "a lost job read against a tree that cannot see it is lost-unswept, and nothing is signalled"; else fail "a lost job read against a tree that cannot see it is lost-unswept, and nothing is signalled (rc=$rc: $out, state=$(meta "$j26" state))"; fi
    kill -KILL -- "-$(meta "$j26" pgid)" 2>/dev/null
  fi
  # a leader that exited while its children run: the tree holds no entry for
  # the dead leader, but every live member's fence is readable there, so the
  # sweep must proceed rather than refuse.
  # The leader exits when the suite releases it, after its supervisor is dead,
  # so the supervisor cannot conclude the job first.
  j27=$(newjob deadleader); ( tj run "$j27" -- bash -c 'sleep 60 & echo $! > e.pid; '"$release_wait"'; exit 0' "$TEST_ROOT/deadleader.release" >/dev/null 2>&1 ) &
  if ! wait_launched "$j27"; then fail "a lost job whose leader has exited is swept through its live members (the launch did not open: $(launch_why "$j27"))"
  else
    wait_file "$repo/e.pid"; child27=$(cat "$repo/e.pid" 2>/dev/null)
    kill_supervisor "$j27"; : > "$TEST_ROOT/deadleader.release"; wait_gone "$(meta "$j27" pid)"
    dtree="$TEST_ROOT/deadleaderproc"; mkdir -p "$dtree/$child27/fd"; ln -s "$j27/out.log" "$dtree/$child27/fd/1"
    out=$(TRACKED_JOB_PROC_ROOT="$dtree" TRACKED_JOB_GRACE_S=1 tj stop "$j27"); rc=$?; [ "$rc" -ne 0 ] || wait_gone "$child27"
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ -n "$child27" ] && ! kill -0 "$child27" 2>/dev/null && [ "$(meta "$j27" state)" = stopped ] && [ "$(meta "$j27" skipped)" = 0 ] && [ "$(meta "$j27" survivors)" = 0 ] && ! kill -0 "$(meta "$j27" pid)" 2>/dev/null; then pass "a lost job whose leader has exited is swept through its live members"; else fail "a lost job whose leader has exited is swept through its live members (rc=$rc: $out, state=$(meta "$j27" state), child=$child27, skipped=$(meta "$j27" skipped))"; fi
    kill -KILL -- "-$(meta "$j27" pgid)" 2>/dev/null; rm -rf "$dtree"
  fi
  # the descriptor half on its own: the command scrubs the variable from its
  # child's environment but the child keeps the descriptors it inherited, so
  # the sweep still owns it and skips nothing.
  j24=$(newjob descfence); ( tj run "$j24" -- bash -c 'env -u TRACKED_JOB_DIR sleep 60 & echo $! > d.pid; wait' >/dev/null 2>&1 ) &
  if ! wait_launched "$j24"; then fail "a child that kept only the out.log descriptor is still swept (the launch did not open: $(launch_why "$j24"))"
  else
    wait_file "$repo/d.pid"; dpid=$(cat "$repo/d.pid" 2>/dev/null)
    kill_supervisor "$j24"
    out=$(TRACKED_JOB_GRACE_S=1 tj stop "$j24"); rc=$?; [ "$rc" -ne 0 ] || wait_gone "$dpid"
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ -n "$dpid" ] && ! kill -0 "$dpid" 2>/dev/null && [ "$(meta "$j24" skipped)" = 0 ] && [ "$(meta "$j24" survivors)" = 0 ]; then pass "a child that kept only the out.log descriptor is still swept"; else fail "a child that kept only the out.log descriptor is still swept (rc=$rc: $out, child=$dpid, skipped=$(meta "$j24" skipped), survivors=$(meta "$j24" survivors))"; fi
    kill -KILL -- "-$(meta "$j24" pgid)" 2>/dev/null
  fi
  # a TERM handler that forks: the new child is in the group and carries the
  # fence, but it appears after the list the TERM pass was built from, so a
  # KILL pass that reuses that list leaves it running while the job is
  # recorded stopped.
  j30=$(newjob regrowing)
  ( tj run "$j30" -- bash -c "trap 'sleep 60 & echo \$! > regrown.pid; wait' TERM; sleep 60 & wait" >/dev/null 2>&1 ) &
  if ! wait_launched "$j30"; then fail "a fenced child forked during the grace does not outlive the sweep (the launch did not open: $(launch_why "$j30"))"
  else
    kill_supervisor "$j30"
    # The grace is the window in which the command's TERM handler must fork its regrown child; at 2 s a slow process start on a loaded host let the KILL land first. stop waits for the sweep, so the larger grace costs time only in this case.
    out=$(TRACKED_JOB_GRACE_S=10 TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$j30"); rc=$?
    regrown=$(cat "$repo/regrown.pid" 2>/dev/null)
    [ "$rc" -ne 0 ] || { [ -z "$regrown" ] || wait_gone "$regrown"; wait_gone "$(meta "$j30" pid)"; }
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ -n "$regrown" ] && ! kill -0 "$regrown" 2>/dev/null && ! kill -0 "$(meta "$j30" pid)" 2>/dev/null && [ "$(meta "$j30" survivors)" = 0 ]; then pass "a fenced child forked during the grace does not outlive the sweep"; else fail "a fenced child forked during the grace does not outlive the sweep (rc=$rc: $out, forked=$regrown, survivors=$(meta "$j30" survivors))"; fi
    kill -KILL -- "-$(meta "$j30" pgid)" 2>/dev/null
  fi
  # a process table that answers the self probe but not the full listing: the
  # group cannot be enumerated at all, which must refuse the sweep rather than
  # read as a group with no members and conclude a clean stop over live
  # children.
  j31=$(newjob tableless); ( tj run "$j31" -- bash -c 'sleep 60' >/dev/null 2>&1 ) &
  if ! wait_launched "$j31"; then fail "a lost job whose process table cannot be listed is lost-unswept, and nothing is signalled (the launch did not open: $(launch_why "$j31"))"
  else
    leader31=$(meta "$j31" pid); kill_supervisor "$j31"
    out=$(PATH="$psfail:$PATH" TRACKED_JOB_GRACE_S=1 tj stop "$j31"); rc=$?
    if [ "$rc" -eq 7 ] && [ "$out" = "status=lost-unswept pgid=$(meta "$j31" pgid)" ] && [ "$(meta "$j31" state)" = lost-unswept ] && kill -0 "$leader31" 2>/dev/null; then pass "a lost job whose process table cannot be listed is lost-unswept, and nothing is signalled"; else fail "a lost job whose process table cannot be listed is lost-unswept, and nothing is signalled (rc=$rc: $out, state=$(meta "$j31" state), leader=$(kill -0 "${leader31:-0}" 2>/dev/null && echo alive || echo gone))"; fi
    kill -KILL -- "-$(meta "$j31" pgid)" 2>/dev/null
  fi
  # a table that stops answering in the middle of the sweep. Three full
  # listings precede the first KILL pass's own: the group before the fence
  # gate, the pre-TERM listing, and then the pass itself, so a shim that
  # serves two and refuses the rest fails exactly that pass. The TERM has
  # been sent and a TERM-resistant member is still alive, so concluding
  # stopped here would record a job that is still running.
  psmid="$TEST_ROOT/psmid"; mkdir -p "$psmid"; rm -f "$psmid/n"
  printf '#!/usr/bin/env bash\ncase "$*" in *-eo*) n=$(( $(cat %s 2>/dev/null || echo 0) + 1 )); echo "$n" > %s; [ "$n" -le 2 ] || exit 1 ;; esac\nexec %s "$@"\n' "$psmid/n" "$psmid/n" "$(command -v ps)" > "$psmid/ps"
  chmod 755 "$psmid/ps"
  j32=$(newjob midtable); ( tj run "$j32" -- bash -c 'trap "" TERM; sleep 60' >/dev/null 2>&1 ) &
  if ! wait_launched "$j32"; then fail "a table that fails at the first KILL pass refuses the sweep rather than recording it stopped (the launch did not open: $(launch_why "$j32"))"
  else
    leader32=$(meta "$j32" pid); kill_supervisor "$j32"
    out=$(PATH="$psmid:$PATH" TRACKED_JOB_GRACE_S=1 tj stop "$j32"); rc=$?
    if [ "$rc" -eq 7 ] && [ "$out" = "status=lost-unswept pgid=$(meta "$j32" pgid)" ] && [ "$(meta "$j32" state)" = lost-unswept ] && kill -0 "$leader32" 2>/dev/null; then pass "a table that fails at the first KILL pass refuses the sweep rather than recording it stopped"; else fail "a table that fails at the first KILL pass refuses the sweep rather than recording it stopped (rc=$rc: $out, state=$(meta "$j32" state), survivor=$(kill -0 "${leader32:-0}" 2>/dev/null && echo alive || echo gone), listings=$(cat "$psmid/n" 2>/dev/null))"; fi
    kill -KILL -- "-$(meta "$j32" pgid)" 2>/dev/null
  fi
else
  if [ "$rc" -eq 7 ] && [ "$out" = "status=lost-unswept pgid=$(meta "$j15" pgid)" ] && [ "$(meta "$j15" state)" = lost-unswept ] && [ "$(grep -c "^job s1 .*: survivors lost-unswept pgid=$(meta "$j15" pgid) jobdir=$j15\$" "$ws/progress.md")" = 1 ]; then pass "without ps, stop on a lost job refuses to signal, names the group and records lost-unswept"; else fail "without ps, stop on a lost job refuses to signal and names the group (rc=$rc: $out)"; fi
  out=$(tj wait "$j15" --max-ms 1000); rc=$?
  if [ "$rc" -eq 7 ] && [ "$out" = "status=lost-unswept pgid=$(meta "$j15" pgid)" ]; then pass "wait on a lost-unswept job repeats the state"; else fail "wait on a lost-unswept job repeats the state (rc=$rc: $out)"; fi
  skip "stop on a lost job ends the fenced survivors and leaves the fenceless process (ps unavailable)"
  skip "the lost job's stopped line is written once (ps unavailable)"
  skip "wait on a swept lost job reports lost (ps unavailable)"
  skip "the supplied proc tree signals the environment-fenced and the descriptor-fenced process; the unreadable one and the fenceless one are skipped and counted (ps unavailable)"
  skip "a second stop on the swept job is not-running (ps unavailable)"
  skip "a lost job read against a tree that cannot see it is lost-unswept, and nothing is signalled (ps unavailable)"
  skip "a lost job whose leader has exited is swept through its live members (ps unavailable)"
  skip "a child that kept only the out.log descriptor is still swept (ps unavailable)"
  skip "a fenced child forked during the grace does not outlive the sweep (ps unavailable)"
  skip "a lost job whose process table cannot be listed is lost-unswept, and nothing is signalled (ps unavailable)"
  skip "a table that fails at the first KILL pass refuses the sweep rather than recording it stopped (ps unavailable)"
fi
kill -KILL -- "-$(meta "$j15" pgid)" 2>/dev/null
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
echo ""
if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures, $skips skipped)"; exit 1; fi
echo "STATUS: PASSED ($skips skipped)"
