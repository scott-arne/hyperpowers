#!/usr/bin/env bash
# SDD state: merge, which integrates an approved lane's head into the
# integration branch and records it in the ledger.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "merge"

PLAN5=$'# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** none\n\n### Task 4: D\n\n**Depends on:** none\n\n### Task 5: E\n\n**Depends on:** none\n'
# merge_fixture <name>: PLAN5 with Tasks 1 and 2 started at base B on main.
# Sets r, L and B.
merge_fixture() {
  mkplan "$1" "$PLAN5"; r=$MP_REPO; L="$MP_WS/progress.md"
  B=$(git -C "$r" rev-parse HEAD)
  run_state "$r" start docs/plan.md 1 >/dev/null 2>&1
  run_state "$r" start docs/plan.md 2 >/dev/null 2>&1
}
# lane <branch> <file> <text> [<from>]: one commit on a new branch from B (or
# <from>) writing <text> to <file>; prints its sha and leaves main checked out.
lane() {
  git -C "$r" checkout -q -b "$1" "${4:-$B}"
  printf '%s\n' "$3" > "$r/$2"; git -C "$r" add "$2"; git -C "$r" commit -qm "$1"
  git -C "$r" rev-parse HEAD
  git -C "$r" checkout -q main
}
merge() { out=$(run_state "$r" merge docs/plan.md "$@" 2>"$TEST_ROOT/merge.err"); rc=$?; err=$(cat "$TEST_ROOT/merge.err"); }
main_sha() { git -C "$r" rev-parse main; }
has_line() { grep -qxF "$1" "$L"; }

# 1. With main at the base the merge fast-forwards; once main has moved it
# makes a merge commit; a second call answers already=1; and with the merged
# line gone, the head main already holds is recorded as found.
merge_fixture modes
h1=$(lane lane1 a.txt one); h2=$(lane lane2 b.txt two)
merge 1 --head "$h1"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=$h1 mode=ff" ] && [ "$(main_sha)" = "$h1" ] && has_line "Task 1: merged ${h1:0:7} into ${h1:0:7} (ff)"; then
  pass "main at the base fast-forwards to the lane head"
else fail "ff (rc=$rc out=$out err=$err)"; fi
merge 2 --head "$h2"; m=$(main_sha)
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 head=$m mode=merge" ] \
  && [ "$(git -C "$r" rev-list --parents -n 1 main | wc -w | tr -d ' ')" = 3 ] \
  && [ "$(git -C "$r" log -1 --format=%s main)" = "merge Task 2: B" ] && has_line "Task 2: merged ${h2:0:7} into ${m:0:7} (merge)"; then
  pass "a moved main gets a two-parent merge commit named for the task"
else fail "merge (rc=$rc out=$out err=$err)"; fi
merge 2 --head "$h2"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 already=1" ] && [ "$(main_sha)" = "$m" ]; then pass "a second call answers already=1"; else fail "already (rc=$rc out=$out)"; fi
grep -v '^Task 2: merged ' "$L" > "$TEST_ROOT/ledger.tmp"; cat "$TEST_ROOT/ledger.tmp" > "$L"
merge 2 --head "$h2"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=2 head=$m mode=found" ] && [ "$(main_sha)" = "$m" ] && has_line "Task 2: merged ${h2:0:7} into ${m:0:7} (found)"; then
  pass "a head main already holds is recorded as found, with no commit"
else fail "found (rc=$rc out=$out err=$err)"; fi

# 1b. A recorded merge the feature branch no longer holds (rolled back before
# done) is merged again rather than answered already=1.
merge_fixture rollback
h1=$(lane lane1 a.txt one)
merge 1 --head "$h1"
git -C "$r" reset -q --hard "$B"
merge 1 --head "$h1"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=$h1 mode=ff" ] && [ "$(main_sha)" = "$h1" ] \
  && [ "$(grep -c '^Task 1: merged ' "$L")" = 2 ]; then
  pass "a rolled-back merge is merged again and recorded again"
else fail "rollback (rc=$rc out=$out err=$err)"; fi
merge 1 --head "$h1"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 already=1" ] && [ "$(grep -c '^Task 1: merged ' "$L")" = 2 ]; then
  pass "the call after the re-merge answers already=1"
else fail "rollback already (rc=$rc out=$out)"; fi

# 2. A crash between the branch update and the ledger append leaves a head the
# next call records as found.
merge_fixture seam
h1=$(lane lane1 a.txt one)
export HYPERPOWERS_TEST_WRITER_AT=merge-after-update
merge 1 --head "$h1"
unset HYPERPOWERS_TEST_WRITER_AT
if [ "$rc" -eq 2 ] && [ "$(main_sha)" = "$h1" ] && ! grep -q '^Task 1: merged ' "$L"; then pass "the seam stops after main moved and before the ledger line"; else fail "seam (rc=$rc out=$out)"; fi
merge 1 --head "$h1"
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=1 head=$h1 mode=found" ] && has_line "Task 1: merged ${h1:0:7} into ${h1:0:7} (found)"; then
  pass "the call after the crash records found"
else fail "after seam (rc=$rc out=$out err=$err)"; fi

# 3. A batch: Tasks 3 and 4 share one lane head; the first merges, the second
# finds it, and done takes the lane's own range for both.
merge_fixture batch
run_state "$r" start docs/plan.md 3 >/dev/null 2>&1; run_state "$r" start docs/plan.md 4 >/dev/null 2>&1
h=$(lane batch c.txt three)
merge 3 --head "$h"; o3=$out
merge 4 --head "$h"; o4=$out
d3=$(run_state "$r" done docs/plan.md 3 --commits "${B:0:7}..${h:0:7}" 2>&1)
d4=$(run_state "$r" done docs/plan.md 4 --commits "${B:0:7}..${h:0:7}" 2>&1)
case "$o3" in "status=merged task=3 head="*" mode=ff"|"status=merged task=3 head="*" mode=merge") ok3=1 ;; *) ok3=0 ;; esac
if [ "$ok3" = 1 ] && [ "$o4" = "status=merged task=4 head=$(main_sha) mode=found" ] && [ "$d3" = "status=done task=3"$'\n'"$(todo_line 3 complete)" ] && [ "$d4" = "status=done task=4"$'\n'"$(todo_line 4 complete)" ]; then
  pass "a batch merges once, finds the shared head for the next member, and both complete"
else fail "batch ($o3 | $o4 | $d3 | $d4)"; fi

# 4. Two lanes editing the same line: the second merge aborts, leaves main and
# the worktree as they were, and records the conflict.
merge_fixture conflict
h1=$(lane lane1 same.txt one); h2=$(lane lane2 same.txt two)
merge 1 --head "$h1"
merge 2 --head "$h2"
if [ "$rc" -eq 1 ] && [ "$out" = "status=conflict task=2" ] && [ -z "$(git -C "$r" status --porcelain)" ] && [ "$(main_sha)" = "$h1" ] \
  && [ ! -e "$r/.git/MERGE_HEAD" ] && has_line "Task 2: merge conflict ${h2:0:7} onto ${h1:0:7}"; then
  pass "a conflict aborts cleanly and records the conflict line"
else fail "conflict (rc=$rc out=$out err=$err status=$(git -C "$r" status --porcelain | tr '\n' '|'))"; fi

# 5. A failing pre-merge-commit hook is an error, not a conflict: main and the
# worktree stay as they were and no merged line is written.
merge_fixture hook
h1=$(lane lane1 a.txt one); h2=$(lane lane2 b.txt two)
merge 1 --head "$h1"
printf '#!/bin/sh\necho "hook says no" >&2\nexit 1\n' > "$r/.git/hooks/pre-merge-commit"; chmod +x "$r/.git/hooks/pre-merge-commit"
merge 2 --head "$h2"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [[ $err == *"hook says no"* ]] && [ "$(main_sha)" = "$h1" ] && [ -z "$(git -C "$r" status --porcelain)" ] \
  && [ ! -e "$r/.git/MERGE_HEAD" ] && ! grep -q '^Task 2: merge' "$L"; then
  pass "a failing hook prints status=error with git's message and changes nothing"
else fail "hook (rc=$rc out=$out err=$err status=$(git -C "$r" status --porcelain | tr '\n' '|'))"; fi
if [ "$err" = "hook says no" ]; then pass "an error that is not an untracked collision prints exactly git's first line"
else fail "hook first line (err=$err)"; fi

# 5b. Untracked files the lane head would overwrite are left alone: the merge
# is an error whose one stderr line is git's header followed by the colliding
# paths, each in double quotes, so the BLOCKED record can name them.
merge_fixture untracked
git -C "$r" checkout -q -b lane1 "$B"
mkdir -p "$r/d"; printf 'lane\n' > "$r/f"; printf 'lane\n' > "$r/d/g.txt"; printf 'lane\n' > "$r/s p.txt"
git -C "$r" add f d/g.txt "s p.txt"; git -C "$r" commit -qm lane1; h1=$(git -C "$r" rev-parse HEAD)
git -C "$r" checkout -q main
mkdir -p "$r/d"; printf 'mine\n' > "$r/f"; printf 'mine\n' > "$r/d/g.txt"; printf 'mine\n' > "$r/s p.txt"
before=$(cat "$L")
merge 1 --head "$h1"
hdr="error: The following untracked working tree files would be overwritten by merge:"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$err" = "$hdr \"d/g.txt\" \"f\" \"s p.txt\"" ] && [ "$(main_sha)" = "$B" ] \
  && [ "$(cat "$L")" = "$before" ] && [ "$(cat "$r/f" "$r/d/g.txt" "$r/s p.txt")" = $'mine\nmine\nmine' ] \
  && [ "$(git -C "$r" status --porcelain | tr '\n' '|')" = '?? d/|?? f|?? "s p.txt"|' ]; then
  pass "an untracked collision is an error whose line names the colliding paths"
else fail "untracked collision (rc=$rc out=$out err=$err status=$(git -C "$r" status --porcelain | tr '\n' '|'))"; fi

# 5c. A path holding a double quote or a backslash is escaped inside its quotes,
# so each quoted item stays one unambiguous path.
merge_fixture untracked-escape
git -C "$r" checkout -q -b lane1 "$B"
printf 'lane\n' > "$r/q\"t.txt"; printf 'lane\n' > "$r/b\\s.txt"
git -C "$r" add 'q"t.txt' 'b\s.txt'; git -C "$r" commit -qm lane1; h1=$(git -C "$r" rev-parse HEAD)
git -C "$r" checkout -q main
printf 'mine\n' > "$r/q\"t.txt"; printf 'mine\n' > "$r/b\\s.txt"
before=$(cat "$L")
merge 1 --head "$h1"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$err" = "$hdr \"b\\\\s.txt\" \"q\\\"t.txt\"" ] && [ "$(main_sha)" = "$B" ] \
  && [ "$(cat "$L")" = "$before" ]; then
  pass "an untracked collision escapes quotes and backslashes in paths"
else fail "untracked collision escaping (rc=$rc out=$out err=$err)"; fi

# 5d. The collision line is the same under a non-English locale, because the
# merge runs under LC_ALL=C.
loc=""
for cand in de_DE.UTF-8 fr_FR.UTF-8 es_ES.UTF-8; do
  if locale -a 2>/dev/null | grep -qxF "$cand"; then loc=$cand; break; fi
done
if [ -z "$loc" ]; then
  echo "  [SKIP] non-English locale: none of de_DE.UTF-8 fr_FR.UTF-8 es_ES.UTF-8 is installed"
else
  loc_msg=$(LANG=$loc LC_ALL=$loc git -C "$r" checkout no-such-branch 2>&1)
  c_msg=$(LC_ALL=C git -C "$r" checkout no-such-branch 2>&1)
  if [ "$loc_msg" = "$c_msg" ]; then
    echo "  [SKIP] non-English locale: git prints the same message under $loc (no translation installed)"
  else
    merge_fixture untracked-locale
    git -C "$r" checkout -q -b lane1 "$B"
    mkdir -p "$r/d"; printf 'lane\n' > "$r/f"; printf 'lane\n' > "$r/d/g.txt"; printf 'lane\n' > "$r/s p.txt"
    git -C "$r" add f d/g.txt "s p.txt"; git -C "$r" commit -qm lane1; h1=$(git -C "$r" rev-parse HEAD)
    git -C "$r" checkout -q main
    mkdir -p "$r/d"; printf 'mine\n' > "$r/f"; printf 'mine\n' > "$r/d/g.txt"; printf 'mine\n' > "$r/s p.txt"
    export LANG=$loc LC_ALL=$loc
    merge 1 --head "$h1"
    unset LANG LC_ALL
    if [ "$rc" -eq 2 ] && [ "$err" = "$hdr \"d/g.txt\" \"f\" \"s p.txt\"" ]; then
      pass "an untracked collision under a non-English locale names the paths"
    else fail "untracked collision under $loc (rc=$rc out=$out err=$err)"; fi
  fi
fi

# 6. Refusals, each changing neither main nor the ledger.
merge_fixture refuse
h1=$(lane lane1 a.txt one)
hx=$(lane old x.txt old "$B~1")
before=$(cat "$L")
# refused <label> <rc> <out>: the last merge printed <out>, exited <rc> and changed nothing.
refused() {
  if [ "$rc" -eq "$2" ] && [ "$out" = "$3" ] && [ "$(main_sha)" = "$B" ] && [ "$(cat "$L")" = "$before" ]; then pass "$1"; else fail "$1 (rc=$rc out=$out err=$err)"; fi
}
git -C "$r" checkout -q -b other
merge 1 --head "$h1"; refused "another branch is refused" 2 "status=wrong-branch expected=main actual=other"
git -C "$r" checkout -q --detach main
merge 1 --head "$h1"; refused "a detached HEAD is refused" 2 "status=wrong-branch expected=main actual=detached"
git -C "$r" checkout -q main
printf 'changed\n' > "$r/docs/spec.md"
merge 1 --head "$h1"; refused "a modified tracked file is refused" 2 "status=dirty"
git -C "$r" checkout -q -- docs/spec.md
merge 5 --head "$h1"; refused "a task never started is refused" 4 "status=not-started task=5"
merge 1 --head "$hx"; refused "a head that does not descend from the base is refused" 2 "status=not-descendant task=1"

# 7. A merge pending in the checkout that changes no file shows only as
# MERGE_HEAD: it is refused as dirty and kept, not aborted.
merge_fixture pending
h1=$(lane lane1 a.txt one)
git -C "$r" checkout -q -b empty "$B"; git -C "$r" commit -q --allow-empty -m empty; git -C "$r" checkout -q main
printf 'main\n' > "$r/m.txt"; git -C "$r" add m.txt; git -C "$r" commit -qm main
git -C "$r" merge -q --no-commit --no-ff empty >/dev/null 2>&1
mp=$(main_sha); before=$(cat "$L")
if [ -z "$(git -C "$r" status --porcelain --untracked-files=no)" ] && git -C "$r" rev-parse -q --verify MERGE_HEAD >/dev/null; then
  merge 1 --head "$h1"
  if [ "$rc" -eq 2 ] && [ "$out" = "status=dirty" ] && git -C "$r" rev-parse -q --verify MERGE_HEAD >/dev/null && [ "$(main_sha)" = "$mp" ] && [ "$(cat "$L")" = "$before" ]; then
    pass "a pending merge in the checkout is refused"
  else fail "pending merge (rc=$rc out=$out err=$err)"; fi
else fail "pending merge fixture: status not clean or no MERGE_HEAD"; fi

# 8. A conflict whose abort fails is an error with git's line, and records no
# conflict, so the next call is not refused as dirty with no record of why.
merge_fixture abortfail
h1=$(lane lane1 same.txt one); h2=$(lane lane2 same.txt two)
merge 1 --head "$h1"
export HYPERPOWERS_TEST_WRITER_AT=merge-abort-fails
merge 2 --head "$h2"
unset HYPERPOWERS_TEST_WRITER_AT
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$err" = "sdd-state: merge --abort failed: error: unknown option \`no-such-option'" ] && ! grep -q '^Task 2: merge conflict' "$L"; then
  pass "a failed abort after a conflict is an error"
else fail "abort fails (rc=$rc out=$out err=$err)"; fi

# 9. The plan read shared with plan_task answers as before: an unknown task
# and a plan whose task graph does not parse are refused, changing nothing.
merge_fixture unknown
h1=$(lane lane1 a.txt one)
before=$(cat "$L")
merge 9 --head "$h1"
if [ "$rc" -eq 2 ] && [ "$out" = "status=unknown-task task=9 tasks=5" ] && [ "$(main_sha)" = "$B" ] && [ "$(cat "$L")" = "$before" ]; then
  pass "an unknown task answers as before"
else fail "unknown task (rc=$rc out=$out err=$err)"; fi
mkplan badplan $'# P\n\n### Task 1: A\n\n### Task 2x: B\n'; r=$MP_REPO
before=$(cat "$MP_WS/progress.md" 2>/dev/null)
bad7=$(git -C "$r" rev-parse HEAD:docs/plan.md | cut -c1-7); mb=$(main_sha)
merge 1 --head "$mb"
if [ "$rc" -eq 2 ] && [ "$out" = "status=invalid plan=$bad7" ] && [ "$(main_sha)" = "$mb" ] \
  && [ "$(cat "$MP_WS/progress.md" 2>/dev/null)" = "$before" ]; then
  pass "an unparsable plan answers as before"
else fail "unparsable plan (rc=$rc out=$out err=$err)"; fi

state_suite_status
