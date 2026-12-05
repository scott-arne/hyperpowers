#!/usr/bin/env bash
# SDD state: deps, the plan graph and the overlap check.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "deps: the plan graph and the overlap check"
make_repo "$TEST_ROOT/dp"; dp="$TEST_ROOT/dp"; mkdir -p "$dp/docs"
# Tasks 1 and 3 share a Test path and an interface without an edge; CHANGELOG.md is merge-expected.
printf '%s\n' '# Plan' '' '**Spec:** docs/spec.md' '' '## Global Constraints' '' '- **Merge-expected files:** `CHANGELOG.md`' '' \
  '### Task 1: A' '' '**Depends on:** none' '' '**Files:**' '- Create: `src/a.sh`' '- Test: `tests/t.sh`' '' '**Interfaces:**' '- Produces: `a_fn`' '' \
  '### Task 2: B' '' '**Depends on:** Task 1' '' '**Files:**' '- Modify: `src/b.sh`' '- Modify: `CHANGELOG.md`' '' '**Interfaces:**' '- Consumes: `a_fn`' '' \
  '### Task 3: C' '' '**Depends on:** none' '' '**Files:**' '- Modify: `tests/t.sh`' '- Modify: `CHANGELOG.md`' '' '**Interfaces:**' '- Consumes: `a_fn`' > "$dp/docs/plan.md"
git -C "$dp" add docs; git -C "$dp" commit -qm plan
flat() { printf '%s' "$1" | tr '\n' '|'; }
deps() { out=$(run_state "$dp" deps "$@" 2>"$TEST_ROOT/deps.err"); rc=$?; err=$(cat "$TEST_ROOT/deps.err"); }
deps docs/plan.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=deps tasks=3" ] && [ "$(printf '%s\n' "$out" | sed -n 2,4p | tr '\n' '|')" = "task=1 depends=none|task=2 depends=1|task=3 depends=none|" ]; then pass "deps prints the graph in heading order with a plan= blob"; else fail "deps prints the graph (rc=$rc: $(flat "$out"))"; fi
deps docs/plan.md --check
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 shares=tests/t.sh' && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 interface=a_fn direction=consumer-first' && ! printf '%s\n' "$out" | grep -q CHANGELOG; then pass "deps --check names a shared Test path and a consumer without an edge, and skips a merge-expected file"; else fail "deps --check (rc=$rc: $(flat "$out"))"; fi
printf 'scan: accepted-overlap tasks=1,3 path=tests/t.sh\nscan: accepted-overlap tasks=1,3 interface=a_fn\n' > "$TEST_ROOT/dp.ledger"
deps docs/plan.md --check --ledger "$TEST_ROOT/dp.ledger"
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "accepted overlaps from the ledger are suppressed"; else fail "accepted overlaps (rc=$rc: $out)"; fi
# A legacy plan, with no Depends on lines at all, is serial.
sed '/^\*\*Depends on:\*\*/d' "$dp/docs/plan.md" > "$dp/docs/legacy.md"; git -C "$dp" add docs; git -C "$dp" commit -qm legacy
deps docs/legacy.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 2,4p | tr '\n' '|')" = "task=1 depends=none|task=2 depends=1|task=3 depends=1,2|" ]; then pass "a plan without Depends on lines is serial"; else fail "legacy serial (rc=$rc: $(flat "$out"))"; fi
# dep_bad <name> <awk program rewriting plan.md> <expected stderr fragment>: exit 2 with the line.
dep_bad() {
  awk "$2" "$dp/docs/plan.md" > "$dp/docs/$1.md"
  deps --from "docs/$1.md" docs/plan.md
  if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -qF "$3"; then pass "$1 is a parse error"; else fail "$1 (rc=$rc: $err)"; fi
}
dep_bad mixed '/^\*\*Depends on:\*\* none$/ && !d { d = 1; next } { print }' 'mixed annotation: tasks without a Depends on line: 1'
dep_bad cycle '/^### Task 1:/ { t = 1 } /^### Task 2:/ { t = 0 } t && /^\*\*Depends on:\*\*/ { print "**Depends on:** Task 2"; next } { print }' 'cycle: '
dep_bad unknown '{ sub(/^\*\*Depends on:\*\* Task 1$/, "**Depends on:** Task 9"); print }' 'unknown task: 9 (from task 2)'
dep_bad self '{ sub(/^\*\*Depends on:\*\* Task 1$/, "**Depends on:** Task 2"); print }' 'self-dependency: task 2'
dep_bad duplicate '{ sub(/^### Task 3: C$/, "### Task 2: C"); print }' 'duplicate heading: task 2'
dep_bad blank '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:**"; next } { print }' 'malformed dependency line: task 2: '
dep_bad bare '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:** Task"; next } { print }' 'malformed dependency line: task 2: Task'
dep_bad repeated '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:** Task 1, Task 1"; next } { print }' 'malformed dependency line: task 2: Task 1, Task 1'
dep_bad twice '/^\*\*Depends on:\*\* Task 1$/ { print; print ""; print "**Depends on:** none"; next } { print }' 'malformed dependency line: task 2: none'
dep_bad headtext '/^### Task 2:/ { print "### Task 2:x"; next } { print }' 'malformed task heading: ### Task 2:x'
dep_bad level2 '{ sub(/^### Task /, "## Task "); print }' 'malformed task heading: ## Task 1: A'
dep_bad word '/^### Task 2:/ { print "### Task One: x"; next } { print }' 'malformed task heading: ### Task One: x'
printf '# P\n\n### Task 1: A\n\n### Tasks overview\n\nbody\n' > "$dp/docs/ok.md"
deps --from docs/ok.md docs/plan.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 2p)" = "task=1 depends=none" ] && [ "$(printf '%s\n' "$out" | grep -c '^task=')" = 1 ]; then pass "a heading ### Tasks overview parses as no task"; else fail "Tasks overview (rc=$rc: $(flat "$out"))"; fi
# Fenced blocks are text: an implementation plan embeds fixture plans, and their headings are not tasks.
{ cat "$dp/docs/plan.md"; printf '%s\n' '' '### Task 4: D' '' '**Depends on:** none' '' '**Files:**' '- Create: `src/d.sh`' '' '```bash' '### Task 9: Ghost' '' '**Depends on:** Task 1' '' '**Files:**' '- Modify: `src/a.sh`' '```' '' '~~~' '### Task 10: Ghost' '~~~'; } > "$dp/docs/fenced.md"
deps --from docs/fenced.md docs/plan.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=4" ] && ! printf '%s\n' "$out" | grep -q 'task=9\|task=10'; then pass "headings and Depends on lines inside fenced blocks are not tasks"; else fail "fenced headings (rc=$rc: $(flat "$out"))"; fi
deps --from docs/fenced.md docs/plan.md --check
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ]; then pass "a Files block inside a fence adds no overlap"; else fail "fenced Files block (rc=$rc: $(flat "$out"))"; fi
# The authoritative plan is the branch's committed plan, not the working copy.
printf '\n### Task 4: D\n\n**Depends on:** none\n' >> "$dp/docs/plan.md"
deps docs/plan.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=3" ]; then pass "deps reads the committed plan, not the working copy"; else fail "committed plan (rc=$rc: $(flat "$out"))"; fi
git -C "$dp" checkout -q -- docs/plan.md
# A literal percent is escaped before a space, so docs/a b.md and docs/a%20b.md never share a key.
spaced() { printf '### Task 1: A\n\n**Depends on:** none\n\n**Files:**\n- Modify: `%s`\n\n### Task 2: B\n\n**Depends on:** none\n\n**Files:**\n- Modify: `%s`\n' "$1" "$1"; }
spaced 'docs/a b.md' > "$dp/docs/ab-space.md"; spaced 'docs/a%20b.md' > "$dp/docs/ab-pct.md"
deps --from docs/ab-space.md docs/plan.md --check; o1=$out; r1=$rc
deps --from docs/ab-pct.md docs/plan.md --check; o2=$out; r2=$rc
printf 'scan: accepted-overlap tasks=1,2 path=docs/a%%20b.md\n' > "$TEST_ROOT/ab.ledger"
deps --from docs/ab-pct.md docs/plan.md --check --ledger "$TEST_ROOT/ab.ledger"
if [ "$r1$r2$rc" = 111 ] && printf '%s\n' "$o1" | grep -qx 'conflict tasks=1,2 shares=docs/a%20b.md' && printf '%s\n' "$o2" | grep -qx 'conflict tasks=1,2 shares=docs/a%2520b.md' && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=docs/a%2520b.md'; then pass "paths docs/a b.md and docs/a%20b.md print distinct keys, and one's acceptance leaves the other"; else fail "percent keys ($r1 $r2 $rc)"; fi
# The Global Constraints scope ends at the first task heading; only the first backticked span of a Files line is a path.
printf '%s\n' '# Plan' '' '## Global Constraints' '' '- **Merge-expected files:** `CHANGELOG.md`' '' '### Task 1: A' '' '**Depends on:** none' '' 'The **Merge-expected files:** `src/shared.sh` note here is prose.' '' '**Files:**' '- Modify: `src/shared.sh`' '' '### Task 2: B' '' '**Depends on:** none' '' '**Files:**' '- Modify: `src/shared.sh`' > "$dp/docs/gcscope.md"
deps --from docs/gcscope.md docs/plan.md --check
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=src/shared.sh'; then pass "task prose cannot extend the merge-expected list"; else fail "constraints scope (rc=$rc: $(flat "$out"))"; fi
printf '### Task 1: A\n\n**Depends on:** none\n\n**Files:**\n- Modify: `src/%s.sh` (new functions after `helper_fn`, `:186`)\n\n### Task 2: B\n\n**Depends on:** none\n\n**Files:**\n- Modify: `src/%s.sh` (new functions after `helper_fn`, `:186`)\n' a b > "$dp/docs/annot.md"
deps --from docs/annot.md docs/plan.md --check
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "annotation spans on a Files line are not paths"; else fail "annotated Files lines (rc=$rc: $(flat "$out"))"; fi
# A declared chain orders a shared path; the reverse edge does not clear an interface pair.
printf '### Task 1: A\n\n**Depends on:** none\n\n**Files:**\n- Modify: `src/s.sh`\n\n### Task 2: B\n\n**Depends on:** Task 1\n\n### Task 3: C\n\n**Depends on:** Task 2\n\n**Files:**\n- Modify: `src/s.sh`\n' > "$dp/docs/chain.md"
deps --from docs/chain.md docs/plan.md --check
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "a 3->2->1 chain suppresses the shared-path pair of 1 and 3"; else fail "chain (rc=$rc: $(flat "$out"))"; fi
printf '### Task 1: A\n\n**Depends on:** Task 2\n\n**Interfaces:**\n- Produces: `x_fn`\n\n### Task 2: B\n\n**Depends on:** none\n\n**Interfaces:**\n- Consumes: `x_fn`\n' > "$dp/docs/reverse.md"
deps --from docs/reverse.md docs/plan.md --check
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 interface=x_fn direction=consumer-first'; then pass "a producer that depends on its consumer is still consumer-first"; else fail "reverse edge (rc=$rc: $(flat "$out"))"; fi
# deps --from reads its file once: a writer that replaces it after the copy changes neither plan= nor the graph.
printf '# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n' > "$dp/docs/from1.md"
printf '# P\n\n### Task 1: A\n\n**Depends on:** none\n' > "$TEST_ROOT/from2"
b1=$(git -C "$dp" hash-object docs/from1.md)
out=$(cd "$dp" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/from.seam" HYPERPOWERS_TEST_WRITER_AT="deps-from-after-copy:$TEST_ROOT/from2" bash "$SDD_STATE" deps --from docs/from1.md docs/plan.md 2>/dev/null); rc=$?
if [ -f "$TEST_ROOT/from.seam" ] && [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'status=deps plan=%s tasks=2\ntask=1 depends=none\ntask=2 depends=1' "${b1:0:7}")" ] && cmp -s "$dp/docs/from1.md" "$TEST_ROOT/from2"; then pass "deps --from hashes and parses one copy of its file"; else fail "deps --from copy (rc=$rc: $(flat "$out"))"; fi
# --from is read from the caller's directory, and its hash is of that file.
git init -q "$TEST_ROOT/elsewhere"; mkdir -p "$TEST_ROOT/elsewhere/docs"; printf '### Task 1: A\n\n**Depends on:** none\n' > "$TEST_ROOT/elsewhere/docs/only.md"
out=$(cd "$TEST_ROOT/elsewhere" && bash "$SDD_STATE" deps --from docs/only.md "$dp/docs/plan.md" 2>/dev/null); rc=$?
want=$(git -C "$dp" hash-object "$TEST_ROOT/elsewhere/docs/only.md")
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=deps plan=${want:0:7} tasks=1" ]; then pass "--from outside the plan repository hashes the file it parsed"; else fail "--from elsewhere (rc=$rc: $(flat "$out"))"; fi
# The plan id and the plan text come from one object even when the branch moves between them.
make_repo "$TEST_ROOT/dr"; dr="$TEST_ROOT/dr"; mkdir -p "$dr/docs"
printf '### Task 1: A\n\n**Depends on:** none\n' > "$dr/docs/plan.md"; git -C "$dr" add docs; git -C "$dr" commit -qm old; old=$(git -C "$dr" rev-parse HEAD)
printf '\n### Task 2: B\n\n**Depends on:** none\n' >> "$dr/docs/plan.md"; git -C "$dr" commit -qam new; nb=$(git -C "$dr" rev-parse HEAD:docs/plan.md)
out=$(HYPERPOWERS_TEST_WRITER_AT="deps-after-resolve:$old" run_state "$dr" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=deps plan=${nb:0:7} tasks=2" ]; then pass "a branch moved after the id is resolved does not change the plan read"; else fail "one object (rc=$rc: $(flat "$out"))"; fi

echo "deps before and after the plan's first start"
# Setup runs deps on a ledger that holds only its identity line: the plan is read at the current branch.
mkplan pl "$PLAN_INDEP"; r=$MP_REPO; git -C "$r" switch -q -c feat
printf '\n### Task 4: D\n\n**Depends on:** none\n' >> "$r/docs/plan.md"; git -C "$r" commit -qam four
out=$(run_state "$r" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=4" ] && ! grep -q '^plan:' "$MP_WS/progress.md"; then pass "deps on a ledger with no plan line reads the plan committed at HEAD"; else fail "deps without a plan line (rc=$rc: $(flat "$out"))"; fi
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; git -C "$r" switch -q main
out=$(run_state "$r" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=4" ]; then pass "after the first start deps reads the recorded plan-ref, whatever is checked out"; else fail "deps after start (rc=$rc: $(flat "$out"))"; fi
make_repo "$TEST_ROOT/foreign"; git -C "$TEST_ROOT/foreign" commit -q --amend --allow-empty -m foreign
out=$(cd "$TEST_ROOT/foreign" && bash "$SDD_STATE" deps "$r/docs/plan.md" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "deps run from a foreign repository without --code-repo is wrong-repo"; else fail "deps foreign cwd (rc=$rc: $out)"; fi
state_suite_status
