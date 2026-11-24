#!/usr/bin/env bash
# SDD state branch: board (waiting records, activity and the board).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "board: waiting records, activity and the board"
make_pair bd; bd_a=$PAIR_A; bd_b=$PAIR_B
mkdir -p "$bd_a/docs"; : > "$bd_a/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** Task 1\n' > "$bd_a/docs/plan.md"
git -C "$bd_a" add docs; git -C "$bd_a" commit -qm plan; git -C "$bd_a" push -q origin main 2>/dev/null; git -C "$bd_a" switch -q -c feat; git -C "$bd_a" push -q -u origin feat 2>/dev/null
run_state "$bd_a" sync docs/plan.md >/dev/null 2>&1; wsbd=$(run_sdd_dir "$bd_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsbd/progress.md"; run_state "$bd_a" register docs/plan.md --session s1 --integration feat >/dev/null
make_repo "$TEST_ROOT/foreign-bd"
out=$(run_state "$bd_a" board docs/plan.md --code-repo "$TEST_ROOT/foreign-bd" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "board refuses a foreign --code-repo"; else fail "board wrong-repo (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --task 1 --note "which parser?" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=question" ] && [ "$(sed -n 's/^note=//p' "$wsbd/waiting/s1")" = "which parser?" ] && [ -f "$wsbd/activity/s1" ]; then pass "wait writes the record and the activity stamp"; else fail "wait writes (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind tasks --note "held: 1@s2" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s1")" = tasks ]; then pass "a second wait replaces the record"; else fail "wait replaces (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=cleared" ] && [ ! -f "$wsbd/waiting/s1" ]; then pass "clear removes the record"; else fail "clear (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=cleared" ]; then pass "clearing nothing is cleared"; else fail "clear nothing (rc=$rc: $out)"; fi
# --code-repo on wait: checked against the plan line, as claim checks it, and otherwise unused. A foreign repository posts no record.
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --note "which parser?" --code-repo "$TEST_ROOT/foreign-bd" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ ! -e "$wsbd/waiting/s1" ]; then pass "wait refuses a foreign --code-repo and posts no record"; else fail "wait refuses a foreign --code-repo and posts no record (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --note "which parser?" --code-repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=question" ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s1" 2>/dev/null)" = question ]; then pass "wait with the code repository's own --code-repo posts the record as without it"; else fail "wait with the code repository's own --code-repo posts the record as without it (rc=$rc: $out)"; fi
# Records travel with snapshot and appear after sync on the other host. The claim comes first: a claim removes its session's own waiting record.
run_state "$bd_a" claim docs/plan.md 1 --session s1 >/dev/null
run_state "$bd_a" wait docs/plan.md --session s1 --kind gate --note "BLOCKED on round 3" >/dev/null
run_state "$bd_a" snapshot docs/plan.md --session s1 >/dev/null; git -C "$bd_a" push -q origin hyperpowers/state 2>/dev/null
git -C "$bd_b" fetch -q origin 2>/dev/null; git -C "$bd_b" switch -q -c feat origin/feat 2>/dev/null
run_state "$bd_b" sync docs/plan.md >/dev/null 2>&1; wsbdb=$(run_sdd_dir "$bd_b" docs/plan.md 2>/dev/null)
if [ "$(sed -n 's/^kind=//p' "$wsbdb/waiting/s1" 2>/dev/null)" = gate ] && [ -f "$wsbdb/activity/s1" ]; then pass "waiting and activity records travel with the snapshot"; else fail "records travel ($(ls "$wsbdb" 2>/dev/null | tr '\n' ' '))"; fi
# The board on host B: one session, one waiting record, the frontier, the held task.
out=$(run_state "$bd_b" board docs/plan.md 2>/dev/null); rc=$?
first=$(printf '%s\n' "$out" | sed -n 1p)
if [ "$rc" -eq 0 ] && [ "${first%% sync=*}" = "status=board" ] && printf '%s' "$first" | grep -q ' sessions=1 waiting=1 frontier=none$' && printf '%s\n' "$out" | grep -q '^session s1 task=1 since=.* host=[^ ]* waiting=gate waiting-since=.* note=BLOCKED%20on%20round%203 silence=[0-9]* quiet-since=none$' && printf '%s\n' "$out" | grep -q '^held task=1 owner=s1 since='; then pass "the board lists the session with its host and silence, its wait, the held task and an empty frontier"; else fail "board lines (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# quiet: a held claim, no waiting record, old activity.
run_state "$bd_a" wait docs/plan.md --session s1 --clear >/dev/null; printf '2026-01-01T00:00:00Z\n' > "$wsbd/activity/s1"
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null)
if printf '%s\n' "$out" | grep -q '^session s1 task=1 .* waiting=none .* silence=[0-9]\{6,\} quiet-since=2026-01-01T00:00:00Z$'; then pass "a silent holder is quiet since its last activity, with the silence in seconds"; else fail "quiet ($(printf '%s' "$out" | tr '\n' '|'))"; fi
# Every sync outcome prints the local board with exit 0: offline (dead remote), plain.
git -C "$bd_a" remote set-url origin "$TEST_ROOT/does-not-exist.git"
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=offline' && printf '%s\n' "$out" | grep -q '^session s1 '; then pass "a failed fetch prints the local board with sync=offline"; else fail "board offline (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
git -C "$bd_a" remote set-url origin "$PAIR_REMOTE"
# plain: a repository with a remote whose state fell back to the plain backend.
make_pair bdp; bdp_a=$PAIR_A
# A clone with a remote and no fetch stamp is refused as needs-sync before the worktree add the test hook fails, so the stamp comes first.
printf 'origin hyperpowers/state %s\n' "$(fp "$bdp_a")" > "$STATE_ROOT/$(state_key "$bdp_a").fetched"
ensure "$bdp_a" HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 >/dev/null 2>&1
mkdir -p "$bdp_a/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$bdp_a/docs/plan.md"; git -C "$bdp_a" add docs; git -C "$bdp_a" commit -qm plan
wsbdp=$(run_sdd_dir "$bdp_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsbdp/progress.md"
out=$(run_state "$bdp_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=plain'; then pass "a plain-backend repository prints its board with sync=plain"; else fail "board plain (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
# Leftover branches and siblings.
git -C "$bd_a" branch "feat.$(basename "$wsbd" | sed 's/.*-//').task-9" feat
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: Z\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$bd_a/docs/plan2.md"; git -C "$bd_a" add docs; git -C "$bd_a" commit -qm plan2
wsbd2=$(run_sdd_dir "$bd_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsbd2/progress.md"; run_state "$bd_a" register docs/plan2.md --session s2 --integration feat >/dev/null
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null)
if printf '%s\n' "$out" | grep -q "^leftover branch=feat\..*\.task-9$" && printf '%s\n' "$out" | grep -q "^sibling plan=$(basename "$wsbd2") spec=docs/spec.md integration=feat$"; then pass "the board lists leftover task branches and sibling plans"; else fail "leftovers and siblings ($(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$bd_a" board --repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=board plans=2" ] && [ "$(printf '%s\n' "$out" | grep -c '^plan ws=.* spec=docs/spec.md integration=feat ')" = 2 ]; then pass "board --repo groups the repository's open plans"; else fail "board --repo (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' >> "$wsbd/progress.md"
run_state "$bd_a" claim docs/plan.md final --session s1 >/dev/null
printf '2026-01-01T00:00:00Z\n' > "$wsbd/activity/s1"
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^session s1 task=final since=[^ ]* .* host=$(hostname) waiting=none .* silence=[0-9]\{6,\} quiet-since=2026-01-01T00:00:00Z$"; then pass "the board shows the final holder with its host and silence age"; else fail "final holder row (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$bd_a" board --repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^lease branch=feat session=s1 plan=$(basename "$wsbd") closing=0 host=$(hostname) time=$(sed -n 's/^time=//p' "$(ls -d "$STATE_ROOT/$(state_key "$bd_a")".final-*)")$"; then pass "board --repo lists the branch leases with their holders, hosts and times"; else fail "board --repo leases (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
run_state "$bd_a" claim docs/plan.md final --session s1 --release >/dev/null
# The record's fields: --task takes final, a detached head is detached@<sha7>, the worktree is encoded; a session id never leaves waiting/.
git -C "$bd_a" worktree add -q --detach "$TEST_ROOT/wt at bd" feat 2>/dev/null
out=$(run_state "$TEST_ROOT/wt at bd" wait "$bd_a/docs/plan.md" --session s9 --kind handoff --task final --note "handed back" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=handoff" ] && [ "$(sed -n 's/^task=//p' "$wsbd/waiting/s9")" = final ] && [ "$(sed -n 's/^worktree=//p' "$wsbd/waiting/s9")" = "$(printf '%s' "$TEST_ROOT/wt at bd" | sed 's/ /%20/g')" ] && [ "$(sed -n 's/^branch=//p' "$wsbd/waiting/s9")" = "detached@$(git -C "$bd_a" rev-parse --short=7 feat)" ]; then pass "wait takes --task final and records a detached head and an encoded worktree"; else fail "wait from a detached worktree (rc=$rc: $out: $(tr '\n' '|' < "$wsbd/waiting/s9" 2>/dev/null))"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session ../progress.md --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$wsbd/progress.md" ]; then pass "a session id that leaves waiting/ is refused"; else fail "wait containment (rc=$rc: $out)"; fi
# A classifier failure is no empty frontier: with the plan gone from its ref the board still prints its rows and frontier=none, exit 0, and repeats the classifier's status line and its stderr line.
git -C "$bd_a" rm -q --cached docs/plan.md; git -C "$bd_a" commit -qm "drop the plan from its ref"
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.cls.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q ' frontier=none$' && printf '%s\n' "$out" | grep -q '^session s1 ' && [ "$(grep -cx 'status=error' "$TEST_ROOT/bd.cls.err")" = 1 ] && [ "$(grep -c 'the plan ref feat does not carry docs/plan.md' "$TEST_ROOT/bd.cls.err")" = 1 ]; then pass "a classifier failure prints the board and repeats the classifier's lines on stderr"; else fail "classifier failure (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p) :: $(tr '\n' '|' < "$TEST_ROOT/bd.cls.err"))"; fi
git -C "$bd_a" add docs/plan.md; git -C "$bd_a" commit -qm "restore the plan"
# No checkout and a dead remote: an empty table with the sync's status and exit 0, and nothing on stderr.
mkdir -p "$TEST_ROOT/hostC"
git clone -q --single-branch --branch main "$TEST_ROOT/bd.git" "$TEST_ROOT/hostC/bd" 2>/dev/null; git -C "$TEST_ROOT/hostC/bd" remote set-url origin "$TEST_ROOT/dead.git"
out=$(run_state "$TEST_ROOT/hostC/bd" board docs/plan.md 2>"$TEST_ROOT/bd.c.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=board sync=offline-no-state sessions=0 waiting=0 frontier=none" ] && [ ! -s "$TEST_ROOT/bd.c.err" ]; then pass "a dead remote and no checkout print an empty board with exit 0"; else fail "board without a checkout, dead remote (rc=$rc: $out :: $(tr '\n' '|' < "$TEST_ROOT/bd.c.err"))"; fi
# The frontier is next's answer for a session assigned nothing and holding nothing, even beside a real session named board-reader (the first board's placeholder): its assignment line does not apply.
make_repo "$TEST_ROOT/bd3"; mkdir -p "$TEST_ROOT/bd3/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/bd3/docs/plan.md"; git -C "$TEST_ROOT/bd3" add docs; git -C "$TEST_ROOT/bd3" commit -qm plan
wsbd3=$(run_sdd_dir "$TEST_ROOT/bd3" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\nsession board-reader: tasks 2\n' > "$wsbd3/progress.md"
out=$(run_state "$TEST_ROOT/bd3" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=board sync=no-remote sessions=0 waiting=0 frontier=1,2" ]; then pass "another session's assignment line does not narrow the frontier"; else fail "frontier beside an assigned board-reader (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
# A session id with a newline is one file name but two lines of the board's listing: claim refuses it before writing anything.
out=$(run_state "$TEST_ROOT/bd3" claim docs/plan.md 1 --session $'a\nb' 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd3/claims/task-1" ] && [ ! -e "$wsbd3/activity/"$'a\nb' ]; then pass "claim refuses a session id with a newline and publishes no claim"; else fail "claim with a newline session id (rc=$rc: $out: $(ls -A "$wsbd3/claims" | tr '\n' ' '))"; fi
# A session line of the shape the SDD skill writes names the integration branch after the session's own: the row's branch is the session's alone, and the worktree is unchanged.
printf 'session s10: mode worktree on detached integrating feat at %s started 2026-01-01T00:00:00Z\n' "$TEST_ROOT/wt at bd" >> "$wsbd/progress.md"
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF "session s10 task=none since=none worktree=$(printf '%s' "$TEST_ROOT/wt at bd" | sed 's/ /%20/g') branch=detached host="; then pass "the board takes a session's own branch from a session line that names its integration branch"; else fail "board session line with integrating (rc=$rc: $(printf '%s\n' "$out" | grep '^session s10 '))"; fi

# A directory created at a record's path after record_publish's check: one rename(2) refuses it, where mv -f moved the record inside it and reported success.
rm -f "$TEST_ROOT/bd.rec.seam"
out=$(cd "$bd_a" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/bd.rec.seam" HYPERPOWERS_TEST_WRITER_AT=record-publish-after-check bash "$SDD_STATE" wait docs/plan.md --session srec --kind question --note record 2>"$TEST_ROOT/bd.rec.err"); rc=$?
if [ -f "$TEST_ROOT/bd.rec.seam" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -d "$wsbd/waiting/srec" ] && [ -z "$(ls -A "$wsbd/waiting/srec")" ] && grep -qF "waiting/srec is not a regular file; refusing to replace it" "$TEST_ROOT/bd.rec.err"; then pass "a directory created at a record's path after the check refuses the publish and holds no record"; else fail "a directory created at a record's path after the check refuses the publish and holds no record (rc=$rc: $out: $(ls -A "$wsbd/waiting/srec" 2>/dev/null | tr '\n' ' '))"; fi
rm -rf "$wsbd/waiting/srec" "$wsbd/activity/srec"
# A record rename refused for a reason other than a directory, here EACCES on a read-only waiting directory, names the record and the error code, where it printed only status=error.
mkdir -p "$wsbd/waiting"; chmod 555 "$wsbd/waiting"
out=$(run_state "$bd_a" wait docs/plan.md --session sacc --kind question --note acc 2>"$TEST_ROOT/bd.acc.err"); rc=$?
chmod 755 "$wsbd/waiting"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd/waiting/sacc" ] && grep -q "could not publish .*waiting/sacc: EACCES" "$TEST_ROOT/bd.acc.err"; then pass "a record rename refused with EACCES names the record and the error"; else fail "a record rename refused with EACCES names the record and the error (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/bd.acc.err"))"; fi
rm -rf "$wsbd/activity/sacc"
# A session id holding whitespace or a colon would split the ledger's session line and the board's parse of it: register and wait refuse it before writing anything.
for sid_bad in 'a b' 'x:y'; do
  out1=$(run_state "$bd_a" register docs/plan.md --session "$sid_bad" --integration feat 2>"$TEST_ROOT/bd.sid.err"); rc1=$?
  out2=$(run_state "$bd_a" wait docs/plan.md --session "$sid_bad" --kind question --note sid 2>>"$TEST_ROOT/bd.sid.err"); rc2=$?
  if [ "$rc1" -eq 2 ] && [ "$out1" = "status=error" ] && [ "$rc2" -eq 2 ] && [ "$out2" = "status=error" ] && [ "$(grep -c 'a session id must be one path entry without whitespace, a colon or control characters' "$TEST_ROOT/bd.sid.err")" = 2 ] && [ ! -e "$wsbd/waiting/$sid_bad" ] && [ ! -e "$wsbd/activity/$sid_bad" ]; then pass "register and wait refuse the session id '$sid_bad'"; else fail "register and wait refuse the session id '$sid_bad' (register rc=$rc1: $out1; wait rc=$rc2: $out2: $(tr '\n' '|' < "$TEST_ROOT/bd.sid.err"))"; fi
done
# A symbolic link where a task's claim directory goes is a classifier failure for the board, never a frontier computed through it: the board still prints and exits 0, with frontier=none, and repeats next's refusal on stderr (today it printed frontier=2,3, reading task 1 as held through the link).
mkreg bdl; bdl=$MR_REPO; wsbdl=$MR_WS
mkdir -p "$TEST_ROOT/bdl.outside" "$wsbdl/claims"
printf 'session=s1\ntime=2026-01-01T00:00:00Z\nworktree=/x\n' > "$TEST_ROOT/bdl.outside/owner"
ln -s "$TEST_ROOT/bdl.outside" "$wsbdl/claims/task-1"
out=$(run_state "$bdl" board docs/plan.md 2> "$TEST_ROOT/bdl.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q ' frontier=none$' && [ "$(grep -cx 'status=error' "$TEST_ROOT/bdl.err")" = 1 ] && [ "$(grep -c 'claims/task-1 is or lies under a symbolic link; refusing to use it as a claim' "$TEST_ROOT/bdl.err")" = 1 ]; then pass "the board reads a symbolic link at a task's claim path as a classifier failure"; else fail "the board reads a symbolic link at a task's claim path as a classifier failure (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p) :: $(tr '\n' '|' < "$TEST_ROOT/bdl.err"))"; fi
state_suite_status
