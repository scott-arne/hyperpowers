#!/usr/bin/env bash
# SDD state branch: deps (the plan graph and the overlap check) and register (the plan line, siblings, the lock pair).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "deps: the plan graph and the overlap check"
make_repo "$TEST_ROOT/dp"; dp="$TEST_ROOT/dp"
mkdir -p "$dp/docs"
cat > "$dp/docs/plan.md" <<'PLAN'
# Plan

**Spec:** docs/spec.md

## Global Constraints

- **Merge-expected files:** `CHANGELOG.md`

### Task 1: A

**Risk tier:** standard

**Depends on:** none

**Files:**
- Create: `src/a.sh`
- Test: `tests/t.sh`

**Interfaces:**
- Produces: `a_fn`

### Task 2: B

**Risk tier:** standard

**Depends on:** Task 1

**Files:**
- Modify: `src/b.sh`
- Modify: `CHANGELOG.md`

**Interfaces:**
- Consumes: `a_fn`

### Task 3: C

**Risk tier:** standard

**Depends on:** none

**Files:**
- Modify: `tests/t.sh`
- Modify: `CHANGELOG.md`

**Interfaces:**
- Consumes: `a_fn`
PLAN
git -C "$dp" add docs; git -C "$dp" commit -qm plan
out=$(run_state "$dp" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=deps tasks=3" ] && [ "$(printf '%s\n' "$out" | sed -n 2,4p | tr '\n' '|')" = "task=1 depends=none|task=2 depends=1|task=3 depends=none|" ]; then pass "deps prints the graph in heading order with a plan= blob"; else fail "deps prints the graph (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$dp" deps docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 shares=tests/t.sh' && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,3 interface=a_fn direction=consumer-first' && ! printf '%s\n' "$out" | grep -q 'CHANGELOG'; then pass "deps --check names a shared Test path and a consumer without an edge, and skips a merge-expected file"; else fail "deps --check conflicts (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
printf 'scan: accepted-overlap tasks=1,3 path=tests/t.sh\nscan: accepted-overlap tasks=1,3 interface=a_fn\n' > "$TEST_ROOT/dp.ledger"
out=$(run_state "$dp" deps docs/plan.md --check --ledger "$TEST_ROOT/dp.ledger" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "accepted overlaps from the ledger are suppressed"; else fail "accepted overlaps suppressed (rc=$rc: $out)"; fi
# A legacy plan: no Depends on lines at all, serial by default.
sed '/^\*\*Depends on:\*\*/d' "$dp/docs/plan.md" > "$dp/docs/legacy.md"; git -C "$dp" add docs; git -C "$dp" commit -qm legacy
out=$(run_state "$dp" deps docs/legacy.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 2,4p | tr '\n' '|')" = "task=1 depends=none|task=2 depends=1|task=3 depends=1,2|" ]; then pass "a plan without Depends on lines is serial"; else fail "legacy serial default (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# Mixed annotation, a cycle, an unknown task, a self-dependency, a duplicate heading: each exit 2 with its line.
# awk, not sed '0,/re/': BSD sed has no 0,/re/ address and would leave the plan unchanged.
awk '/^\*\*Depends on:\*\* none$/ && !dropped { dropped = 1; next } { print }' "$dp/docs/plan.md" > "$dp/docs/mixed.md"
err=$(run_state "$dp" deps --from docs/mixed.md docs/plan.md 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'mixed annotation: tasks without a Depends on line: 1'; then pass "mixed annotation is a parse error naming the task"; else fail "mixed annotation (rc=$rc: $err)"; fi
sed 's/^\*\*Depends on:\*\* none$/**Depends on:** Task 2/' "$dp/docs/plan.md" | awk 'BEGIN{n=0} /^\*\*Depends on:\*\* Task 2$/{n++; if(n==2){print "**Depends on:** none"; next}} {print}' > "$dp/docs/cycle.md"
err=$(run_state "$dp" deps --from docs/cycle.md docs/plan.md 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'cycle: '; then pass "a cycle is a parse error"; else fail "cycle (rc=$rc: $err)"; fi
sed 's/^\*\*Depends on:\*\* Task 1$/**Depends on:** Task 9/' "$dp/docs/plan.md" > "$dp/docs/unknown.md"
err=$(run_state "$dp" deps --from docs/unknown.md docs/plan.md 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'unknown task: 9 (from task 2)'; then pass "an unknown dependency is a parse error"; else fail "unknown task (rc=$rc: $err)"; fi
sed 's/^\*\*Depends on:\*\* Task 1$/**Depends on:** Task 2/' "$dp/docs/plan.md" > "$dp/docs/self.md"
err=$(run_state "$dp" deps --from docs/self.md docs/plan.md 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'self-dependency: task 2'; then pass "a self-dependency is a parse error"; else fail "self-dependency (rc=$rc: $err)"; fi
sed 's/^### Task 3: C$/### Task 2: C/' "$dp/docs/plan.md" > "$dp/docs/dup.md"
err=$(run_state "$dp" deps --from docs/dup.md docs/plan.md 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'duplicate heading: task 2'; then pass "a duplicated heading is a parse error"; else fail "duplicate heading (rc=$rc: $err)"; fi
# Fenced blocks are text: an implementation plan embeds fixture plans, and their headings are not tasks.
cp "$dp/docs/plan.md" "$dp/docs/fenced.md"
cat >> "$dp/docs/fenced.md" <<'FENCED'

### Task 4: D

**Risk tier:** standard

**Depends on:** none

**Files:**
- Create: `src/d.sh`

- [ ] **Step 1: A fixture plan inside a fence**

```bash
cat > plan.md <<'EOF'
### Task 9: Ghost

**Depends on:** Task 1

**Files:**
- Modify: `src/a.sh`
EOF
```

~~~
### Task 10: Ghost
~~~
FENCED
out=$(run_state "$dp" deps --from docs/fenced.md docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=4" ] && ! printf '%s\n' "$out" | grep -q 'task=9\|task=10'; then pass "headings and Depends on lines inside fenced blocks are not tasks"; else fail "fenced headings (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$dp" deps --from docs/fenced.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=2" ]; then pass "a Files block inside a fence adds no overlap"; else fail "fenced Files block (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# The authoritative plan is the plan ref's head, not the working copy.
printf '\n### Task 4: D\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n**Files:**\n- Create: `src/d.sh`\n' >> "$dp/docs/plan.md"
out=$(run_state "$dp" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f3)" = "tasks=3" ]; then pass "deps reads the committed plan, not the working copy"; else fail "deps reads the ref (rc=$rc: $(printf '%s' "$out" | sed -n 1p))"; fi
git -C "$dp" checkout -q -- docs/plan.md
# A path with a space is printed percent-encoded, so a space-splitting reader keeps one field, and the ledger carries the same form.
cat > "$dp/docs/spaced.md" <<'SPACED'
### Task 1: A

**Depends on:** none

**Files:**
- Modify: `docs/design notes.md`

### Task 2: B

**Depends on:** none

**Files:**
- Modify: `docs/design notes.md`
SPACED
out=$(run_state "$dp" deps --from docs/spaced.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=docs/design%20notes.md'; then pass "a shared path with a space is printed percent-encoded"; else fail "encoded shares path (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
printf 'scan: accepted-overlap tasks=1,2 path=docs/design%%20notes.md\n' > "$TEST_ROOT/dp-space.ledger"
out=$(run_state "$dp" deps --from docs/spaced.md docs/plan.md --check --ledger "$TEST_ROOT/dp-space.ledger" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "an accepted overlap carrying the encoded path is suppressed"; else fail "encoded accepted overlap (rc=$rc: $out)"; fi
# A literal percent is escaped before a space is, so a path holding %20 keeps a key of its own: docs/a b.md and docs/a%20b.md never share one, and an acceptance of the first leaves the second's conflict.
sed 's/design notes\.md/a b.md/' "$dp/docs/spaced.md" > "$dp/docs/ab-space.md"; sed 's/design notes\.md/a%20b.md/' "$dp/docs/spaced.md" > "$dp/docs/ab-pct.md"
out=$(run_state "$dp" deps --from docs/ab-space.md docs/plan.md --check 2>/dev/null); rc=$?
out2=$(run_state "$dp" deps --from docs/ab-pct.md docs/plan.md --check 2>/dev/null); rc2=$?
printf 'scan: accepted-overlap tasks=1,2 path=docs/a%%20b.md\n' > "$TEST_ROOT/dp-ab.ledger"
out3=$(run_state "$dp" deps --from docs/ab-pct.md docs/plan.md --check --ledger "$TEST_ROOT/dp-ab.ledger" 2>/dev/null); rc3=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=docs/a%20b.md' && [ "$rc2" -eq 1 ] && printf '%s\n' "$out2" | grep -qx 'conflict tasks=1,2 shares=docs/a%2520b.md' && [ "$rc3" -eq 1 ] && printf '%s\n' "$out3" | grep -qx 'conflict tasks=1,2 shares=docs/a%2520b.md'; then pass "paths docs/a b.md and docs/a%20b.md print distinct conflict keys, and one's acceptance leaves the other"; else fail "percent-encoded keys (rc=$rc/$rc2/$rc3: $(printf '%s' "$out" | tr '\n' '|') / $(printf '%s' "$out2" | tr '\n' '|') / $(printf '%s' "$out3" | tr '\n' '|'))"; fi

# A malformed dependency line is an error, never a normalized guess: a typo must not erase a prerequisite.
dep_bad() { # <name> <awk program rewriting plan.md> <expected stderr fragment>
  awk "$2" "$dp/docs/plan.md" > "$dp/docs/$1.md"
  err=$(run_state "$dp" deps --from "docs/$1.md" docs/plan.md 2>&1 >/dev/null); rc=$?
  if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -qF "$3"; then pass "dependency line: $1 is a parse error"; else fail "dependency line $1 (rc=$rc: $err)"; fi
}
dep_bad blank '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:**"; next } { print }' 'malformed dependency line: task 2: '
dep_bad bare '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:** Task"; next } { print }' 'malformed dependency line: task 2: Task'
dep_bad nocomma '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:** Task 1 Task 2"; next } { print }' 'malformed dependency line: task 2: Task 1 Task 2'
dep_bad repeated '/^\*\*Depends on:\*\* Task 1$/ { print "**Depends on:** Task 1, Task 1"; next } { print }' 'malformed dependency line: task 2: Task 1, Task 1'
# A heading that starts like a task but breaks the grammar is an error: it must not drop the task or carry text into its id.
dep_bad headtext '/^### Task 2:/ { print "### Task 2:x"; next } { print }' 'malformed task heading: ### Task 2:x'
dep_bad headsub '/^### Task 2:/ { print "### Task 2:$(true)"; next } { print }' 'malformed task heading: ### Task 2:$(true)'
# A task heading at another level is an error too: read as no task, it would drop the task, and a plan of them would read as complete.
dep_bad level2 '{ sub(/^### Task /, "## Task "); print }' 'malformed task heading: ## Task 1: A'
dep_bad level4 '{ print } END { print ""; print "#### Task 5: E" }' 'malformed task heading: #### Task 5: E'
dep_bad twice '/^\*\*Depends on:\*\* Task 1$/ { print; print ""; print "**Depends on:** none"; next } { print }' 'malformed dependency line: task 2: none'
# deps --from reads its file once, into a private copy it hashes and parses: a writer that replaces the file after the copy changes neither plan= nor the graph.
printf '# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** Task 1\n' > "$dp/docs/dep.from1.md"
printf '# P\n\n### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n\n### Task 3: C\n\n**Depends on:** none\n' > "$TEST_ROOT/dep.from2"
b_from1=$(git -C "$dp" hash-object docs/dep.from1.md); rm -f "$TEST_ROOT/dep.seam"
out=$(cd "$dp" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/dep.seam" HYPERPOWERS_TEST_WRITER_AT="deps-from-after-copy:$TEST_ROOT/dep.from2" bash "$SDD_STATE" deps --from docs/dep.from1.md docs/plan.md 2>/dev/null); rc=$?
if [ -f "$TEST_ROOT/dep.seam" ] && [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'status=deps plan=%s tasks=2\ntask=1 depends=none\ntask=2 depends=1' "${b_from1:0:7}")" ] && cmp -s "$dp/docs/dep.from1.md" "$TEST_ROOT/dep.from2"; then pass "deps --from hashes and parses one copy of its file, whatever happens to the file after the copy"; else fail "deps --from hashes and parses one copy of its file, whatever happens to the file after the copy (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# A level-3 heading that names its task with a word, a colon alone or nothing is a malformed task heading, where it was read as prose and its task dropped; headings that only begin with the word Task still parse as no task.
# dep_head <name> <heading> <label>
dep_head() {
  printf '# P\n\n### Task 1: A\n\n%s\n\nbody\n' "$2" > "$dp/docs/dh.$1.md"
  out=$(run_state "$dp" deps --from "docs/dh.$1.md" docs/plan.md 2>"$TEST_ROOT/dh.$1.err"); rc=$?
  if [ "$rc" -eq 2 ] && [ "${out%% *}" = "status=invalid" ] && grep -qxF "malformed task heading: $2" "$TEST_ROOT/dh.$1.err"; then pass "$3"; else fail "$3 (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/dh.$1.err"))"; fi
}
dep_head word '### Task One: x' "a heading ### Task One: x is a malformed task heading"
dep_head colon '### Task: x' "a heading ### Task: x is a malformed task heading"
dep_head bare '### Task' "a bare ### Task heading is a malformed task heading"
for dh in '### Tasks overview' '### Task-runner notes'; do
  printf '# P\n\n### Task 1: A\n\n%s\n\nbody\n' "$dh" > "$dp/docs/dh.ok.md"
  out=$(run_state "$dp" deps --from docs/dh.ok.md docs/plan.md 2>/dev/null); rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'status=deps plan=%s tasks=1\ntask=1 depends=none' "$(git -C "$dp" hash-object docs/dh.ok.md | cut -c1-7)")" ]; then pass "a heading $dh still parses as no task"; else fail "a heading $dh still parses as no task (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
done
# The Global Constraints scope ends at the first task heading, so a task's prose cannot widen the allowlist.
cat > "$dp/docs/gcscope.md" <<'GCSCOPE'
# Plan

## Global Constraints

- **Merge-expected files:** `CHANGELOG.md`

### Task 1: A

**Depends on:** none

The **Merge-expected files:** `src/shared.sh` note here is prose.

**Files:**
- Modify: `src/shared.sh`

### Task 2: B

**Depends on:** none

**Files:**
- Modify: `src/shared.sh`
GCSCOPE
out=$(run_state "$dp" deps --from docs/gcscope.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=src/shared.sh'; then pass "task prose cannot extend the merge-expected list"; else fail "constraints scope (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# Only the first backticked span of a Files line is a path; the rest is annotation.
cat > "$dp/docs/annot.md" <<'ANNOT'
### Task 1: A

**Depends on:** none

**Files:**
- Modify: `src/a.sh` (new functions after `helper_fn`, `:186`)

### Task 2: B

**Depends on:** none

**Files:**
- Modify: `src/b.sh` (new functions after `helper_fn`, `:186`)
ANNOT
out=$(run_state "$dp" deps --from docs/annot.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "annotation spans on a Files line are not paths"; else fail "annotated Files lines (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# A declared chain orders a shared path: 3 depends on 1 through 2, so their shared file is no conflict.
cat > "$dp/docs/chain.md" <<'CHAIN'
### Task 1: A

**Depends on:** none

**Files:**
- Modify: `src/shared.sh`

### Task 2: B

**Depends on:** Task 1

**Files:**
- Modify: `src/b.sh`

### Task 3: C

**Depends on:** Task 2

**Files:**
- Modify: `src/shared.sh`
CHAIN
out=$(run_state "$dp" deps --from docs/chain.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=clean" ]; then pass "a 3->2->1 chain suppresses the shared-path pair of 1 and 3"; else fail "chain suppression (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# The reverse edge does not clear an interface pair: a producer that depends on its consumer is still consumer-first.
cat > "$dp/docs/reverse.md" <<'REVERSE'
### Task 1: A

**Depends on:** Task 2

**Interfaces:**
- Produces: `x_fn`

### Task 2: B

**Depends on:** none

**Interfaces:**
- Consumes: `x_fn`
REVERSE
out=$(run_state "$dp" deps --from docs/reverse.md docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p | cut -d' ' -f1,3)" = "status=conflicts count=1" ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 interface=x_fn direction=consumer-first'; then pass "a producer that depends on its consumer prints interface=x_fn direction=consumer-first"; else fail "reverse producer edge (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# The plan id and the plan text come from one object even when the branch moves between them.
make_repo "$TEST_ROOT/dr"; dr="$TEST_ROOT/dr"; mkdir -p "$dr/docs"
printf '### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n' > "$dr/docs/plan.md"
git -C "$dr" add docs; git -C "$dr" commit -qm old; old_sha=$(git -C "$dr" rev-parse HEAD)
printf '\n### Task 3: C\n\n**Depends on:** none\n' >> "$dr/docs/plan.md"
git -C "$dr" commit -qam new; new_blob=$(git -C "$dr" rev-parse HEAD:docs/plan.md)
out=$(HYPERPOWERS_TEST_WRITER_AT="deps-after-resolve:$old_sha" run_state "$dr" deps docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=deps plan=${new_blob:0:7} tasks=3" ]; then pass "a branch moved after the id is resolved does not change the plan read"; else fail "plan id and text from one object (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi

# --from is read from the caller's directory, and its hash is of that same file.
mkdir -p "$TEST_ROOT/elsewhere/docs"
# deps resolves the cwd's repository as the code repository, so the caller's directory must be one.
git init -q "$TEST_ROOT/elsewhere"
printf '### Task 1: A\n\n**Depends on:** none\n' > "$TEST_ROOT/elsewhere/docs/only-here.md"
out=$(cd "$TEST_ROOT/elsewhere" && bash "$SDD_STATE" deps --from docs/only-here.md "$dp/docs/plan.md" 2>/dev/null); rc=$?
want=$(git -C "$dp" hash-object "$TEST_ROOT/elsewhere/docs/only-here.md")
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=deps plan=${want:0:7} tasks=1" ]; then pass "--from outside the plan repository hashes the file it parsed"; else fail "--from relative to another cwd (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
printf '### Task 1: A\n\n**Depends on:** none\n\n### Task 2: B\n\n**Depends on:** none\n' > "$dp/docs/candidate.md"
printf '### Task 1: A\n\n**Depends on:** none\n' > "$TEST_ROOT/elsewhere/docs/candidate.md"
out=$(cd "$TEST_ROOT/elsewhere" && bash "$SDD_STATE" deps --from docs/candidate.md "$dp/docs/plan.md" 2>/dev/null); rc=$?
want=$(git -C "$dp" hash-object "$TEST_ROOT/elsewhere/docs/candidate.md")
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=deps plan=${want:0:7} tasks=1" ]; then pass "a same-named file in the plan repository does not stand in for the caller's --from"; else fail "same-named --from (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
echo "register: the plan line, siblings and the lock pair"
make_pair rg; rg_a=$PAIR_A
mkdir -p "$rg_a/docs"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rg_a/docs/plan.md"; : > "$rg_a/docs/spec.md"
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rg_a/docs/plan2.md"
git -C "$rg_a" add docs; git -C "$rg_a" commit -qm plans; git -C "$rg_a" push -q origin main 2>/dev/null
git -C "$rg_a" switch -q -c feat
run_state "$rg_a" sync docs/plan.md >/dev/null 2>&1; wsr=$(run_sdd_dir "$rg_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsr/progress.md"
out=$(run_state "$rg_a" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=feat" ] && grep -q "^plan: integration feat code-root [0-9a-f]\{7\} plan-ref feat plan-root [0-9a-f]\{7\} spec docs/spec.md$" "$wsr/progress.md"; then pass "register writes the plan line once"; else fail "register writes the plan line (rc=$rc: $out: $(grep '^plan:' "$wsr/progress.md" 2>/dev/null))"; fi
out=$(run_state "$rg_a" register docs/plan.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=feat" ] && [ "$(grep -c '^plan: integration' "$wsr/progress.md")" = 1 ]; then pass "a matching re-registration is a no-op"; else fail "matching re-registration (rc=$rc: $out)"; fi
out=$(run_state "$rg_a" register docs/plan.md --session s2 --integration other 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-branch expected=feat" ]; then pass "a different branch for a registered plan is wrong-branch"; else fail "wrong-branch (rc=$rc: $out)"; fi
wsr2=$(run_sdd_dir "$rg_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsr2/progress.md"
out=$(run_state "$rg_a" register docs/plan2.md --session s3 --integration feat2 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% plan=*}" = "status=spec-branch-mismatch expected=feat" ] && [ "${out##* plan=}" = "$(basename "$wsr")" ]; then pass "a sibling plan of the same spec must share the integration branch"; else fail "spec-branch-mismatch (rc=$rc: $out)"; fi
out=$(run_state "$rg_a" register docs/plan2.md --session s3 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ]; then pass "a sibling on the same branch registers"; else fail "sibling registers (rc=$rc: $out)"; fi
# A removal interrupted after its rename-aside leaves a sibling's dossier at plans/.removing-<ws>-<pid>; that plan is still open, so register compares it too.
make_pair rgt; rt_a=$PAIR_A
mkdir -p "$rt_a/docs"; : > "$rt_a/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rt_a/docs/plan.md"
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rt_a/docs/plan2.md"
git -C "$rt_a" add docs; git -C "$rt_a" commit -qm plans; git -C "$rt_a" switch -q -c feat
run_state "$rt_a" sync docs/plan.md >/dev/null 2>&1
wrt=$(run_sdd_dir "$rt_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wrt/progress.md"
run_state "$rt_a" register docs/plan.md --session s1 --integration feat >/dev/null 2>&1
wrt2=$(run_sdd_dir "$rt_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wrt2/progress.md"
tomb_rt="$(dirname "$wrt")/.removing-$(basename "$wrt")-4242"; mv "$wrt" "$tomb_rt"
git -C "$rt_a" switch -q -c feat2
out=$(run_state "$rt_a" register docs/plan2.md --session s2 --integration feat2 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=spec-branch-mismatch expected=feat plan=$(basename "$wrt")" ] && ! grep -q '^plan:' "$wrt2/progress.md"; then pass "a sibling left in a removal tomb on another branch is spec-branch-mismatch and nothing is written"; else fail "tombed sibling on another branch (rc=$rc: $out: $(grep '^plan:' "$wrt2/progress.md" 2>/dev/null))"; fi
git -C "$rt_a" switch -q feat
out=$(run_state "$rt_a" register docs/plan2.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=feat" ]; then pass "a sibling left in a removal tomb on the same branch does not block registration"; else fail "tombed sibling on the same branch (rc=$rc: $out)"; fi
rm -rf "$tomb_rt"
# verify: a named branch that is neither the integration branch nor a task branch.
git -C "$rg_a" switch -q -c stray
out=$(run_state "$rg_a" verify docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-branch expected=feat" ]; then pass "verify reports wrong-branch on a stray branch"; else fail "verify wrong-branch (rc=$rc: $out)"; fi
git -C "$rg_a" switch -q -c "feat.$(basename "$wsr" | sed 's/.*-//').task-1" feat
out=$(run_state "$rg_a" verify docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=ok" ]; then pass "verify accepts this plan's task branch"; else fail "verify task branch (rc=$rc: $out)"; fi
git -C "$rg_a" switch -q --detach feat
out=$(run_state "$rg_a" verify docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ]; then pass "verify accepts a detached checkout"; else fail "verify detached (rc=$rc: $out)"; fi
# A later session registers detached (the plan ref comes from the plan line) or from this plan's task branch; a first registration needs a named branch.
out=$(run_state "$rg_a" register docs/plan.md --session s9 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=feat" ]; then pass "a later session registers from a detached checkout"; else fail "detached re-registration (rc=$rc: $out)"; fi
git -C "$rg_a" switch -q "feat.$(basename "$wsr" | sed 's/.*-//').task-1"
out=$(run_state "$rg_a" register docs/plan.md --session s9 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ]; then pass "a session on this plan's task branch re-registers"; else fail "task-branch re-registration (rc=$rc: $out)"; fi
git -C "$rg_a" switch -q --detach feat
printf '# T\n\n**Spec:** docs/spec3.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$rg_a/docs/plan3.md"; : > "$rg_a/docs/spec3.md"
wsr3=$(run_sdd_dir "$rg_a" docs/plan3.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan3.md\n' > "$wsr3/progress.md"
out=$(run_state "$rg_a" register docs/plan3.md --session s9 --integration feat3 2>/dev/null); rc=$?
if [ "$rc" -eq 11 ] && [ "$out" = "status=detached-head repo=plan" ] && ! grep -q '^plan:' "$wsr3/progress.md"; then pass "a first registration needs a named branch to name the plan ref"; else fail "detached first registration (rc=$rc: $out)"; fi
rm -rf "$wsr3"; rm -f "$rg_a/docs/plan3.md" "$rg_a/docs/spec3.md"
git -C "$rg_a" switch -q feat
make_repo "$TEST_ROOT/foreign"
out=$(run_state "$rg_a" register docs/plan.md --session s2 --integration feat --code-repo "$TEST_ROOT/foreign" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "register refuses a code repository whose root is not the recorded code root"; else fail "register wrong-repo (rc=$rc: $out)"; fi
out=$(run_state "$rg_a" deps docs/plan.md --code-repo "$TEST_ROOT/foreign" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "deps refuses a foreign --code-repo once the plan line exists"; else fail "deps wrong-repo (rc=$rc: $out)"; fi
out=$(cd "$TEST_ROOT/foreign" && bash "$SDD_STATE" deps "$rg_a/docs/plan.md" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "deps run from a foreign repository without --code-repo is wrong-repo"; else fail "deps foreign cwd (rc=$rc: $out)"; fi
# A re-registration must match the whole plan line: the plan ref and the plan root too.
git -C "$rg_a" switch -q -c feat-b feat
out=$(run_state "$rg_a" register docs/plan.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-branch expected=feat repo=plan" ]; then pass "a plan repository on another branch than the recorded plan ref is wrong-branch repo=plan"; else fail "plan-ref mismatch (rc=$rc: $out)"; fi
git -C "$rg_a" switch -q feat
pl_orig=$(grep '^plan: integration' "$wsr/progress.md")
sed -i '' 's| plan-root [0-9a-f]* spec | plan-root 0000000 spec |' "$wsr/progress.md" 2>/dev/null || sed -i 's| plan-root [0-9a-f]* spec | plan-root 0000000 spec |' "$wsr/progress.md"
out=$(run_state "$rg_a" register docs/plan.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-repo expected=0000000 repo=plan" ]; then pass "a recorded plan root that is not this repository's is wrong-repo repo=plan"; else fail "plan-root mismatch (rc=$rc: $out)"; fi
sed -i '' "s|^plan: integration .*|$pl_orig|" "$wsr/progress.md" 2>/dev/null || sed -i "s|^plan: integration .*|$pl_orig|" "$wsr/progress.md"
# The plan in one repository and the code in another: the state lives with the plan, the plan line records both roots.
make_repo "$TEST_ROOT/sp"; make_repo "$TEST_ROOT/sc"; sp="$TEST_ROOT/sp"; sc="$TEST_ROOT/sc"
# Two repositories made in the same second would share a root commit id, and the root is what identifies the code repository.
git -C "$sc" commit -q --amend --allow-empty -m "code root"
mkdir -p "$sp/docs"; printf '# S\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$sp/docs/plan.md"; : > "$sp/docs/spec.md"; git -C "$sp" add docs; git -C "$sp" commit -qm plan; git -C "$sp" switch -q -c plans
git -C "$sc" switch -q -c feat
wssp=$(run_sdd_dir "$sp" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wssp/progress.md"
root_sc=$(git -C "$sc" rev-list --max-parents=0 HEAD | sort | head -n 1 | cut -c1-7); root_sp=$(git -C "$sp" rev-list --max-parents=0 HEAD | sort | head -n 1 | cut -c1-7)
out=$(cd "$sc" && bash "$SDD_STATE" register "$sp/docs/plan.md" --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=plans" ] && grep -q "^plan: integration feat code-root $root_sc plan-ref plans plan-root $root_sp spec docs/spec.md$" "$wssp/progress.md"; then pass "a split layout records the code root from the cwd and the plan ref from the plan repository"; else fail "split register (rc=$rc: $out: $(grep '^plan:' "$wssp/progress.md" 2>/dev/null))"; fi
out=$(run_state "$sp" register docs/plan.md --session s2 --integration feat --code-repo "$sc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=plans" ]; then pass "a re-registration from the plan repository with --code-repo matches"; else fail "split re-register (rc=$rc: $out)"; fi
out=$(run_state "$sp" register docs/plan.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ]; then pass "the plan repository itself is not the code repository"; else fail "split wrong-repo (rc=$rc: $out)"; fi
# A spec path with a space and a plan file name with a space: the plan line keeps the path as written, comparisons and status fields are percent-encoded.
make_pair sp2; sq_a=$PAIR_A
mkdir -p "$sq_a/docs"; : > "$sq_a/docs/design notes.md"
printf '# P\n\n**Spec:** docs/design notes.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$sq_a/docs/plan.md"
printf '# Q\n\n**Spec:** docs/design notes.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$sq_a/docs/old plan.md"
git -C "$sq_a" add docs; git -C "$sq_a" commit -qm plans; git -C "$sq_a" switch -q -c feat
run_state "$sq_a" sync docs/plan.md >/dev/null 2>&1
sq1=$(run_sdd_dir "$sq_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$sq1/progress.md"
sq2=$(run_sdd_dir "$sq_a" "docs/old plan.md" 2>/dev/null); printf '# SDD ledger — plan: docs/old plan.md\n' > "$sq2/progress.md"
out=$(run_state "$sq_a" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -q '^plan: integration feat code-root [0-9a-f]\{7\} plan-ref feat plan-root [0-9a-f]\{7\} spec docs/design notes.md$' "$sq1/progress.md"; then pass "a spec path with a space is written as the header has it"; else fail "spaced spec register (rc=$rc: $out: $(grep '^plan:' "$sq1/progress.md"))"; fi
out=$(run_state "$sq_a" register docs/plan.md --session s2 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=registered integration=feat plan-ref=feat" ]; then pass "a plan with a spaced spec path re-registers"; else fail "spaced spec re-register (rc=$rc: $out)"; fi
out=$(run_state "$sq_a" register "docs/old plan.md" --session s3 --integration feat2 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% plan=*}" = "status=spec-branch-mismatch expected=feat" ] && [ "${out##* plan=}" = "$(basename "$sq1")" ]; then pass "a sibling of a spaced spec on another branch is spec-branch-mismatch"; else fail "spaced spec sibling (rc=$rc: $out)"; fi
out=$(run_state "$sq_a" register "docs/old plan.md" --session s3 --integration feat 2>/dev/null); rc=$?
# Only the spaced workspace is registered now, so the mismatch must name it.
sed -i '' '/^plan: integration/d' "$sq1/progress.md" 2>/dev/null || sed -i '/^plan: integration/d' "$sq1/progress.md"
out=$(run_state "$sq_a" register docs/plan.md --session s4 --integration feat2 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out##* plan=}" = "$(basename "$sq2" | sed 's/ /%20/g')" ] && [ "${out##* plan=}" != "$(basename "$sq2")" ]; then pass "the plan= field names a spaced workspace percent-encoded"; else fail "spaced workspace encoding (rc=$rc: $out)"; fi
# register guards: a mistyped integration branch, a missing one, links, shallow clones and look-alike specs.
reg_repo() { # <path> <spec name>: a plan repository on branch feat with a ledger; prints the workspace
  make_repo "$1"; mkdir -p "$1/docs"
  printf '# P\n\n**Spec:** docs/%s\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' "$2" > "$1/docs/plan.md"; : > "$1/docs/$2"
  git -C "$1" add docs; git -C "$1" commit -qm plan; git -C "$1" switch -q -c feat
  run_state "$1" sync docs/plan.md >/dev/null 2>&1
  local w; w=$(run_sdd_dir "$1" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$w/progress.md"; printf '%s\n' "$w"
}
ty=$TEST_ROOT/ty; wty=$(reg_repo "$ty" spec.md)
out=$(run_state "$ty" register docs/plan.md --session s1 --integration typo 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-branch expected=feat" ] && ! grep -q '^plan:' "$wty/progress.md"; then pass "a mistyped integration branch on one repository is wrong-branch and writes nothing"; else fail "typo integration (rc=$rc: $out)"; fi
mc=$TEST_ROOT/mc; make_repo "$mc"
out=$(cd "$mc" && bash "$SDD_STATE" register "$ty/docs/plan.md" --session s1 --integration nothere 2>"$TEST_ROOT/ty.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "the integration branch nothere does not exist" "$TEST_ROOT/ty.err" && ! grep -q '^plan:' "$wty/progress.md"; then pass "an integration branch missing from the code repository is an error and writes nothing"; else fail "missing integration branch (rc=$rc: $out)"; fi
# A --code-repo that exists but is no repository is named, with a status line, like a missing one.
mkdir -p "$TEST_ROOT/notrepo-rg"
out=$(run_state "$ty" register docs/plan.md --session s1 --integration feat --code-repo "$TEST_ROOT/notrepo-rg" 2>"$TEST_ROOT/ty.notrepo.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "sdd-state: not a git repository: $TEST_ROOT/notrepo-rg" "$TEST_ROOT/ty.notrepo.err" && ! grep -q '^plan:' "$wty/progress.md"; then pass "a first registration whose --code-repo is no repository says so and writes nothing"; else fail "--code-repo not a repository (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ty.notrepo.err"))"; fi
# A workspace or a ledger replaced by a link is never written through.
mkdir -p "$TEST_ROOT/outside"; printf '# SDD ledger — plan: docs/plan.md\n' > "$TEST_ROOT/outside/progress.md"; cp "$TEST_ROOT/outside/progress.md" "$TEST_ROOT/outside/progress.orig"
rm -rf "$wty"; ln -s "$TEST_ROOT/outside" "$wty"
out=$(run_state "$ty" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && cmp -s "$TEST_ROOT/outside/progress.md" "$TEST_ROOT/outside/progress.orig"; then pass "a workspace replaced by a link is refused and the referent is untouched"; else fail "workspace link (rc=$rc: $out)"; fi
rm -f "$wty"; wty=$(run_sdd_dir "$ty" docs/plan.md 2>/dev/null); rm -f "$wty/progress.md"; ln -s "$TEST_ROOT/outside/progress.md" "$wty/progress.md"
out=$(run_state "$ty" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && cmp -s "$TEST_ROOT/outside/progress.md" "$TEST_ROOT/outside/progress.orig"; then pass "a ledger replaced by a link is refused and the referent is untouched"; else fail "ledger link (rc=$rc: $out)"; fi
# A shallow clone's root is a fetch boundary: register refuses it until it is unshallowed.
make_repo "$TEST_ROOT/shsrc"; git -C "$TEST_ROOT/shsrc" commit -q --allow-empty -m two; mkdir -p "$TEST_ROOT/shsrc/docs"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/shsrc/docs/plan.md"; : > "$TEST_ROOT/shsrc/docs/spec.md"; git -C "$TEST_ROOT/shsrc" add docs; git -C "$TEST_ROOT/shsrc" commit -qm three
git clone -q --depth 1 "file://$TEST_ROOT/shsrc" "$TEST_ROOT/shc" 2>/dev/null; git -C "$TEST_ROOT/shc" switch -q -c feat
run_state "$TEST_ROOT/shc" sync docs/plan.md >/dev/null 2>&1; wshc=$(run_sdd_dir "$TEST_ROOT/shc" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wshc/progress.md"
out=$(run_state "$TEST_ROOT/shc" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=shallow-source repo=code" ] && ! grep -q '^plan:' "$wshc/progress.md"; then pass "a shallow code repository is refused"; else fail "shallow code (rc=$rc: $out)"; fi
git clone -q --depth 1 "file://$TEST_ROOT/shsrc" "$TEST_ROOT/shp" 2>/dev/null
run_state "$TEST_ROOT/shp" sync docs/plan.md >/dev/null 2>&1; wshp=$(run_sdd_dir "$TEST_ROOT/shp" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wshp/progress.md"
make_repo "$TEST_ROOT/shk"; git -C "$TEST_ROOT/shk" switch -q -c feat
out=$(cd "$TEST_ROOT/shk" && bash "$SDD_STATE" register "$TEST_ROOT/shp/docs/plan.md" --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=shallow-source repo=plan" ] && ! grep -q '^plan:' "$wshp/progress.md"; then pass "a shallow plan repository in a split layout is refused"; else fail "shallow plan (rc=$rc: $out)"; fi
git -C "$TEST_ROOT/shc" fetch -q --unshallow 2>/dev/null
out=$(run_state "$TEST_ROOT/shc" register docs/plan.md --session s1 --integration feat 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ]; then pass "after an unshallow the same registration succeeds"; else fail "unshallowed register (rc=$rc: $out)"; fi
# Specs that differ only by a literal %20 are different specs.
make_repo "$TEST_ROOT/dd"; mkdir -p "$TEST_ROOT/dd/docs"
printf '# P\n\n**Spec:** docs/a b.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/dd/docs/pa.md"
printf '# P\n\n**Spec:** docs/a%%20b.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/dd/docs/pb.md"
git -C "$TEST_ROOT/dd" add docs; git -C "$TEST_ROOT/dd" commit -qm plans; git -C "$TEST_ROOT/dd" switch -q -c feat
for pn in pa pb; do run_state "$TEST_ROOT/dd" sync docs/$pn.md >/dev/null 2>&1; w=$(run_sdd_dir "$TEST_ROOT/dd" docs/$pn.md 2>/dev/null); printf '# SDD ledger — plan: docs/%s.md\n' "$pn" > "$w/progress.md"; done
out=$(run_state "$TEST_ROOT/dd" register docs/pa.md --session s1 --integration feat 2>/dev/null); rc1=$?
git -C "$TEST_ROOT/dd" switch -q -c feat2 feat
out2=$(run_state "$TEST_ROOT/dd" register docs/pb.md --session s2 --integration feat2 2>/dev/null); rc2=$?
if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ]; then pass "specs docs/a b.md and docs/a%20b.md are not siblings"; else fail "look-alike specs (rc $rc1 $rc2: $out / $out2)"; fi
# Linked worktrees of one repository are one repository: the plan ref must still be the integration branch.
lw=$TEST_ROOT/lw; wlw=$(reg_repo "$lw" spec.md)
git -C "$lw" worktree add -q "$TEST_ROOT/lw-linked" -b other 2>/dev/null
out=$(run_state "$lw" register docs/plan.md --session s1 --integration other --code-repo "$TEST_ROOT/lw-linked" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "$out" = "status=wrong-branch expected=feat" ] && ! grep -q '^plan:' "$wlw/progress.md"; then pass "a linked worktree of the plan repository is the same repository: a mismatched integration is wrong-branch"; else fail "linked worktree mismatch (rc=$rc: $out)"; fi
out=$(run_state "$lw" register docs/plan.md --session s1 --integration feat --code-repo "$TEST_ROOT/lw-linked" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -q '^plan: integration feat code-root [0-9a-f]\{7\} plan-ref feat ' "$wlw/progress.md"; then pass "the same call with the plan's branch registers"; else fail "linked worktree register (rc=$rc: $out: $(grep '^plan:' "$wlw/progress.md"))"; fi
git -C "$lw" worktree remove --force "$TEST_ROOT/lw-linked" 2>/dev/null
# Two sibling registrations with different branches through a barrier: exactly one succeeds.
git -C "$rg_a" switch -q feat
rm -rf "$wsr2"; wsr2=$(run_sdd_dir "$rg_a" docs/plan2.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsr2/progress.md"
sed -i '' '/^plan: integration/d' "$wsr/progress.md" 2>/dev/null || sed -i '/^plan: integration/d' "$wsr/progress.md"
co_r=$(dirname "$(dirname "$wsr")")
: > "$co_r/.register-before-write-pause"
( cd "$rg_a" && HYPERPOWERS_TEST_PAUSE_AT=register-before-write bash "$SDD_STATE" register docs/plan.md --session s1 --integration feat > "$TEST_ROOT/rg.1" 2>/dev/null; echo $? > "$TEST_ROOT/rg.1rc" ) &
n=0; while [ ! -e "$co_r/.register-before-write-paused" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
( cd "$rg_a" && bash "$SDD_STATE" register docs/plan2.md --session s3 --integration feat2 > "$TEST_ROOT/rg.2" 2>/dev/null; echo $? > "$TEST_ROOT/rg.2rc" ) &
sleep 0.5; rm -f "$co_r/.register-before-write-pause"; wait
r1=$(cat "$TEST_ROOT/rg.1rc"); r2=$(cat "$TEST_ROOT/rg.2rc")
if { [ "$r1" = 0 ] && [ "$r2" = 9 ]; } || { [ "$r1" = 9 ] && [ "$r2" = 0 ]; }; then pass "two sibling registrations with different branches: exactly one succeeds"; else fail "registration race (rcs $r1 $r2: $(cat "$TEST_ROOT/rg.1") / $(cat "$TEST_ROOT/rg.2"))"; fi
# The lock pair in ascending key order, roles swapped between two operations.
make_repo "$TEST_ROOT/lk1"; make_repo "$TEST_ROOT/lk2"
# HP_LOCK_DIR2 is the first-taken (lower-key) lock. The pause files make the barrier real: without them the first holder would finish before the second starts.
for lkr in lk1 lk2; do : > "$( . "$LIB"; hp_checkout_path "$TEST_ROOT/$lkr" ).lock-pair-between-pause"; done
( . "$LIB"; HYPERPOWERS_TEST_PAUSE_AT=lock-pair-between hp_lock_pair "$TEST_ROOT/lk1" "$TEST_ROOT/lk2" > /dev/null 2>&1; echo "$HP_LOCK_DIR2" > "$TEST_ROOT/lk.first"; hp_unlock ) &
sleep 0.3
( . "$LIB"; hp_lock_pair "$TEST_ROOT/lk2" "$TEST_ROOT/lk1" > /dev/null 2>&1; echo "$HP_LOCK_DIR2" > "$TEST_ROOT/lk.second"; hp_unlock ) &
sleep 0.3; rm -f "$XDG_CACHE_HOME"/hyperpowers/state/*.lock-pair-between-pause 2>/dev/null; wait
k1=$(state_key "$TEST_ROOT/lk1"); k2=$(state_key "$TEST_ROOT/lk2"); lower=$k1; [ "$k1" \< "$k2" ] || lower=$k2
if [ "$(basename "$(cat "$TEST_ROOT/lk.first")" .lock)" = "$lower" ] && [ "$(basename "$(cat "$TEST_ROOT/lk.second")" .lock)" = "$lower" ]; then pass "hp_lock_pair takes the lower key first whichever role each repository plays"; else fail "lock pair order ($(cat "$TEST_ROOT/lk.first") / $(cat "$TEST_ROOT/lk.second") lower=$lower)"; fi
# register records the code root of the integration branch, not of the code checkout's HEAD: a checkout on an unrelated orphan branch at registration would otherwise leave a code root that verify and next refuse once the integration branch is checked out.
e2p="$TEST_ROOT/e2p"; make_repo "$e2p"; git -C "$e2p" switch -q -c plans
mkdir -p "$e2p/docs"; : > "$e2p/docs/spec.md"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n' > "$e2p/docs/plan.md"; git -C "$e2p" add docs; git -C "$e2p" commit -qm plan
e2c="$TEST_ROOT/e2c"; make_repo "$e2c"; git -C "$e2c" commit -q --amend --allow-empty -m "code root"; ra_e2=$(git -C "$e2c" rev-parse main)
git -C "$e2c" switch -q --orphan side; git -C "$e2c" commit -q --allow-empty -m "side root"
wse2=$(run_sdd_dir "$e2p" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wse2/progress.md"
out=$(run_state "$e2p" register docs/plan.md --session s1 --integration main --code-repo "$e2c" 2>/dev/null); rc=$?
git -C "$e2c" switch -q main
out1=$(run_state "$e2p" verify docs/plan.md --code-repo "$e2c" 2>/dev/null); rc1=$?
out2=$(run_state "$e2p" next docs/plan.md --session s1 --code-repo "$e2c" 2>/dev/null); rc2=$?
if [ "$rc" -eq 0 ] && grep -q "^plan: integration main code-root ${ra_e2:0:7} " "$wse2/progress.md" && [ "$rc1" -eq 0 ] && [ "$out1" = "status=ok tasks=0" ] && [ "$rc2" -eq 0 ] && [ "${out2%% plan=*}" = "status=next tasks=1 own-blocked=none" ]; then pass "register records the integration branch's code root, not the checkout's HEAD, and verify and next accept the integration checkout"; else fail "register records the integration branch's code root, not the checkout's HEAD, and verify and next accept the integration checkout (register rc=$rc: $out; verify rc=$rc1: $out1; next rc=$rc2: $out2; $(grep '^plan: ' "$wse2/progress.md"))"; fi
# register reads the integration branch's root under the lock: a branch created while register is paused before its write, with the code checkout on an unrelated orphan history, records the branch's root and not the checkout's.
f1p="$TEST_ROOT/f1p"; make_repo "$f1p"; git -C "$f1p" switch -q -c plans
mkdir -p "$f1p/docs"; : > "$f1p/docs/spec.md"; printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n' > "$f1p/docs/plan.md"; git -C "$f1p" add docs; git -C "$f1p" commit -qm plan
f1c="$TEST_ROOT/f1c"; make_repo "$f1c"; git -C "$f1c" commit -q --amend --allow-empty -m "code root"; ra_f1=$(git -C "$f1c" rev-parse main)
git -C "$f1c" switch -q --orphan side; git -C "$f1c" commit -q --allow-empty -m "side root"; rs_f1=$(git -C "$f1c" rev-parse side)
wsf1=$(run_sdd_dir "$f1p" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsf1/progress.md"
co_f1=$(dirname "$(dirname "$wsf1")"); : > "$co_f1/.register-before-write-pause"
( cd "$f1p" && HYPERPOWERS_TEST_PAUSE_AT=register-before-write bash "$SDD_STATE" register docs/plan.md --session s1 --integration feat1 --code-repo "$f1c" > "$TEST_ROOT/f1.out" 2>/dev/null; echo $? > "$TEST_ROOT/f1.rc" ) &
n=0; while [ ! -e "$co_f1/.register-before-write-paused" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
f1_seen=0; [ -e "$co_f1/.register-before-write-paused" ] && f1_seen=1
git -C "$f1c" branch feat1 main
rm -f "$co_f1/.register-before-write-pause"; wait
if [ "$f1_seen" -eq 1 ] && [ "$(cat "$TEST_ROOT/f1.rc")" = 0 ] && [ "$(cat "$TEST_ROOT/f1.out")" = "status=registered integration=feat1 plan-ref=plans" ] && grep -q "^plan: integration feat1 code-root ${ra_f1:0:7} " "$wsf1/progress.md"; then pass "register reads the integration branch's root under the lock, so a branch created while it is paused records its own root"; else fail "register reads the integration branch's root under the lock (seen=$f1_seen rc=$(cat "$TEST_ROOT/f1.rc" 2>/dev/null): $(cat "$TEST_ROOT/f1.out" 2>/dev/null); orphan=${rs_f1:0:7}; $(grep '^plan: ' "$wsf1/progress.md"))"; fi

state_suite_status
