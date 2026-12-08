#!/usr/bin/env bash
# tracked-job: conclude, process identity and wait.
# Shared setup and helpers: tracked-job/lib.sh. Runs alone, or beside the
# other tracked-job suites under tests/run-quick.sh.
# shellcheck source=tests/sdd/tracked-job/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/tracked-job/lib.sh"
# The jobs the wait cases read: two from new (one is run to exit 0, one stays
# allocated), a command that exits 3, and one whose exit file could not be
# published.
j1=$(newjob soak); j2=$(newjob soak)
tj run "$j1" -- bash -c 'echo hello; exit 0' >/dev/null 2>&1
j4=$(newjob failing); tj run "$j4" -- bash -c 'exit 3' >/dev/null 2>&1
jx=$(newjob exitdir); tj run "$jx" -- bash -c 'mkdir "$TRACKED_JOB_DIR/exit"; exit 5' >/dev/null 2>&1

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
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    're='\''^[0-9]+([.][0-9]+)?$'\''' \
    'if [ "$#" -eq 1 ] && [[ "$1" =~ $re ]]; then echo "$1"; else echo "bad $*"; fi >> "$TJ_TEST_SLEEP_LOG"' \
    'exec /bin/sleep "$@"' > "$TEST_ROOT/sleepshim/sleep"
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
tj_suite_status
