#!/usr/bin/env bash
# SDD state: deps: path keys, the merge-expected scope, --from, and deps around the first start.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "deps: path keys, scope and --from"
deps_fixture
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
