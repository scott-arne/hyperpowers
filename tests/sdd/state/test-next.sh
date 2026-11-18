#!/usr/bin/env bash
# SDD state branch: next, the claimable frontier.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "next: the claimable frontier"
make_pair nx; nx_a=$PAIR_A
mkdir -p "$nx_a/docs"; : > "$nx_a/docs/spec.md"
cat > "$nx_a/docs/plan.md" <<'PLAN'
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

**Depends on:** Task 3

### Task 5: E

**Risk tier:** standard

**Depends on:** Task 2, Task 4
PLAN
git -C "$nx_a" add docs; git -C "$nx_a" commit -qm plan; git -C "$nx_a" push -q origin main 2>/dev/null; git -C "$nx_a" switch -q -c feat
run_state "$nx_a" sync docs/plan.md >/dev/null 2>&1; wsnx=$(run_sdd_dir "$nx_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsnx/progress.md"
run_state "$nx_a" register docs/plan.md --session s1 --integration feat >/dev/null
make_repo "$TEST_ROOT/foreign-nx"
out=$(run_state "$nx_a" next docs/plan.md --session s1 --code-repo "$TEST_ROOT/foreign-nx" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "next refuses a foreign --code-repo"; else fail "next wrong-repo (rc=$rc: $out)"; fi
out=$(cd "$TEST_ROOT/foreign-nx" && bash "$SDD_STATE" next "$nx_a/docs/plan.md" --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "next run from a foreign repository without --code-repo is wrong-repo"; else fail "next foreign cwd (rc=$rc: $out)"; fi
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=1,3 own-blocked=none" ]; then pass "the frontier is the tasks with no incomplete predecessor, in plan order"; else fail "frontier (rc=$rc: $out)"; fi
run_state "$nx_a" claim docs/plan.md 1 --session s1 >/dev/null; run_state "$nx_a" claim docs/plan.md 3 --session s2 >/dev/null
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=1 own-blocked=none" ]; then pass "this session's own claim is listed first and a held task is not listed"; else fail "own first (rc=$rc: $out)"; fi
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=2 own-blocked=none" ]; then pass "a completed predecessor opens its dependent"; else fail "dependent opens (rc=$rc: $out)"; fi
run_state "$nx_a" claim docs/plan.md 2 --session s2 >/dev/null
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=held held=2@s2,3@s2 waiting=4,5" ]; then pass "every open task held or waiting on a held one reads held with holders"; else fail "none held (rc=$rc: $out)"; fi
printf 'session s1: tasks 5\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=blocked waiting=5 excluded=2,3,4 held=2@s2,3@s2" ]; then pass "an assigned list narrows the frontier: a predecessor outside the list is an exclusion, and the holders are still named"; else fail "assigned blocked (rc=$rc: $out)"; fi
sed -i '' '/^session s1: tasks 5$/d' "$wsnx/progress.md" 2>/dev/null || sed -i '/^session s1: tasks 5$/d' "$wsnx/progress.md"
printf 'session s1: tasks 4\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=blocked waiting=4 excluded=2,3,5 held=2@s2,3@s2" ]; then pass "an allowed task whose held predecessor is outside the list waits on the exclusion"; else fail "allowed waiting-on-excluded (rc=$rc: $out)"; fi
printf 'Task 3: complete (commits 3333333..4444444, review clean)\nTask 2: complete (commits 5555555..6666666, review clean)\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=4 own-blocked=none" ]; then pass "the assigned task becomes claimable when its predecessor completes"; else fail "assigned claimable (rc=$rc: $out)"; fi
printf 'Task 4: complete (commits 7777777..8888888, review clean)\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=assigned-complete remaining=5" ]; then pass "a finished assigned list reports the remaining tasks"; else fail "assigned-complete (rc=$rc: $out)"; fi
sed -i '' '/^session s1: tasks 4$/d' "$wsnx/progress.md" 2>/dev/null || sed -i '/^session s1: tasks 4$/d' "$wsnx/progress.md"
printf 'session s2: tasks 1,2,3\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=assigned-complete remaining=5" ]; then pass "an excluded open task with complete predecessors is still excluded"; else fail "excluded (rc=$rc: $out)"; fi
# own-blocked: an edge amended onto a claimed task; Task 7 behind it is a descendant of an own-blocked task and is neither offered nor named.
run_state "$nx_a" claim docs/plan.md 5 --session s1 >/dev/null
sed -i '' 's/^\*\*Depends on:\*\* Task 2, Task 4$/**Depends on:** Task 2, Task 4, Task 6/' "$nx_a/docs/plan.md" 2>/dev/null || sed -i 's/^\*\*Depends on:\*\* Task 2, Task 4$/**Depends on:** Task 2, Task 4, Task 6/' "$nx_a/docs/plan.md"
printf '\n### Task 6: F\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 7: G\n\n**Risk tier:** standard\n\n**Depends on:** Task 5\n' >> "$nx_a/docs/plan.md"
git -C "$nx_a" add docs; git -C "$nx_a" commit -qm amend
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=6 own-blocked=5" ]; then pass "a claimable task is offered, the own-blocked task is named, and its descendant is neither"; else fail "own-blocked with frontier (rc=$rc: $out)"; fi
run_state "$nx_a" claim docs/plan.md 6 --session s2 >/dev/null
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=own-blocked task=5 waiting=6@s2" ]; then pass "an own claim whose new predecessor is held reads own-blocked"; else fail "own-blocked (rc=$rc: $out)"; fi
printf 'Task 6: complete (commits 9999999..aaaaaaa, review clean)\nTask 5: complete (commits bbbbbbb..ccccccc, review clean)\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=7 own-blocked=none" ]; then pass "the descendant opens once the own-blocked task completes"; else fail "descendant opens (rc=$rc: $out)"; fi
printf 'Task 7: complete (commits ddddddd..eeeeeee, review clean)\n' >> "$wsnx/progress.md"
out=$(run_state "$nx_a" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=complete" ]; then pass "every task complete reads complete"; else fail "complete (rc=$rc: $out)"; fi
# A plan line whose ref does not carry the plan file is an error, never a read of the worktree copy.
printf '# U\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$nx_a/docs/unc.md"
wsunc=$(run_sdd_dir "$nx_a" docs/unc.md 2>/dev/null); printf '# SDD ledger — plan: docs/unc.md\n' > "$wsunc/progress.md"
run_state "$nx_a" register docs/unc.md --session s9 --integration feat >/dev/null
err=$(run_state "$nx_a" next docs/unc.md --session s9 2>&1 >"$TEST_ROOT/nx.unc"); rc=$?
if [ "$rc" -eq 2 ] && [ "$(cat "$TEST_ROOT/nx.unc")" = "status=error" ] && printf '%s' "$err" | grep -q 'does not carry docs/unc.md'; then pass "a registered plan its ref does not carry is an error, not a worktree read"; else fail "uncommitted registered plan (rc=$rc: $(cat "$TEST_ROOT/nx.unc"): $err)"; fi
rm -f "$nx_a/docs/unc.md"; rm -rf "$wsunc"
# A heading that carries shell text is a parse error, and nothing runs it.
nx_mark="$TEST_ROOT/nx.pwned"
mkplan nxi "$(printf '# P\n\n### Task 1: A\n\n### Task 2:x$(touch %s)\n' "$nx_mark")"
err=$(run_state "$TEST_ROOT/nxi" next docs/plan.md --session s1 2>&1 >"$TEST_ROOT/nx.inj"); rc=$?
if [ "$rc" -eq 2 ] && [ "$(sed 's/ plan=.*//' "$TEST_ROOT/nx.inj")" = "status=invalid" ] && [ ! -e "$nx_mark" ] && printf '%s' "$err" | grep -q 'malformed task heading'; then pass "a task heading carrying shell text is invalid and runs nothing"; else fail "heading injection (rc=$rc: $(cat "$TEST_ROOT/nx.inj"): $err; marker=$([ -e "$nx_mark" ] && echo made || echo none))"; fi
# Own claims lead in heading order, then the rest in heading order.
mkplan nxo $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** none\n'
nxo_ws=$MP_WS
run_state "$TEST_ROOT/nxo" claim docs/plan.md 1 --session s1 >/dev/null; run_state "$TEST_ROOT/nxo" claim docs/plan.md 3 --session s1 >/dev/null
out=$(run_state "$TEST_ROOT/nxo" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=1,3,2 own-blocked=none" ]; then pass "own claims lead in heading order, then the unclaimed tasks"; else fail "own claims order (rc=$rc: $out)"; fi
# A session id is matched as text: s.1 does not read sx1's assignment.
printf 'session sx1: tasks 1\n' >> "$nxo_ws/progress.md"
out=$(run_state "$TEST_ROOT/nxo" next docs/plan.md --session s.1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=2 own-blocked=none" ]; then pass "a session id with a regex metacharacter does not pick up another session's assignment"; else fail "sid metacharacter (rc=$rc: $out)"; fi
# A plan with no task headings has nothing to claim.
mkplan nxe $'# P\n'
out=$(run_state "$TEST_ROOT/nxe" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=complete" ]; then pass "a plan with no task headings reads complete"; else fail "empty graph (rc=$rc: $out)"; fi
# Held outranks excluded among an allowed task's predecessors.
mkplan nxp $'# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** Task 1, Task 2\n'
nxp_ws=$MP_WS
run_state "$TEST_ROOT/nxp" claim docs/plan.md 2 --session s2 >/dev/null
printf 'session s1: tasks 2,3\n' >> "$nxp_ws/progress.md"
out=$(run_state "$TEST_ROOT/nxp" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none reason=held held=2@s2 waiting=3" ]; then pass "a task waiting on both a held and an excluded predecessor reads held"; else fail "held over excluded (rc=$rc: $out)"; fi
# An unreadable ledger is an error, never "not complete".
chmod a-r "$nxp_ws/progress.md"
out=$(run_state "$TEST_ROOT/nxp" next docs/plan.md --session s1 2>/dev/null); rc=$?
chmod u+r "$nxp_ws/progress.md"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "an unreadable ledger is status=error"; else fail "unreadable ledger (rc=$rc: $out)"; fi
# next recovers an interrupted sync under the lock before it classifies: a stale ledger must not offer a task the newer assignment line excludes.
make_pair nr; nr_a=$PAIR_A; nr_b=$PAIR_B
mkdir -p "$nr_a/docs"; : > "$nr_a/docs/spec.md"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$nr_a/docs/plan.md"
git -C "$nr_a" add docs; git -C "$nr_a" commit -qm plan; git -C "$nr_a" push -q origin main 2>/dev/null
run_state "$nr_a" sync docs/plan.md >/dev/null 2>&1; git -C "$nr_a" push -q origin hyperpowers/state 2>/dev/null; git -C "$nr_b" pull -q origin main 2>/dev/null; run_state "$nr_b" sync docs/plan.md >/dev/null 2>&1
wsnr=$(run_sdd_dir "$nr_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsnr/progress.md"
run_state "$nr_a" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$nr_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$nr_a" push -q origin hyperpowers/state 2>/dev/null
run_state "$nr_b" sync docs/plan.md >/dev/null 2>&1
printf 'session s1: tasks 2\n' >> "$wsnr/progress.md"
run_state "$nr_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$nr_a" push -q origin hyperpowers/state 2>/dev/null
( cd "$nr_b" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
out=$(run_state "$nr_b" next docs/plan.md --session s1 2>/dev/null); rcn=$?
if [ "$rc" -eq 99 ] && [ "$rcn" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=2 own-blocked=none" ]; then pass "next recovers an interrupted sync and offers only what the recovered assignment allows"; else fail "next after crashed sync (rc=$rc/$rcn: $out)"; fi
# A crashed sync that was introducing the workspace leaves no ledger yet; next still recovers it and reports the frontier.
make_pair nw; nw_a=$PAIR_A; nw_b=$PAIR_B
mkdir -p "$nw_a/docs"; : > "$nw_a/docs/spec.md"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$nw_a/docs/plan.md"
git -C "$nw_a" add docs; git -C "$nw_a" commit -qm plan; git -C "$nw_a" push -q origin main 2>/dev/null
run_state "$nw_a" sync docs/plan.md >/dev/null 2>&1; git -C "$nw_a" push -q origin hyperpowers/state 2>/dev/null; git -C "$nw_b" pull -q origin main 2>/dev/null; run_state "$nw_b" sync docs/plan.md >/dev/null 2>&1
wsnw=$(run_sdd_dir "$nw_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsnw/progress.md"
run_state "$nw_a" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$nw_a" snapshot docs/plan.md >/dev/null 2>&1; git -C "$nw_a" push -q origin hyperpowers/state 2>/dev/null
( cd "$nw_b" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
wsnw_b=$(run_sdd_dir "$nw_b" docs/plan.md 2>/dev/null)
nw_absent=0; [ ! -e "$wsnw_b/progress.md" ] && nw_absent=1
out=$(run_state "$nw_b" next docs/plan.md --session s1 2>/dev/null); rcn=$?
if [ "$rc" -eq 99 ] && [ "$nw_absent" -eq 1 ] && [ "$rcn" -eq 0 ] && [ "${out%% plan=*}" = "status=next tasks=1 own-blocked=none" ] && [ ! -e "$(dirname "$(dirname "$wsnw_b")")/.sync-applying" ]; then pass "next recovers a crashed sync that was introducing the workspace and reports the frontier"; else fail "next after crashed first sync (rc=$rc/$rcn absent=$nw_absent: $out)"; fi
# A claim directory whose owner is unreadable or has no session is an error, not an unclaimed task.
mkplan nxk $'# P\n\n### Task 1: A\n\n**Depends on:** none\n'
nxk_ws=$MP_WS
mkdir -p "$nxk_ws/claims/task-1"; printf 'session=s2\n' > "$nxk_ws/claims/task-1/owner"; chmod 000 "$nxk_ws/claims/task-1/owner"
out=$(run_state "$TEST_ROOT/nxk" next docs/plan.md --session s1 2>/dev/null); rc=$?
chmod 600 "$nxk_ws/claims/task-1/owner"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "a claim whose owner file is unreadable is status=error"; else fail "unreadable owner (rc=$rc: $out)"; fi
printf 'host=h\n' > "$nxk_ws/claims/task-1/owner"
out=$(run_state "$TEST_ROOT/nxk" next docs/plan.md --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "a claim whose owner file has no session is status=error"; else fail "ownerless claim (rc=$rc: $out)"; fi
# The code-repository errors still print one status line.
mkdir -p "$TEST_ROOT/nogit"
out=$(cd "$TEST_ROOT/nogit" && bash "$SDD_STATE" next "$nx_a/docs/plan.md" --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "next outside any repository prints status=error"; else fail "nogit cwd (rc=$rc: $out)"; fi
out=$(run_state "$nx_a" next docs/plan.md --session s1 --code-repo "$TEST_ROOT/does-not-exist" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ]; then pass "next with a missing --code-repo prints status=error"; else fail "missing code repo (rc=$rc: $out)"; fi
# A registered plan whose task headings the parser does not read is never complete: next and the final claim refuse it, and no claim or lease is taken.
nh_reg() { # <name> <plan text>: a plan repository on branch feat whose plan is registered; sets NH and NH_WS
  NH="$TEST_ROOT/$1"; make_repo "$NH"; mkdir -p "$NH/docs"; : > "$NH/docs/spec.md"; printf '%s' "$2" > "$NH/docs/plan.md"
  git -C "$NH" add docs; git -C "$NH" commit -qm plan; git -C "$NH" switch -q -c feat
  NH_WS=$(run_sdd_dir "$NH" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$NH_WS/progress.md"
  run_state "$NH" register docs/plan.md --session s1 --integration feat >/dev/null 2>&1
}
nh_refused() { # <label> <expected stderr fragment>: next and claim final both refuse, and neither a final claim nor a lease exists
  out=$(run_state "$NH" next docs/plan.md --session s1 2>"$TEST_ROOT/nh.next.err"); rc=$?
  if [ "$rc" -eq 2 ] && [ "${out%% plan=*}" = "status=invalid" ] && grep -qF "$2" "$TEST_ROOT/nh.next.err"; then pass "next refuses $1"; else fail "next on $1 (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/nh.next.err"))"; fi
  out=$(run_state "$NH" claim docs/plan.md final --session s1 2>"$TEST_ROOT/nh.final.err"); rc=$?
  if [ "$rc" -eq 2 ] && [ "${out%% plan=*}" = "status=invalid" ] && grep -qF "$2" "$TEST_ROOT/nh.final.err" && [ ! -e "$NH_WS/claims/final" ] && [ -z "$(ls "$STATE_ROOT/$(state_key "$NH")".final-* 2>/dev/null)" ]; then pass "claim final refuses $1 and takes no claim or lease"; else fail "claim final on $1 (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/nh.final.err"))"; fi
}
nh_reg nh2 $'# P\n\n**Spec:** docs/spec.md\n\n## Task 1: A\n\n**Depends on:** none\n\n## Task 2: B\n\n**Depends on:** Task 1\n'
grep -q '^plan: integration feat ' "$NH_WS/progress.md" || fail "the level-2 plan registered"
nh_refused "a registered plan with level-2 task headings" 'malformed task heading: ## Task 1: A'
nh_reg nh4 $'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\nThe first task.\n\n#### Task 5: E\n\nA task the parser would drop.\n'
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$NH_WS/progress.md"
nh_refused "a stray level-4 task heading beside complete tasks" 'malformed task heading: #### Task 5: E'
nh_reg nh0 $'# P\n\n**Spec:** docs/spec.md\n\nNo task headings here.\n'
grep -q '^plan: integration feat ' "$NH_WS/progress.md" || fail "the headingless plan registered"
nh_refused "a registered plan with no task headings" 'no task headings'


state_suite_status
