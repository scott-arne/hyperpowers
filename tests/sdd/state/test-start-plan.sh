#!/usr/bin/env bash
# SDD state: start and status across split repositories, and how the plan and the ledger are read.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "start and status: split repositories, the plan and the ledger"
# 13. Split repositories: the plan in P, the code in C, run from C.
fixture sp "$PLAN3"; P=$FX
# Amending the one commit gives each repository a root of its own.
C="$TEST_ROOT/spc"; make_repo "$C"; git -C "$C" commit -q --amend --allow-empty -m code
T="$TEST_ROOT/spt"; make_repo "$T"; git -C "$T" commit -q --amend --allow-empty -m third
ws=$(run_sdd_dir "$C" "$P/docs/plan.md" 2>/dev/null); L="$ws/progress.md"
hc=$(git -C "$C" rev-parse HEAD); c7=$(git -C "$C" rev-list --max-parents=0 HEAD | cut -c1-7); p7=$(git -C "$P" rev-list --max-parents=0 HEAD | cut -c1-7)
out=$(run_state "$C" start "$P/docs/plan.md" 1 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$hc"$'\n'"$(todo_line 1 'in progress')" ] \
  && grep -qxF "plan: integration main code-root $c7 plan-ref main plan-root $p7 spec docs/spec.md" "$L"; then
  pass "start from the code repository records its root and its HEAD"
else fail "split start (rc=$rc: $out)"; cat "$L"; fi
o1=$(run_state "$C" "done" "$P/docs/plan.md" 1 2>/dev/null); r1=$?
o2=$(run_state "$C" status "$P/docs/plan.md" 2>/dev/null); r2=$?
o3=$(run_state "$C" next "$P/docs/plan.md" --session s1 2>/dev/null); r3=$?
if [ "$r1$r2$r3" = 000 ] && [ "$o1" = "status=done task=1"$'\n'"$(todo_line 1 complete)" ] && [ "${o2%%$'\n'*}" = "status=ok done=1 started=none next=2,3 final=open" ] && [ "${o3%% *}" = status=next ]; then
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
if [ "$rc" -eq 0 ] && [ "$out" = "status=started task=1 base=$hu"$'\n'"$(todo_line 1 'in progress')" ] && grep -qxF "Task 1: start base=$hu tier=standard brief=$ws/task-1-brief.md" "$L" && [ "$r2" -eq 0 ] && [ "${o2%%$'\n'*}" = "status=ok done=none started=1 next=1,3 final=open" ]; then
  pass "start reads a committed plan with an uncommitted edit from its branch"
else fail "uncommitted edit (rc=$rc: $out | $r2 $o2)"; cat "$L"; fi

state_suite_status
