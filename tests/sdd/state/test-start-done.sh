#!/usr/bin/env bash
# SDD state: start, done and status, the controller's task records.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "start, done and status: the task records"
# Task 2 waits on Task 1; Task 3 is independent and has no tier line.
PLAN3='# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** high\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** none\n'
# The same three tasks as a chain, for status: Task 3 waits on Task 2.
CHAIN='# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** high\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** Task 2\n'
# fixture <name> <plan text>: a repository holding docs/plan.md and docs/spec.md, committed. Sets FX.
fixture() {
  FX="$TEST_ROOT/$1"; make_repo "$FX"; mkdir -p "$FX/docs"; : > "$FX/docs/spec.md"
  # shellcheck disable=SC2059
  printf "$2" > "$FX/docs/plan.md"; git -C "$FX" add docs; git -C "$FX" commit -qm plan
}
lines() { wc -l < "$1" | tr -d ' '; }
count() { grep -c "$2" "$1"; }

# 1. sdd-dir writes the identity line into a new ledger, and nothing else:
# the ledger is that one line, and no temporary file is left beside it.
fixture sd "$PLAN3"; r=$FX
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"
if [ "$(cat "$L" 2>/dev/null)" = "# SDD ledger — plan: docs/plan.md" ] && [ "$(lines "$L")" = 1 ] && [ -z "$(find "$ws" -mindepth 1 -maxdepth 1 -name 'progress.md?*')" ]; then pass "sdd-dir opens a new ledger with exactly its identity line"; else fail "identity line ($(cat "$L" 2>/dev/null) | $(find "$ws" -mindepth 1 -maxdepth 1))"; fi

# 2. The first start records the plan line and the start line.
head1=$(git -C "$r" rev-parse HEAD); root7=$(git -C "$r" rev-list --max-parents=0 HEAD | cut -c1-7)
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$head1" ] && [ "$(count "$L" '^plan: integration ')" = 1 ] \
  && grep -qxF "plan: integration main code-root $root7 plan-ref main plan-root $root7 spec docs/spec.md" "$L" \
  && [ "$(grep -cxF "Task 1: start base=$head1 tier=standard brief=$ws/task-1-brief.md" "$L")" = 1 ]; then
  pass "start records the plan line once and the task's base, tier and brief"
else fail "first start (rc=$rc: $out)"; cat "$L"; fi

# 3. A second start resumes and appends nothing.
n=$(lines "$L")
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$head1 resumed=1" ] && [ "$(lines "$L")" = "$n" ]; then pass "a started task resumes with its recorded base"; else fail "resume (rc=$rc: $out)"; fi

# 4. A task whose predecessor is not done is blocked.
out=$(run_state "$r" start docs/plan.md 2 2>/dev/null); rc=$?
if [ "$rc" -eq 7 ] && [ "$out" = "status=blocked waiting=1" ] && [ "$(lines "$L")" = "$n" ]; then pass "start refuses a task whose predecessor is not done"; else fail "blocked (rc=$rc: $out)"; fi

# 5. No tier line records tier=none.
out=$(run_state "$r" start docs/plan.md 3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -qxF "Task 3: start base=$head1 tier=none brief=$ws/task-3-brief.md" "$L"; then pass "a task without a tier line records tier=none"; else fail "tier none (rc=$rc: $out)"; fi

# 6. done appends the completion line once.
out=$(run_state "$r" "done" docs/plan.md 1 --commits aaaaaaa..bbbbbbb 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=1" ] && [ "$(grep -cxF 'Task 1: complete (commits aaaaaaa..bbbbbbb)' "$L")" = 1 ]; then pass "done appends the completion line"; else fail "done (rc=$rc: $out)"; fi
n=$(lines "$L")
out=$(run_state "$r" "done" docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=done task=1 already=1" ] && [ "$(lines "$L")" = "$n" ]; then pass "a second done appends nothing"; else fail "done again (rc=$rc: $out)"; fi

# 7. done on a task never started.
out=$(run_state "$r" "done" docs/plan.md 2 2>/dev/null); rc=$?
if [ "$rc" -eq 4 ] && [ "$out" = "status=not-started task=2" ] && [ "$(lines "$L")" = "$n" ]; then pass "done refuses a task that was never started"; else fail "not started (rc=$rc: $out)"; fi

# 8. Without --commits the range runs from the recorded base to HEAD.
git -C "$r" commit -q --allow-empty -m work; head2=$(git -C "$r" rev-parse HEAD)
out=$(run_state "$r" "done" docs/plan.md 3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -qxF "Task 3: complete (commits ${head1:0:7}..${head2:0:7})" "$L"; then pass "done defaults the range to the recorded base and HEAD"; else fail "default range (rc=$rc: $out)"; fi

# 9. start on a done task.
n=$(lines "$L")
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=already-done task=1" ] && [ "$(lines "$L")" = "$n" ]; then pass "start reports a done task and appends nothing"; else fail "already done (rc=$rc: $out)"; fi

# 12. A session id with a space is refused, by the session check rather than
# by usage (an unknown subcommand exits 2 too), and nothing is appended.
cp "$L" "$TEST_ROOT/sd-before"
err=$(run_state "$r" start docs/plan.md 1 --session 'a b' 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${err#*--session must be a single token}" != "$err" ] && cmp -s "$L" "$TEST_ROOT/sd-before"; then pass "start refuses a session id with a space"; else fail "session id (rc=$rc: $err)"; fi

# 10. status: done, started, next, final and each started task's newest record.
fixture st "$CHAIN"; r=$FX; ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"
hs=$(git -C "$r" rev-parse HEAD)
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 1 --commits aaaaaaa..bbbbbbb >/dev/null 2>&1
run_state "$r" start docs/plan.md 2 >/dev/null 2>&1; printf 'Task 2: review blocking r1 x\n' >> "$L"
out=$(run_state "$r" status docs/plan.md 2>/dev/null); rc=$?
want=$(printf 'status=ok done=1 started=2 next=2 final=open\ntask 2: base=%s tier=high newest=review' "$hs")
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then pass "status lists done, started, next and the newest record"; else fail "status open (rc=$rc: $out)"; fi
printf 'Task 2: fix round 1\n' >> "$L"; a=$(run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p)
printf 'Task 2: codex gate round 1\n' >> "$L"; b=$(run_state "$r" status docs/plan.md 2>/dev/null | sed -n 2p)
if [ "${a##* }" = newest=fix-round ] && [ "${b##* }" = newest=codex-gate ]; then pass "a fix round and a codex gate round name their kinds"; else fail "newest kinds ($a | $b)"; fi
run_state "$r" "done" docs/plan.md 2 >/dev/null 2>&1; run_state "$r" start docs/plan.md 3 >/dev/null 2>&1; run_state "$r" "done" docs/plan.md 3 >/dev/null 2>&1
out=$(run_state "$r" status docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=ok done=1,2,3 started=none next=none final=ready" ]; then pass "status reads final=ready once every task is done"; else fail "status ready (rc=$rc: $out)"; fi

# 11. Two starts at once: one records, the other resumes.
fixture cc "$PLAN3"; r=$FX; ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"; hc=$(git -C "$r" rev-parse HEAD)
run_state "$r" start docs/plan.md 1 > "$TEST_ROOT/cc1" 2>/dev/null &
run_state "$r" start docs/plan.md 1 > "$TEST_ROOT/cc2" 2>/dev/null &
wait
got=$(cat "$TEST_ROOT/cc1" "$TEST_ROOT/cc2" | LC_ALL=C sort)
want=$(printf 'status=started task=1 base=%s\nstatus=started task=1 base=%s resumed=1' "$hc" "$hc")
if [ "$got" = "$want" ] && [ "$(count "$L" '^Task 1: start ')" = 1 ] && [ "$(count "$L" '^plan: ')" = 1 ]; then pass "two concurrent starts record the task once"; else fail "concurrent starts ($got)"; cat "$L"; fi

# 13. Split repositories: the plan in P, the code in C, run from C.
fixture sp "$PLAN3"; P=$FX
# Amending the one commit gives each repository a root of its own.
C="$TEST_ROOT/spc"; make_repo "$C"; git -C "$C" commit -q --amend --allow-empty -m code
T="$TEST_ROOT/spt"; make_repo "$T"; git -C "$T" commit -q --amend --allow-empty -m third
ws=$(run_sdd_dir "$C" "$P/docs/plan.md" 2>/dev/null); L="$ws/progress.md"
hc=$(git -C "$C" rev-parse HEAD); c7=$(git -C "$C" rev-list --max-parents=0 HEAD | cut -c1-7); p7=$(git -C "$P" rev-list --max-parents=0 HEAD | cut -c1-7)
out=$(run_state "$C" start "$P/docs/plan.md" 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$hc" ] \
  && grep -qxF "plan: integration main code-root $c7 plan-ref main plan-root $p7 spec docs/spec.md" "$L"; then
  pass "start from the code repository records its root and its HEAD"
else fail "split start (rc=$rc: $out)"; cat "$L"; fi
o1=$(run_state "$C" "done" "$P/docs/plan.md" 1 2>/dev/null); r1=$?
o2=$(run_state "$C" status "$P/docs/plan.md" 2>/dev/null); r2=$?
o3=$(run_state "$C" next "$P/docs/plan.md" --session s1 2>/dev/null); r3=$?
if [ "$r1$r2$r3" = 000 ] && [ "$o1" = "status=done task=1" ] && [ "${o2%%$'\n'*}" = "status=ok done=1 started=none next=2,3 final=open" ] && [ "${o3%% *}" = status=next ]; then
  pass "done, status and next run from the code repository"
else fail "split done/status/next ($r1 $o1 | $r2 $o2 | $r3 $o3)"; fi
cp "$L" "$TEST_ROOT/sp-before"
out=$(run_state "$C" start "$P/docs/plan.md" 2 --code-repo "$T" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=$c7" ] && cmp -s "$L" "$TEST_ROOT/sp-before"; then pass "start refuses a third repository and leaves the ledger as it was"; else fail "split wrong-repo (rc=$rc: $out)"; fi

# 14. status refuses a plan with no task headings: a plan whose headings were
# not read is never a finished one.
fixture nt '# P\n\n**Spec:** docs/spec.md\n\n## Phase 1: do it\n\nSome text.\n'; r=$FX
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); b7=$(git -C "$r" rev-parse HEAD:docs/plan.md | cut -c1-7)
out=$(run_state "$r" status docs/plan.md 2>"$TEST_ROOT/nt-err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=invalid plan=$b7" ] && grep -q 'no task headings' "$TEST_ROOT/nt-err"; then pass "status refuses a plan with no task headings"; else fail "no task headings (rc=$rc: $out | $(cat "$TEST_ROOT/nt-err"))"; fi

# 15. The tier is read outside fenced blocks by the plan parser's rule: a
# fence closes only on a run of its own character at least as long, so a
# shorter run or the other character inside a block leaves it open.
fixture f4 '# P\n\n**Spec:** docs/spec.md\n\n````\n```\n````\n\n### Task 1: A\n\n**Risk tier:** high\n\n**Depends on:** none\n'; r=$FX
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); a=$(run_state "$r" start docs/plan.md 1 2>/dev/null; grep -c 'tier=high' "$ws/progress.md")
fixture ft '# P\n\n**Spec:** docs/spec.md\n\n```\n~~~\n```\n\n### Task 1: A\n\n**Risk tier:** high\n\n**Depends on:** none\n'; r=$FX
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); b=$(run_state "$r" start docs/plan.md 1 2>/dev/null; grep -c 'tier=high' "$ws/progress.md")
if [ "${a##*$'\n'}" = 1 ] && [ "${b##*$'\n'}" = 1 ]; then pass "a fence holding a shorter run or the other character hides no tier"; else fail "fenced tier ($a | $b)"; fi

# 16. A ledger that does not open with its identity line, an empty one or one
# whose first write was cut short, is refused rather than trusted, and is left
# as it was.
for case in empty truncated; do
  fixture "ri-$case" "$PLAN3"; r=$FX
  wsr=$(ws_path "$r" "$r/docs/plan.md"); mkdir -p "$wsr"
  if [ "$case" = empty ]; then : > "$wsr/progress.md"; else printf '# SDD led' > "$wsr/progress.md"; fi
  cp "$wsr/progress.md" "$TEST_ROOT/ri-before"
  out=$(run_sdd_dir "$r" docs/plan.md 2>"$TEST_ROOT/ri-err"); rc=$?
  if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'does not open with its identity line' "$TEST_ROOT/ri-err" && cmp -s "$wsr/progress.md" "$TEST_ROOT/ri-before"; then
    pass "sdd-dir refuses a ledger left $case and leaves it as it was"
  else fail "$case ledger (rc=$rc: $out | $(cat "$TEST_ROOT/ri-err"))"; fi
done

# 17. The plan's first start records the current branch as plan-ref, so it
# refuses a plan that branch does not hold as start read it: a plan never
# committed, or a branch that moved to another version of it after start
# parsed it (the deps-after-resolve seam moves it). Every later command reads
# the plan from plan-ref, so either would leave a start no command can follow.
r="$TEST_ROOT/uc"; make_repo "$r"; mkdir -p "$r/docs"; : > "$r/docs/spec.md"
# shellcheck disable=SC2059
printf "$PLAN3" > "$r/docs/plan.md"
ws=$(run_sdd_dir "$r" docs/plan.md 2>/dev/null); L="$ws/progress.md"; cp "$L" "$TEST_ROOT/uc-before"
out=$(run_state "$r" start docs/plan.md 1 2>"$TEST_ROOT/uc-err"); rc=$?
if [ "$rc" -eq 8 ] && [ "$out" = "status=plan-not-committed file=docs/plan.md" ] && grep -q 'commit the plan on main' "$TEST_ROOT/uc-err" && cmp -s "$L" "$TEST_ROOT/uc-before"; then
  pass "start refuses a plan its plan-ref does not hold and leaves the ledger as it was"
else fail "uncommitted plan (rc=$rc: $out | $(cat "$TEST_ROOT/uc-err"))"; cat "$L"; fi
git -C "$r" add docs; git -C "$r" commit -qm plan; old=$(git -C "$r" rev-parse HEAD)
# shellcheck disable=SC2059
printf "$CHAIN" > "$r/docs/plan.md"; git -C "$r" commit -qam chain
out=$(cd "$r" && HYPERPOWERS_TEST_WRITER_AT="deps-after-resolve:$old" bash "$SDD_STATE" start docs/plan.md 1 2>"$TEST_ROOT/uc-err"); rc=$?
if [ "$rc" -eq 8 ] && [ "$out" = "status=plan-not-committed file=docs/plan.md" ] && cmp -s "$L" "$TEST_ROOT/uc-before"; then
  pass "start refuses a plan-ref that moved after start read the plan"
else fail "moved plan-ref (rc=$rc: $out | $(cat "$TEST_ROOT/uc-err"))"; cat "$L"; fi
# A committed plan with an uncommitted edit is read from the branch, the
# version later commands read, so start records it and status follows.
git -C "$r" reset -q --hard "$old"
sed 's/^\*\*Risk tier:\*\* standard/**Risk tier:** high/' "$r/docs/plan.md" > "$TEST_ROOT/uc-edit"; cp "$TEST_ROOT/uc-edit" "$r/docs/plan.md"
hu=$(git -C "$r" rev-parse HEAD)
out=$(run_state "$r" start docs/plan.md 1 2>/dev/null); rc=$?
o2=$(run_state "$r" status docs/plan.md 2>/dev/null); r2=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$hu" ] && grep -qxF "Task 1: start base=$hu tier=standard brief=$ws/task-1-brief.md" "$L" && [ "$r2" -eq 0 ] && [ "${o2%%$'\n'*}" = "status=ok done=none started=1 next=1,3 final=open" ]; then
  pass "start reads a committed plan with an uncommitted edit from its branch"
else fail "uncommitted edit (rc=$rc: $out | $r2 $o2)"; cat "$L"; fi

state_suite_status
