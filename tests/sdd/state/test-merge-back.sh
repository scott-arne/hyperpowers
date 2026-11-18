#!/usr/bin/env bash
# SDD state branch: merge-back, the integration ref's writer.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "merge-back: the integration ref's writer"
make_pair mb; mb_a=$PAIR_A
mkdir -p "$mb_a/docs" "$mb_a/src"; : > "$mb_a/docs/spec.md"; printf 'base\n' > "$mb_a/src/a.txt"; printf 'base\n' > "$mb_a/src/b.txt"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 3: C\n\n**Risk tier:** standard\n\n**Depends on:** Task 1\n' > "$mb_a/docs/plan.md"
git -C "$mb_a" add .; git -C "$mb_a" commit -qm base; git -C "$mb_a" push -q origin main 2>/dev/null; git -C "$mb_a" switch -q -c feat
run_state "$mb_a" sync docs/plan.md >/dev/null 2>&1; wsmb=$(run_sdd_dir "$mb_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsmb/progress.md"; run_state "$mb_a" register docs/plan.md --session s1 --integration feat >/dev/null
ws8mb=$(basename "$wsmb" | sed 's/.*-//')
make_repo "$TEST_ROOT/foreign-mb"
run_state "$mb_a" claim docs/plan.md 1 --session s1 >/dev/null; run_state "$mb_a" claim docs/plan.md 2 --session s2 >/dev/null
# Session 1 works task 1 on its branch (fast-forward case).
git -C "$mb_a" switch -q "feat.$ws8mb.task-1"; printf 'one\n' > "$mb_a/src/a.txt"; git -C "$mb_a" commit -qam "task 1"; t1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ]; then pass "merge-back refuses a commit no approval line names"; else fail "not-approved (rc=$rc: $out)"; fi
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" --code-repo "$TEST_ROOT/foreign-mb" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "merge-back refuses a foreign --code-repo"; else fail "merge-back wrong-repo (rc=$rc: $out)"; fi
printf 'Task 1: approved %s\n' "$t1" >> "$wsmb/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s2 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=not-holder owner=s1" ]; then pass "merge-back refuses a session that does not hold the claim"; else fail "not-holder (rc=$rc: $out)"; fi
git -C "$mb_a" switch -q feat
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "${out%% worktree=*}" = "status=checked-out" ]; then pass "merge-back refuses while the integration branch is checked out"; else fail "checked-out (rc=$rc: $out)"; fi
git -C "$mb_a" switch -q --detach feat
lease_mb="$STATE_ROOT/$(state_key "$mb_a").final-$(printf 'refs/heads/feat' | git -C "$mb_a" hash-object --stdin | cut -c1-12)"
printf 'session=s9\nhost=h\nplan=other\nbranch=feat\ntime=2026-01-01T00:00:00Z\nclosing=0\n' > "$lease_mb"
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=lease:s9" ]; then pass "merge-back refuses while a final train holds the branch lease"; else fail "merge-back under lease (rc=$rc: $out)"; fi
rm -f "$lease_mb"
# A lease that names no holder is an error, never a free branch.
printf 'host=h\nplan=other\nbranch=feat\n' > "$lease_mb"
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>"$TEST_ROOT/mb.lease.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "$(basename "$lease_mb")" "$TEST_ROOT/mb.lease.err" && [ "$(git -C "$mb_a" rev-parse feat)" != "$t1" ]; then pass "merge-back reads a lease without session= as an error naming the file"; else fail "merge-back sessionless lease (rc=$rc: $out)"; fi
rm -f "$lease_mb"
# A claim record without its session is an error, not an unclaimed task.
cp "$wsmb/claims/task-1/owner" "$TEST_ROOT/mb.owner"; sed '/^session=/d' "$TEST_ROOT/mb.owner" > "$wsmb/claims/task-1/owner"
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>"$TEST_ROOT/mb.owner.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'claims/task-1/owner' "$TEST_ROOT/mb.owner.err"; then pass "merge-back reads a claim owner without session= as an error naming the file"; else fail "merge-back sessionless owner (rc=$rc: $out)"; fi
cp "$TEST_ROOT/mb.owner" "$wsmb/claims/task-1/owner"
# The integration branch checked out in a worktree whose path holds a space: named whole, encoded.
git -C "$mb_a" worktree add -q "$TEST_ROOT/mb wt" feat 2>/dev/null
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$TEST_ROOT/mb%20wt" ]; then pass "merge-back names a checked-out worktree whose path holds a space whole and encoded"; else fail "checked-out spaced worktree (rc=$rc: $out)"; fi
git -C "$mb_a" worktree remove --force "$TEST_ROOT/mb wt" 2>/dev/null
printf '2026-01-01T00:00:00Z\n' > "$wsmb/activity/s1"
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=${t1:0:7}" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$t1" ] && grep -q "^Task 1: merged ${t1:0:7} into feat (from ${t1:0:7})$" "$wsmb/progress.md" && [ "$(sed -n 's/^proposed=//p' "$wsmb/merges/task-1")" = "$t1" ] && [ "$(cat "$wsmb/activity/s1")" != "2026-01-01T00:00:00Z" ]; then pass "a fast-forward merge-back moves the ref to the approved commit, records it and stamps activity"; else fail "fast-forward (rc=$rc: $out)"; fi
out=$(run_state "$mb_a" merge-back docs/plan.md 1 --session s1 --commit "$t1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=${t1:0:7} already=1" ] && [ "$(grep -c '^Task 1: merged' "$wsmb/progress.md")" = 1 ]; then pass "a repeated merge-back is idempotent"; else fail "already (rc=$rc: $out)"; fi
# Session 2's task 2 branched before task 1 merged: a merge commit.
git -C "$mb_a" switch -q "feat.$ws8mb.task-2"; printf 'two\n' > "$mb_a/src/b.txt"; git -C "$mb_a" commit -qam "task 2"; t2=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 2: approved %s\n' "$t2" >> "$wsmb/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan.md 2 --session s2 --commit "$t2" 2>/dev/null); rc=$?
hm=$(git -C "$mb_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 head=${hm:0:7}" ] && [ "$(git -C "$mb_a" rev-parse "$hm^1")" = "$t1" ] && [ "$(git -C "$mb_a" rev-parse "$hm^2")" = "$t2" ] && [ "$(git -C "$mb_a" log -1 --format=%s "$hm")" = "Merge task 2: B" ] && [ "$(git -C "$mb_a" show feat:src/a.txt)" = one ] && [ "$(git -C "$mb_a" show feat:src/b.txt)" = two ]; then pass "a divergent merge-back makes one merge commit titled with the task"; else fail "merge commit (rc=$rc: $out)"; fi
# Without its merge record, a retry names the first-parent commit whose second parent is the approved commit.
mv "$wsmb/merges/task-2" "$TEST_ROOT/mb.rec2"
out=$(run_state "$mb_a" merge-back docs/plan.md 2 --session s2 --commit "$t2" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 head=${hm:0:7} already=1" ] && [ "$(grep -c '^Task 2: merged' "$wsmb/progress.md")" = 1 ]; then pass "a retry without its merge record names the merge commit that published the approved one"; else fail "reconstructed merge (rc=$rc: $out)"; fi
mv "$TEST_ROOT/mb.rec2" "$wsmb/merges/task-2"
# The controller deletes a merged task's branch before its completion line: the owner's claim retry in that window recreates no branch and names nothing to check out.
git -C "$mb_a" branch -D "feat.$ws8mb.task-2" >/dev/null 2>&1
out=$(run_state "$mb_a" claim docs/plan.md 2 --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=2 owner=s2 own=1 branch=none merged=1" ] && ! git -C "$mb_a" rev-parse -q --verify "feat.$ws8mb.task-2" >/dev/null; then pass "the owner's retry of a merged task recreates no task branch and reports merged=1"; else fail "retry of a merged task (rc=$rc: $out: branch $(git -C "$mb_a" rev-parse -q --verify "feat.$ws8mb.task-2" 2>/dev/null || echo absent))"; fi
# A holder that dies in the same window is taken over by another session: the takeover resumes the merged task, makes no task branch and deletes none. Task 2's branch is gone, task 1's is still there; both claims are put back afterwards for the checks below.
cp -Rp "$wsmb/claims/task-1" "$TEST_ROOT/mb.claim1"; cp -Rp "$wsmb/claims/task-2" "$TEST_ROOT/mb.claim2"
out=$(run_state "$mb_a" claim docs/plan.md 2 --session s-take --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=2 takeover=1 branch=none merged=1" ] && [ "$(sed -n 's/^session=//p' "$wsmb/claims/task-2/owner")" = s-take ] && [ -z "$(sed -n 's/^branch=//p' "$wsmb/claims/task-2/owner")" ] && grep -q '^session=s2$' "$wsmb/claims/task-2/owner.history" && [ -z "$(git -C "$mb_a" for-each-ref "refs/heads/feat.$ws8mb.task-2*")" ] && [ -f "$wsmb/activity/s-take" ]; then pass "a takeover of a merged task whose branch is gone makes no task branch and reports merged=1"; else fail "takeover of a merged task, branch gone (rc=$rc: $out: refs $(git -C "$mb_a" for-each-ref --format='%(refname:short)' "refs/heads/feat.$ws8mb.task-2*" | tr '\n' ' '))"; fi
out=$(run_state "$mb_a" claim docs/plan.md 1 --session s-take --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 takeover=1 branch=none merged=1" ] && [ "$(sed -n 's/^session=//p' "$wsmb/claims/task-1/owner")" = s-take ] && [ -z "$(sed -n 's/^branch=//p' "$wsmb/claims/task-1/owner")" ] && grep -q '^session=s1$' "$wsmb/claims/task-1/owner.history" && [ "$(git -C "$mb_a" rev-parse "feat.$ws8mb.task-1" 2>/dev/null)" = "$t1" ] && [ "$(git -C "$mb_a" for-each-ref --format='%(refname:short)' "refs/heads/feat.$ws8mb.task-1*")" = "feat.$ws8mb.task-1" ]; then pass "a takeover of a merged task leaves the old task branch as it was and makes no new one"; else fail "takeover of a merged task, branch present (rc=$rc: $out: refs $(git -C "$mb_a" for-each-ref --format='%(refname:short)' "refs/heads/feat.$ws8mb.task-1*" | tr '\n' ' '))"; fi
rm -rf "$wsmb/claims/task-1" "$wsmb/claims/task-2"; mv "$TEST_ROOT/mb.claim1" "$wsmb/claims/task-1"; mv "$TEST_ROOT/mb.claim2" "$wsmb/claims/task-2"
# A dependent whose predecessor is not complete is blocked even when approved.
run_state "$mb_a" claim docs/plan.md 3 --session s1 >/dev/null 2>&1
printf 'Task 1: complete (commits 1111111..%s, review clean)\n' "${t1:0:7}" >> "$wsmb/progress.md"
run_state "$mb_a" claim docs/plan.md 3 --session s1 >/dev/null
git -C "$mb_a" switch -q "feat.$ws8mb.task-3"; printf 'three\n' > "$mb_a/src/a.txt"; git -C "$mb_a" commit -qam "task 3"; t3=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 3: approved %s\n' "$t3" >> "$wsmb/progress.md"
sed -i '' 's/^Task 1: complete .*$/Task 1: pending/' "$wsmb/progress.md" 2>/dev/null || sed -i 's/^Task 1: complete .*$/Task 1: pending/' "$wsmb/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3" 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "$out" = "status=blocked waiting=1" ]; then pass "merge-back rechecks the predecessors against the authoritative graph"; else fail "blocked at merge-back (rc=$rc: $out)"; fi
sed -i '' "s/^Task 1: pending$/Task 1: complete (commits 1111111..${t1:0:7}, review clean)/" "$wsmb/progress.md" 2>/dev/null || sed -i "s/^Task 1: pending$/Task 1: complete (commits 1111111..${t1:0:7}, review clean)/" "$wsmb/progress.md"
# A conflict: a commit on the integration branch touches a.txt after task 3 branched and task 3 also edits it.
git -C "$mb_a" switch -q feat; printf 'other\n' > "$mb_a/src/a.txt"; git -C "$mb_a" commit -qam "stranger edit"; git -C "$mb_a" switch -q --detach feat
mkdir -p "$wsmb/activity"; printf '2026-01-01T00:00:00Z\n' > "$wsmb/activity/s1"
pts_mb=$(date -u +%Y-%m-%dT%H:%M:%S.000Z)
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3" 2>/dev/null); rc=$?
if [ "$rc" -eq 8 ] && [ "$out" = "status=conflict task=3 paths=src/a.txt" ] && [ "$(git -C "$mb_a" log -1 --format=%s feat)" = "stranger edit" ] && [ "$(sed -n 's/^kind=//p' "$wsmb/waiting/s1")" = merge ]; then pass "a conflict moves no ref and posts a merge waiting record"; else fail "conflict (rc=$rc: $out)"; fi
# A merge-back that stops on a conflict stamps the session's activity beside its waiting record, as wait does; a stamp that cannot be written is an error that still names the conflict.
st_mb=$(cat "$wsmb/activity/s1" 2>/dev/null)
if [ -n "$st_mb" ] && [ "$st_mb" != "2026-01-01T00:00:00Z" ]; then pass "a merge-back conflict stamps the session's activity"; else fail "a merge-back conflict stamps the session's activity (stamp: $st_mb)"; fi
rm -f "$wsmb/activity/s1" "$wsmb/waiting/s1"; mkdir "$wsmb/activity/s1"
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3" 2>"$TEST_ROOT/mb.act.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qxF "sdd-state: merging ${t3:0:7} into feat conflicts in src/a.txt, and the waiting record was written, but the activity stamp could not be" "$TEST_ROOT/mb.act.err" && [ "$(sed -n 's/^kind=//p' "$wsmb/waiting/s1")" = merge ] && [ "$(git -C "$mb_a" log -1 --format=%s feat)" = "stranger edit" ]; then pass "a conflict whose activity stamp cannot be written is an error naming the conflict, with the waiting record written"; else fail "a conflict whose activity stamp cannot be written is an error naming the conflict, with the waiting record written (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.act.err"))"; fi
rmdir "$wsmb/activity/s1"
# The stop guard reads that real record as this turn's for its session, against a prompt stamped before the merge-back ran, and as no record for another session. The module path travels in the environment, as the stop guard suite passes it.
guard_mb() { STOP_GUARD_MODULE="$REPO_ROOT/hooks/lib/stop-guard.mjs" node --input-type=module -e 'import { readFileSync } from "node:fs"; import { pathToFileURL } from "node:url"; const { waitingThisTurn } = await import(pathToFileURL(process.env.STOP_GUARD_MODULE).href); const [record, session, promptTs] = process.argv.slice(1); process.stdout.write(String(waitingThisTurn(readFileSync(record, "utf8"), session, promptTs)));' "$wsmb/waiting/s1" "$1" "$pts_mb" 2>&1; }
gs1=$(guard_mb s1); gs2=$(guard_mb s2)
if [ "$gs1" = true ] && [ "$gs2" = false ]; then pass "the stop guard reads merge-back's conflict record as this turn's for its session and not for another"; else fail "the stop guard reads merge-back's conflict record as this turn's (s1=$gs1 s2=$gs2 prompt=$pts_mb: $(tr '\n' ' ' < "$wsmb/waiting/s1" 2>/dev/null))"; fi
# The record names the claim's worktree and task branch, never the caller's location: the same conflict run from an unrelated repository with --code-repo writes the same names, and a claim owner without branch= is an error.
out=$(cd "$TEST_ROOT/foreign-mb" && bash "$SDD_STATE" merge-back "$mb_a/docs/plan.md" 3 --session s1 --commit "$t3" --code-repo "$mb_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 8 ] && [ "$(sed -n 's/^worktree=//p' "$wsmb/waiting/s1")" = "$(sed -n 's/^worktree=//p' "$wsmb/claims/task-3/owner")" ] && [ "$(sed -n 's/^worktree=//p' "$wsmb/waiting/s1")" = "$mb_a" ] && [ "$(sed -n 's/^branch=//p' "$wsmb/waiting/s1")" = "feat.$ws8mb.task-3" ]; then pass "the merge waiting record names the claim's worktree and task branch, not the caller's location"; else fail "waiting record names the claim (rc=$rc: $out: $(tr '\n' ' ' < "$wsmb/waiting/s1"))"; fi
cp "$wsmb/claims/task-3/owner" "$TEST_ROOT/mb.owner3"; sed '/^branch=/d' "$TEST_ROOT/mb.owner3" > "$wsmb/claims/task-3/owner"
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3" 2>"$TEST_ROOT/mb.owner3.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'claims/task-3/owner' "$TEST_ROOT/mb.owner3.err" && [ "$(git -C "$mb_a" log -1 --format=%s feat)" = "stranger edit" ]; then pass "a conflict whose claim owner lacks branch= is an error naming the file"; else fail "conflict with an owner lacking branch= (rc=$rc: $out)"; fi
cp "$TEST_ROOT/mb.owner3" "$wsmb/claims/task-3/owner"
# Resolve on the task branch, re-approve, retry: the record is cleared.
git -C "$mb_a" switch -q "feat.$ws8mb.task-3"; git -C "$mb_a" merge -q feat >/dev/null 2>&1; printf 'three\n' > "$mb_a/src/a.txt"; git -C "$mb_a" commit -qam "resolve" ; t3b=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 3: approved %s\n' "$t3b" >> "$wsmb/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=${t3b:0:7}" ]; then pass "only the newest approved commit may merge"; else fail "newest approved (rc=$rc: $out)"; fi
out=$(run_state "$mb_a" merge-back docs/plan.md 3 --session s1 --commit "$t3b" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ ! -f "$wsmb/waiting/s1" ] && [ "$(git -C "$mb_a" show feat:src/a.txt)" = three ]; then pass "the retry after resolution merges and clears the waiting record"; else fail "resolved merge (rc=$rc: $out)"; fi
# Crash seams: after the record (nothing published), after the swap (bookkeeping on retry, after another task advanced), after the ledger line.
run_state "$mb_a" claim docs/plan.md 2 --session s2 >/dev/null 2>&1
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: X\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: Y\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$mb_a/docs/plan2.md"
# A first registration takes the plan ref from the current branch, so plan2 registers on feat before the worktree detaches.
git -C "$mb_a" switch -q feat; git -C "$mb_a" add docs; git -C "$mb_a" commit -qm plan2
wsmb2=$(run_sdd_dir "$mb_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsmb2/progress.md"; run_state "$mb_a" register docs/plan2.md --session s3 --integration feat >/dev/null; git -C "$mb_a" switch -q --detach feat
ws8mb2=$(printf '%s' "$(basename "$wsmb2")" | sed 's/.*-//')
run_state "$mb_a" claim docs/plan2.md 1 --session s3 >/dev/null; run_state "$mb_a" claim docs/plan2.md 2 --session s3 >/dev/null
git -C "$mb_a" switch -q "feat.$ws8mb2.task-1"; printf 'x\n' > "$mb_a/src/x.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm x; x1=$(git -C "$mb_a" rev-parse HEAD)
git -C "$mb_a" switch -q "feat.$ws8mb2.task-2"; printf 'y\n' > "$mb_a/src/y.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm y; y1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 1: approved %s\nTask 2: approved %s\n' "$x1" "$y1" >> "$wsmb2/progress.md"
hbefore=$(git -C "$mb_a" rev-parse feat)
( cd "$mb_a" && HYPERPOWERS_TEST_CRASH_AT=merge-back-after-record bash "$SDD_STATE" merge-back docs/plan2.md 1 --session s3 --commit "$x1" >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$hbefore" ] && [ -f "$wsmb2/merges/task-1" ]; then pass "a crash after the record publishes nothing"; else fail "crash after record (rc=$rc)"; fi
( cd "$mb_a" && HYPERPOWERS_TEST_CRASH_AT=merge-back-after-swap bash "$SDD_STATE" merge-back docs/plan2.md 1 --session s3 --commit "$x1" >/dev/null 2>&1 ); rc=$?
pub=$(sed -n 's/^proposed=//p' "$wsmb2/merges/task-1")
if [ "$rc" -eq 99 ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$pub" ] && ! grep -q '^Task 1: merged' "$wsmb2/progress.md"; then pass "a crash after the swap leaves the ref moved and the ledger line owed"; else fail "crash after swap (rc=$rc)"; fi
out=$(run_state "$mb_a" merge-back docs/plan2.md 2 --session s3 --commit "$y1" 2>/dev/null); rc=$?
hadv=$(git -C "$mb_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 head=${hadv:0:7}" ] && [ "$hadv" != "$pub" ] && [ "$(git -C "$mb_a" rev-parse "$hadv^1")" = "$pub" ]; then pass "another task's merge-back advances the head past the published commit"; else fail "advance by task 2 (rc=$rc: $out)"; fi
out=$(run_state "$mb_a" merge-back docs/plan2.md 1 --session s3 --commit "$x1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=${pub:0:7} already=1" ] && grep -q "^Task 1: merged ${pub:0:7} into feat" "$wsmb2/progress.md"; then pass "the retry names the record's commit after another task advanced the head"; else fail "retry after advance (rc=$rc: $out)"; fi
( cd "$mb_a" && HYPERPOWERS_TEST_CRASH_AT=merge-back-after-ledger bash "$SDD_STATE" merge-back docs/plan2.md 1 --session s3 --commit "$x1" >/dev/null 2>&1 ); rc=$?
out=$(run_state "$mb_a" merge-back docs/plan2.md 1 --session s3 --commit "$x1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(grep -c '^Task 1: merged' "$wsmb2/progress.md")" = 1 ]; then pass "a retry after the ledger line appends nothing twice"; else fail "retry after ledger (rc=$rc: $out)"; fi
# The lost compare-and-swap: a writer seam moves the integration ref between the merge record and the swap; the command recomputes against the moved head.
printf '### Task 5: V\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 5"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 5 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-5"; printf 'v\n' > "$mb_a/src/v.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm v; v1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 5: approved %s\n' "$v1" >> "$wsmb2/progress.md"
adv2=$(git -C "$mb_a" commit-tree "$(git -C "$mb_a" rev-parse "feat^{tree}")" -p "$(git -C "$mb_a" rev-parse feat)" -m "advance" 2>/dev/null)
# The same session still owes the resolve route for task 2: its merge waiting record must outlive task 5's merge-back.
mkdir -p "$wsmb2/waiting"; printf 'session=s3\ntask=2\nkind=merge\nsince=2026-01-01T00:00:00Z\nnote=merge-back conflict in src/y.txt\nworktree=%s\nbranch=feat\nhost=h\n' "$mb_a" > "$wsmb2/waiting/s3"
out=$(cd "$mb_a" && HYPERPOWERS_TEST_WRITER_AT="merge-back-before-swap:$adv2" bash "$SDD_STATE" merge-back docs/plan2.md 5 --session s3 --commit "$v1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(sed -n 's/^base=//p' "$wsmb2/merges/task-5")" = "$adv2" ] && [ "$(git -C "$mb_a" rev-parse feat^1)" = "$adv2" ]; then pass "a lost swap is recomputed against the moved head"; else fail "lost swap recomputed (rc=$rc: $out base=$(sed -n 's/^base=//p' "$wsmb2/merges/task-5" 2>/dev/null))"; fi
if [ "$(sed -n 's/^kind=//p' "$wsmb2/waiting/s3" 2>/dev/null)" = merge ] && [ "$(sed -n 's/^task=//p' "$wsmb2/waiting/s3" 2>/dev/null)" = 2 ]; then pass "a merge-back keeps the session's merge waiting record for another task"; else fail "waiting record for another task ($(tr '\n' ' ' < "$wsmb2/waiting/s3" 2>/dev/null))"; fi
# A dependency amended onto a claimed task: task 6 is claimed with no predecessor, then an amendment on the plan ref makes it depend on task 2 and retitles it, while the worktree's copy keeps the old graph and title.
printf '\n### Task 6: W\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 6"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 6 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-6"; printf 'w\n' > "$mb_a/src/w.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm w; w1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 6: approved %s\n' "$w1" >> "$wsmb2/progress.md"
base6=$(git -C "$mb_a" rev-parse feat:docs/plan2.md); h6=$(git -C "$mb_a" rev-parse feat)
git -C "$mb_a" show feat:docs/plan2.md | sed -e 's/^### Task 6: W$/### Task 6: W-renamed/' -e '/^### Task 6:/,$ s/^\*\*Depends on:\*\* none$/**Depends on:** Task 2/' > "$TEST_ROOT/mb.cand6"
# The git floor: merge-back and amend need merge-tree --write-tree (2.38) and refuse an older git by name, before anything moves. The fake git is the sync section's, made here too when this section runs alone.
if [ ! -x "$TEST_ROOT/fakegit/git" ]; then real_git=$(command -v git); mkdir -p "$TEST_ROOT/fakegit"; printf '#!/bin/sh\nif [ "$1" = --version ]; then echo "git version 2.30.2"; exit 0; fi\nexec "%s" "$@"\n' "$real_git" > "$TEST_ROOT/fakegit/git"; chmod 755 "$TEST_ROOT/fakegit/git"; fi
out=$(cd "$mb_a" && PATH="$TEST_ROOT/fakegit:$PATH" bash "$SDD_STATE" amend docs/plan2.md --from "$TEST_ROOT/mb.cand6" --base "$base6" 2>"$TEST_ROOT/mb.floor-amend.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'git 2\.38 or newer' "$TEST_ROOT/mb.floor-amend.err" && [ "$(git -C "$mb_a" rev-parse feat)" = "$h6" ]; then pass "amend refuses a git older than 2.38 by name"; else fail "amend git floor (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.floor-amend.err"))"; fi
out=$(cd "$mb_a" && PATH="$TEST_ROOT/fakegit:$PATH" bash "$SDD_STATE" merge-back docs/plan2.md 6 --session s3 --commit "$w1" 2>"$TEST_ROOT/mb.floor-merge.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'git 2\.38 or newer' "$TEST_ROOT/mb.floor-merge.err" && [ "$(git -C "$mb_a" rev-parse feat)" = "$h6" ] && ! grep -q '^Task 6: merged' "$wsmb2/progress.md"; then pass "merge-back refuses a git older than 2.38 by name"; else fail "merge-back git floor (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.floor-merge.err"))"; fi
run_state "$mb_a" amend docs/plan2.md --from "$TEST_ROOT/mb.cand6" --base "$base6" --message "task 6 after task 2" >/dev/null 2>&1
out=$(run_state "$mb_a" merge-back docs/plan2.md 6 --session s3 --commit "$w1" 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "$out" = "status=blocked waiting=2" ] && git -C "$mb_a" show feat:docs/plan2.md | grep -qx '\*\*Depends on:\*\* Task 2' && ! grep -qx '\*\*Depends on:\*\* Task 2' "$mb_a/docs/plan2.md" && [ "$(git -C "$mb_a" rev-parse feat)" != "$h6" ]; then pass "merge-back is blocked by a predecessor amended onto the plan ref while the worktree's copy keeps the old graph"; else fail "blocked by an amended edge (rc=$rc: $out)"; fi
printf 'Task 2: complete (commits 1111111..%s, review clean)\n' "${y1:0:7}" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 6 --session s3 --commit "$w1" 2>/dev/null); rc=$?
hw=$(git -C "$mb_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=6 head=${hw:0:7}" ] && [ "$(git -C "$mb_a" log -1 --format=%s "$hw")" = "Merge task 6: W-renamed" ] && grep -qx '### Task 6: W' "$mb_a/docs/plan2.md"; then pass "the merge commit takes the task's title from the plan ref, not the worktree's copy"; else fail "title from the plan ref (rc=$rc: $out: $(git -C "$mb_a" log -1 --format=%s "$hw"))"; fi
# Task 7 carries the approval-token, lost-swap and after-ledger checks.
git -C "$mb_a" switch -q feat; printf '\n### Task 7: Z\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" commit -qam "plan2 task 7"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 7 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-7"; printf 'z\n' > "$mb_a/src/z.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm z; z1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
h7=$(git -C "$mb_a" rev-parse feat)
# The approval line names the approved commit by its full id, as wide as this repository's ids, and merge-back compares the ids whole: a seven-character token, a longer hex run, a fragment and an unterminated last line all read as no approval, and another commit's full id is not-approved naming it.
z7=${z1:0:7}
printf 'Task 7: approved %s\n' "$z7" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a seven-character approval line reads as no approval"; else fail "a seven-character approval line reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved %s0\n' "$z1" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a 41-digit token reads as no approval"; else fail "a 41-digit token reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved %s\t#fragment\n' "$z1" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a full-id approval line ending in a #fragment marker reads as no approval"; else fail "a full-id approval line ending in a #fragment marker reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved %s' "$z1" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a full-id approval line left unterminated at the ledger's end reads as no approval"; else fail "a full-id approval line left unterminated at the ledger's end reads as no approval (rc=$rc: $out)"; fi
printf '\t#fragment\n' >> "$wsmb2/progress.md"
# An approval line appended without its newline while the ledger is being read is a remnant of an interrupted write: the records come from the one read, so it is not one.
out=$(cd "$mb_a" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/mb.recs.seam" HYPERPOWERS_TEST_WRITER_AT="ledger-records-after-read:Task 7: approved $z1" bash "$SDD_STATE" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ] && [ -e "$TEST_ROOT/mb.recs.seam" ]; then pass "an approval line appended without its newline while the ledger is read is not a record"; else fail "approval appended mid-read (rc=$rc: $out)"; fi
printf '\t#fragment\n' >> "$wsmb2/progress.md"
# The newest approval record governs: a newer malformed token is no approval even when an older line holds the full id.
printf 'Task 7: approved %s\nTask 7: approved %s\n' "$z1" "$z7" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a newer seven-character approval line outweighs an older full-id one"; else fail "newer seven-character line (rc=$rc: $out)"; fi
printf 'Task 7: approved %s\nTask 7: approved %s0\n' "$z1" "$z1" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a newer 41-digit approval line outweighs an older full-id one"; else fail "newer 41-digit line (rc=$rc: $out)"; fi
printf 'Task 7: approved %s\n' "$h7" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=${h7:0:7}" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "another commit's full id gives not-approved naming its seven characters"; else fail "another commit's full id gives not-approved naming its seven characters (rc=$rc: $out)"; fi
# An approval cut off after its full id, with the next append landing on the same line, is the id glued to that text; the id must end at whitespace or the line's end, so it is no approval.
printf 'Task 7: approved %s' "$z1" >> "$wsmb2/progress.md"; printf 'Task 8: note\n' >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a full-id approval glued to the next ledger append reads as no approval"; else fail "a full-id approval glued to the next ledger append reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved %s\n' "$z1" >> "$wsmb2/progress.md"
# Three lost swaps: a git wrapper moves the integration ref ahead before each swap. The merge-back gives up after three attempts naming the head it expected and the one it found, and publishes nothing.
mkdir -p "$TEST_ROOT/racegit"; : > "$TEST_ROOT/race.log"
printf '#!/bin/sh\nreal="%s"\nif [ "$3" = update-ref ] && [ "$4" = --no-deref ] && [ "$5" = -m ]; then case "$6" in "sdd merge-back task "*) tip=$("$real" -C "$2" rev-parse "$7") && adv=$("$real" -C "$2" commit-tree "$tip^{tree}" -p "$tip" -m race) && "$real" -C "$2" update-ref "$7" "$adv" "$tip" && echo "$adv" >> "%s" ;; esac; fi\nexec "$real" "$@"\n' "$(command -v git)" "$TEST_ROOT/race.log" > "$TEST_ROOT/racegit/git"; chmod 755 "$TEST_ROOT/racegit/git"
out=$(cd "$mb_a" && PATH="$TEST_ROOT/racegit:$PATH" bash "$SDD_STATE" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>"$TEST_ROOT/mb.race.err"); rc=$?
r2=$(sed -n 2p "$TEST_ROOT/race.log"); r3=$(sed -n 3p "$TEST_ROOT/race.log")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(grep -c . "$TEST_ROOT/race.log")" = 3 ] && grep -qF "expected ${r2:0:7}, found ${r3:0:7}" "$TEST_ROOT/mb.race.err" && [ "$(git -C "$mb_a" rev-parse feat)" = "$r3" ] && ! git -C "$mb_a" merge-base --is-ancestor "$z1" feat && ! grep -q '^Task 7: merged' "$wsmb2/progress.md"; then pass "three lost swaps give up naming both heads and publish nothing"; else fail "three lost swaps (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.race.err"))"; fi
# A crash after the ledger line on the first bookkeeping pass: one line, and the merge waiting record and the stale activity are left; the retry clears and stamps them without a second line.
printf 'session=s3\ntask=7\nkind=merge\nsince=2026-01-01T00:00:00Z\nnote=merge-back conflict in src/z.txt\nworktree=%s\nbranch=feat.%s.task-7\nhost=h\n' "$mb_a" "$ws8mb2" > "$wsmb2/waiting/s3"; printf '2026-01-01T00:00:00Z\n' > "$wsmb2/activity/s3"
( cd "$mb_a" && HYPERPOWERS_TEST_CRASH_AT=merge-back-after-ledger bash "$SDD_STATE" merge-back docs/plan2.md 7 --session s3 --commit "$z1" >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ "$(grep -c '^Task 7: merged' "$wsmb2/progress.md")" = 1 ] && git -C "$mb_a" merge-base --is-ancestor "$z1" feat && [ "$(sed -n 's/^task=//p' "$wsmb2/waiting/s3")" = 7 ] && [ "$(cat "$wsmb2/activity/s3")" = "2026-01-01T00:00:00Z" ]; then pass "a crash after the ledger line leaves one line, the merge waiting record and the stale activity"; else fail "crash after ledger, first pass (rc=$rc: $(grep -c '^Task 7: merged' "$wsmb2/progress.md") lines)"; fi
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% head=*}" = "status=merged task=7" ] && [ "${out##* }" = "already=1" ] && [ "$(grep -c '^Task 7: merged' "$wsmb2/progress.md")" = 1 ] && [ ! -f "$wsmb2/waiting/s3" ] && [ "$(cat "$wsmb2/activity/s3")" != "2026-01-01T00:00:00Z" ]; then pass "the retry after the ledger line clears the record and stamps activity without a second line"; else fail "retry after ledger, owed bookkeeping (rc=$rc: $out)"; fi
# A replacement of the approved commit: after the approval, refs/replace swaps in a commit whose tree adds unreviewed content, and the integration head has moved, so the merge is computed. Merge-back reads the original objects: the published tree carries what was approved.
printf '\n### Task 8: R\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 8"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 8 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-8"; printf 'r\n' > "$mb_a/src/r.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm r; r1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
adv8=$(git -C "$mb_a" commit-tree "$(git -C "$mb_a" rev-parse "feat^{tree}")" -p "$(git -C "$mb_a" rev-parse feat)" -m "advance 8"); git -C "$mb_a" update-ref refs/heads/feat "$adv8"
printf 'Task 8: approved %s\n' "$r1" >> "$wsmb2/progress.md"
rt=$( { git -C "$mb_a" ls-tree "$r1"; printf '100644 blob %s\tunreviewed.txt\n' "$(printf 'unreviewed\n' | git -C "$mb_a" hash-object -w --stdin)"; } | git -C "$mb_a" mktree)
git -C "$mb_a" replace "$r1" "$(git -C "$mb_a" commit-tree "$rt" -p "$(git -C "$mb_a" rev-parse "$r1^")" -m r)"
out=$(run_state "$mb_a" merge-back docs/plan2.md 8 --session s3 --commit "$r1" 2>"$TEST_ROOT/mb.rep.err"); rc=$?
hr=$(git -C "$mb_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=8 head=${hr:0:7}" ] && [ "$(git -C "$mb_a" --no-replace-objects rev-parse "$hr^2")" = "$r1" ] && [ "$(git -C "$mb_a" --no-replace-objects show "$hr:src/r.txt")" = r ] && ! git -C "$mb_a" --no-replace-objects cat-file -e "$hr:unreviewed.txt" 2>/dev/null; then pass "a replace ref on the approved commit does not change the published tree"; else fail "replaced approved commit (rc=$rc: $out: $(git -C "$mb_a" --no-replace-objects ls-tree --name-only "$hr" | tr '\n' ' '))"; fi
git -C "$mb_a" replace -d "$r1" >/dev/null
# The session id is validated at merge-back's entry, as at claim's: an owner record planted with a slash-bearing session would otherwise let the merge land before a record write refused the id.
printf '\n### Task 9: S\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 9"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 9 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-9"; printf 's\n' > "$mb_a/src/s.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm s; s9=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 9: approved %s\n' "$s9" >> "$wsmb2/progress.md"
sed 's|^session=s3$|session=s3/x|' "$wsmb2/claims/task-9/owner" > "$TEST_ROOT/mb.owner9"; cp "$TEST_ROOT/mb.owner9" "$wsmb2/claims/task-9/owner"
h9=$(git -C "$mb_a" rev-parse feat)
out=$(run_state "$mb_a" merge-back docs/plan2.md 9 --session s3/x --commit "$s9" 2>"$TEST_ROOT/mb.sid.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'a session id must be one path entry' "$TEST_ROOT/mb.sid.err" && [ "$(git -C "$mb_a" rev-parse feat)" = "$h9" ] && ! grep -q '^Task 9: merged' "$wsmb2/progress.md" && [ ! -e "$wsmb2/merges/task-9" ]; then pass "merge-back refuses a slash-bearing session id at its entry, before the merge"; else fail "merge-back session id at entry (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.sid.err"))"; fi
# A graft cannot fake ancestry for merge-back: an info/grafts entry that makes the approved commit a child of the integration head would turn a divergent merge into a fast forward and drop the integration-only commit.
printf '\n### Task 10: G\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 10"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 10 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-10"; printf 'g\n' > "$mb_a/src/g.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm g; g1=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
git -C "$mb_a" switch -q feat; printf 'integration only\n' > "$mb_a/src/io.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm "integration only"; hg=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 10: approved %s\n' "$g1" >> "$wsmb2/progress.md"
mkdir -p "$mb_a/.git/info"; printf '%s %s\n' "$g1" "$hg" > "$mb_a/.git/info/grafts"
out=$(run_state "$mb_a" merge-back docs/plan2.md 10 --session s3 --commit "$g1" 2>"$TEST_ROOT/mb.graft.err"); rc=$?
rm -f "$mb_a/.git/info/grafts"; hm10=$(git -C "$mb_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=10 head=${hm10:0:7}" ] && [ "$(git -C "$mb_a" rev-parse "$hm10^1")" = "$hg" ] && [ "$(git -C "$mb_a" rev-parse "$hm10^2" 2>/dev/null)" = "$g1" ] && [ "$(git -C "$mb_a" show "$hm10:src/io.txt" 2>/dev/null)" = "integration only" ] && ! grep -q 'grafts is deprecated' "$TEST_ROOT/mb.graft.err"; then pass "a graft cannot fake ancestry for merge-back: a divergent merge keeps both parents and the integration-only content"; else fail "a graft cannot fake ancestry for merge-back: a divergent merge keeps both parents and the integration-only content (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.graft.err"))"; fi
# A symbolic integration ref: merge-back refuses one, and its swap never writes through one made symbolic after that check, so the branch it points to never moves.
printf '\n### Task 11: Y\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 11"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 11 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-11"; printf 'y\n' > "$mb_a/src/y11.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm y; y11=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 11: approved %s\n' "$y11" >> "$wsmb2/progress.md"
h11=$(git -C "$mb_a" rev-parse feat); git -C "$mb_a" update-ref refs/heads/mb-other "$h11"; git -C "$mb_a" symbolic-ref refs/heads/feat refs/heads/mb-other
lg_mbsym=$(cksum < "$wsmb2/progress.md")
out=$(run_state "$mb_a" merge-back docs/plan2.md 11 --session s3 --commit "$y11" 2>"$TEST_ROOT/mb.sym.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the integration branch feat is a symbolic ref; merge-back writes only a branch that holds a commit" "$TEST_ROOT/mb.sym.err" && [ "$(git -C "$mb_a" rev-parse mb-other)" = "$h11" ] && [ "$(cksum < "$wsmb2/progress.md")" = "$lg_mbsym" ] && [ ! -e "$wsmb2/merges/task-11" ]; then pass "merge-back refuses a symbolic integration ref and leaves the branch it points to unmoved"; else fail "merge-back refuses a symbolic integration ref and leaves the branch it points to unmoved (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.sym.err"))"; fi
git -C "$mb_a" update-ref --no-deref refs/heads/feat "$h11"; git -C "$mb_a" update-ref refs/heads/mb-other "$h11"
rm -f "$TEST_ROOT/mb.sym.seam"
out=$(cd "$mb_a" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/mb.sym.seam" HYPERPOWERS_TEST_WRITER_AT=merge-back-symref-before-swap:mb-other bash "$SDD_STATE" merge-back docs/plan2.md 11 --session s3 --commit "$y11" 2>/dev/null); rc=$?
if [ -f "$TEST_ROOT/mb.sym.seam" ] && [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=11 head=${y11:0:7}" ] && [ "$(git -C "$mb_a" rev-parse mb-other)" = "$h11" ] && ! git -C "$mb_a" symbolic-ref -q refs/heads/feat >/dev/null 2>&1 && [ "$(git -C "$mb_a" rev-parse feat)" = "$y11" ]; then pass "an integration ref made symbolic after merge-back's check is overwritten as itself, the branch it pointed to unmoved"; else fail "an integration ref made symbolic after merge-back's check is overwritten as itself, the branch it pointed to unmoved (rc=$rc: $out mb-other=$(git -C "$mb_a" rev-parse mb-other))"; fi
git -C "$mb_a" update-ref -d refs/heads/mb-other
# The read of the integration head is the check's own read: a ref made symbolic between them would be read through, and the approved commit found on the branch it names would be taken as already published.
printf '\n### Task 12: P\n\n**Risk tier:** standard\n\n**Depends on:** none\n' >> "$mb_a/docs/plan2.md"; git -C "$mb_a" switch -q feat; git -C "$mb_a" commit -qam "plan2 task 12"; git -C "$mb_a" switch -q --detach feat
run_state "$mb_a" claim docs/plan2.md 12 --session s3 >/dev/null; git -C "$mb_a" switch -q "feat.$ws8mb2.task-12"; printf 'p\n' > "$mb_a/src/p12.txt"; git -C "$mb_a" add src; git -C "$mb_a" commit -qm p; p12=$(git -C "$mb_a" rev-parse HEAD); git -C "$mb_a" switch -q --detach feat
printf 'Task 12: approved %s\n' "$p12" >> "$wsmb2/progress.md"
h12=$(git -C "$mb_a" rev-parse feat); git -C "$mb_a" update-ref refs/heads/mb-pub "$p12"
lg_mbpub=$(cksum < "$wsmb2/progress.md"); rm -f "$TEST_ROOT/mb.pub.seam"
out=$(cd "$mb_a" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/mb.pub.seam" HYPERPOWERS_TEST_WRITER_AT=merge-back-symref-before-read:mb-pub bash "$SDD_STATE" merge-back docs/plan2.md 12 --session s3 --commit "$p12" 2>"$TEST_ROOT/mb.pub.err"); rc=$?
if [ -f "$TEST_ROOT/mb.pub.seam" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the integration branch feat is a symbolic ref; merge-back writes only a branch that holds a commit" "$TEST_ROOT/mb.pub.err" && [ ! -e "$wsmb2/merges/task-12" ] && [ "$(cksum < "$wsmb2/progress.md")" = "$lg_mbpub" ] && [ "$(git -C "$mb_a" rev-parse mb-pub)" = "$p12" ]; then pass "an integration ref made symbolic before merge-back reads its head is refused, never read through as already holding the approved commit"; else fail "an integration ref made symbolic before merge-back reads its head is refused (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.pub.err"))"; fi
git -C "$mb_a" update-ref --no-deref refs/heads/feat "$h12"; git -C "$mb_a" update-ref -d refs/heads/mb-pub
# In a SHA-256 repository the approval names the 64-digit id: a 40-digit prefix of it is no approval, and the full id merges.
s2r="$TEST_ROOT/s2r"; git init -q -b main --object-format=sha256 "$s2r"; git -C "$s2r" config user.name "Test Bot"; git -C "$s2r" config user.email "test@example.com"
mkdir -p "$s2r/docs" "$s2r/src"; : > "$s2r/docs/spec.md"; printf '# S\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$s2r/docs/plan.md"; printf 'base\n' > "$s2r/src/a.txt"; git -C "$s2r" add docs src; git -C "$s2r" commit -qm base; git -C "$s2r" switch -q -c feat
ws2r=$(run_sdd_dir "$s2r" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$ws2r/progress.md"
run_state "$s2r" register docs/plan.md --session s1 --integration feat >/dev/null; git -C "$s2r" switch -q --detach
run_state "$s2r" claim docs/plan.md 1 --session s1 >/dev/null
git -C "$s2r" switch -q "feat.$(basename "$ws2r" | sed 's/.*-//').task-1"; printf 'one\n' > "$s2r/src/a.txt"; git -C "$s2r" commit -qam one; s2c=$(git -C "$s2r" rev-parse HEAD); git -C "$s2r" switch -q --detach feat
printf 'Task 1: approved %s\n' "${s2c:0:40}" >> "$ws2r/progress.md"
out=$(run_state "$s2r" merge-back docs/plan.md 1 --session s1 --commit "$s2c" 2>/dev/null); rc=$?
if [ "${#s2c}" -eq 64 ] && [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$s2r" rev-parse feat)" != "$s2c" ]; then pass "in a SHA-256 repository a 40-digit prefix of the commit's id reads as no approval"; else fail "in a SHA-256 repository a 40-digit prefix of the commit's id reads as no approval (len=${#s2c} rc=$rc: $out)"; fi
# A note after a space still reads: the id ends at whitespace.
printf 'Task 1: approved %s re-review clean\n' "$s2c" >> "$ws2r/progress.md"
out=$(run_state "$s2r" merge-back docs/plan.md 1 --session s1 --commit "$s2c" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=${s2c:0:7}" ] && [ "$(git -C "$s2r" rev-parse feat)" = "$s2c" ]; then pass "in a SHA-256 repository the 64-digit id merges"; else fail "in a SHA-256 repository the 64-digit id merges (rc=$rc: $out)"; fi

state_suite_status
