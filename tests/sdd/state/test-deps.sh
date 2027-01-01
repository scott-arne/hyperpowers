#!/usr/bin/env bash
# SDD state: deps, the plan graph and the overlap check.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "deps: the plan graph and the overlap check"
deps_fixture
deps docs/plan.md
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=deps tasks=3" ] && [ "$(printf '%s\n' "$out" | sed -n 2,4p | tr '\n' '|')" = "task=1 depends=none|task=2 depends=1|task=3 depends=none|" ]; then pass "deps prints the graph in heading order with a plan= blob"; else fail "deps prints the graph (rc=$rc: $(flat "$out"))"; fi
deps docs/plan.md --check
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 shares=tests/t.sh' && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 interface=a_fn direction=consumer-first' && ! printf '%s\n' "$out" | grep -q CHANGELOG; then pass "deps --check names a shared Test path and a consumer without an edge, and skips a merge-expected file"; else fail "deps --check (rc=$rc: $(flat "$out"))"; fi
printf 'scan: accepted-overlap tasks=1,3 path=tests/t.sh\nscan: accepted-overlap tasks=1,3 interface=a_fn\n' > "$TEST_ROOT/dp.ledger"
deps docs/plan.md --check --ledger "$TEST_ROOT/dp.ledger"
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "accepted overlaps from the ledger are suppressed"; else fail "accepted overlaps (rc=$rc: $out)"; fi
printf 'scan: accepted duplicate greet() — "fine"\nscan: accepted-overlap tasks=1,3 path=tests/t.sh\nscan: accepted-overlap tasks=1,3 interface=a_fn\nscan: deferred slow parser — "later"\n' > "$TEST_ROOT/dp-answers.ledger"
deps docs/plan.md --check --ledger "$TEST_ROOT/dp-answers.ledger"
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "accepted overlaps are read beside scan answers"; else fail "overlaps beside scan answers (rc=$rc: $out)"; fi
printf 'scan: accepted tasks=1,3 path=tests/t.sh — "fine"\nscan: deferred tasks=1,3 interface=a_fn — "later"\n' > "$TEST_ROOT/dp-noverlap.ledger"
deps docs/plan.md --check --ledger "$TEST_ROOT/dp-noverlap.ledger"
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ]; then pass "a scan answer settles no overlap"; else fail "scan answer settles no overlap (rc=$rc: $(flat "$out"))"; fi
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
state_suite_status
