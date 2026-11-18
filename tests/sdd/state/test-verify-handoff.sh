#!/usr/bin/env bash
# SDD state branch: verify's contract, and handoff's refusals and guarded push.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# The plain-backend fixture the plain-mode checks below use.
rp="$TEST_ROOT/rp"; make_plain_repo "$rp"
echo "=== verify ==="
make_pair p9
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md)
base_a=$(git -C "$PAIR_A" rev-parse HEAD)
printf 'work\n' > "$PAIR_A/work.txt"; git -C "$PAIR_A" add work.txt; git -C "$PAIR_A" commit -qm "task 1"
head_a=$(git -C "$PAIR_A" rev-parse HEAD)
root_a=$(git -C "$PAIR_A" rev-list --max-parents=0 HEAD | sort | head -n 1)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits %s..%s, review clean)\n' "$(git -C "$PAIR_A" rev-parse --short=7 "$base_a")" "$(git -C "$PAIR_A" rev-parse --short=7 "$head_a")" > "$wsa/progress.md"
if [ "$(run_state "$PAIR_A" verify docs/plan.md)" = "status=ok tasks=1" ]; then pass "verify passes where the commits live"; else fail "verify passes where the commits live"; fi
printf 'handoff: code root=%s main@%s at 2026-10-20T00:00:00Z from hostA\n' "$root_a" "$head_a" >> "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
out=$(run_state "$PAIR_B" sync docs/plan.md)
if [ "${out%% *}" = "status=created" ]; then pass "the second host receives the dossier"; else fail "the second host receives the dossier ($out)"; fi
out=$(run_state "$PAIR_B" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=code-missing missing=$(git -C "$PAIR_A" rev-parse --short=7 "$head_a") branch=main" ]; then pass "verify names the missing head commit once and the branch before the pull"; else fail "verify names the missing head commit once and the branch before the pull (rc=$rc: $out)"; fi
git -C "$PAIR_A" push -q origin main 2>/dev/null; git -C "$PAIR_B" pull -q origin main 2>/dev/null
if [ "$(run_state "$PAIR_B" verify docs/plan.md)" = "status=ok tasks=1" ]; then pass "verify passes after the pull"; else fail "verify passes after the pull"; fi
# A range whose base is missing fails too: a shallow clone of depth 1 has
# the head but not the base.
shallow="$TEST_ROOT/hostB/p9-shallow"
git clone -q --depth 1 "file://$PAIR_REMOTE" "$shallow" 2>/dev/null
git -C "$shallow" config user.name t; git -C "$shallow" config user.email t@example.com
run_state "$shallow" sync docs/plan.md >/dev/null
out=$(run_state "$shallow" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% *}" = "status=code-missing" ] && grep -q "missing=$(git -C "$PAIR_A" rev-parse --short=7 "$base_a")" < <(printf '%s\n' "$out"); then pass "a shallow checkout without the range's base is code-missing, not wrong-repo"; else fail "a shallow checkout without the range's base is code-missing, not wrong-repo (rc=$rc: $out)"; fi
if [ -e "$STATE_ROOT/$(state_key "$shallow")/.git" ]; then pass "a single-branch depth-1 clone gets the branch backend, not the plain fallback"; else fail "a single-branch depth-1 clone gets the branch backend, not the plain fallback"; fi
unrelated="$TEST_ROOT/unrelated"; make_repo "$unrelated"
out=$(cd "$unrelated" && bash "$SDD_STATE" verify "$PAIR_B/docs/plan.md"); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=${root_a:0:7} repo=code" ]; then pass "verify from an unrelated repository reports wrong-repo"; else fail "verify from an unrelated repository reports wrong-repo (rc=$rc: $out)"; fi
# The plan repository is checked when a handoff: plan line exists.
wsb="$STATE_ROOT/$(state_key "$PAIR_B")/plans/$(basename "$wsa")"
git -C "$PAIR_A" commit -q --allow-empty -m "plan v2"
printf 'handoff: plan root=%s main@%s\n' "$root_a" "$(git -C "$PAIR_A" rev-parse HEAD)" >> "$wsb/progress.md"
out=$(run_state "$PAIR_B" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=plan-stale sha=$(git -C "$PAIR_A" rev-parse --short=7 HEAD) branch=main" ]; then pass "a destination holding an older plan is plan-stale"; else fail "a destination holding an older plan is plan-stale (rc=$rc: $out)"; fi
git -C "$PAIR_A" push -q origin main 2>/dev/null; git -C "$PAIR_B" pull -q origin main 2>/dev/null
if [ "$(run_state "$PAIR_B" verify docs/plan.md)" = "status=ok tasks=1" ]; then pass "verify passes once the plan repository has the recorded commit"; else fail "verify passes once the plan repository has the recorded commit"; fi
printf 'handoff: plan root=0000000000000000000000000000000000000001 main@%s\n' "$(git -C "$PAIR_A" rev-parse HEAD)" >> "$wsb/progress.md"
out=$(run_state "$PAIR_B" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=0000000 repo=plan" ]; then pass "a plan repository with another root is wrong-repo"; else fail "a plan repository with another root is wrong-repo (rc=$rc: $out)"; fi
# A completion line that arrived with the last fetch but was never applied
# (sync crashed after the ref moved): verify finishes the apply first.
printf 'two\n' > "$PAIR_A/two.txt"; git -C "$PAIR_A" add two.txt; git -C "$PAIR_A" commit -qm "task 2"
head2_a=$(git -C "$PAIR_A" rev-parse HEAD)
printf 'Task 2: complete (commits %s..%s, review clean)\n' "$(git -C "$PAIR_A" rev-parse --short=7 "$base_a")" "$(git -C "$PAIR_A" rev-parse --short=7 "$head2_a")" >> "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
co_b="$STATE_ROOT/$(state_key "$PAIR_B")"
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 )
out=$(run_state "$PAIR_B" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=code-missing missing=$(git -C "$PAIR_A" rev-parse --short=7 "$head2_a") branch=main" ] && [ ! -f "$co_b/.sync-applying" ]; then pass "verify finishes an interrupted sync before it reads the ledger and sees the arrived range"; else fail "verify finishes an interrupted sync before it reads the ledger and sees the arrived range (rc=$rc: $out)"; fi
# A plain-backend host: the dossier is on the branch only until verify
# materializes it.
plainhost="$TEST_ROOT/hostB/p9-plain"; git clone -q "$PAIR_REMOTE" "$plainhost" 2>/dev/null
git -C "$plainhost" config user.name t; git -C "$plainhost" config user.email t@example.com
( cd "$plainhost" && HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 )
out=$(run_state "$plainhost" verify docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=code-missing missing=$(git -C "$PAIR_A" rev-parse --short=7 "$head2_a") branch=main" ]; then pass "under the plain backend verify materializes the dossier before judging it, and checks its ranges"; else fail "under the plain backend verify materializes the dossier before judging it, and checks its ranges (rc=$rc: $out)"; fi

echo ""
echo "=== handoff ==="
make_pair p10
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md)
printf 'work\n' > "$PAIR_A/work.txt"; git -C "$PAIR_A" add work.txt; git -C "$PAIR_A" commit -qm "task 1"
head_a=$(git -C "$PAIR_A" rev-parse HEAD)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits %s..%s, review clean)\n' "$(git -C "$PAIR_A" rev-parse --short=7 HEAD~1)" "$(git -C "$PAIR_A" rev-parse --short=7 HEAD)" > "$wsa/progress.md"
: > "$PAIR_A/docs/untracked.md"
out=$(run_state "$PAIR_A" handoff docs/untracked.md); rc=$?
if [ "$rc" -eq 8 ] && [ "$out" = "status=plan-not-committed file=docs/untracked.md" ]; then pass "handoff refuses an untracked plan"; else fail "handoff refuses an untracked plan (rc=$rc: $out)"; fi
rm -f "$PAIR_A/docs/untracked.md"
printf 'edit\n' >> "$PAIR_A/docs/plan.md"
out=$(run_state "$PAIR_A" handoff docs/plan.md); rc=$?
if [ "$rc" -eq 8 ]; then pass "handoff refuses a modified plan"; else fail "handoff refuses a modified plan (rc=$rc: $out)"; fi
out=$(run_state "$PAIR_A" handoff docs/plan.md --plan-untracked-ok); rc=$?
if [ "$rc" -eq 10 ] && [ "${out%% *}" = "status=code-dirty" ]; then pass "--plan-untracked-ok waives the plan check and the dirty tree is caught next"; else fail "--plan-untracked-ok waives the plan check and the dirty tree is caught next (rc=$rc: $out)"; fi
git -C "$PAIR_A" checkout -q -- docs/plan.md
: > "$PAIR_A/stray.txt"
out=$(run_state "$PAIR_A" handoff docs/plan.md); rc=$?
if [ "$rc" -eq 10 ] && [ "$out" = "status=code-dirty paths=stray.txt" ]; then pass "an untracked file is a dirty code tree"; else fail "an untracked file is a dirty code tree (rc=$rc: $out)"; fi
printf 'staged\n' > "$PAIR_A/staged.txt"; git -C "$PAIR_A" add staged.txt
out=$(run_state "$PAIR_A" handoff docs/plan.md); rc=$?
if [ "$rc" -eq 10 ] && [ "$out" = "status=code-dirty paths=staged.txt,stray.txt" ]; then pass "a staged change is a dirty code tree, listed with the untracked file"; else fail "a staged change is a dirty code tree, listed with the untracked file (rc=$rc: $out)"; fi
git -C "$PAIR_A" reset -q staged.txt; rm -f "$PAIR_A/staged.txt"
out=$(run_state "$PAIR_A" handoff docs/plan.md --code-dirty-ok); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=snapshot" ]; then pass "--code-dirty-ok waives the dirty check"; else fail "--code-dirty-ok waives the dirty check (rc=$rc: $out)"; fi
rm -f "$PAIR_A/stray.txt"
out=$(run_state "$PAIR_A" handoff docs/plan.md); rc=$?
case "$out" in "status=snapshot sha="???????" code=main@"???????" push=origin/hyperpowers/state") pass "handoff without --push snapshots and names the push target" ;; *) fail "handoff without --push snapshots and names the push target (rc=$rc: $out)" ;; esac
if grep -Eq "^handoff: code root=[0-9a-f]{40} main@$head_a at [0-9TZ:-]+ from " "$wsa/progress.md"; then pass "the ledger records the code repository's root, branch and head"; else fail "the ledger records the code repository's root, branch and head"; fi
if ! git -C "$PAIR_REMOTE" rev-parse -q --verify refs/heads/hyperpowers/state >/dev/null 2>&1; then pass "nothing was pushed without --push"; else fail "nothing was pushed without --push"; fi

# The first push is scanned over the whole history, root commit included.
git -C "$PAIR_A" config hyperpowers.prePushScan '! grep -q SECRETTOKEN'
printf 'SECRETTOKEN\n' > "$wsa/task-2-report.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
rm -f "$wsa/task-2-report.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
out=$(run_state "$PAIR_A" handoff docs/plan.md --push 2>/dev/null); rc=$?
if [ "$rc" -eq 5 ] && [ "$out" = "status=scan-failed reason=scanner" ] && ! git -C "$PAIR_REMOTE" rev-parse -q --verify refs/heads/hyperpowers/state >/dev/null 2>&1; then pass "content added and deleted before the first push still blocks it"; else fail "content added and deleted before the first push still blocks it (rc=$rc: $out)"; fi
git -C "$PAIR_A" config hyperpowers.prePushScan 'grep -q "^+hyperpowers-state 1$"'
out=$(run_state "$PAIR_A" handoff docs/plan.md --push); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=pushed" ] && [ "$(git -C "$PAIR_REMOTE" rev-parse refs/heads/hyperpowers/state)" = "$(git -C "$PAIR_A" rev-parse hyperpowers/state)" ]; then pass "a passing scanner lets --push publish the state branch, and the first push's scan includes the root commit"; else fail "a passing scanner lets --push publish the state branch, and the first push's scan includes the root commit (rc=$rc: $out)"; fi
git -C "$PAIR_A" config hyperpowers.prePushScan '! grep -q SECRETTOKEN'
printf 'SECRETTOKEN again\n' > "$wsa/task-3-report.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
rm -f "$wsa/task-3-report.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
out=$(run_state "$PAIR_A" handoff docs/plan.md --push 2>/dev/null); rc=$?
if [ "$rc" -eq 5 ]; then pass "content added and deleted since the last push blocks a later push"; else fail "content added and deleted since the last push blocks a later push (rc=$rc: $out)"; fi
# A side branch that added and deleted a secret before being merged: the
# merge's net diff is clean, the side commits are what the push publishes.
co_a7="$STATE_ROOT/$(state_key "$PAIR_A")"
# The earlier SECRETTOKEN commits are still unpushed and in range, so this check
# scans for a token only the side branch carries.
git -C "$PAIR_A" config hyperpowers.prePushScan '! grep -q SIDETOKEN'
git -C "$co_a7" checkout -q -b side
printf 'SIDETOKEN on the side\n' > "$co_a7/plans/$(basename "$wsa")/task-11-report.md"
git -C "$co_a7" add -A -- "plans/$(basename "$wsa")"; git -C "$co_a7" -c user.name=t -c user.email=t@example.com commit -qm "side adds"
git -C "$co_a7" rm -q -- "plans/$(basename "$wsa")/task-11-report.md"; git -C "$co_a7" -c user.name=t -c user.email=t@example.com commit -qm "side removes"
git -C "$co_a7" checkout -q hyperpowers/state
git -C "$co_a7" -c user.name=t -c user.email=t@example.com merge -q --no-ff -m "merge side" side; git -C "$co_a7" branch -q -D side
out=$(run_state "$PAIR_A" handoff docs/plan.md --push 2>/dev/null); rc=$?
if [ "$rc" -eq 5 ] && [ "$out" = "status=scan-failed reason=scanner" ]; then pass "a secret added and deleted on a merged side branch still blocks the push"; else fail "a secret added and deleted on a merged side branch still blocks the push (rc=$rc: $out)"; fi
git -C "$PAIR_A" config --unset hyperpowers.prePushScan

# A snapshot queued during a hand-off lands after the push; the push carries
# exactly the scanned commit.
co_a7="$STATE_ROOT/$(state_key "$PAIR_A")"
git -C "$PAIR_A" config hyperpowers.prePushScan 'cat > /dev/null'
: > "$co_a7/.handoff-pause"
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.handoff" 2>/dev/null ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 300 ]; do sleep 0.1; n=$((n + 1)); done
printf 'queued\n' > "$wsa/task-9-report.md"
( run_state "$PAIR_A" snapshot docs/plan.md > "$TEST_ROOT/p7.snap" 2>/dev/null ) &
sleep 1; rm -f "$co_a7/.handoff-pause"; wait
pushed_sha=$(sed -n 's/^status=pushed sha=\([0-9a-f]*\).*/\1/p' "$TEST_ROOT/p7.handoff")
if [ -n "$pushed_sha" ] && [ "$(git -C "$PAIR_REMOTE" rev-parse --short=7 refs/heads/hyperpowers/state)" = "$pushed_sha" ] && [ "$(git -C "$PAIR_A" rev-parse --short=7 hyperpowers/state)" != "$pushed_sha" ] && grep -q '^status=snapshot' "$TEST_ROOT/p7.snap"; then pass "a snapshot queued during a hand-off waits; the push carries the scanned commit only"; else fail "a snapshot queued during a hand-off waits ($(cat "$TEST_ROOT/p7.handoff") / $(cat "$TEST_ROOT/p7.snap"))"; fi
git -C "$PAIR_A" config --unset hyperpowers.prePushScan
# The remote rewound between the scan and the push: the lease refuses it.
git -C "$PAIR_A" config hyperpowers.prePushScan 'cat > /dev/null'
remote_before=$(git -C "$PAIR_REMOTE" rev-parse refs/heads/hyperpowers/state)
printf 'lease\n' > "$wsa/task-10-report.md"
: > "$co_a7/.handoff-pause"
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.lease" 2>/dev/null ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 300 ]; do sleep 0.1; n=$((n + 1)); done
git -C "$PAIR_REMOTE" update-ref refs/heads/hyperpowers/state "$remote_before^"
rm -f "$co_a7/.handoff-pause"; wait
if [ "$(cut -d' ' -f1 "$TEST_ROOT/p7.lease")" = "status=push-failed" ] && [ "$(git -C "$PAIR_REMOTE" rev-parse refs/heads/hyperpowers/state)" = "$(git -C "$PAIR_REMOTE" rev-parse "$remote_before^")" ]; then pass "a remote that moved between the scan and the push is refused by the lease, nothing overwritten"; else fail "a remote that moved between the scan and the push is refused by the lease, nothing overwritten ($(cat "$TEST_ROOT/p7.lease"))"; fi
git -C "$PAIR_REMOTE" update-ref refs/heads/hyperpowers/state "$remote_before"
out=$(run_state "$PAIR_A" handoff docs/plan.md --push); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=pushed" ]; then pass "with the remote back where the scan saw it the push lands"; else fail "with the remote back where the scan saw it the push lands (rc=$rc: $out)"; fi
git -C "$PAIR_A" config --unset hyperpowers.prePushScan
git -C "$PAIR_A" checkout -q --detach
out=$(run_state "$PAIR_A" handoff docs/plan.md); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=detached-head repo=code" ]; then pass "a detached code checkout cannot hand off"; else fail "a detached code checkout cannot hand off (rc=$rc: $out)"; fi
git -C "$PAIR_A" checkout -q main

# Arrival on the second host after a real hand-off.
out=$(run_state "$PAIR_B" sync docs/plan.md)
if [ "${out%% *}" = "status=created" ]; then pass "the second host receives the handed-off dossier"; else fail "the second host receives the handed-off dossier ($out)"; fi
out=$(run_state "$PAIR_B" verify docs/plan.md); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% *}" = "status=code-missing" ]; then pass "arrival before the code pull is code-missing"; else fail "arrival before the code pull is code-missing (rc=$rc: $out)"; fi
git -C "$PAIR_A" push -q origin main 2>/dev/null; git -C "$PAIR_B" pull -q origin main 2>/dev/null
if [ "$(run_state "$PAIR_B" verify docs/plan.md)" = "status=ok tasks=1" ]; then pass "arrival after the code pull verifies"; else fail "arrival after the code pull verifies"; fi
# The remote moved since the last sync: refused before the scan, nothing
# overwritten; a sync makes it a plain push again.
wsb10="$STATE_ROOT/$(state_key "$PAIR_B")/plans/$(basename "$wsa")"
printf 'B line\n' >> "$wsb10/progress.md"; run_state "$PAIR_B" snapshot docs/plan.md >/dev/null; git -C "$PAIR_B" push -q origin hyperpowers/state 2>/dev/null
remote_b=$(git -C "$PAIR_REMOTE" rev-parse refs/heads/hyperpowers/state)
out=$(run_state "$PAIR_A" handoff docs/plan.md --push 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "${out%% *}" = "status=push-failed" ] && [ "$(git -C "$PAIR_REMOTE" rev-parse refs/heads/hyperpowers/state)" = "$remote_b" ]; then pass "a remote that moved since the last sync is push-failed before the scan, nothing overwritten"; else fail "a remote that moved since the last sync is push-failed before the scan, nothing overwritten (rc=$rc: $out)"; fi
run_state "$PAIR_A" sync docs/plan.md >/dev/null
out=$(run_state "$PAIR_A" handoff docs/plan.md --push); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=pushed" ] && git -C "$PAIR_REMOTE" merge-base --is-ancestor "$remote_b" refs/heads/hyperpowers/state; then pass "after a sync the hand-off pushes on top of the other host's line"; else fail "after a sync the hand-off pushes on top of the other host's line (rc=$rc: $out)"; fi
# A cleanliness check that cannot run is an error, never a clean tree.
badidx="$TEST_ROOT/hostA/p10-badidx"; git clone -q "$PAIR_REMOTE" "$badidx" 2>/dev/null
git -C "$badidx" config user.name t; git -C "$badidx" config user.email t@example.com
run_state "$badidx" sync docs/plan.md >/dev/null
printf 'garbage\n' > "$badidx/.git/index"
out=$(run_state "$badidx" handoff docs/plan.md --plan-untracked-ok 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "a code tree whose status cannot be read is an error, not clean"; else fail "a code tree whose status cannot be read is an error, not clean (rc=$rc: $out)"; fi
# A shallow source would record a boundary commit as the identity.
shallow10="$TEST_ROOT/hostA/p10-shallow"; git clone -q --depth 1 "file://$PAIR_REMOTE" "$shallow10" 2>/dev/null
git -C "$shallow10" config user.name t; git -C "$shallow10" config user.email t@example.com
run_state "$shallow10" sync docs/plan.md >/dev/null
out=$(run_state "$shallow10" handoff docs/plan.md); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=shallow-source repo=code" ]; then pass "a shallow code clone cannot hand off"; else fail "a shallow code clone cannot hand off (rc=$rc: $out)"; fi
if [ "$(run_state "$rp" handoff docs/plan.md 2>/dev/null)" = "status=plain" ]; then pass "handoff under the plain backend reports plain"; else fail "handoff under the plain backend reports plain"; fi
rc=0; run_state "$rp" handoff docs/plan.md >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 7 ]; then pass "handoff under the plain backend exits 7"; else fail "handoff under the plain backend exits 7 (rc=$rc)"; fi

# A ledger or workspace that is a symbolic link is refused, and the link's
# target is never written.
outside="$TEST_ROOT/outside"; mkdir -p "$outside/ws"; printf 'untouched\n' > "$outside/sentinel"; printf 'untouched\n' > "$outside/ws/progress.md"
mv "$wsa/progress.md" "$wsa/progress.md.real"; ln -s "$outside/sentinel" "$wsa/progress.md"
out=$(run_state "$PAIR_A" handoff docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$outside/sentinel")" = "untouched" ]; then pass "a ledger that is a symbolic link is refused and its target is untouched"; else fail "a ledger that is a symbolic link is refused and its target is untouched (rc=$rc: $out)"; fi
rm -f "$wsa/progress.md"; mv "$wsa/progress.md.real" "$wsa/progress.md"
mv "$wsa" "$wsa.real"; ln -s "$outside/ws" "$wsa"
out=$(run_state "$PAIR_A" handoff docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$outside/ws/progress.md")" = "untouched" ] && [ ! -e "$outside/ws/task-1-report.md" ]; then pass "a workspace that is a symbolic link is refused and its target is untouched"; else fail "a workspace that is a symbolic link is refused and its target is untouched (rc=$rc: $out)"; fi
rm -f "$wsa"; mv "$wsa.real" "$wsa"

# Cross-repository: plan in P, code in C; a clean destination pulls both.
make_pair p10plan; P_A=$PAIR_A; P_B=$PAIR_B
make_pair p10code; C_A=$PAIR_A; C_B=$PAIR_B
mkdir -p "$P_A/docs"; : > "$P_A/docs/plan.md"; git -C "$P_A" add docs; git -C "$P_A" commit -qm plan; git -C "$P_A" push -q origin main 2>/dev/null
( cd "$C_A" && bash "$SDD_STATE" sync "$P_A/docs/plan.md" >/dev/null )
wsp=$(cd "$C_A" && bash "$SDD_DIR" "$P_A/docs/plan.md")
printf 'code\n' > "$C_A/code.txt"; git -C "$C_A" add code.txt; git -C "$C_A" commit -qm "task 1"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits %s..%s, review clean)\n' "$(git -C "$C_A" rev-parse --short=7 HEAD~1)" "$(git -C "$C_A" rev-parse --short=7 HEAD)" > "$wsp/progress.md"
out=$(cd "$C_A" && bash "$SDD_STATE" handoff "$P_A/docs/plan.md" --push); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=pushed sha=$(git -C "$P_A" rev-parse --short=7 hyperpowers/state) code=main@$(git -C "$C_A" rev-parse --short=7 HEAD) plan=main@$(git -C "$P_A" rev-parse --short=7 HEAD)" ] && grep -q "^handoff: plan root=[0-9a-f]\{40\} main@$(git -C "$P_A" rev-parse HEAD)\$" "$wsp/progress.md" && grep -q "^handoff: code root=[0-9a-f]\{40\} main@$(git -C "$C_A" rev-parse HEAD) at " "$wsp/progress.md"; then pass "a cross-repository handoff records and names the plan branch"; else fail "a cross-repository handoff records and names the plan branch (rc=$rc: $out)"; fi
git -C "$C_A" push -q origin main 2>/dev/null
git -C "$P_B" pull -q origin main 2>/dev/null; git -C "$C_B" pull -q origin main 2>/dev/null
( cd "$C_B" && bash "$SDD_STATE" sync "$P_B/docs/plan.md" >/dev/null )
out=$(cd "$C_B" && bash "$SDD_STATE" verify "$P_B/docs/plan.md"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=ok tasks=1" ]; then pass "clean clones of both repositories verify after pulling the named branches"; else fail "clean clones of both repositories verify after pulling the named branches (rc=$rc: $out)"; fi

state_suite_status
