#!/usr/bin/env bash
# SDD state branch: snapshot, and claim on an unregistered plan (one winner, re-claim, takeover history, the repository lock).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# The plain-backend fixture the plain-mode checks below use.
rp="$TEST_ROOT/rp"; make_plain_repo "$rp"
echo "=== snapshot ==="
s1="$TEST_ROOT/s1"; make_repo "$s1"
mkdir -p "$s1/docs"; : > "$s1/docs/plan.md"
git -C "$s1" add docs/plan.md; git -C "$s1" commit -qm "plan"
ws1=$(ws_path "$s1" "$s1/docs/plan.md"); mkdir -p "$ws1"
co_s1="$STATE_ROOT/$(state_key "$s1")"
printf '# SDD ledger — plan: docs/plan.md\n' > "$ws1/progress.md"
printf 'brief\n' > "$ws1/task-1-brief.md"
printf 'diff\n' > "$ws1/review-abc1234..def5678.diff"
printf 'report\n' > "$ws1/task-1-report.md"
out=$(run_state "$s1" snapshot docs/plan.md); rc=$?
case "$out" in
    "status=snapshot sha="???????" files=2") pass "snapshot commits the ledger and the report, not the brief or the package" ;;
    *) fail "snapshot commits the ledger and the report, not the brief or the package (rc=$rc: $out)" ;;
esac
if ! git -C "$co_s1" ls-tree -r --name-only hyperpowers/state | grep -q 'task-1-brief.md' && git -C "$co_s1" ls-tree -r --name-only hyperpowers/state | grep -q "plans/$(basename "$ws1")/task-1-report.md"; then pass "the tree holds the report and not the brief"; else fail "the tree holds the report and not the brief"; fi
if [ "$(run_state "$s1" snapshot docs/plan.md)" = "status=none" ]; then pass "an unchanged workspace snapshots nothing"; else fail "an unchanged workspace snapshots nothing"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$ws1/progress.md"
out=$(run_state "$s1" snapshot docs/plan.md -m "custom message")
if [ "$(git -C "$co_s1" log -1 --format=%s hyperpowers/state)" = "custom message" ] && case "$out" in "status=snapshot sha="*" files=1") true;; *) false;; esac; then pass "-m sets the commit message and files counts the changed paths"; else fail "-m sets the commit message and files counts the changed paths ($out)"; fi
out=$(run_state "$s1" snapshot docs/nonexistent-plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "a plan file that does not exist is refused with exit 2"; else fail "a plan file that does not exist is refused with exit 2 (rc=$rc: $out)"; fi
if [ "$(run_state "$rp" snapshot docs/plan.md 2>/dev/null)" = "status=plain" ]; then pass "snapshot under the plain backend reports plain"; else fail "snapshot under the plain backend reports plain"; fi
# A plain-backend snapshot --session stamps activity under the plan lock, as the branch path does, so a finish that removed the workspace while it waited for the lock is not undone. The control proves the lock is held at the stamp; the race holds the lock first and removes the workspace before releasing it.
rps="$TEST_ROOT/rps"; make_repo "$rps"; ensure "$rps" HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 >/dev/null 2>&1
mkdir -p "$rps/docs"; printf '# P\n\n### Task 1: A\n' > "$rps/docs/plan.md"; git -C "$rps" add docs; git -C "$rps" commit -qm plan
wsrps=$(run_sdd_dir "$rps" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsrps/progress.md"
root_rps="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$rps")"; lock_rps="$STATE_ROOT/$(state_key "$rps").lock"
rm -f "$TEST_ROOT/rps.c.seam"; : > "$root_rps/.snapshot-plain-before-stamp-pause"
( cd "$rps" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/rps.c.seam" HYPERPOWERS_TEST_PAUSE_AT=snapshot-plain-before-stamp bash "$SDD_STATE" snapshot docs/plan.md --session srps > "$TEST_ROOT/rps.c.out" 2>/dev/null; echo "$?" > "$TEST_ROOT/rps.c.rc" ) &
n=0; while [ ! -e "$root_rps/.snapshot-plain-before-stamp-paused" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
rps_held=0; [ -d "$lock_rps" ] && rps_held=1
rm -f "$root_rps/.snapshot-plain-before-stamp-pause"; wait
if [ -f "$TEST_ROOT/rps.c.seam" ] && [ "$rps_held" = 1 ] && [ "$(cat "$TEST_ROOT/rps.c.rc")" = 0 ] && [ "$(cat "$TEST_ROOT/rps.c.out")" = "status=plain" ] && [ -f "$wsrps/activity/srps" ]; then pass "a plain-backend snapshot --session holds the plan lock while it stamps activity"; else fail "a plain-backend snapshot --session holds the plan lock while it stamps activity (held=$rps_held rc=$(cat "$TEST_ROOT/rps.c.rc"): $(cat "$TEST_ROOT/rps.c.out"))"; fi
: > "$root_rps/.snapshot-plain-before-stamp-pause"; rm -f "$TEST_ROOT/rps.held" "$TEST_ROOT/rps.go" "$TEST_ROOT/rps.done"
bash -c '. "$1"; hp_lock "$2" || exit 2; : > "$3.held"; while [ ! -e "$3.go" ]; do sleep 0.1; done; rm -rf "$4"; hp_unlock; : > "$3.done"' _ "$LIB" "$rps" "$TEST_ROOT/rps" "$wsrps" &
n=0; while [ ! -e "$TEST_ROOT/rps.held" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
( cd "$rps" && HYPERPOWERS_TEST_PAUSE_AT=snapshot-plain-before-stamp bash "$SDD_STATE" snapshot docs/plan.md --session srps > "$TEST_ROOT/rps.out" 2>/dev/null; echo "$?" > "$TEST_ROOT/rps.rc" ) &
n=0; while [ ! -e "$root_rps/.snapshot-plain-before-stamp-paused" ] && [ "$n" -lt 20 ]; do sleep 0.1; n=$((n + 1)); done
: > "$TEST_ROOT/rps.go"
n=0; while [ ! -e "$TEST_ROOT/rps.done" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
rm -f "$root_rps/.snapshot-plain-before-stamp-pause"; wait
if [ -e "$TEST_ROOT/rps.done" ] && [ ! -e "$wsrps" ]; then pass "a plain-backend snapshot --session that waited on a finish's lock recreates no workspace"; else fail "a plain-backend snapshot --session that waited on a finish's lock recreates no workspace (rc=$(cat "$TEST_ROOT/rps.rc" 2>/dev/null): $(cat "$TEST_ROOT/rps.out" 2>/dev/null); $(ls -A "$wsrps" 2>/dev/null | tr '\n' ' '))"; fi
out=$(run_state "$s1" snapshot docs/plan.md --session '' 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "snapshot refuses an empty --session"; else fail "snapshot refuses an empty --session (rc=$rc: $out)"; fi

# Two concurrent snapshots of two plans both land, each with only its own
# directory, while a third session has staged an unrelated file in the
# shared index.
s2="$TEST_ROOT/s2"; make_repo "$s2"
mkdir -p "$s2/docs"; : > "$s2/docs/p.md"; : > "$s2/docs/q.md"; git -C "$s2" add docs; git -C "$s2" commit -qm plans
wsp=$(ws_path "$s2" "$s2/docs/p.md"); wsq=$(ws_path "$s2" "$s2/docs/q.md"); mkdir -p "$wsp" "$wsq"
printf 'p\n' > "$wsp/progress.md"; printf 'q\n' > "$wsq/progress.md"
co_s2="$STATE_ROOT/$(state_key "$s2")"
git -C "$co_s2" add "plans/$(basename "$wsq")/progress.md"
( run_state "$s2" snapshot docs/p.md > "$TEST_ROOT/s2.p" 2>/dev/null ) &
( run_state "$s2" snapshot docs/q.md > "$TEST_ROOT/s2.q" 2>/dev/null ) &
wait
p_sha=$(sed -n 's/.*sha=\([0-9a-f]*\).*/\1/p' "$TEST_ROOT/s2.p"); q_sha=$(sed -n 's/.*sha=\([0-9a-f]*\).*/\1/p' "$TEST_ROOT/s2.q")
if [ "$(git -C "$co_s2" rev-list --count hyperpowers/state)" -eq 3 ] && [ -n "$p_sha" ] && [ -n "$q_sha" ] && [ "$(git -C "$co_s2" show --name-only --format= "$p_sha" | grep -c .)" = 1 ] && git -C "$co_s2" show --name-only --format= "$p_sha" | grep -q "^plans/$(basename "$wsp")/" && [ "$(git -C "$co_s2" show --name-only --format= "$q_sha" | grep -c .)" = 1 ]; then pass "two concurrent snapshots of two plans both land, each with only its own directory"; else fail "two concurrent snapshots of two plans both land, each with only its own directory ($(cat "$TEST_ROOT/s2.p") / $(cat "$TEST_ROOT/s2.q"))"; fi
# --code-repo, which setup.md has a controller pass to every call when the plan lives in another repository than the code: snapshot checks it against the plan line, as claim does, and otherwise does not use it. A foreign repository commits nothing.
mkreg snapcr; snapcr=$MR_REPO; make_repo "$TEST_ROOT/foreign-snapcr"
co_snapcr="$STATE_ROOT/$(state_key "$snapcr")"; root_snapcr=$(git -C "$snapcr" rev-list --max-parents=0 HEAD | cut -c1-7)
tip_snapcr=$(git -C "$co_snapcr" rev-parse hyperpowers/state)
out=$(run_state "$snapcr" snapshot docs/plan.md --code-repo "$TEST_ROOT/foreign-snapcr" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=$root_snapcr" ] && [ "$(git -C "$co_snapcr" rev-parse hyperpowers/state)" = "$tip_snapcr" ]; then pass "snapshot refuses a foreign --code-repo and commits nothing"; else fail "snapshot refuses a foreign --code-repo and commits nothing (rc=$rc: $out)"; fi
out=$(run_state "$snapcr" snapshot docs/plan.md --code-repo "$snapcr" 2>/dev/null); rc=$?
case "$out" in "status=snapshot sha="???????" files=1") pass "snapshot with the code repository's own --code-repo commits the ledger as without it" ;; *) fail "snapshot with the code repository's own --code-repo commits the ledger as without it (rc=$rc: $out)" ;; esac

echo ""
echo "=== claim ==="
c1="$TEST_ROOT/c1"; make_repo "$c1"
mkdir -p "$c1/docs"; : > "$c1/docs/plan.md"; git -C "$c1" add docs; git -C "$c1" commit -qm plan
wsc=$(ws_path "$c1" "$c1/docs/plan.md"); mkdir -p "$wsc"
printf '# SDD ledger — plan: docs/plan.md\n' > "$wsc/progress.md"
( run_state "$c1" claim docs/plan.md 1 --session s-one > "$TEST_ROOT/c1.o1" 2>/dev/null; echo $? > "$TEST_ROOT/c1.rc1" ) &
( run_state "$c1" claim docs/plan.md 1 --session s-two > "$TEST_ROOT/c1.o2" 2>/dev/null; echo $? > "$TEST_ROOT/c1.rc2" ) &
wait
rcs="$(cat "$TEST_ROOT/c1.rc1") $(cat "$TEST_ROOT/c1.rc2")"
outs="$(cat "$TEST_ROOT/c1.o1")
$(cat "$TEST_ROOT/c1.o2")"
case "$rcs" in "0 4"|"4 0") pass "two concurrent claims: one claimed, one held" ;; *) fail "two concurrent claims: one claimed, one held (rcs: $rcs)" ;; esac
if printf '%s\n' "$outs" | grep -q '^status=claimed task=1 branch=none$' && printf '%s\n' "$outs" | grep -Eq '^status=held task=1 owner=s-(one|two) since=[0-9TZ:-]+ worktree=/'; then pass "the loser's line carries the winner's complete owner record"; else fail "the loser's line carries the winner's complete owner record ($outs)"; fi
winner=$(sed -n 's/^session=//p' "$wsc/claims/task-1/owner")
out=$(run_state "$c1" claim docs/plan.md 1 --session "$winner"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=1 owner=$winner own=1 branch=none" ]; then pass "re-claiming with the owner's own session exits 0"; else fail "re-claiming with the owner's own session exits 0 (rc=$rc: $out)"; fi
if grep -q "^worktree=$c1$" "$wsc/claims/task-1/owner" && grep -q '^checkout=main$' "$wsc/claims/task-1/owner" && grep -q '^host=' "$wsc/claims/task-1/owner"; then pass "the owner record names worktree, branch and host"; else fail "the owner record names worktree, branch and host"; fi
mkdir -p "$wsc/claims/.tmp-prepared"; printf 'session=ghost\n' > "$wsc/claims/.tmp-prepared/owner"
out=$(run_state "$c1" claim docs/plan.md 2 --session s-three); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=2 branch=none" ]; then pass "a prepared but unpublished claim is invisible to the next claimant"; else fail "a prepared but unpublished claim is invisible to the next claimant (rc=$rc: $out)"; fi
out=$(run_state "$c1" claim docs/plan.md 1 --session s-four --takeover); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 takeover=1 branch=none" ] && [ "$(sed -n 's/^session=//p' "$wsc/claims/task-1/owner")" = s-four ] && grep -q "^session=$winner" "$wsc/claims/task-1/owner.history"; then pass "--takeover rewrites the owner and keeps the history"; else fail "--takeover rewrites the owner and keeps the history (rc=$rc: $out)"; fi
run_state "$c1" claim docs/plan.md 3 >/dev/null 2>&1; rc=$?
   if [ "$rc" -eq 2 ] && [ ! -d "$wsc/claims/task-3" ]; then pass "claim without --session is a usage error (exit 2, nothing created)"; else fail "claim without --session is a usage error (rc=$rc)"; fi
bash -c '. "$1"; hp_lock "$2" && : > "$3.ready"; sleep 1; : > "$3"; hp_unlock' _ "$LIB" "$c1" "$TEST_ROOT/c1.released" &
# The claim starts only once the holder owns the lock, however slowly it
# started; the holder writes the marker before it unlocks, so a claim that
# waited finds it.
n=0; while [ ! -e "$TEST_ROOT/c1.released.ready" ] && [ "$n" -lt 200 ]; do sleep 0.05; n=$((n + 1)); done
if [ ! -e "$TEST_ROOT/c1.released.ready" ]; then
  wait
  fail "claim waits for the repository lock (the holder did not take the lock within 10s)"
else
  out=$(run_state "$c1" claim docs/plan.md 4 --session s-seven)
  if [ -e "$TEST_ROOT/c1.released" ]; then after_release=1; else after_release=0; fi
  wait
  if [ "$out" = "status=claimed task=4 branch=none" ] && [ "$after_release" = 1 ]; then pass "claim waits for the repository lock, so it serializes with finish"; else fail "claim waits for the repository lock ($out, after release=$after_release)"; fi
fi
printf 'Task 5: complete (commits 1111111..2222222, review clean)\n' >> "$wsc/progress.md"
out=$(run_state "$c1" claim docs/plan.md 5 --session s-eight); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=5" ] && [ ! -d "$wsc/claims/task-5" ]; then pass "a task the ledger records complete is not claimed"; else fail "a task the ledger records complete is not claimed (rc=$rc: $out)"; fi
c2="$TEST_ROOT/c2"; make_repo "$c2"
mkdir -p "$c2/docs"; : > "$c2/docs/plan.md"; git -C "$c2" add docs; git -C "$c2" commit -qm plan
wsc2=$(ws_path "$c2" "$c2/docs/plan.md")
out=$(run_state "$c2" claim docs/plan.md 1 --session s-nine); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace task=1" ] && [ ! -d "$wsc2/claims" ]; then pass "a workspace without a ledger cannot be claimed into existence"; else fail "a workspace without a ledger cannot be claimed into existence (rc=$rc: $out)"; fi
mkdir -p "$TEST_ROOT/with space"; c3="$TEST_ROOT/with space/repo"; make_repo "$c3"
mkdir -p "$c3/docs"; : > "$c3/docs/plan.md"; git -C "$c3" add docs; git -C "$c3" commit -qm plan
wsc3=$(ws_path "$c3" "$c3/docs/plan.md"); mkdir -p "$wsc3"; printf '# SDD ledger — plan: docs/plan.md\n' > "$wsc3/progress.md"
run_state "$c3" claim docs/plan.md 1 --session s-ten >/dev/null
out=$(run_state "$c3" claim docs/plan.md 1 --session s-eleven)
if grep -q "worktree=$(printf '%s' "$c3" | sed 's/ /%20/g')" < <(printf '%s\n' "$out"); then pass "a worktree path with a space is percent-encoded in held output"; else fail "a worktree path with a space is percent-encoded in held output ($out)"; fi
( run_state "$c1" claim docs/plan.md 1 --session s-five --takeover > "$TEST_ROOT/c1.t1" 2>/dev/null ) &
( run_state "$c1" claim docs/plan.md 1 --session s-six --takeover > "$TEST_ROOT/c1.t2" 2>/dev/null ) &
wait
final=$(sed -n 's/^session=//p' "$wsc/claims/task-1/owner")
if { [ "$final" = s-five ] || [ "$final" = s-six ]; } && [ "$(grep -c '^--- superseded' "$wsc/claims/task-1/owner.history")" -eq 3 ]; then pass "concurrent takeovers serialize: one final owner, every supersession recorded"; else fail "concurrent takeovers serialize ($final)"; fi
rm -rf "$wsc/claims/.tmp-prepared"
# Claims fail closed: a failed owner write publishes nothing and reports
# error; a takeover whose record cannot be written leaves the old owner and
# no history line; an unreadable ledger is an error, not "not complete";
# malformed task numbers and extra operands are usage errors.
out=$(HYPERPOWERS_TEST_FAIL_OWNER_WRITE=1 run_state "$c1" claim docs/plan.md 6 --session s-twelve 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -d "$wsc/claims/task-6" ] && ! ls -d "$wsc/claims/.tmp-"* >/dev/null 2>&1; then pass "a failed owner write publishes no claim and reports error"; else fail "a failed owner write publishes no claim and reports error (rc=$rc: $out)"; fi
chmod a-w "$wsc/claims/task-2"
out=$(run_state "$c1" claim docs/plan.md 2 --session s-thirteen --takeover 2>/dev/null); rc=$?
chmod u+w "$wsc/claims/task-2"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(sed -n 's/^session=//p' "$wsc/claims/task-2/owner")" = s-three ] && [ ! -e "$wsc/claims/task-2/owner.history" ] && [ ! -e "$wsc/claims/task-2/owner.new" ]; then pass "a takeover whose record cannot be written leaves the old owner and no history"; else fail "a takeover whose record cannot be written leaves the old owner and no history (rc=$rc: $out)"; fi
chmod a-r "$wsc/progress.md"
out=$(run_state "$c1" claim docs/plan.md 7 --session s-fourteen 2>/dev/null); rc=$?
chmod u+r "$wsc/progress.md"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -d "$wsc/claims/task-7" ]; then pass "an unreadable ledger is an error, not an unclaimed task"; else fail "an unreadable ledger is an error, not an unclaimed task (rc=$rc: $out)"; fi
run_state "$c1" claim docs/plan.md 1x --session s-fifteen >/dev/null 2>&1; rc=$?
if [ "$rc" -eq 2 ] && [ ! -d "$wsc/claims/task-1x" ]; then pass "a task number that is not decimal is a usage error"; else fail "a task number that is not decimal is a usage error (rc=$rc)"; fi
run_state "$c1" claim docs/plan.md 8 9 --session s-sixteen >/dev/null 2>&1; rc=$?
if [ "$rc" -eq 2 ] && [ ! -d "$wsc/claims/task-8" ] && [ ! -d "$wsc/claims/task-9" ]; then pass "an extra operand is a usage error and claims nothing"; else fail "an extra operand is a usage error and claims nothing (rc=$rc)"; fi

state_suite_status
