#!/usr/bin/env bash
# SDD state branch: claim on registered plans (dependencies, task branches, re-claim and takeover).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "claim: dependencies and branches"
make_pair cl; cl_a=$PAIR_A
mkdir -p "$cl_a/docs"; : > "$cl_a/docs/spec.md"
cat > "$cl_a/docs/plan.md" <<'PLAN'
# P

**Spec:** docs/spec.md

### Task 1: A

**Risk tier:** standard

**Depends on:** none

### Task 2: B

**Risk tier:** standard

**Depends on:** Task 1

### Task 3: C

**Risk tier:** standard

**Depends on:** none

### Task 4: D

**Risk tier:** standard

**Depends on:** none
PLAN
git -C "$cl_a" add docs; git -C "$cl_a" commit -qm plan; git -C "$cl_a" push -q origin main 2>/dev/null; git -C "$cl_a" switch -q -c feat
run_state "$cl_a" sync docs/plan.md >/dev/null 2>&1; wscl=$(run_sdd_dir "$cl_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wscl/progress.md"
run_state "$cl_a" register docs/plan.md --session s1 --integration feat >/dev/null
ws8cl=$(basename "$wscl" | sed 's/.*-//'); H0=$(git -C "$cl_a" rev-parse feat)
make_repo "$TEST_ROOT/foreign-cl"
out=$(run_state "$cl_a" claim docs/plan.md 1 --session s1 --code-repo "$TEST_ROOT/foreign-cl" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ ! -d "$wscl/claims/task-1" ]; then pass "a claim refuses a foreign code repository before writing"; else fail "claim wrong-repo (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "${out%% plan=*}" = "status=blocked task=2 waiting=1" ] && [ ! -d "$wscl/claims/task-2" ]; then pass "a task whose predecessor is incomplete is blocked and nothing is written"; else fail "blocked (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=feat.$ws8cl.task-1 from=${H0:0:7}" ] && [ "$(git -C "$cl_a" rev-parse "feat.$ws8cl.task-1")" = "$H0" ] && grep -q "^Task 1: branch feat.$ws8cl.task-1 from ${H0:0:7}$" "$wscl/progress.md" && grep -q "^branch=feat.$ws8cl.task-1$" "$wscl/claims/task-1/owner" && [ -f "$wscl/activity/s1" ]; then pass "a claim creates the task branch at the integration head, records it and stamps activity"; else fail "claim creates the branch (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=1 owner=s1 own=1 branch=feat.$ws8cl.task-1 from=${H0:0:7}" ]; then pass "the owner's re-claim repeats the branch"; else fail "own re-claim (rc=$rc: $out)"; fi
# A crash after the rename: the retry creates the branch and the line.
out=$(run_state "$cl_a" claim docs/plan.md 3 --session s1 2>/dev/null); rc=$?
git -C "$cl_a" branch -D "feat.$ws8cl.task-3" >/dev/null 2>&1; sed -i '' '/^Task 3: branch/d' "$wscl/progress.md" 2>/dev/null || sed -i '/^Task 3: branch/d' "$wscl/progress.md"
out=$(run_state "$cl_a" claim docs/plan.md 3 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% owner=*}" = "status=held task=3" ] && git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-3" >/dev/null && grep -q '^Task 3: branch' "$wscl/progress.md"; then pass "the owner's retry completes a missing branch and ledger line"; else fail "own retry completes (rc=$rc: $out)"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wscl/progress.md"
( cd "$cl_a" && HYPERPOWERS_TEST_CRASH_AT=claim-after-rename bash "$SDD_STATE" claim docs/plan.md 2 --session s1 >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ -d "$wscl/claims/task-2" ] && ! git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-2" >/dev/null; then pass "the crash seam stops after the rename with no branch yet"; else fail "crash after rename (rc=$rc)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 2 --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && ! git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-2" >/dev/null; then pass "a losing claimant creates no branch"; else fail "loser no branch (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-2" >/dev/null && grep -q '^Task 2: branch' "$wscl/progress.md"; then pass "the retry after the crash finishes the claim"; else fail "retry after crash (rc=$rc: $out)"; fi
# A crash after the branch: the branch exists, the ledger line is owed; the retry appends it.
( cd "$cl_a" && HYPERPOWERS_TEST_CRASH_AT=claim-after-branch bash "$SDD_STATE" claim docs/plan.md 4 --session s1 >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-4" >/dev/null && ! grep -q '^Task 4: branch' "$wscl/progress.md"; then pass "the crash seam after the branch leaves the ledger line owed"; else fail "crash after branch (rc=$rc)"; fi
out=$(run_state "$cl_a" claim docs/plan.md 4 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% owner=*}" = "status=held task=4" ] && grep -q "^Task 4: branch feat.$ws8cl.task-4 from " "$wscl/progress.md"; then pass "the retry after the branch crash appends the line"; else fail "retry after branch crash (rc=$rc: $out)"; fi
# A losing claimant creates no branch; a takeover gets task-N.2 from the old head.
# The dead session's work sits on the task branch, ahead of the integration branch.
wk=$(git -C "$cl_a" commit-tree -p "$(git -C "$cl_a" rev-parse "feat.$ws8cl.task-3")" -m "work on 3" "$(git -C "$cl_a" rev-parse "feat.$ws8cl.task-3^{tree}")"); git -C "$cl_a" update-ref "refs/heads/feat.$ws8cl.task-3" "$wk"
out=$(run_state "$cl_a" claim docs/plan.md 3 --session s2 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% from=*}" = "status=claimed task=3 takeover=1 branch=feat.$ws8cl.task-3.2" ] && [ "$(git -C "$cl_a" rev-parse "feat.$ws8cl.task-3.2")" = "$wk" ] && [ "$wk" != "$(git -C "$cl_a" rev-parse feat)" ] && git -C "$cl_a" rev-parse -q --verify "feat.$ws8cl.task-3" >/dev/null; then pass "a takeover branches task-3.2 from the old branch head, not the integration head, and leaves the old branch"; else fail "takeover branch (rc=$rc: $out)"; fi
# The SDD skill's review BASE is the task branch's fork point from the integration branch: after a takeover that is the original claim's base, so the old holder's commit stays in the review range.
cl_base3=$(sed -n 's/^from=//p' "$wscl/claims/task-3/owner.history" | head -n 1); cl_mb3=$(git -C "$cl_a" merge-base "feat.$ws8cl.task-3.2" feat)
if [ -n "$cl_base3" ] && [ "$cl_mb3" = "$cl_base3" ] && git -C "$cl_a" rev-list "$cl_mb3..feat.$ws8cl.task-3.2" | grep -qx "$wk"; then pass "a taken-over task branch forks from the integration branch at the original claim's base, so a review range from there holds the old holder's commit"; else fail "takeover review base (base=$cl_base3 merge-base=$cl_mb3 work=$wk)"; fi
# After the conflict route merges the integration branch into a taken-over task branch, the task branch's fork point from the integration branch is the merged integration head, and BASE..HEAD from there still lists the previous holder's commit.
cl_feat0=$(git -C "$cl_a" rev-parse feat); cl_tb0=$(git -C "$cl_a" rev-parse "feat.$ws8cl.task-3.2")
cl_adv=$(git -C "$cl_a" commit-tree -p "$cl_feat0" -m "integration advance" "$(git -C "$cl_a" rev-parse "feat^{tree}")"); git -C "$cl_a" update-ref refs/heads/feat "$cl_adv"
cl_mrg=$(git -C "$cl_a" commit-tree -p "$cl_tb0" -p "$cl_adv" -m "merge feat into task 3" "$(git -C "$cl_a" rev-parse "$cl_tb0^{tree}")"); git -C "$cl_a" update-ref "refs/heads/feat.$ws8cl.task-3.2" "$cl_mrg"
cl_mb3c=$(git -C "$cl_a" merge-base "feat.$ws8cl.task-3.2" refs/heads/feat)
if [ "$cl_mb3c" = "$cl_adv" ] && [ "$(git -C "$cl_a" rev-list "$cl_mb3c..feat.$ws8cl.task-3.2" | grep -cx "$wk")" = 1 ]; then pass "after the conflict route merges the integration branch in, a taken-over task branch's BASE is the merged integration head and BASE..HEAD still lists the previous holder's commit"; else fail "after the conflict route merges the integration branch in, a taken-over task branch's BASE is the merged integration head and BASE..HEAD still lists the previous holder's commit (merge-base=$cl_mb3c advance=$cl_adv work=$wk)"; fi
git -C "$cl_a" update-ref refs/heads/feat "$cl_feat0"; git -C "$cl_a" update-ref "refs/heads/feat.$ws8cl.task-3.2" "$cl_tb0"
# Two sibling plans both claiming Task 1 create distinct branches.
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: Z\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$cl_a/docs/plan2.md"; git -C "$cl_a" add docs; git -C "$cl_a" commit -qm plan2
wscl2=$(run_sdd_dir "$cl_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wscl2/progress.md"; run_state "$cl_a" register docs/plan2.md --session s3 --integration feat >/dev/null
out=$(run_state "$cl_a" claim docs/plan2.md 1 --session s3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out#*branch=}" != "${out#*branch=feat.$ws8cl.}" ] && git -C "$cl_a" rev-parse -q --verify "feat.$(basename "$wscl2" | sed 's/.*-//').task-1" >/dev/null; then pass "sibling plans' Task 1 branches carry their own ws8"; else fail "sibling branch names (rc=$rc: $out)"; fi
# A plan without a plan line keeps today's claim: no branch.
make_repo "$TEST_ROOT/cl0"; mkdir -p "$TEST_ROOT/cl0/docs"; printf '# P\n\n### Task 1: A\n\n**Risk tier:** standard\n' > "$TEST_ROOT/cl0/docs/plan.md"; git -C "$TEST_ROOT/cl0" add docs; git -C "$TEST_ROOT/cl0" commit -qm plan
ws0=$(ws_path "$TEST_ROOT/cl0" "$TEST_ROOT/cl0/docs/plan.md"); mkdir -p "$ws0"; printf '# SDD ledger — plan: docs/plan.md\n' > "$ws0/progress.md"
out=$(run_state "$TEST_ROOT/cl0" claim docs/plan.md 1 --session s9 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=none" ]; then pass "a claim without a plan line creates no branch"; else fail "no plan line (rc=$rc: $out)"; fi
# From outside any repository, a claim of a plan without a plan line checks the current directory's repository as next does, and answers what next answers there, publishing nothing.
make_repo "$TEST_ROOT/cl0n"; mkdir -p "$TEST_ROOT/cl0n/docs"; printf '# P\n\n### Task 1: A\n\n**Risk tier:** standard\n' > "$TEST_ROOT/cl0n/docs/plan.md"; git -C "$TEST_ROOT/cl0n" add docs; git -C "$TEST_ROOT/cl0n" commit -qm plan
ws0n=$(ws_path "$TEST_ROOT/cl0n" "$TEST_ROOT/cl0n/docs/plan.md"); mkdir -p "$ws0n"; printf '# SDD ledger — plan: docs/plan.md\n' > "$ws0n/progress.md"
mkdir -p "$TEST_ROOT/norepo"
outn=$(cd "$TEST_ROOT/norepo" && GIT_CEILING_DIRECTORIES="$TEST_ROOT" bash "$SDD_STATE" next "$TEST_ROOT/cl0n/docs/plan.md" --session s9 2>/dev/null); rcn=$?
out=$(cd "$TEST_ROOT/norepo" && GIT_CEILING_DIRECTORIES="$TEST_ROOT" bash "$SDD_STATE" claim "$TEST_ROOT/cl0n/docs/plan.md" 1 --session s9 2>/dev/null); rc=$?
if [ "$rc" -eq "$rcn" ] && [ "$out" = "$outn" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$ws0n/claims" ]; then pass "a claim without a plan line from outside any repository answers what next answers there"; else fail "a claim without a plan line from outside any repository answers what next answers there (claim rc=$rc: $out; next rc=$rcn: $outn)"; fi
# Review fixtures: pre-upgrade owner records, containment, takeover retry, leftovers.
printf '# R\n\n**Spec:** docs/spec.md\n' > "$cl_a/docs/plan3.md"
for t in 1 2 3 4 5 6 7 8 9; do printf '\n### Task %s: T\n\n**Risk tier:** standard\n\n**Depends on:** none\n' "$t" >> "$cl_a/docs/plan3.md"; done
git -C "$cl_a" add docs; git -C "$cl_a" commit -qm plan3
wscl3=$(run_sdd_dir "$cl_a" docs/plan3.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan3.md\n' > "$wscl3/progress.md"; run_state "$cl_a" register docs/plan3.md --session s4 --integration feat >/dev/null
ws83=$(basename "$wscl3" | sed 's/.*-//'); H3=$(git -C "$cl_a" rev-parse feat)
mkdir -p "$wscl3/claims/task-2" "$wscl3/claims/task-3"
for t in 2 3; do printf 'session=sold\nworktree=%s\nbranch=main\nhost=h\ntime=2026-01-01T00:00:00Z\n' "$cl_a" > "$wscl3/claims/task-$t/owner"; done
out=$(run_state "$cl_a" claim docs/plan3.md 2 --session sold 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=2 owner=sold own=1 branch=none" ]; then pass "an owner's re-claim of a pre-upgrade record has no task branch"; else fail "pre-upgrade own (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan3.md 3 --session s5 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(git -C "$cl_a" rev-parse "feat.$ws83.task-3.2")" = "$H3" ]; then pass "a takeover of a pre-upgrade record branches from the integration head"; else fail "pre-upgrade takeover (rc=$rc: $out)"; fi
# A takeover retried after a crash between the record and the branch.
run_state "$cl_a" claim docs/plan3.md 1 --session s4 >/dev/null 2>&1
wk1=$(git -C "$cl_a" commit-tree -p "$H3" -m "work on 1" "$(git -C "$cl_a" rev-parse "feat^{tree}")"); git -C "$cl_a" update-ref "refs/heads/feat.$ws83.task-1" "$wk1"
run_state "$cl_a" claim docs/plan3.md 1 --session s5 --takeover >/dev/null 2>&1
git -C "$cl_a" branch -D "feat.$ws83.task-1.2" >/dev/null 2>&1; sed -i '' '/^Task 1: branch feat.[0-9a-f]*.task-1.2 /d' "$wscl3/progress.md" 2>/dev/null || sed -i '/^Task 1: branch .*task-1.2 /d' "$wscl3/progress.md"
out=$(run_state "$cl_a" claim docs/plan3.md 1 --session s5 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% from=*}" = "status=held task=1 owner=s5 own=1 branch=feat.$ws83.task-1.2" ] && [ "$(git -C "$cl_a" rev-parse "feat.$ws83.task-1.2")" = "$wk1" ] && ! git -C "$cl_a" rev-parse -q --verify "feat.$ws83.task-1.3" >/dev/null && [ "$(grep -c '^--- superseded' "$wscl3/claims/task-1/owner.history")" = 1 ]; then pass "a retried takeover completes at the recorded base without superseding itself"; else fail "takeover retry (rc=$rc: $out)"; fi
# A leftover branch past its base makes a fresh claim an error that names it.
wk4=$(git -C "$cl_a" commit-tree -p "$H3" -m leftover "$(git -C "$cl_a" rev-parse "feat^{tree}")"); git -C "$cl_a" update-ref "refs/heads/feat.$ws83.task-4" "$wk4"
out=$(run_state "$cl_a" claim docs/plan3.md 4 --session s4 2>&1); rc=$?
case "$out" in *"feat.$ws83.task-4 already exists"*"status=error"*) lf=1 ;; *) lf=0 ;; esac
out2=$(run_state "$cl_a" claim docs/plan3.md 4 --session s4 2>&1); rc2=$?
if [ "$rc" -eq 2 ] && [ "$lf" = 1 ] && [ ! -d "$wscl3/claims/task-4" ] && [ "$rc2" -eq 2 ] && [ "$out2" = "$out" ]; then pass "a fresh claim refuses a leftover task branch before publishing, every time"; else fail "leftover branch (rc=$rc/$rc2: $out)"; fi
# Containment: a hostile session id cannot reach the ledger, a symlinked activity directory receives nothing.
cp "$wscl3/progress.md" "$TEST_ROOT/ledger3.before"
out=$(run_state "$cl_a" claim docs/plan3.md 5 --session ../progress.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${out##*$'\n'}" = "status=error" ] && grep -q '^# SDD ledger' "$wscl3/progress.md" && cmp -s "$wscl3/progress.md" <(cat "$TEST_ROOT/ledger3.before"; grep '^Task 5: branch' "$wscl3/progress.md"); then pass "a session id with .. cannot overwrite the ledger"; else fail "hostile session id (rc=$rc: $out)"; fi
mkdir -p "$TEST_ROOT/outside-activity"; rm -rf "$wscl3/activity"; ln -s "$TEST_ROOT/outside-activity" "$wscl3/activity"
out=$(run_state "$cl_a" claim docs/plan3.md 6 --session s4 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$(ls "$TEST_ROOT/outside-activity")" ]; then pass "an activity symlink receives no write"; else fail "activity symlink (rc=$rc: $out)"; fi
rm -f "$wscl3/activity"
# The temporary name is exclusive: a planted link at <sid>.new is never followed, and a link at the final path is refused.
mkdir -p "$wscl3/activity"; printf keep > "$TEST_ROOT/victim-new"; ln -s "$TEST_ROOT/victim-new" "$wscl3/activity/s4.new"
out=$(run_state "$cl_a" claim docs/plan3.md 7 --session s4 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$TEST_ROOT/victim-new")" = keep ] && [ -f "$wscl3/activity/s4" ] && [ ! -L "$wscl3/activity/s4" ]; then pass "a planted link at the old temporary name is not followed"; else fail "planted .new link (rc=$rc: $out)"; fi
printf keep > "$TEST_ROOT/victim-final"; ln -s "$TEST_ROOT/victim-final" "$wscl3/activity/s7"
out=$(run_state "$cl_a" claim docs/plan3.md 8 --session s7 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${out##*$'\n'}" = "status=error" ] && [ "$(cat "$TEST_ROOT/victim-final")" = keep ]; then pass "a link at the final activity path is refused and its target is unchanged"; else fail "final activity link (rc=$rc: $out)"; fi
rm -f "$wscl3/activity/s7"
# An existing claim answers held even after an amendment adds an incomplete predecessor; only a takeover is blocked.
run_state "$cl_a" claim docs/plan3.md 9 --session s4 >/dev/null 2>&1
sed '$d' "$cl_a/docs/plan3.md" > "$TEST_ROOT/plan3.amend"; printf '**Depends on:** Task 8\n' >> "$TEST_ROOT/plan3.amend"
cp "$TEST_ROOT/plan3.amend" "$cl_a/docs/plan3.md"; git -C "$cl_a" add docs; git -C "$cl_a" commit -qm amend
out=$(run_state "$cl_a" claim docs/plan3.md 9 --session s4 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=held task=9 owner=s4 own=1" ]; then pass "the owner's re-claim stays held after an amendment adds a predecessor"; else fail "amended own (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan3.md 9 --session s6 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "${out%% since=*}" = "status=held task=9 owner=s4" ]; then pass "a competitor's claim stays held after an amendment adds a predecessor"; else fail "amended competitor (rc=$rc: $out)"; fi
out=$(run_state "$cl_a" claim docs/plan3.md 9 --session s6 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "${out%% plan=*}" = "status=blocked task=9 waiting=8" ] && [ "$(sed -n 's/^session=//p' "$wscl3/claims/task-9/owner")" = s4 ]; then pass "a takeover is blocked by the new predecessor and the owner is unchanged"; else fail "amended takeover (rc=$rc: $out)"; fi
# Recovery can bring in the registered ledger: the claim settles the plan line after recovery.
make_pair ra; ra_a=$PAIR_A; ra_b=$PAIR_B
mkdir -p "$ra_a/docs"; : > "$ra_a/docs/spec.md"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$ra_a/docs/plan.md"
git -C "$ra_a" add docs; git -C "$ra_a" commit -qm plan; git -C "$ra_a" push -q origin main 2>/dev/null
run_state "$ra_a" sync docs/plan.md >/dev/null 2>&1; git -C "$ra_a" push -q origin hyperpowers/state 2>/dev/null; git -C "$ra_b" pull -q origin main 2>/dev/null; run_state "$ra_b" sync docs/plan.md >/dev/null 2>&1
wsra=$(run_sdd_dir "$ra_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsra/progress.md"
run_state "$ra_a" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$ra_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$ra_a" push -q origin hyperpowers/state 2>/dev/null
( cd "$ra_b" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
ws8ra=$(basename "$wsra" | sed 's/.*-//'); Hra=$(git -C "$ra_b" rev-parse main)
out=$(run_state "$ra_b" claim docs/plan.md 1 --session s2 2>/dev/null); rcc=$?
if [ "$rc" -eq 99 ] && [ "$rcc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=main.$ws8ra.task-1 from=${Hra:0:7}" ] && git -C "$ra_b" rev-parse -q --verify "main.$ws8ra.task-1" >/dev/null; then pass "a claim that recovery brings a plan line to takes the pair and creates the branch"; else fail "recovery brings plan line (rc=$rc/$rcc: $out)"; fi
# Without a plan line a parse error still refuses; only a plan with no headings stays claimable.
mkplan ev1 $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n'
out=$(run_state "$TEST_ROOT/ev1" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${out%% plan=*}" = "status=invalid" ] && [ ! -d "$MP_WS/claims/task-1" ]; then pass "without a plan line a mixed-annotation plan refuses and writes nothing"; else fail "mixed annotation (rc=$rc: $out)"; fi
mkplan ev2 $'# P\n\n### Task 1: A\n'
out=$(run_state "$TEST_ROOT/ev2" claim docs/plan.md 5 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -d "$MP_WS/claims/task-5" ]; then pass "without a plan line a task the graph lacks refuses"; else fail "task not in plan (rc=$rc: $out)"; fi
mkplan ev3 ''
out=$(run_state "$TEST_ROOT/ev3" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=none" ]; then pass "an empty plan still claims without a dependency check"; else fail "empty plan (rc=$rc: $out)"; fi
# Completion is a line that begins with the marker, not a mention inside another line.
mkplan ev4 $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n'
printf 'plan: amended abc1234 by s1: Task 1: complete\nscan: accepted-overlap x: Task 1: complete\n' >> "$MP_WS/progress.md"
out=$(run_state "$TEST_ROOT/ev4" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=none" ]; then pass "the done check ignores a mention inside an amendment or scan line"; else fail "done ignores mentions (rc=$rc: $out)"; fi
out=$(run_state "$TEST_ROOT/ev4" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "${out%% plan=*}" = "status=blocked task=2 waiting=1" ]; then pass "a mention of completion inside another line does not satisfy a dependency"; else fail "mention blocks (rc=$rc: $out)"; fi
printf -- '- Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$MP_WS/progress.md"
out=$(run_state "$TEST_ROOT/ev4" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=2 branch=none" ]; then pass "a list-marked completion line satisfies the dependency"; else fail "marked completion (rc=$rc: $out)"; fi
# A quoted completion line and a longer word after the marker are not the marker.
mkplan ev5 $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n'
printf '> Task 1: complete (quoted)\nTask 1: complete-not-yet\n' >> "$MP_WS/progress.md"
out=$(run_state "$TEST_ROOT/ev5" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=1 own-blocked=none" ]; then pass "next reads neither a quoted completion line nor complete-not-yet as task 1 done"; else fail "next quoted or longer completion (rc=$rc: $out)"; fi
out=$(run_state "$TEST_ROOT/ev5" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "${out%% plan=*}" = "status=blocked task=2 waiting=1" ]; then pass "a quoted completion line or complete-not-yet does not satisfy a dependency"; else fail "quoted or longer completion blocks (rc=$rc: $out)"; fi
out=$(run_state "$TEST_ROOT/ev5" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=none" ]; then pass "the done check ignores a quoted completion line and complete-not-yet"; else fail "done ignores quoted or longer completion (rc=$rc: $out)"; fi
# Emphasis and a star list marker around the marker still count.
for ev_line in '**Task 1: complete**' '* Task 1: complete'; do
  ev_name=ev6; [ "$ev_line" = '**Task 1: complete**' ] || ev_name=ev7
  mkplan "$ev_name" $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n'
  printf '%s\n' "$ev_line" >> "$MP_WS/progress.md"
  out=$(run_state "$TEST_ROOT/$ev_name" next docs/plan.md --session s1 2>/dev/null); rc=$?
  if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=2 own-blocked=none" ]; then pass "next reads $ev_line as task 1 done"; else fail "next $ev_line (rc=$rc: $out)"; fi
  out=$(run_state "$TEST_ROOT/$ev_name" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=1" ]; then pass "claim reads $ev_line as task 1 done"; else fail "claim $ev_line (rc=$rc: $out)"; fi
done
# A claim ends the wait its session posted: the stop guard allows a turn end on this session's record, so one a claim left behind would let a premature stop through later in the turn. A merge record names a conflict still owed for one task and stays; another session's record, and the record of a session whose claim is refused, are untouched.
mkreg clw; clw=$MR_REPO; wsclw=$MR_WS
run_state "$clw" wait docs/plan.md --session s1 --kind tasks --note "held: 1@s2" >/dev/null 2>&1
run_state "$clw" wait docs/plan.md --session s2 --kind question --note "which parser?" >/dev/null 2>&1
out=$(run_state "$clw" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=claimed task=1" ] && [ -f "$wsclw/claims/task-1/owner" ] && [ ! -e "$wsclw/waiting/s1" ]; then pass "a task claim removes its session's tasks waiting record"; else fail "a task claim removes its session's tasks waiting record (rc=$rc: $out: $(tr '\n' ' ' < "$wsclw/waiting/s1" 2>/dev/null))"; fi
if [ "$(sed -n 's/^kind=//p' "$wsclw/waiting/s2" 2>/dev/null)" = question ]; then pass "a claim leaves another session's waiting record"; else fail "a claim leaves another session's waiting record ($(ls -A "$wsclw/waiting" 2>/dev/null | tr '\n' ' '))"; fi
run_state "$clw" wait docs/plan.md --session s1 --kind merge --task 1 --note "merge-back conflict in src/a.txt" >/dev/null 2>&1
out=$(run_state "$clw" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=claimed task=2" ] && [ "$(sed -n 's/^kind=//p' "$wsclw/waiting/s1" 2>/dev/null)" = merge ] && [ "$(sed -n 's/^task=//p' "$wsclw/waiting/s1" 2>/dev/null)" = 1 ]; then pass "a claim of another task keeps its session's merge waiting record"; else fail "a claim of another task keeps its session's merge waiting record (rc=$rc: $out: $(tr '\n' ' ' < "$wsclw/waiting/s1" 2>/dev/null))"; fi
run_state "$clw" wait docs/plan.md --session s3 --kind tasks --note "held: 1@s1" >/dev/null 2>&1
out=$(run_state "$clw" claim docs/plan.md 1 --session s3 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "${out%% since=*}" = "status=held task=1 owner=s1" ] && [ "$(sed -n 's/^kind=//p' "$wsclw/waiting/s3" 2>/dev/null)" = tasks ]; then pass "a claim refused because another session holds the task leaves its session's waiting record"; else fail "a refused claim leaves its session's waiting record (rc=$rc: $out: $(ls -A "$wsclw/waiting" 2>/dev/null | tr '\n' ' '))"; fi
out=$(run_state "$clw" claim docs/plan.md 1 --session s3 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=claimed task=1 takeover=1" ] && [ ! -e "$wsclw/waiting/s3" ]; then pass "a takeover removes its session's tasks waiting record"; else fail "a takeover removes its session's tasks waiting record (rc=$rc: $out: $(tr '\n' ' ' < "$wsclw/waiting/s3" 2>/dev/null))"; fi
printf 'Task 2: merged 1234567 into main (from 1234567)\n' >> "$wsclw/progress.md"
run_state "$clw" wait docs/plan.md --session s4 --kind gate --note "BLOCKED on round 3" >/dev/null 2>&1
out=$(run_state "$clw" claim docs/plan.md 2 --session s4 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=2 takeover=1 branch=none merged=1" ] && [ ! -e "$wsclw/waiting/s4" ] && [ "$(sed -n 's/^kind=//p' "$wsclw/waiting/s1" 2>/dev/null)" = merge ]; then pass "a takeover of a merged task removes its session's gate waiting record and leaves the old holder's merge record"; else fail "a takeover of a merged task removes its session's waiting record (rc=$rc: $out: $(ls -A "$wsclw/waiting" 2>/dev/null | tr '\n' ' '))"; fi
# The owner's retry is a successful claim too: a first attempt that published the claim and then stopped (the crash seam after the rename) leaves the session's waiting record, and the retry that answers held own=1 removes it.
mkreg clr; clr=$MR_REPO; wsclr=$MR_WS
run_state "$clr" wait docs/plan.md --session s1 --kind tasks --note "held: 2@s2" >/dev/null 2>&1
( cd "$clr" && HYPERPOWERS_TEST_CRASH_AT=claim-after-rename bash "$SDD_STATE" claim docs/plan.md 2 --session s1 >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ -f "$wsclr/claims/task-2/owner" ] && [ "$(sed -n 's/^kind=//p' "$wsclr/waiting/s1" 2>/dev/null)" = tasks ]; then pass "a claim stopped after its rename leaves its session's waiting record"; else fail "a claim stopped after its rename leaves its session's waiting record (rc=$rc)"; fi
out=$(run_state "$clr" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=held task=2 owner=s1 own=1" ] && [ ! -e "$wsclr/waiting/s1" ]; then pass "the owner's retry removes its session's tasks waiting record"; else fail "the owner's retry removes its session's tasks waiting record (rc=$rc: $out: $(tr '\n' ' ' < "$wsclr/waiting/s1" 2>/dev/null))"; fi
# A takeover stopped after its owner rename (the crash seam) leaves its session's tasks waiting record, and the retry, which answers held own=1, removes it.
mkreg clt; clt=$MR_REPO; wsclt=$MR_WS
run_state "$clt" claim docs/plan.md 2 --session s-a >/dev/null 2>&1
run_state "$clt" wait docs/plan.md --session s-b --kind tasks --note "held: 2@s-a" >/dev/null 2>&1
rm -f "$TEST_ROOT/clt.seam"
( cd "$clt" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/clt.seam" HYPERPOWERS_TEST_CRASH_AT=claim-takeover-after-rename bash "$SDD_STATE" claim docs/plan.md 2 --session s-b --takeover >/dev/null 2>&1 ); rc=$?
if [ -f "$TEST_ROOT/clt.seam" ] && [ "$rc" -eq 99 ] && [ "$(sed -n 's/^session=//p' "$wsclt/claims/task-2/owner")" = s-b ] && [ "$(sed -n 's/^kind=//p' "$wsclt/waiting/s-b" 2>/dev/null)" = tasks ]; then pass "a takeover stopped after its owner rename leaves its session's waiting record"; else fail "a takeover stopped after its owner rename leaves its session's waiting record (rc=$rc)"; fi
out=$(run_state "$clt" claim docs/plan.md 2 --session s-b 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% branch=*}" = "status=held task=2 owner=s-b own=1" ] && [ ! -e "$wsclt/waiting/s-b" ]; then pass "the retry after a stopped takeover answers held own=1 and removes the record"; else fail "the retry after a stopped takeover answers held own=1 and removes the record (rc=$rc: $out)"; fi
# The branch line goes through hp_ledger_append like every machine-written line: a fragment at the ledger's tail, here one carrying the very text the claim owes, is ended with its marker and kept in fragments.log, and cannot pass for the record.
mkreg clf; clf=$MR_REPO; wsclf=$MR_WS; tabclf=$(printf '\t')
refclf="main.$(basename "$wsclf" | sed 's/.*-//').task-1"; fromclf=$(git -C "$clf" rev-parse main | cut -c1-7)
printf 'Task 1: branch %s from %s' "$refclf" "$fromclf" >> "$wsclf/progress.md"
out=$(run_state "$clf" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=claimed task=1 branch=$refclf from=$fromclf" ] && [ "$(tail -c 1 "$wsclf/progress.md" | od -An -c | tr -d ' ')" = '\n' ] && [ "$(tail -n 1 "$wsclf/progress.md")" = "Task 1: branch $refclf from $fromclf" ] && grep -qxF "Task 1: branch $refclf from $fromclf${tabclf}#fragment" "$wsclf/progress.md" && grep -q " Task 1: branch $refclf from $fromclf\$" "$wsclf/fragments.log"; then pass "a claim lands its branch line as a record after a fragment carrying the same text and keeps the fragment"; else fail "a claim lands its branch line after a fragment carrying the same text (rc=$rc: $out: $(tail -n 2 "$wsclf/progress.md" | tr '\n\t' '|>'))"; fi
out=$(HYPERPOWERS_TEST_FAIL_APPEND=1 run_state "$clf" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "a claim whose branch line is cut short reports status=error"; else fail "a claim whose branch line is cut short reports status=error (rc=$rc: $out)"; fi
out=$(run_state "$clf" claim docs/plan.md 2 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=held task=2 owner=s1 own=1 branch=${refclf%-1}-2 from=$fromclf" ] && [ "$(tail -n 1 "$wsclf/progress.md")" = "Task 2: branch ${refclf%-1}-2 from $fromclf" ] && [ "$(tail -c 1 "$wsclf/progress.md" | od -An -c | tr -d ' ')" = '\n' ]; then pass "the owner's retry after a cut-short branch line lands the line as a record"; else fail "the owner's retry after a cut-short branch line lands the line (rc=$rc: $out: $(tail -n 2 "$wsclf/progress.md" | tr '\n\t' '|>'))"; fi


state_suite_status
