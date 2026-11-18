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
out=$(cd "$TEST_ROOT" && bash "$SDD_STATE" board "$bd_a/docs/plan.md" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q ' frontier=1$' && ! printf '%s\n' "$out" | grep -q '^leftover '; then pass "a board run outside any repository still computes the frontier and prints no leftovers"; else fail "board outside a repository (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --task 1 --note "which parser?" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=question" ] && [ "$(sed -n 's/^note=//p' "$wsbd/waiting/s1")" = "which parser?" ] && [ -f "$wsbd/activity/s1" ]; then pass "wait writes the record and the activity stamp"; else fail "wait writes (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind tasks --note "held: 1@s2" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s1")" = tasks ]; then pass "a second wait replaces the record"; else fail "wait replaces (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --note "$(printf 'two\nlines')" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s1")" = tasks ]; then pass "a note with a newline is refused and the record kept"; else fail "newline refused (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=cleared" ] && [ ! -f "$wsbd/waiting/s1" ]; then pass "clear removes the record"; else fail "clear (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=cleared" ]; then pass "clearing nothing is cleared"; else fail "clear nothing (rc=$rc: $out)"; fi
# --code-repo on wait: checked against the plan line, as claim checks it, and otherwise unused. A foreign repository posts no record and clears none.
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --note "which parser?" --code-repo "$TEST_ROOT/foreign-bd" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ ! -e "$wsbd/waiting/s1" ]; then pass "wait refuses a foreign --code-repo and posts no record"; else fail "wait refuses a foreign --code-repo and posts no record (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --kind question --note "which parser?" --code-repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=question" ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s1" 2>/dev/null)" = question ]; then pass "wait with the code repository's own --code-repo posts the record as without it"; else fail "wait with the code repository's own --code-repo posts the record as without it (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear --code-repo "$TEST_ROOT/foreign-bd" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ -f "$wsbd/waiting/s1" ]; then pass "wait --clear refuses a foreign --code-repo and keeps the record"; else fail "wait --clear refuses a foreign --code-repo and keeps the record (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s1 --clear --code-repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=cleared" ] && [ ! -e "$wsbd/waiting/s1" ]; then pass "wait --clear with the code repository's own --code-repo clears as without it"; else fail "wait --clear with the code repository's own --code-repo clears as without it (rc=$rc: $out)"; fi
# Records travel with snapshot and appear after sync on the other host. The claim comes first: a claim removes its session's own waiting record.
run_state "$bd_a" claim docs/plan.md 1 --session s1 >/dev/null
run_state "$bd_a" wait docs/plan.md --session s1 --kind gate --note "BLOCKED on round 3" >/dev/null
printf '2026-01-01T00:00:00Z\n' > "$wsbd/activity/s1"
run_state "$bd_a" snapshot docs/plan.md --session s1 >/dev/null; git -C "$bd_a" push -q origin hyperpowers/state 2>/dev/null
if [ "$(cat "$wsbd/activity/s1")" != "2026-01-01T00:00:00Z" ]; then pass "snapshot --session stamps activity"; else fail "snapshot --session stamps activity"; fi
git -C "$bd_b" fetch -q origin 2>/dev/null; git -C "$bd_b" switch -q -c feat origin/feat 2>/dev/null
run_state "$bd_b" sync docs/plan.md >/dev/null 2>&1; wsbdb=$(run_sdd_dir "$bd_b" docs/plan.md 2>/dev/null)
if [ "$(sed -n 's/^kind=//p' "$wsbdb/waiting/s1" 2>/dev/null)" = gate ] && [ -f "$wsbdb/activity/s1" ]; then pass "waiting and activity records travel with the snapshot"; else fail "records travel ($(ls "$wsbdb" 2>/dev/null | tr '\n' ' '))"; fi
# The board on host B: one session, one waiting record, the frontier, the held task.
out=$(run_state "$bd_b" board docs/plan.md 2>/dev/null); rc=$?
first=$(printf '%s\n' "$out" | sed -n 1p)
if [ "$rc" -eq 0 ] && [ "${first%% sync=*}" = "status=board" ] && printf '%s' "$first" | grep -q ' sessions=1 waiting=1 frontier=none$' && printf '%s\n' "$out" | grep -q '^session s1 task=1 since=.* host=[^ ]* waiting=gate waiting-since=.* note=BLOCKED%20on%20round%203 silence=[0-9]* quiet-since=none$' && printf '%s\n' "$out" | grep -q '^held task=1 owner=s1 since='; then pass "the board lists the session with its host and silence, its wait, the held task and an empty frontier"; else fail "board lines (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# diverged: both hosts edit the same report and snapshot; B's board still prints, with sync=diverged.
printf 'A\n' > "$wsbd/task-1-report.md"; run_state "$bd_a" snapshot docs/plan.md >/dev/null; git -C "$bd_a" push -q origin hyperpowers/state 2>/dev/null
printf 'B\n' > "$wsbdb/task-1-report.md"; run_state "$bd_b" snapshot docs/plan.md >/dev/null
out=$(run_state "$bd_b" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=diverged' && printf '%s\n' "$out" | grep -q '^session s1 '; then pass "a diverged state branch prints the local board with sync=diverged"; else fail "board diverged (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
# quiet: a held claim, no waiting record, old activity.
run_state "$bd_a" wait docs/plan.md --session s1 --clear >/dev/null; printf '2026-01-01T00:00:00Z\n' > "$wsbd/activity/s1"
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null)
if printf '%s\n' "$out" | grep -q '^session s1 task=1 .* waiting=none .* silence=[0-9]\{6,\} quiet-since=2026-01-01T00:00:00Z$'; then pass "a silent holder is quiet since its last activity, with the silence in seconds"; else fail "quiet ($(printf '%s' "$out" | tr '\n' '|'))"; fi
# Every sync outcome prints the local board with exit 0: offline (dead remote), plain, no-remote.
git -C "$bd_a" remote set-url origin "$TEST_ROOT/does-not-exist.git"
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=offline' && printf '%s\n' "$out" | grep -q '^session s1 '; then pass "a failed fetch prints the local board with sync=offline"; else fail "board offline (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
git -C "$bd_a" remote set-url origin "$PAIR_REMOTE"
make_repo "$TEST_ROOT/bd0"; mkdir -p "$TEST_ROOT/bd0/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/bd0/docs/plan.md"; git -C "$TEST_ROOT/bd0" add docs; git -C "$TEST_ROOT/bd0" commit -qm plan
run_sdd_dir "$TEST_ROOT/bd0" docs/plan.md >/dev/null 2>&1
out=$(run_state "$TEST_ROOT/bd0" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=no-remote'; then pass "a repository without a remote prints its board with sync=no-remote"; else fail "board no-remote (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
# plain: a repository with a remote whose state fell back to the plain backend.
make_pair bdp; bdp_a=$PAIR_A
# A clone with a remote and no fetch stamp is refused as needs-sync before the worktree add the test hook fails, so the stamp comes first.
printf 'origin hyperpowers/state %s\n' "$(fp "$bdp_a")" > "$STATE_ROOT/$(state_key "$bdp_a").fetched"
ensure "$bdp_a" HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 >/dev/null 2>&1
mkdir -p "$bdp_a/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$bdp_a/docs/plan.md"; git -C "$bdp_a" add docs; git -C "$bdp_a" commit -qm plan
wsbdp=$(run_sdd_dir "$bdp_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsbdp/progress.md"
out=$(run_state "$bdp_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=plain'; then pass "a plain-backend repository prints its board with sync=plain"; else fail "board plain (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
out=$(run_state "$bdp_a" snapshot docs/plan.md --session sp 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=plain" ] && [ -f "$wsbdp/activity/sp" ]; then pass "snapshot --session on the plain backend still stamps activity"; else fail "plain snapshot --session (rc=$rc: $out)"; fi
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
# The lease's history beside it is no lease; a holder whose activity file is gone is quiet since its claim, the last activity the dossier records.
bdl=$(ls -d "$STATE_ROOT/$(state_key "$bd_a")".final-*); cp "$bdl" "$bdl.history"
out=$(run_state "$bd_a" board --repo "$bd_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | grep -c '^lease ')" = 1 ]; then pass "board --repo reads the lease and not its history"; else fail "board --repo lease history (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
rm -f "$bdl.history" "$wsbd/activity/s1"
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^session s1 task=final .* silence=none quiet-since=$(sed -n 's/^time=//p' "$wsbd/claims/final/owner")$"; then pass "a holder without an activity file is quiet since its claim"; else fail "quiet without activity (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
run_state "$bd_a" claim docs/plan.md final --session s1 --release >/dev/null
# The record's fields: --task takes a number or final, a detached head is detached@<sha7>, the worktree is encoded; a session id never leaves waiting/.
git -C "$bd_a" worktree add -q --detach "$TEST_ROOT/wt at bd" feat 2>/dev/null
out=$(run_state "$TEST_ROOT/wt at bd" wait "$bd_a/docs/plan.md" --session s9 --kind handoff --task final --note "handed back" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=handoff" ] && [ "$(sed -n 's/^task=//p' "$wsbd/waiting/s9")" = final ] && [ "$(sed -n 's/^worktree=//p' "$wsbd/waiting/s9")" = "$(printf '%s' "$TEST_ROOT/wt at bd" | sed 's/ /%20/g')" ] && [ "$(sed -n 's/^branch=//p' "$wsbd/waiting/s9")" = "detached@$(git -C "$bd_a" rev-parse --short=7 feat)" ]; then pass "wait takes --task final and records a detached head and an encoded worktree"; else fail "wait from a detached worktree (rc=$rc: $out: $(tr '\n' '|' < "$wsbd/waiting/s9" 2>/dev/null))"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s9 --kind question --task 2x --note "x" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(sed -n 's/^kind=//p' "$wsbd/waiting/s9")" = handoff ]; then pass "a --task that is neither a number nor final is refused and the record kept"; else fail "wait --task refused (rc=$rc: $out)"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session ../progress.md --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$wsbd/progress.md" ]; then pass "a session id that leaves waiting/ is refused"; else fail "wait containment (rc=$rc: $out)"; fi
# The session row takes its worktree from the session line even when the path holds " at ", and a session id is never expanded as a glob (the board runs where docs/ matches d*).
printf 'session s9: mode worktree on side at %s started 2026-01-01T00:00:00Z\n' "$TEST_ROOT/wt at bd" >> "$wsbd/progress.md"
run_state "$bd_a" wait docs/plan.md --session 'd*' --kind question --note "glob" >/dev/null 2>&1
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF "session s9 task=none since=none worktree=$(printf '%s' "$TEST_ROOT/wt at bd" | sed 's/ /%20/g') branch=side host=$(hostname) waiting=handoff " && printf '%s\n' "$out" | grep -q '^session d\* task=none ' && ! printf '%s\n' "$out" | grep -q '^session docs '; then pass "the board parses a worktree holding \" at \" and never expands a session id"; else fail "board session ids (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# A session id may begin with a dot: the board lists it, and the per-plan board and board --repo count it alike.
run_state "$bd_a" wait docs/plan.md --session .blocked --kind question --note "dot" >/dev/null 2>&1
nwbd=$(find "$wsbd/waiting" -mindepth 1 -maxdepth 1 -type f | grep -c .)
out=$(run_state "$bd_a" board docs/plan.md 2>/dev/null); rc=$?
nsbd=$(printf '%s\n' "$out" | sed -n '1s/.* sessions=\([0-9]*\) .*/\1/p')
outr=$(run_state "$bd_a" board --repo "$bd_a" 2>/dev/null)
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^session \.blocked task=none .* waiting=question ' && printf '%s\n' "$out" | sed -n 1p | grep -q " waiting=$nwbd " && printf '%s\n' "$outr" | grep -q "^plan ws=$(basename "$wsbd") .* sessions=$nsbd waiting=$nwbd held="; then pass "a dot-named session is listed and counted by both boards"; else fail "dot-named session (rc=$rc: $(printf '%s' "$out" | tr '\n' '|') :: $(printf '%s' "$outr" | tr '\n' '|'))"; fi
# No record writer makes a temporary file inside the workspace (a snapshot staging plans/<ws> would commit it): every mktemp a wait runs, for its record and its activity stamp, targets the state root beside the checkout.
mkdir -p "$TEST_ROOT/shim"; : > "$TEST_ROOT/mktemp.log"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexec %s "$@"\n' "$TEST_ROOT/mktemp.log" "$(command -v mktemp)" > "$TEST_ROOT/shim/mktemp"; chmod +x "$TEST_ROOT/shim/mktemp"
out=$(cd "$bd_a" && PATH="$TEST_ROOT/shim:$PATH" bash "$SDD_STATE" wait docs/plan.md --session s7 --kind question --note "shim" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=waiting kind=question" ] && [ "$(grep -cxF "$STATE_ROOT/.sdd-record.XXXXXX" "$TEST_ROOT/mktemp.log")" = 2 ] && ! grep -qF "$wsbd/" "$TEST_ROOT/mktemp.log"; then pass "wait makes its temporary files outside the workspace"; else fail "wait temporary files ($(tr '\n' '|' < "$TEST_ROOT/mktemp.log"))"; fi
# An entry at a record's path that is not a regular file is refused, never renamed into, and the temporary file is removed.
mkdir -p "$wsbd/waiting/s8" "$wsbd/activity/s6"
out=$(run_state "$bd_a" wait docs/plan.md --session s8 --kind question --note "dir" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -z "$(ls -A "$wsbd/waiting/s8")" ] && [ -z "$(find "$STATE_ROOT" -maxdepth 1 -name '.sdd-record.*')" ]; then pass "a directory at the waiting record's path is refused"; else fail "waiting record over a directory (rc=$rc: $out: $(ls -A "$wsbd/waiting/s8" | tr '\n' ' '))"; fi
out=$(run_state "$bd_a" wait docs/plan.md --session s6 --clear 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -z "$(ls -A "$wsbd/activity/s6")" ] && [ -z "$(find "$STATE_ROOT" -maxdepth 1 -name '.sdd-record.*')" ]; then pass "a directory at the activity stamp's path is refused"; else fail "activity stamp over a directory (rc=$rc: $out: $(ls -A "$wsbd/activity/s6" | tr '\n' ' '))"; fi
rmdir "$wsbd/waiting/s8" "$wsbd/activity/s6"
# A classifier failure is no empty frontier: with the plan gone from its ref the board still prints its rows and frontier=none, exit 0, and repeats the classifier's status line and its stderr line.
git -C "$bd_a" rm -q --cached docs/plan.md; git -C "$bd_a" commit -qm "drop the plan from its ref"
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.cls.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q ' frontier=none$' && printf '%s\n' "$out" | grep -q '^session s1 ' && [ "$(grep -cx 'status=error' "$TEST_ROOT/bd.cls.err")" = 1 ] && [ "$(grep -c 'the plan ref feat does not carry docs/plan.md' "$TEST_ROOT/bd.cls.err")" = 1 ]; then pass "a classifier failure prints the board and repeats the classifier's lines on stderr"; else fail "classifier failure (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p) :: $(tr '\n' '|' < "$TEST_ROOT/bd.cls.err"))"; fi
git -C "$bd_a" add docs/plan.md; git -C "$bd_a" commit -qm "restore the plan"
# A non-success sync that explains itself on stderr (a foreign branch at the state name): its line is repeated exactly once and the local rows stay.
git -C "$bd_a" push -q -f origin feat:hyperpowers/state 2>/dev/null
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.foreign.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q '^status=board sync=foreign ' && printf '%s\n' "$out" | grep -q '^session s1 ' && [ "$(grep -c . "$TEST_ROOT/bd.foreign.err")" = 1 ] && grep -q 'is not a hyperpowers state branch' "$TEST_ROOT/bd.foreign.err"; then pass "a failed sync's stderr line is repeated once above the local board"; else fail "foreign sync replay (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p) :: $(tr '\n' '|' < "$TEST_ROOT/bd.foreign.err"))"; fi
# No checkout and a failed sync: an empty table with the sync's status, exit 0, the sync's own stderr line once and no needs-sync line (a dead remote, then a foreign state branch).
mkdir -p "$TEST_ROOT/hostC" "$TEST_ROOT/hostD"
git clone -q --single-branch --branch main "$TEST_ROOT/bd.git" "$TEST_ROOT/hostC/bd" 2>/dev/null; git -C "$TEST_ROOT/hostC/bd" remote set-url origin "$TEST_ROOT/dead.git"
out=$(run_state "$TEST_ROOT/hostC/bd" board docs/plan.md 2>"$TEST_ROOT/bd.c.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=board sync=offline-no-state sessions=0 waiting=0 frontier=none" ] && [ ! -s "$TEST_ROOT/bd.c.err" ]; then pass "a dead remote and no checkout print an empty board with exit 0"; else fail "board without a checkout, dead remote (rc=$rc: $out :: $(tr '\n' '|' < "$TEST_ROOT/bd.c.err"))"; fi
git clone -q --single-branch --branch main "$TEST_ROOT/bd.git" "$TEST_ROOT/hostD/bd" 2>/dev/null
out=$(run_state "$TEST_ROOT/hostD/bd" board docs/plan.md 2>"$TEST_ROOT/bd.d.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=board sync=foreign sessions=0 waiting=0 frontier=none" ] && [ "$(grep -c . "$TEST_ROOT/bd.d.err")" = 1 ] && grep -q 'is not a hyperpowers state branch' "$TEST_ROOT/bd.d.err"; then pass "a foreign state branch and no checkout print an empty board and the sync's line once"; else fail "board without a checkout, foreign (rc=$rc: $out :: $(tr '\n' '|' < "$TEST_ROOT/bd.d.err"))"; fi
# The frontier is next's answer for a session assigned nothing and holding nothing, even beside a real session named board-reader (the first board's placeholder): neither its assignment line nor its claim applies.
make_repo "$TEST_ROOT/bd3"; mkdir -p "$TEST_ROOT/bd3/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/bd3/docs/plan.md"; git -C "$TEST_ROOT/bd3" add docs; git -C "$TEST_ROOT/bd3" commit -qm plan
wsbd3=$(run_sdd_dir "$TEST_ROOT/bd3" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\nsession board-reader: tasks 2\n' > "$wsbd3/progress.md"
out=$(run_state "$TEST_ROOT/bd3" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=board sync=no-remote sessions=0 waiting=0 frontier=1,2" ]; then pass "another session's assignment line does not narrow the frontier"; else fail "frontier beside an assigned board-reader (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
run_state "$TEST_ROOT/bd3" claim docs/plan.md 2 --session board-reader >/dev/null 2>&1
out=$(run_state "$TEST_ROOT/bd3" board docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=board sync=no-remote sessions=1 waiting=0 frontier=1" ]; then pass "a task claimed by a session named board-reader is held, not claimable"; else fail "frontier beside a board-reader claim (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p))"; fi
# A session id that is not a single path entry names no record: wait and the activity stamp of snapshot --session refuse it and make no directory for it (one would block session a's own records and show a phantom session).
out=$(run_state "$bd_a" wait docs/plan.md --session a/b --kind question --note "nested" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd/waiting/a" ] && [ ! -e "$wsbd/activity/a" ]; then pass "wait refuses a session id holding a slash and makes no directory"; else fail "wait with a nested session id (rc=$rc: $out: $(ls -A "$wsbd/waiting" "$wsbd/activity" | tr '\n' ' '))"; fi
out=$(run_state "$bd_a" snapshot docs/plan.md --session c/d 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd/activity/c" ]; then pass "snapshot --session refuses a session id holding a slash and makes no directory"; else fail "snapshot with a nested session id (rc=$rc: $out: $(ls -A "$wsbd/activity" | tr '\n' ' '))"; fi
# A session id with a newline is one file name but two lines of the board's listing: wait, snapshot --session and claim refuse it before writing anything, and the board's counts stay.
counts_bd() { run_state "$1" board docs/plan.md 2>/dev/null | sed -n '1s/.* \(sessions=[0-9]* waiting=[0-9]*\) .*/\1/p'; }
before_bd=$(counts_bd "$bd_a")
out=$(run_state "$bd_a" wait docs/plan.md --session $'a\nb' --kind question --note "newline" 2>"$TEST_ROOT/bd.nl.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(grep -c . "$TEST_ROOT/bd.nl.err")" = 1 ] && [ ! -e "$wsbd/waiting/"$'a\nb' ] && [ ! -e "$wsbd/activity/"$'a\nb' ] && [ -n "$before_bd" ] && [ "$(counts_bd "$bd_a")" = "$before_bd" ]; then pass "wait refuses a session id with a newline, writes no record and leaves the board's counts"; else fail "wait with a newline session id (rc=$rc: $out: $before_bd -> $(counts_bd "$bd_a") :: $(tr '\n' '|' < "$TEST_ROOT/bd.nl.err"))"; fi
out=$(run_state "$bd_a" snapshot docs/plan.md --session $'c\nd' 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd/activity/"$'c\nd' ] && [ "$(counts_bd "$bd_a")" = "$before_bd" ]; then pass "snapshot --session refuses a session id with a newline and stamps nothing"; else fail "snapshot with a newline session id (rc=$rc: $out: $(ls -A "$wsbd/activity" | tr '\n' ' '))"; fi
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
# A session id holding whitespace or a colon would split the ledger's session line and the board's parse of it: register and wait refuse it before writing anything.
for sid_bad in 'a b' 'x: mode y' 'x:y'; do
  out1=$(run_state "$bd_a" register docs/plan.md --session "$sid_bad" --integration feat 2>"$TEST_ROOT/bd.sid.err"); rc1=$?
  out2=$(run_state "$bd_a" wait docs/plan.md --session "$sid_bad" --kind question --note sid 2>>"$TEST_ROOT/bd.sid.err"); rc2=$?
  if [ "$rc1" -eq 2 ] && [ "$out1" = "status=error" ] && [ "$rc2" -eq 2 ] && [ "$out2" = "status=error" ] && [ "$(grep -c 'a session id must be one path entry without whitespace, a colon or control characters' "$TEST_ROOT/bd.sid.err")" = 2 ] && [ ! -e "$wsbd/waiting/$sid_bad" ] && [ ! -e "$wsbd/activity/$sid_bad" ]; then pass "register and wait refuse the session id '$sid_bad'"; else fail "register and wait refuse the session id '$sid_bad' (register rc=$rc1: $out1; wait rc=$rc2: $out2: $(tr '\n' '|' < "$TEST_ROOT/bd.sid.err"))"; fi
done
# A waiting entry whose name holds a newline, as a fetched state branch can carry, is no session id: the board skips it instead of printing a row for each line of its name.
mkdir -p "$wsbd/waiting"; printf 'session=a\n' > "$wsbd/waiting/"$'a\nb'
out=$(run_state "$bd_a" board docs/plan.md 2>"$TEST_ROOT/bd.phantom.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | grep -cE '^session (a|b) ')" = 0 ] && grep -qF 'a session id must be one path entry' "$TEST_ROOT/bd.phantom.err"; then pass "a waiting entry whose name holds a newline shows no phantom sessions on the board"; else fail "a waiting entry whose name holds a newline shows no phantom sessions on the board (rc=$rc: $(printf '%s\n' "$out" | grep -E '^session (a|b) ' | tr '\n' '|'))"; fi
rm -f "$wsbd/waiting/"$'a\nb'
state_suite_status
