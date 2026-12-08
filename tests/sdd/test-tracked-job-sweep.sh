#!/usr/bin/env bash
# tracked-job: the fence and the sweep of a lost job's survivors.
# Shared setup and helpers: tracked-job/lib.sh. Runs alone, or beside the
# other tracked-job suites under tests/run-quick.sh.
# shellcheck source=tests/sdd/tracked-job/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/tracked-job/lib.sh"
# A job directory for the fence to name.
j1=$(newjob soak)
echo "=== tracked-job stop: the fence and the lost-job sweep ==="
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
tj_suite_status
