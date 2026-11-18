#!/usr/bin/env bash
# SDD state branch: final (claim, lease, finish).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "final: claim, lease, finish"
make_pair fn; fn_a=$PAIR_A
mkdir -p "$fn_a/docs"; : > "$fn_a/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fn_a/docs/plan.md"
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fn_a/docs/plan2.md"
git -C "$fn_a" add docs; git -C "$fn_a" commit -qm plans; git -C "$fn_a" push -q origin main 2>/dev/null; git -C "$fn_a" switch -q -c feature/foo
run_state "$fn_a" sync docs/plan.md >/dev/null 2>&1; wsfn=$(run_sdd_dir "$fn_a" docs/plan.md 2>/dev/null); wsfn2=$(run_sdd_dir "$fn_a" docs/plan2.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfn/progress.md"; printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsfn2/progress.md"
run_state "$fn_a" register docs/plan.md --session s1 --integration feature/foo >/dev/null; run_state "$fn_a" register docs/plan2.md --session s2 --integration feature/foo >/dev/null
run_state "$fn_a" claim docs/plan.md 1 --session s1 >/dev/null
out=$(run_state "$fn_a" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "$out" = "status=blocked task=final waiting=1" ]; then pass "final is blocked while a task is open"; else fail "final blocked (rc=$rc: $out)"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfn/progress.md"
run_state "$fn_a" wait docs/plan.md --session s1 --kind tasks --note "final waits on task 1" >/dev/null 2>&1
out=$(run_state "$fn_a" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
lease_fn=$(ls "$STATE_ROOT/$(state_key "$fn_a").final-"* 2>/dev/null | head -n 1)
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=claimed task=final" ] && [ -n "$lease_fn" ] && [ "$(sed -n 's/^branch=//p' "$lease_fn")" = "feature/foo" ] && [ "$(sed -n 's/^closing=//p' "$lease_fn")" = 0 ] && [ -d "$wsfn/claims/final" ]; then pass "final claims the plan and takes a slash-safe lease on the branch"; else fail "final claimed (rc=$rc: $out: $lease_fn)"; fi
if [ "$rc" -eq 0 ] && [ ! -e "$wsfn/waiting/s1" ]; then pass "the final claim removes its session's tasks waiting record"; else fail "the final claim removes its session's tasks waiting record (rc=$rc: $(tr '\n' ' ' < "$wsfn/waiting/s1" 2>/dev/null))"; fi
# The holder's repeat of claim final clears the record too: a final claim whose activity write failed after the claim and the lease were published (a directory stands where the wait wrote the activity stamp) leaves the session's waiting record, and the repeat that answers held own=1 removes it.
mkreg clrf; clrf=$MR_REPO; wsclrf=$MR_WS
printf 'Task %s: complete (commits 1111111..2222222, review clean)\n' 1 2 3 >> "$wsclrf/progress.md"
run_state "$clrf" wait docs/plan.md --session s1 --kind tasks --note "final waits on the last review" >/dev/null 2>&1
rm -f "$wsclrf/activity/s1"; mkdir "$wsclrf/activity/s1"
out=$(run_state "$clrf" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -d "$wsclrf/claims/final" ] && [ "$(sed -n 's/^kind=//p' "$wsclrf/waiting/s1" 2>/dev/null)" = tasks ]; then pass "a final claim whose activity write fails leaves its session's waiting record"; else fail "a final claim whose activity write fails leaves its session's waiting record (rc=$rc: $out)"; fi
rmdir "$wsclrf/activity/s1"
out=$(run_state "$clrf" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=held task=final owner=s1 own=1" ] && [ ! -e "$wsclrf/waiting/s1" ] && [ -f "$wsclrf/activity/s1" ]; then pass "the holder's repeated final claim removes its session's tasks waiting record"; else fail "the holder's repeated final claim removes its session's tasks waiting record (rc=$rc: $out: $(tr '\n' ' ' < "$wsclrf/waiting/s1" 2>/dev/null))"; fi
printf 'time=2026-01-01T00:00:00Z\n' >> "$lease_fn"
out=$(run_state "$fn_a" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=final owner=s1 own=1 lease=$(basename "$lease_fn")" ] && grep -q '^time=2026-01-01T00:00:00Z$' "$lease_fn"; then pass "the holder's repeated final claim leaves the lease untouched"; else fail "own final re-claim (rc=$rc: $out)"; fi
rm -f "$wsfn/activity/s1"
out=$(run_state "$fn_a" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=held task=final owner=s1 own=1" ] && [ -f "$wsfn/activity/s1" ] && grep -q '^time=2026-01-01T00:00:00Z$' "$lease_fn"; then pass "the holder's repeat writes its activity again and still leaves the lease untouched"; else fail "own repeat activity (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan.md final --session s3 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "${out%% since=*}" = "status=held task=final owner=s1" ]; then pass "a second session of the same plan sees final held"; else fail "final held (rc=$rc: $out)"; fi
printf 'Task 1: complete (commits 3333333..4444444, review clean)\n' >> "$wsfn2/progress.md"
out=$(run_state "$fn_a" claim docs/plan2.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=held task=final lease=s1 plan=$(basename "$wsfn")" ] && [ -d "$wsfn2/claims/final" ]; then pass "a sibling plan's final waits for the branch lease and keeps its own claim"; else fail "sibling lease held (rc=$rc: $out)"; fi
if [ -f "$wsfn2/activity/s2" ]; then pass "the claimant waiting for the lease writes its activity"; else fail "lease-waiting activity ($(ls "$wsfn2" 2>/dev/null | tr '\n' ' '))"; fi
out=$(run_state "$fn_a" finish docs/plan2.md --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=not-holder owner=s1" ] && [ -f "$wsfn2/progress.md" ] && [ -d "$wsfn2/claims/final" ]; then pass "finish refuses the final claimant still waiting for another plan's lease"; else fail "lease-waiting finish (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" finish docs/plan.md --session s3 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=not-holder owner=s1" ]; then pass "finish refuses a session that does not hold final"; else fail "finish not-holder (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" finish docs/plan.md --session s3 --force 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ]; then pass "--force does not bypass the final claim"; else fail "force bypass (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" lease docs/plan2.md --closing --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=no-lease" ]; then pass "closing without the lease is no-lease"; else fail "closing no-lease (rc=$rc: $out)"; fi
make_repo "$TEST_ROOT/foreign-fn"
out=$(run_state "$fn_a" lease docs/plan.md --release --session s1 --code-repo "$TEST_ROOT/foreign-fn" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ -f "$lease_fn" ]; then pass "lease refuses a foreign --code-repo while the ledger exists"; else fail "lease wrong-repo (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" finish docs/plan.md --session s1 --code-repo "$TEST_ROOT/foreign-fn" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ -d "$wsfn" ]; then pass "finish refuses a foreign --code-repo before touching the workspace"; else fail "finish wrong-repo (rc=$rc: $out)"; fi
out=$(cd "$TEST_ROOT/foreign-fn" && bash "$SDD_STATE" finish "$fn_a/docs/plan.md" --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ -d "$wsfn" ]; then pass "finish run from a foreign repository without --code-repo leaves the workspace intact"; else fail "finish foreign cwd (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" lease docs/plan.md --closing --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=sibling-open plan=$(basename "$wsfn2")" ] && [ "$(sed -n 's/^closing=//p' "$lease_fn")" = 0 ]; then pass "closing is refused while a sibling plan is open"; else fail "sibling-open (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" finish docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$wsfn" ] && [ -f "$lease_fn" ]; then pass "the holder finishes and the lease survives the workspace"; else fail "holder finishes (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan2.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ]; then pass "the lease still blocks the sibling after finish"; else fail "lease after finish (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" lease docs/plan.md --release --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_fn" ]; then pass "release finds the lease by workspace and session with no workspace on disk"; else fail "release after finish (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" lease docs/plan.md --release --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=no-lease" ]; then pass "a second release is quiet"; else fail "second release (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan2.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=claimed task=final" ]; then pass "the sibling takes the lease once released"; else fail "sibling takes lease (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" lease docs/plan2.md --closing --session s2 2>/dev/null); rc=$?
lease_fn2=$(ls "$STATE_ROOT/$(state_key "$fn_a").final-"* | head -n 1)
if [ "$rc" -eq 0 ] && [ "$out" = "status=closing" ] && [ "$(sed -n 's/^closing=//p' "$lease_fn2")" = 1 ]; then pass "the last open plan may close the branch"; else fail "closing (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan2.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=held task=final owner=s2 own=1" ] && [ "$(sed -n 's/^closing=//p' "$lease_fn2")" = 1 ]; then pass "the holder's repeated final claim keeps closing=1"; else fail "own re-claim keeps closing (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan2.md final --session s2 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=held task=final owner=s2 own=1" ] && [ "$(sed -n 's/^closing=//p' "$lease_fn2")" = 1 ] && [ ! -e "$wsfn2/claims/final/owner.history" ]; then pass "the holder's own takeover is the repeat and cannot reopen a closing branch"; else fail "own takeover keeps closing (rc=$rc: $out)"; fi
# finish removed plan.md's workspace; a new session's Setup writes the ledger again before it registers.
printf '# SDD ledger — plan: docs/plan.md\n' > "$(run_sdd_dir "$fn_a" docs/plan.md 2>/dev/null)/progress.md"
out=$(run_state "$fn_a" register docs/plan.md --session s4 --integration feature/foo 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=branch-closing" ]; then pass "a registration on a closing branch is refused"; else fail "register branch-closing (rc=$rc: $out)"; fi
printf '# R\n\n**Spec:** docs/spec2.md\n\n### Task 1: C\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fn_a/docs/plan3.md"; : > "$fn_a/docs/spec2.md"; git -C "$fn_a" add docs; git -C "$fn_a" commit -qm plan3
wsfn3=$(run_sdd_dir "$fn_a" docs/plan3.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan3.md\nplan: integration feature/foo code-root %s plan-ref feature/foo plan-root %s spec docs/spec2.md\n' "$(git -C "$fn_a" rev-list --max-parents=0 HEAD | sort | head -n 1 | cut -c1-7)" "$(git -C "$fn_a" rev-list --max-parents=0 HEAD | sort | head -n 1 | cut -c1-7)" > "$wsfn3/progress.md"
out=$(run_state "$fn_a" claim docs/plan3.md 1 --session s5 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=branch-closing" ]; then pass "a task claim on a closing branch is refused"; else fail "claim branch-closing (rc=$rc: $out)"; fi
# A takeover of a dead holder's final and lease, on the explicit flag alone.
out=$(run_state "$fn_a" claim docs/plan2.md final --session s6 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ]; then pass "final is held for a stranger without the flag"; else fail "stranger held (rc=$rc: $out)"; fi
out=$(run_state "$fn_a" claim docs/plan2.md final --session s6 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(sed -n 's/^session=//p' "$lease_fn2")" = s6 ] && [ "$(sed -n 's/^session=//p' "$wsfn2/claims/final/owner")" = s6 ] && grep -q 'superseded' "$wsfn2/claims/final/owner.history"; then pass "a takeover moves the final claim and the lease on the flag alone"; else fail "final takeover (rc=$rc: $out)"; fi
# s2 had closed the branch before s6 took over with the workspace present: the takeover must not reopen it to registrations or task claims.
out=$(run_state "$fn_a" register docs/plan.md --session s4 --integration feature/foo 2>/dev/null); rc=$?
out2=$(run_state "$fn_a" claim docs/plan3.md 1 --session s5 2>/dev/null); rc2=$?
if [ "$(sed -n 's/^closing=//p' "$lease_fn2")" = 1 ] && grep -q '^session=s2$' "$lease_fn2.history" && [ "$rc" -eq 15 ] && [ "$out" = "status=branch-closing" ] && [ "$rc2" -eq 15 ] && [ "$out2" = "status=branch-closing" ]; then pass "a takeover of a closing branch's lease keeps closing=1, and registration and task claims stay refused"; else fail "takeover keeps closing (closing=$(sed -n 's/^closing=//p' "$lease_fn2") register rc=$rc: $out / claim rc=$rc2: $out2)"; fi
# The race needs an open branch, so the closing=1 the takeover kept is reset by hand, as a holder that never closed would have left it.
sed 's/^closing=.*/closing=0/' "$lease_fn2" > "$TEST_ROOT/fn.lease2" && mv -f "$TEST_ROOT/fn.lease2" "$lease_fn2"
# The closing race: the closing pauses between its sibling check and its write while a sibling registers; the locks serialize them, so exactly one succeeds.
rm -rf "$wsfn3"; wsfn3=$(run_sdd_dir "$fn_a" docs/plan3.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan3.md\n' > "$wsfn3/progress.md"
co_fn=$(dirname "$(dirname "$wsfn2")")
: > "$co_fn/.lease-before-close-pause"
( cd "$fn_a" && HYPERPOWERS_TEST_PAUSE_AT=lease-before-close bash "$SDD_STATE" lease docs/plan2.md --closing --session s6 > "$TEST_ROOT/fn.close" 2>/dev/null; echo $? > "$TEST_ROOT/fn.closerc" ) &
n=0; while [ ! -e "$co_fn/.lease-before-close-paused" ] && [ "$n" -lt 200 ]; do sleep 0.1; n=$((n + 1)); done
fn_paused=0; [ -e "$co_fn/.lease-before-close-paused" ] && fn_paused=1
( cd "$fn_a" && bash "$SDD_STATE" register docs/plan3.md --session s7 --integration feature/foo > "$TEST_ROOT/fn.reg" 2>/dev/null; echo $? > "$TEST_ROOT/fn.regrc" ) &
# The pause holds until the register has finished or 5 s have passed: under the locks it cannot finish while the closing is paused, and without them it would register inside the window.
n=0; while [ ! -s "$TEST_ROOT/fn.regrc" ] && [ "$n" -lt 50 ]; do sleep 0.1; n=$((n + 1)); done
rm -f "$co_fn/.lease-before-close-pause"; wait
r1=$(cat "$TEST_ROOT/fn.closerc"); r2=$(cat "$TEST_ROOT/fn.regrc")
if [ "$fn_paused" -eq 1 ] && { { [ "$r1" = 0 ] && [ "$r2" = 15 ]; } || { [ "$r1" = 15 ] && [ "$r2" = 0 ]; }; }; then pass "a sibling registering during the closing: exactly one of the two succeeds"; else fail "closing race (paused=$fn_paused rcs $r1 $r2: $(cat "$TEST_ROOT/fn.close") / $(cat "$TEST_ROOT/fn.reg"))"; fi
rm -rf "$wsfn3"
run_state "$fn_a" claim docs/plan2.md final --session s6 --release >/dev/null
out=$(run_state "$fn_a" finish docs/plan2.md --session s6 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=no-final-claim" ] && [ -d "$wsfn2" ]; then pass "finish without a final claim is no-final-claim"; else fail "no-final-claim (rc=$rc: $out)"; fi
# A record without its identifying field is an error naming the file, never an answer about an empty holder.
mkdir -p "$wsfn2/claims/final"; printf 'host=h
' > "$wsfn2/claims/final/owner"
out=$(run_state "$fn_a" finish docs/plan2.md --session s6 2>"$TEST_ROOT/fn.own.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'claims/final/owner' "$TEST_ROOT/fn.own.err" && [ -d "$wsfn2" ]; then pass "finish treats a final claim whose owner names no session as an error"; else fail "sessionless final owner in finish (rc=$rc: $out)"; fi
printf 'session=s6\nhost=h\n' > "$wsfn2/claims/final/owner"
out=$(run_state "$fn_a" finish docs/plan2.md --session s6 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=not-holder owner=none" ] && [ -f "$wsfn2/progress.md" ]; then pass "finish refuses a registered plan's final claim that holds no lease"; else fail "final claim without lease (rc=$rc: $out)"; fi
rm -rf "$wsfn2/claims/final"
printf 'session=s1
host=h
branch=feature/foo
time=2026-01-01T00:00:00Z
closing=0
' > "$lease_fn2"
out=$(run_state "$fn_a" claim docs/plan2.md final --session s6 2>"$TEST_ROOT/fn.lease.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "$(basename "$lease_fn2")" "$TEST_ROOT/fn.lease.err" && [ ! -d "$wsfn2/claims/final" ]; then pass "a lease without plan= is an error naming the file, and final is not published"; else fail "planless lease (rc=$rc: $out)"; fi
printf 'host=h
plan=%s
branch=feature/foo
time=2026-01-01T00:00:00Z
closing=0
' "$(basename "$wsfn")" > "$lease_fn2"
out=$(run_state "$fn_a" claim docs/plan2.md final --session s6 2>"$TEST_ROOT/fn.lease.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "$(basename "$lease_fn2")" "$TEST_ROOT/fn.lease.err" && [ ! -d "$wsfn2/claims/final" ]; then pass "a lease without session= is an error naming the file, and final is not published"; else fail "sessionless lease (rc=$rc: $out)"; fi
rm -f "$lease_fn2"
# The plan in one repository and the code in another: the claim, the final, the closing, finish and the release after it name the code repository.
make_repo "$TEST_ROOT/fsp"; make_repo "$TEST_ROOT/fsc"; fsp="$TEST_ROOT/fsp"; fsc="$TEST_ROOT/fsc"
mkdir -p "$fsp/docs"; printf '# S\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fsp/docs/plan.md"; : > "$fsp/docs/spec.md"; git -C "$fsp" add docs; git -C "$fsp" commit -qm plan; git -C "$fsp" switch -q -c plans
git -C "$fsc" switch -q -c feat
wsfs=$(run_sdd_dir "$fsp" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfs/progress.md"; ws8fs=$(basename "$wsfs" | sed 's/.*-//')
run_state "$fsp" register docs/plan.md --session s1 --integration feat --code-repo "$fsc" >/dev/null
out=$(run_state "$fsp" claim docs/plan.md 1 --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && git -C "$fsc" rev-parse -q --verify "feat.$ws8fs.task-1" >/dev/null && ! git -C "$fsp" rev-parse -q --verify "feat.$ws8fs.task-1" >/dev/null; then pass "a split claim creates the task branch in the code repository only"; else fail "split claim (rc=$rc: $out)"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfs/progress.md"
out=$(run_state "$fsp" claim docs/plan.md final --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=claimed task=final" ] && ls "$STATE_ROOT/$(state_key "$fsp").final-"* >/dev/null 2>&1; then pass "a split final claim leases the branch beside the plan repository's lock"; else fail "split final (rc=$rc: $out)"; fi
printf '# S2\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fsp/docs/plan2.md"; git -C "$fsp" add docs; git -C "$fsp" commit -qm plan2
wsfs2=$(run_sdd_dir "$fsp" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsfs2/progress.md"
run_state "$fsp" register docs/plan2.md --session s2 --integration feat --code-repo "$fsc" >/dev/null
out=$(run_state "$fsp" lease docs/plan.md --closing --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=sibling-open plan=$(basename "$wsfs2")" ]; then pass "closing finds the sibling in the plan repository's state when the code lives elsewhere"; else fail "split sibling-open (rc=$rc: $out)"; fi
# A registered sibling's task claim cannot land in the closing's window: the sibling is an open plan naming the branch, so the closing refuses before it pauses, and the claim goes through. A closing that pauses or hangs fails the bounded wait.
co_fs=$(dirname "$(dirname "$wsfs")"); : > "$co_fs/.lease-before-close-pause"; rm -f "$TEST_ROOT/fs.closerc"
( cd "$fsp" && HYPERPOWERS_TEST_PAUSE_AT=lease-before-close bash "$SDD_STATE" lease docs/plan.md --closing --session s1 --code-repo "$fsc" > "$TEST_ROOT/fs.close" 2>/dev/null; echo $? > "$TEST_ROOT/fs.closerc" ) &
n=0; while [ ! -s "$TEST_ROOT/fs.closerc" ] && [ "$n" -lt 200 ]; do sleep 0.1; n=$((n + 1)); done
fs_paused=0; [ -e "$co_fs/.lease-before-close-paused" ] && fs_paused=1
rm -f "$co_fs/.lease-before-close-pause"; wait
out=$(run_state "$fsp" claim docs/plan2.md 1 --session s2 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$fs_paused" -eq 0 ] && [ "$(cat "$TEST_ROOT/fs.closerc")" = 15 ] && [ "$(cat "$TEST_ROOT/fs.close")" = "status=sibling-open plan=$(basename "$wsfs2")" ] && [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=claimed task=1" ]; then pass "a registered sibling's claim never meets the closing window: the closing refuses first and the claim succeeds"; else fail "sibling claim vs closing (paused=$fs_paused close=$(cat "$TEST_ROOT/fs.closerc" 2>/dev/null) $(cat "$TEST_ROOT/fs.close" 2>/dev/null) / claim rc=$rc: $out)"; fi
# A sibling's dossier that a crashed finish left renamed aside is still an open plan on the branch.
tomb_fs="$(dirname "$wsfs2")/.removing-$(basename "$wsfs2")-4242"; mv "$wsfs2" "$tomb_fs"
out=$(run_state "$fsp" lease docs/plan.md --closing --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=sibling-open plan=$(basename "$wsfs2")" ]; then pass "closing counts a sibling's interrupted-removal copy as open"; else fail "tomb sibling (rc=$rc: $out)"; fi
rm -rf "$tomb_fs"
out=$(run_state "$fsp" finish docs/plan.md --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$wsfs" ]; then pass "the split holder finishes"; else fail "split finish (rc=$rc: $out)"; fi
out=$(run_state "$fsp" lease docs/plan.md --release --session s1 --code-repo "$fsc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && ! ls "$STATE_ROOT/$(state_key "$fsp").final-"* >/dev/null 2>&1; then pass "the release after finish works across repositories with no workspace on disk"; else fail "split release (rc=$rc: $out)"; fi
# A plan line that only a crashed sync's recovery brings in is still compared with --code-repo: the closing recovers first, then refuses a foreign code repository and leaves closing= as it was.
make_pair lc; lc_a=$PAIR_A; lc_b=$PAIR_B
mkdir -p "$lc_a/docs"; : > "$lc_a/docs/spec.md"; printf '# L\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$lc_a/docs/plan.md"
git -C "$lc_a" add docs; git -C "$lc_a" commit -qm plan; git -C "$lc_a" push -q origin main 2>/dev/null
run_state "$lc_a" sync docs/plan.md >/dev/null 2>&1; git -C "$lc_a" push -q origin hyperpowers/state 2>/dev/null; git -C "$lc_b" pull -q origin main 2>/dev/null; run_state "$lc_b" sync docs/plan.md >/dev/null 2>&1
wslc=$(run_sdd_dir "$lc_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wslc/progress.md"
run_state "$lc_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$lc_a" push -q origin hyperpowers/state 2>/dev/null; run_state "$lc_b" sync docs/plan.md >/dev/null 2>&1
run_state "$lc_a" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$lc_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$lc_a" push -q origin hyperpowers/state 2>/dev/null
( cd "$lc_b" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
wslc_b="$STATE_ROOT/$(state_key "$lc_b")/plans/$(basename "$wslc")"
lc_stale=0; [ -f "$wslc_b/progress.md" ] && ! grep -q '^plan: ' "$wslc_b/progress.md" && lc_stale=1
lease_lc="$STATE_ROOT/$(state_key "$lc_b").final-$(printf 'refs/heads/main' | git -C "$lc_b" hash-object --stdin | cut -c1-12)"
printf 'session=s1\nhost=h\nplan=%s\nbranch=main\ntime=2026-01-01T00:00:00Z\nclosing=0\n' "$(basename "$wslc")" > "$lease_lc"
out=$(run_state "$lc_b" lease docs/plan.md --closing --session s1 --code-repo "$TEST_ROOT/foreign-fn" 2>/dev/null); rcl=$?
if [ "$rc" -eq 99 ] && [ "$lc_stale" -eq 1 ] && [ "$rcl" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ "$(sed -n 's/^closing=//p' "$lease_lc")" = 0 ] && grep -q '^plan: ' "$wslc_b/progress.md"; then pass "closing compares --code-repo with a plan line that arrives through recovery and leaves closing= unchanged"; else fail "closing after recovered plan line (rc=$rc/$rcl stale=$lc_stale: $out)"; fi
# A holder that dies after finish and before releasing the lease: only an explicit takeover, found by the plan's workspace alone, moves the lease on.
ft="$TEST_ROOT/ft"; make_repo "$ft"; git -C "$ft" switch -q -c feat
mkdir -p "$ft/docs"; : > "$ft/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$ft/docs/plan.md"; git -C "$ft" add docs; git -C "$ft" commit -qm plan
wsft=$(run_sdd_dir "$ft" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsft/progress.md"
run_state "$ft" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsft/progress.md"
run_state "$ft" claim docs/plan.md final --session s1 >/dev/null; run_state "$ft" finish docs/plan.md --session s1 >/dev/null
# Only the lease exists yet: the history file appears with the takeover below.
lease_ft=""; for ft_f in "$STATE_ROOT/$(state_key "$ft").final-"*; do [ -f "$ft_f" ] && lease_ft=$ft_f; done
out=$(run_state "$ft" claim docs/plan.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace task=final" ] && [ "$(sed -n 's/^session=//p' "$lease_ft")" = s1 ]; then pass "without --takeover a finished plan's final is no-workspace and the lease stays"; else fail "orphan final without takeover (rc=$rc: $out)"; fi
out=$(run_state "$ft" claim docs/plan.md final --session s2 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=final lease=$(basename "$lease_ft") takeover=1" ] && [ "$(sed -n 's/^session=//p' "$lease_ft")" = s2 ] && [ "$(sed -n 's/^branch=//p' "$lease_ft")" = feat ] && grep -q '^session=s1$' "$lease_ft.history" && [ ! -d "$wsft" ]; then pass "a takeover after finish moves the lease by workspace alone and keeps the prior record"; else fail "orphan lease takeover (rc=$rc: $out)"; fi
out=$(run_state "$ft" lease docs/plan.md --closing --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=closing" ] && [ "$(sed -n 's/^closing=//p' "$lease_ft")" = 1 ]; then pass "the new holder closes the branch"; else fail "takeover closing (rc=$rc: $out)"; fi
out=$(run_state "$ft" lease docs/plan.md --release --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_ft" ]; then pass "the new holder releases the lease"; else fail "takeover release (rc=$rc: $out)"; fi
out=$(run_state "$ft" lease docs/plan.md --release --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=no-lease" ]; then pass "the dead holder's later release is no-lease"; else fail "old holder release (rc=$rc: $out)"; fi
out=$(run_state "$ft" claim docs/plan.md final --session s3 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace task=final" ] && [ ! -d "$wsft" ]; then pass "a takeover with neither workspace nor lease is no-workspace"; else fail "takeover without lease (rc=$rc: $out)"; fi
# A finish killed after its rename-aside leaves the plan's workspace at plans/.removing-<ws>-<pid>, which the other readers count as an open plan. A final-train takeover puts it back first and takes the plan over as an open one; beside a new workspace it names the copy and answers busy, the lease unmoved.
fk="$TEST_ROOT/fk"; make_repo "$fk"; git -C "$fk" switch -q -c feat
mkdir -p "$fk/docs"; : > "$fk/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fk/docs/plan.md"; git -C "$fk" add docs; git -C "$fk" commit -qm plan
wsfk=$(run_sdd_dir "$fk" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfk/progress.md"
run_state "$fk" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfk/progress.md"
run_state "$fk" claim docs/plan.md final --session s1 >/dev/null
lease_fk=""; for fk_f in "$STATE_ROOT/$(state_key "$fk").final-"*; do [ -f "$fk_f" ] && lease_fk=$fk_f; done
( cd "$fk" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
tomb_fk=""; for fk_f in "$(dirname "$wsfk")/.removing-$(basename "$wsfk")-"*; do [ -d "$fk_f" ] && tomb_fk=$fk_f; done
out=$(run_state "$fk" claim docs/plan.md final --session s2 --takeover 2>/dev/null); rc=$?
if [ "$rcf" -eq 99 ] && [ -n "$tomb_fk" ] && [ -n "$lease_fk" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=final lease=$(basename "$lease_fk") takeover=1" ] && [ -f "$wsfk/progress.md" ] && [ ! -e "$tomb_fk" ] && [ "$(sed -n 's/^session=//p' "$wsfk/claims/final/owner" 2>/dev/null)" = s2 ] && [ "$(sed -n 's/^session=//p' "$lease_fk")" = s2 ]; then pass "a final-train takeover after a finish killed past its rename-aside puts the plan back and takes it over"; else fail "a final-train takeover after a finish killed past its rename-aside puts the plan back and takes it over (finish rc=$rcf tomb=$tomb_fk rc=$rc: $out)"; fi
fk_t2="$(dirname "$wsfk")/.removing-$(basename "$wsfk")-4343"
mv "$wsfk" "$fk_t2"; mkdir "$wsfk"
out=$(run_state "$fk" claim docs/plan.md final --session s3 --takeover 2>"$TEST_ROOT/fk.busy.err"); rc=$?
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && grep -qF "a copy from an interrupted removal remains at $fk_t2" "$TEST_ROOT/fk.busy.err" && [ -d "$fk_t2" ] && [ "$(sed -n 's/^session=//p' "$lease_fk")" = s2 ]; then pass "beside a new workspace the killed finish's copy is named and the takeover is busy, the lease unmoved"; else fail "beside a new workspace the killed finish's copy is named and the takeover is busy, the lease unmoved (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/fk.busy.err"))"; fi
rmdir "$wsfk"; mv "$fk_t2" "$wsfk"
# Strict restore: a workspace recreated between the occupancy check and the rename answers busy and moves nothing aside.
fr="$TEST_ROOT/fr"; make_repo "$fr"; git -C "$fr" switch -q -c feat
mkdir -p "$fr/docs"; : > "$fr/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fr/docs/plan.md"; git -C "$fr" add docs; git -C "$fr" commit -qm plan
wsfr=$(run_sdd_dir "$fr" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfr/progress.md"
run_state "$fr" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfr/progress.md"
run_state "$fr" claim docs/plan.md final --session s1 >/dev/null
lease_fr=""; for fr_f in "$STATE_ROOT/$(state_key "$fr").final-"*; do [ -f "$fr_f" ] && lease_fr=$fr_f; done
( cd "$fr" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
out=$(cd "$fr" && HYPERPOWERS_TEST_WRITER_AT="claim-before-restore:late.md" bash "$SDD_STATE" claim docs/plan.md final --session s2 --takeover 2>"$TEST_ROOT/fr.err"); rc=$?
tomb_fr=""; for fr_f in "$(dirname "$wsfr")/.removing-$(basename "$wsfr")-"*; do [ -d "$fr_f" ] && tomb_fr=$fr_f; done
if [ "$rcf" -eq 99 ] && [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && [ "$(sed -n 's/^session=//p' "$lease_fr")" = s1 ] && [ "$(sed -n 's/^session=//p' "$tomb_fr/claims/final/owner" 2>/dev/null)" = s1 ] && [ "$(cat "$wsfr/late.md" 2>/dev/null)" = "written before restore" ] && [ -z "$(ls -d "$wsfr".reappeared-* 2>/dev/null)" ] && [ ! -e "$wsfr/$(basename "$tomb_fr")" ] && [ -f "$tomb_fr/progress.md" ] && grep -qF "a copy from an interrupted removal remains at $tomb_fr" "$TEST_ROOT/fr.err"; then pass "a takeover whose workspace is recreated during the restore answers busy, moves nothing aside and leaves the lease and owner"; else fail "a takeover whose workspace is recreated during the restore answers busy, moves nothing aside and leaves the lease and owner (finish rc=$rcf rc=$rc: $out: tomb=$tomb_fr: $(tr '\n' '|' < "$TEST_ROOT/fr.err"))"; fi
# An empty directory that appears during the restore is replaced by the rename and loses nothing, so the takeover proceeds.
fe="$TEST_ROOT/fe"; make_repo "$fe"; git -C "$fe" switch -q -c feat
mkdir -p "$fe/docs"; : > "$fe/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fe/docs/plan.md"; git -C "$fe" add docs; git -C "$fe" commit -qm plan
wsfe=$(run_sdd_dir "$fe" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfe/progress.md"
run_state "$fe" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfe/progress.md"
run_state "$fe" claim docs/plan.md final --session s1 >/dev/null
lease_fe=""; for fe_f in "$STATE_ROOT/$(state_key "$fe").final-"*; do [ -f "$fe_f" ] && lease_fe=$fe_f; done
( cd "$fe" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
out=$(cd "$fe" && HYPERPOWERS_TEST_WRITER_AT="claim-before-restore:" bash "$SDD_STATE" claim docs/plan.md final --session s2 --takeover 2>"$TEST_ROOT/fe.err"); rc=$?
if [ "$rcf" -eq 99 ] && [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=final lease=$(basename "$lease_fe") takeover=1" ] && [ -f "$wsfe/progress.md" ] && [ -z "$(ls -d "$(dirname "$wsfe")/.removing-$(basename "$wsfe")-"* 2>/dev/null)" ] && [ "$(sed -n 's/^session=//p' "$wsfe/claims/final/owner" 2>/dev/null)" = s2 ] && [ "$(sed -n 's/^session=//p' "$lease_fe")" = s2 ]; then pass "a takeover replaces an empty directory that appears during the restore and takes the plan over"; else fail "a takeover replaces an empty directory that appears during the restore and takes the plan over (finish rc=$rcf rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/fe.err"))"; fi
# A copy whose removal the branch already committed is leftover, not an open plan: the takeover leaves it and takes the orphan path.
fc="$TEST_ROOT/fc"; make_repo "$fc"; git -C "$fc" switch -q -c feat
mkdir -p "$fc/docs"; : > "$fc/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fc/docs/plan.md"; git -C "$fc" add docs; git -C "$fc" commit -qm plan
wsfc=$(run_sdd_dir "$fc" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfc/progress.md"
run_state "$fc" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfc/progress.md"
run_state "$fc" claim docs/plan.md final --session s1 >/dev/null
lease_fc=""; for fc_f in "$STATE_ROOT/$(state_key "$fc").final-"*; do [ -f "$fc_f" ] && lease_fc=$fc_f; done
( cd "$fc" && HYPERPOWERS_TEST_CRASH_AT=finish-after-commit bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
out=$(run_state "$fc" claim docs/plan.md final --session s2 --takeover 2>/dev/null); rc=$?
tomb_fc=""; for fc_f in "$(dirname "$wsfc")/.removing-$(basename "$wsfc")-"*; do [ -d "$fc_f" ] && tomb_fc=$fc_f; done
co_fc=$(dirname "$(dirname "$wsfc")")
if [ "$rcf" -eq 99 ] && [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=final lease=$(basename "$lease_fc") takeover=1" ] && [ ! -e "$wsfc" ] && [ -f "$tomb_fc/progress.md" ] && ! git -C "$co_fc" cat-file -e "refs/heads/hyperpowers/state:plans/$(basename "$wsfc")" 2>/dev/null && [ "$(sed -n 's/^session=//p' "$lease_fc")" = s2 ]; then pass "a takeover leaves a killed finish's copy alone once the removal is committed and takes the orphan path"; else fail "a takeover leaves a killed finish's copy alone once the removal is committed and takes the orphan path (finish rc=$rcf rc=$rc: $out: tomb=$tomb_fc)"; fi
# A copy beside an occupied path answers busy even when the takeover would not have restored it: the committed removal and a recreated workspace together.
fo="$TEST_ROOT/fo"; make_repo "$fo"; git -C "$fo" switch -q -c feat
mkdir -p "$fo/docs"; : > "$fo/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fo/docs/plan.md"; git -C "$fo" add docs; git -C "$fo" commit -qm plan
wsfo=$(run_sdd_dir "$fo" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfo/progress.md"
run_state "$fo" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfo/progress.md"
run_state "$fo" claim docs/plan.md final --session s1 >/dev/null
lease_fo=""; for fo_f in "$STATE_ROOT/$(state_key "$fo").final-"*; do [ -f "$fo_f" ] && lease_fo=$fo_f; done
( cd "$fo" && HYPERPOWERS_TEST_WRITER_AT=finish-after-verify:late.md HYPERPOWERS_TEST_CRASH_AT=finish-after-commit bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
tomb_fo=""; for fo_f in "$(dirname "$wsfo")/.removing-$(basename "$wsfo")-"*; do [ -d "$fo_f" ] && tomb_fo=$fo_f; done
out=$(run_state "$fo" claim docs/plan.md final --session s2 --takeover 2>"$TEST_ROOT/fo.err"); rc=$?
if [ "$rcf" -eq 99 ] && [ -n "$tomb_fo" ] && [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && grep -qF "a copy from an interrupted removal remains at $tomb_fo" "$TEST_ROOT/fo.err" && [ "$(sed -n 's/^session=//p' "$lease_fo")" = s1 ] && [ "$(sed -n 's/^session=//p' "$tomb_fo/claims/final/owner" 2>/dev/null)" = s1 ] && [ -f "$tomb_fo/progress.md" ] && [ -f "$wsfo/late.md" ] && [ -z "$(ls -d "$wsfo".reappeared-* 2>/dev/null)" ]; then pass "a takeover answers busy beside a recreated workspace even when the committed removal makes the copy ineligible"; else fail "a takeover answers busy beside a recreated workspace even when the committed removal makes the copy ineligible (finish rc=$rcf rc=$rc: $out: tomb=$tomb_fo: $(tr '\n' '|' < "$TEST_ROOT/fo.err"))"; fi
# A copy beside a recreated workspace that holds a ledger answers busy too: the unlocked writer's progress.md must not let the takeover publish a second final claim.
fl="$TEST_ROOT/fl"; make_repo "$fl"; git -C "$fl" switch -q -c feat
mkdir -p "$fl/docs"; : > "$fl/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fl/docs/plan.md"; git -C "$fl" add docs; git -C "$fl" commit -qm plan
wsfl=$(run_sdd_dir "$fl" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsfl/progress.md"
run_state "$fl" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsfl/progress.md"
run_state "$fl" claim docs/plan.md final --session s1 >/dev/null
lease_fl=""; for fl_f in "$STATE_ROOT/$(state_key "$fl").final-"*; do [ -f "$fl_f" ] && lease_fl=$fl_f; done
( cd "$fl" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
tomb_fl=""; for fl_f in "$(dirname "$wsfl")/.removing-$(basename "$wsfl")-"*; do [ -d "$fl_f" ] && tomb_fl=$fl_f; done
mkdir -p "$wsfl"; cp "$tomb_fl/progress.md" "$wsfl/progress.md"
ck_fl=$(cksum < "$wsfl/progress.md"); ck_tomb=$(cksum < "$tomb_fl/progress.md"); ck_owner=$(cksum < "$tomb_fl/claims/final/owner" 2>/dev/null)
out=$(run_state "$fl" claim docs/plan.md final --session s2 --takeover 2>"$TEST_ROOT/fl.err"); rc=$?
if [ "$rcf" -eq 99 ] && [ -n "$tomb_fl" ] && [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && grep -qF "$tomb_fl" "$TEST_ROOT/fl.err" && [ "$(sed -n 's/^session=//p' "$lease_fl")" = s1 ] && [ -f "$tomb_fl/progress.md" ] && [ "$(cksum < "$tomb_fl/progress.md")" = "$ck_tomb" ] && [ "$(cksum < "$tomb_fl/claims/final/owner" 2>/dev/null)" = "$ck_owner" ] && [ "$(cksum < "$wsfl/progress.md")" = "$ck_fl" ] && [ "$(sed -n 's/^session=//p' "$wsfl/claims/final/owner" 2>/dev/null)" != s2 ] && [ -z "$(ls -d "$wsfl".reappeared-* 2>/dev/null)" ]; then pass "a takeover answers busy beside a recreated workspace that holds a ledger, publishing no second final claim"; else fail "a takeover answers busy beside a recreated workspace that holds a ledger, publishing no second final claim (finish rc=$rcf rc=$rc: $out: tomb=$tomb_fl: $(tr '\n' '|' < "$TEST_ROOT/fl.err"))"; fi
# A takeover reads a missing or malformed closing= in the replaced lease as closing, at both takeover sites: an open plan's, and the orphan path after finish removed the workspace. A sibling's register on the branch then answers branch-closing.
dc="$TEST_ROOT/dc"; make_repo "$dc"; git -C "$dc" switch -q -c feat
mkdir -p "$dc/docs"; : > "$dc/docs/spec.md"
printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$dc/docs/plan.md"; cp "$dc/docs/plan.md" "$dc/docs/plan2.md"; git -C "$dc" add docs; git -C "$dc" commit -qm plans
wsdc=$(run_sdd_dir "$dc" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsdc/progress.md"
wsdc2=$(run_sdd_dir "$dc" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsdc2/progress.md"
run_state "$dc" register docs/plan.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsdc/progress.md"
run_state "$dc" claim docs/plan.md final --session s1 >/dev/null
lease_dc=""; for dc_f in "$STATE_ROOT/$(state_key "$dc").final-"*; do case "$dc_f" in *.history) ;; *) [ -f "$dc_f" ] && lease_dc=$dc_f ;; esac; done
# dc_case <taker> <sed expression applied to the lease> <label>
dc_case() {
  sed "$2" "$lease_dc" > "$lease_dc.new" && mv -f "$lease_dc.new" "$lease_dc"
  out=$(run_state "$dc" claim docs/plan.md final --session "$1" --takeover 2>/dev/null); rc=$?
  out2=$(run_state "$dc" register docs/plan2.md --session s9 --integration feat 2>/dev/null); rc2=$?
  if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=claimed task=final" ] && [ "$(sed -n 's/^session=//p' "$lease_dc")" = "$1" ] && [ "$(sed -n 's/^closing=//p' "$lease_dc")" = 1 ] && [ "$rc2" -eq 15 ] && [ "$out2" = "status=branch-closing" ]; then pass "$3"; else fail "$3 (rc=$rc: $out; closing=$(sed -n 's/^closing=//p' "$lease_dc"); register rc=$rc2: $out2)"; fi
}
# dc_open <taker> <label>: the converse, an intact closing=0 lease. Only the
# exact 0 reads as open, so a takeover that wrote closing=1 unconditionally
# would shut every sibling plan out of the branch and pass the rows above.
dc_open() {
  sed 's/^closing=.*/closing=0/' "$lease_dc" > "$lease_dc.new" && mv -f "$lease_dc.new" "$lease_dc"
  out=$(run_state "$dc" claim docs/plan.md final --session "$1" --takeover 2>/dev/null); rc=$?
  out2=$(run_state "$dc" register docs/plan2.md --session s9 --integration feat 2>/dev/null); rc2=$?
  if [ "$rc" -eq 0 ] && [ "${out%% lease=*}" = "status=claimed task=final" ] && [ "$(sed -n 's/^session=//p' "$lease_dc")" = "$1" ] && [ "$(sed -n 's/^closing=//p' "$lease_dc")" = 0 ] && [ "$rc2" -eq 0 ]; then pass "$2"; else fail "$2 (rc=$rc: $out; closing=$(sed -n 's/^closing=//p' "$lease_dc"); register rc=$rc2: $out2)"; fi
}
dc_case s2 '/^closing=/d' "a takeover of an open plan keeps a missing closing= as closing"
dc_case s3 's/^closing=.*/closing=yes/' "a takeover of an open plan keeps a malformed closing= as closing"
dc_open s6 "a takeover of an open plan keeps an intact closing=0 open to a sibling register"
rm -rf "$wsdc"
dc_case s4 '/^closing=/d' "a takeover after finish keeps a missing closing= as closing"
dc_case s5 's/^closing=.*/closing=yes/' "a takeover after finish keeps a malformed closing= as closing"
dc_open s7 "a takeover after finish keeps an intact closing=0 open to a sibling register"
# Workspace names in the plan= field are encoded: a plan file name with a space.
sp="$TEST_ROOT/sp-enc"; make_repo "$sp"; git -C "$sp" switch -q -c feat
mkdir -p "$sp/docs"; : > "$sp/docs/spec.md"
printf '# A\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$sp/docs/a plan.md"
printf '# B\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$sp/docs/b.md"
git -C "$sp" add docs; git -C "$sp" commit -qm plans
wssa=$(run_sdd_dir "$sp" "docs/a plan.md" 2>/dev/null); wssb=$(run_sdd_dir "$sp" docs/b.md 2>/dev/null)
printf '# SDD ledger — plan: docs/a plan.md\n' > "$wssa/progress.md"; printf '# SDD ledger — plan: docs/b.md\n' > "$wssb/progress.md"
run_state "$sp" register "docs/a plan.md" --session s1 --integration feat >/dev/null; run_state "$sp" register docs/b.md --session s2 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wssa/progress.md"; printf 'Task 1: complete (commits 3333333..4444444, review clean)\n' >> "$wssb/progress.md"
run_state "$sp" claim "docs/a plan.md" final --session s1 >/dev/null
sp_enc=$(basename "$wssa" | sed 's/ /%20/g')
out=$(run_state "$sp" claim docs/b.md final --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=held task=final lease=s1 plan=$sp_enc" ] && [ "$sp_enc" != "$(basename "$wssa")" ]; then pass "the lease holder's workspace name is encoded in held"; else fail "encoded held plan (rc=$rc: $out)"; fi
run_state "$sp" claim "docs/a plan.md" final --session s1 --release >/dev/null; run_state "$sp" claim docs/b.md final --session s2 >/dev/null
out=$(run_state "$sp" lease docs/b.md --closing --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=sibling-open plan=$sp_enc" ]; then pass "the open sibling's workspace name is encoded in sibling-open"; else fail "encoded sibling-open (rc=$rc: $out)"; fi
# The finishing compile removes the plan file (git rm, then the records commit) before the closing and the release: lease alone resolves the gone path through the nearest existing directory, with the workspace name of its repository-relative path; claim and next still refuse it.
rp="$TEST_ROOT/rp"; make_repo "$rp"; git -C "$rp" switch -q -c feat
mkdir -p "$rp/docs/plans"; : > "$rp/docs/spec.md"; : > "$rp/docs/plans/keep.md"
printf '# R\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rp/docs/plans/r.md"
git -C "$rp" add docs; git -C "$rp" commit -qm plan
wsrp=$(run_sdd_dir "$rp" docs/plans/r.md 2>/dev/null); printf '# SDD ledger — plan: docs/plans/r.md\n' > "$wsrp/progress.md"
run_state "$rp" register docs/plans/r.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsrp/progress.md"
run_state "$rp" claim docs/plans/r.md final --session s1 >/dev/null; run_state "$rp" finish docs/plans/r.md --session s1 >/dev/null
lease_rp=""; for rp_f in "$STATE_ROOT/$(state_key "$rp").final-"*; do [ -f "$rp_f" ] && lease_rp=$rp_f; done
git -C "$rp" rm -q docs/plans/r.md; git -C "$rp" commit -qm records
out=$(run_state "$rp" claim docs/plans/r.md 1 --session s1 2>"$TEST_ROOT/rp.claim.err"); rc=$?
out2=$(run_state "$rp" next docs/plans/r.md --session s1 2>"$TEST_ROOT/rp.next.err"); rc2=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'plan file is not inside a git repository' "$TEST_ROOT/rp.claim.err" && [ "$rc2" -eq 2 ] && [ -z "$out2" ] && grep -q 'plan file is not inside a git repository' "$TEST_ROOT/rp.next.err"; then pass "claim and next still refuse a plan path whose file is gone"; else fail "claim/next on a removed plan (rc=$rc: $out; rc2=$rc2: $out2)"; fi
out=$(run_state "$rp" lease docs/plans/r.md --closing --session s1 2>"$TEST_ROOT/rp.lease.err"); rc=$?
if [ -n "$lease_rp" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=closing" ] && [ "$(sed -n 's/^closing=//p' "$lease_rp")" = 1 ]; then pass "closing resolves a plan path whose file the finishing compile removed"; else fail "closing after the plan's removal (rc=$rc: $out; $(cat "$TEST_ROOT/rp.lease.err"))"; fi
out=$(run_state "$rp" lease docs/plans/r.md --release --session s1 2>/dev/null); rc=$?
if [ -n "$lease_rp" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_rp" ]; then pass "release resolves a plan path whose file the finishing compile removed"; else fail "release after the plan's removal (rc=$rc: $out)"; fi
# The only plan in its directory: the removal takes the directory with it, and the release still finds the lease.
rq="$TEST_ROOT/rq"; make_repo "$rq"; git -C "$rq" switch -q -c feat
mkdir -p "$rq/docs/plans"; : > "$rq/docs/spec.md"
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rq/docs/plans/q.md"
git -C "$rq" add docs; git -C "$rq" commit -qm plan
wsrq=$(run_sdd_dir "$rq" docs/plans/q.md 2>/dev/null); printf '# SDD ledger — plan: docs/plans/q.md\n' > "$wsrq/progress.md"
run_state "$rq" register docs/plans/q.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsrq/progress.md"
run_state "$rq" claim docs/plans/q.md final --session s1 >/dev/null; run_state "$rq" finish docs/plans/q.md --session s1 >/dev/null
lease_rq=""; for rq_f in "$STATE_ROOT/$(state_key "$rq").final-"*; do [ -f "$rq_f" ] && lease_rq=$rq_f; done
git -C "$rq" rm -q docs/plans/q.md; git -C "$rq" commit -qm records
out=$(run_state "$rq" lease docs/plans/q.md --release --session s1 2>/dev/null); rc=$?
if [ ! -d "$rq/docs/plans" ] && [ -n "$lease_rq" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_rq" ]; then pass "release still works once the removal took the plans directory with it"; else fail "release without the plans directory (rc=$rc: $out; dir present: $([ -d "$rq/docs/plans" ] && echo yes || echo no))"; fi
# The fallback is no wider than a removed file: a link at the plan path, and a path whose nearest existing directory is in no repository, are still refused.
ln -s nowhere.md "$rq/docs/link.md"
out=$(run_state "$rq" lease docs/link.md --release --session s1 2>/dev/null); rc=$?
out2=$(run_state "$rq" lease "$TEST_ROOT/no-repo/plans/p.md" --release --session s1 2>/dev/null); rc2=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$rc2" -eq 2 ] && [ -z "$out2" ]; then pass "lease still refuses a link at the plan path and a path outside any repository"; else fail "lease fallback bounds (link rc=$rc: $out; outside rc=$rc2: $out2)"; fi
# A plan committed in a linked worktree: the finishing skill hands lease the main checkout joined to the plan's repository-relative path, which outlives the worktree that Step 6 removes; the worktree's own absolute path would then resolve inside the main checkout's .worktrees directory.
lw="$TEST_ROOT/lwrm"; make_repo "$lw"
mkdir -p "$lw/docs/plans"; : > "$lw/docs/spec.md"; : > "$lw/docs/plans/keep.md"; git -C "$lw" add docs; git -C "$lw" commit -qm docs
lw_w="$lw/.worktrees/w"; git -C "$lw" worktree add -q -b feat "$lw_w" 2>/dev/null
printf '# W\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$lw_w/docs/plans/w.md"
git -C "$lw_w" add docs; git -C "$lw_w" commit -qm plan
wslw=$(run_sdd_dir "$lw_w" docs/plans/w.md 2>/dev/null); printf '# SDD ledger — plan: docs/plans/w.md\n' > "$wslw/progress.md"
run_state "$lw_w" register docs/plans/w.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wslw/progress.md"
run_state "$lw_w" claim docs/plans/w.md final --session s1 >/dev/null; run_state "$lw_w" finish docs/plans/w.md --session s1 >/dev/null
lease_lw=""; for lw_f in "$STATE_ROOT/$(state_key "$lw").final-"*; do [ -f "$lw_f" ] && lease_lw=$lw_f; done
git -C "$lw_w" rm -q docs/plans/w.md; git -C "$lw_w" commit -qm records
git -C "$lw" worktree remove "$lw_w"
out=$(run_state "$lw" lease "$lw/docs/plans/w.md" --closing --session s1 2>"$TEST_ROOT/lw.err"); rc=$?
if [ ! -d "$lw_w" ] && [ -n "$lease_lw" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=closing" ] && [ "$(sed -n 's/^closing=//p' "$lease_lw")" = 1 ]; then pass "closing through the main checkout finds a removed worktree's lease"; else fail "closing after the worktree's removal (rc=$rc: $out; $(cat "$TEST_ROOT/lw.err"))"; fi
out=$(run_state "$lw" lease "$lw/docs/plans/w.md" --release --session s1 2>/dev/null); rc=$?
if [ -n "$lease_lw" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_lw" ]; then pass "release through the main checkout deletes a removed worktree's lease"; else fail "release after the worktree's removal (rc=$rc: $out)"; fi
# A restarted finish: the main checkout never had the plan's directory either.
lv="$TEST_ROOT/lv"; make_repo "$lv"
mkdir -p "$lv/docs"; : > "$lv/docs/spec.md"; git -C "$lv" add docs; git -C "$lv" commit -qm docs
lv_w="$lv/.worktrees/v"; git -C "$lv" worktree add -q -b feat "$lv_w" 2>/dev/null
mkdir -p "$lv_w/docs/plans"; printf '# V\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$lv_w/docs/plans/v.md"
git -C "$lv_w" add docs; git -C "$lv_w" commit -qm plan
wslv=$(run_sdd_dir "$lv_w" docs/plans/v.md 2>/dev/null); printf '# SDD ledger — plan: docs/plans/v.md\n' > "$wslv/progress.md"
run_state "$lv_w" register docs/plans/v.md --session s1 --integration feat >/dev/null
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wslv/progress.md"
run_state "$lv_w" claim docs/plans/v.md final --session s1 >/dev/null; run_state "$lv_w" finish docs/plans/v.md --session s1 >/dev/null
lease_lv=""; for lv_f in "$STATE_ROOT/$(state_key "$lv").final-"*; do [ -f "$lv_f" ] && lease_lv=$lv_f; done
git -C "$lv_w" rm -q docs/plans/v.md; git -C "$lv_w" commit -qm records
git -C "$lv" worktree remove "$lv_w"
out=$(run_state "$lv" lease "$lv/docs/plans/v.md" --release --session s1 2>/dev/null); rc=$?
if [ ! -d "$lv/docs/plans" ] && [ -n "$lease_lv" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=released" ] && [ ! -f "$lease_lv" ]; then pass "release through the main checkout works when it never had the plan's directory"; else fail "release without the directory in the main checkout (rc=$rc: $out)"; fi


state_suite_status
