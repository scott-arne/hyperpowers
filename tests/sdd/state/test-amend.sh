#!/usr/bin/env bash
# SDD state branch: amend, the plan ref's only writer.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "amend: the plan ref's only writer"
make_pair am; am_a=$PAIR_A
mkdir -p "$am_a/docs"; : > "$am_a/docs/spec.md"
cat > "$am_a/docs/plan.md" <<'PLAN'
# P

**Spec:** docs/spec.md

### Task 1: A

**Risk tier:** standard

**Depends on:** none

**Files:**
- Modify: `src/x.sh`

### Task 2: B

**Risk tier:** standard

**Depends on:** none

**Files:**
- Modify: `src/y.sh`
PLAN
git -C "$am_a" add docs; git -C "$am_a" commit -qm plan; git -C "$am_a" push -q origin main 2>/dev/null; git -C "$am_a" switch -q -c feat
run_state "$am_a" sync docs/plan.md >/dev/null 2>&1; wsam=$(run_sdd_dir "$am_a" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsam/progress.md"; run_state "$am_a" register docs/plan.md --session s1 --integration feat >/dev/null
base_am=$(git -C "$am_a" rev-parse feat:docs/plan.md); head_am=$(git -C "$am_a" rev-parse feat)
sed 's/^- Modify: `src\/y.sh`$/- Modify: `src\/x.sh`/' "$am_a/docs/plan.md" > "$TEST_ROOT/am.cand1"
make_repo "$TEST_ROOT/foreign-am"
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand1" --base "$base_am" --code-repo "$TEST_ROOT/foreign-am" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$head_am" ]; then pass "amend refuses a foreign --code-repo before anything moves"; else fail "amend wrong-repo (rc=$rc: $out)"; fi
out=$(cd "$TEST_ROOT/foreign-am" && bash "$SDD_STATE" amend "$am_a/docs/plan.md" --from "$TEST_ROOT/am.cand1" --base "$base_am" 2>/dev/null); rc=$?
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$head_am" ]; then pass "amend run from a foreign repository without --code-repo is wrong-repo"; else fail "amend foreign cwd (rc=$rc: $out)"; fi
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand1" --base "$base_am" 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "${out%% plan=*}" = "status=conflicts" ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=src/x.sh' && [ "$(git -C "$am_a" rev-parse feat)" = "$head_am" ]; then pass "an amendment with an undeclared overlap publishes nothing"; else fail "amend conflicts (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# The session id from the environment goes into the amendment's ledger line: one with a newline would write a line of its own, so it is refused before anything moves.
out=$(cd "$am_a" && HYPERPOWERS_SESSION_ID=$'s1\nTask 9: complete' bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/am.cand1" --base "$base_am" --accept 'tasks=1,2 path=src/x.sh' --message "x twice" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$head_am" ] && ! grep -q '^Task 9: complete' "$wsam/progress.md"; then pass "amend refuses a session id with a newline before anything moves"; else fail "amend with a newline session id (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand1" --base "$base_am" --accept 'tasks=1,2 path=src/x.sh' --message "x twice" 2>/dev/null); rc=$?
new_head=$(git -C "$am_a" rev-parse feat)
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$new_head" != "$head_am" ] && [ "$(git -C "$am_a" rev-parse "$new_head^")" = "$head_am" ] && [ "$(git -C "$am_a" show feat:docs/plan.md | grep -c 'src/x.sh')" = 2 ] && [ "$(git -C "$am_a" diff --name-only "$head_am" "$new_head")" = "docs/plan.md" ] && grep -q '^scan: accepted-overlap tasks=1,2 path=src/x.sh$' "$wsam/progress.md" && grep -q '^plan: amended [0-9a-f]\{7\} by .*: x twice$' "$wsam/progress.md" && { [ ! -d "$wsam/amends" ] || [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ]; }; then pass "an accepted amendment publishes one plan-only commit and its acceptance line"; else fail "amend accepted (rc=$rc: $out)"; fi
# The first session's worktree has the plan ref checked out: the amendment is written into its index and file too, so git status there does not read it as reverted.
nb_am=$(git -C "$am_a" rev-parse feat:docs/plan.md)
if [ -z "$(git -C "$am_a" status --porcelain)" ] && [ "$(git -C "$am_a" rev-parse :docs/plan.md)" = "$nb_am" ] && [ "$(git -C "$am_a" hash-object docs/plan.md)" = "$nb_am" ]; then pass "the worktree on the plan ref holds the amended plan in its index and file"; else fail "worktree refreshed ($(git -C "$am_a" status --porcelain | tr '\n' '|'))"; fi
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand1" --base "$base_am" 2>/dev/null); rc=$?
if [ "$rc" -eq 14 ] && [ "${out%% current=*}" = "status=stale base=${base_am:0:7}" ]; then pass "an amendment from an old base is stale"; else fail "stale (rc=$rc: $out)"; fi
base2=$(git -C "$am_a" rev-parse feat:docs/plan.md)
sed 's/^\*\*Depends on:\*\* none$/**Depends on:** Task 2/' "$TEST_ROOT/am.cand1" > "$TEST_ROOT/am.cycle"
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cycle" --base "$base2" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "${out%% *}" = "status=invalid" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$new_head" ]; then pass "an invalid graph is refused before anything moves"; else fail "invalid (rc=$rc: $out)"; fi
# A worktree on the plan ref whose copy is not the base would carry a revert of the amendment forward: refused, nothing moves, and the edit stays.
sed 's/^### Task 1: A$/### Task 1: A0/' "$TEST_ROOT/am.cand1" > "$TEST_ROOT/am.edit"
printf 'local edit\n' >> "$am_a/docs/plan.md"; edited_am=$(git -C "$am_a" hash-object docs/plan.md)
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.edit" --base "$base2" 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$am_a" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$new_head" ] && [ "$(git -C "$am_a" hash-object docs/plan.md)" = "$edited_am" ] && [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ]; then pass "a worktree on the plan ref with an edit to the plan refuses the amendment as checked-out"; else fail "edited worktree (rc=$rc: $out)"; fi
git -C "$am_a" show feat:docs/plan.md > "$am_a/docs/plan.md"
# A crash after the swap: the record carries a new acceptance the ledger lacks; deps --check and a fresh amendment in that window honour it; the retry finishes the lines.
awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/w.sh`" }' "$TEST_ROOT/am.cand1" > "$TEST_ROOT/am.cand3"
( cd "$am_a" && HYPERPOWERS_TEST_CRASH_AT=amend-after-swap bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/am.cand3" --base "$base2" --accept 'tasks=1,2 path=src/w.sh' --message "w twice" >/dev/null 2>&1 ); rc=$?
rec=$(ls "$wsam/amends/" 2>/dev/null | head -n 1)
if [ "$rc" -eq 99 ] && [ -n "$rec" ] && grep -q '^accept=tasks=1,2 path=src/w.sh$' "$wsam/amends/$rec" && [ "$(git -C "$am_a" show feat:docs/plan.md | grep -c 'src/w.sh')" = 2 ] && ! grep -q 'path=src/w.sh' "$wsam/progress.md"; then pass "the crash seam stops after the swap with the record in place"; else fail "crash after swap (rc=$rc rec=$rec)"; fi
if [ "$(git -C "$am_a" rev-parse :docs/plan.md)" = "$base2" ] && [ "$(git -C "$am_a" hash-object docs/plan.md)" = "$base2" ]; then pass "a crash after the swap leaves the worktree on the plan ref at the base"; else fail "worktree after the crash ($(git -C "$am_a" status --porcelain | tr '\n' '|'))"; fi
out=$(run_state "$am_a" deps docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ]; then pass "deps --check honours an acceptance that only the amendment record holds"; else fail "record acceptance honoured (rc=$rc: $out)"; fi
# The base is the seven-character plan= token deps prints, as the skill text passes it.
base2b=$(run_state "$am_a" deps docs/plan.md 2>/dev/null | sed -n 's/^status=deps plan=\([0-9a-f]*\) .*/\1/p')
sed 's/^### Task 2: B$/### Task 2: B2/' "$TEST_ROOT/am.cand3" > "$TEST_ROOT/am.cand3b"
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand3b" --base "$base2b" --message "rename" 2>/dev/null); rc=$?
if [ "${#base2b}" = 7 ] && [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$am_a" show feat:docs/plan.md | grep -c 'Task 2: B2')" = 1 ]; then pass "a fresh amendment inside the crash window, from the seven-character plan= token, honours the surviving record's acceptance"; else fail "fresh amendment in the window (rc=$rc base=$base2b: $(printf '%s' "$out" | tr '\n' '|'))"; fi
if [ -z "$(git -C "$am_a" status --porcelain)" ] && [ "$(git -C "$am_a" rev-parse :docs/plan.md)" = "$(git -C "$am_a" rev-parse feat:docs/plan.md)" ]; then pass "an amendment in the crash window first brings the worktree to the published plan, then to its own"; else fail "worktree in the window ($(git -C "$am_a" status --porcelain | tr '\n' '|'))"; fi
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand3b" --base 0000000 2>/dev/null); rc=$?
if [ "$rc" -eq 14 ] && [ "${out%% current=*}" = "status=stale base=0000000" ]; then pass "a base no object matches is stale"; else fail "unknown base (rc=$rc: $out)"; fi
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand3" --base "$base2" --accept 'tasks=1,2 path=src/w.sh' --message "w twice" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && grep -q '^scan: accepted-overlap tasks=1,2 path=src/w.sh$' "$wsam/progress.md" && grep -q ': w twice$' "$wsam/progress.md" && [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ]; then pass "the retry completes the ledger lines and removes the record"; else fail "retry completes (rc=$rc: $out)"; fi
# Refused under a held lease.
printf 'Task 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' >> "$wsam/progress.md"
run_state "$am_a" claim docs/plan.md final --session s1 >/dev/null
base3=$(git -C "$am_a" rev-parse feat:docs/plan.md)
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand3" --base "$base3" 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=lease:s1" ]; then pass "an amendment is refused while the branch lease is held"; else fail "amend under lease (rc=$rc: $out)"; fi
# Under a closing lease the refusal is branch-closing, before anything else.
lease_am=$(ls "$STATE_ROOT/$(state_key "$am_a").final-"* | head -n 1)
sed 's/^closing=.*/closing=1/' "$lease_am" > "$lease_am.new" && mv -f "$lease_am.new" "$lease_am"
out=$(run_state "$am_a" amend docs/plan.md --from "$TEST_ROOT/am.cand3" --base "$base3" 2>/dev/null); rc=$?
if [ "$rc" -eq 15 ] && [ "$out" = "status=branch-closing" ]; then pass "a closing lease refuses an amendment as branch-closing"; else fail "amend branch-closing (rc=$rc: $out)"; fi
run_state "$am_a" claim docs/plan.md final --session s1 --release >/dev/null
# A lost compare-and-swap: a writer moves the plan ref between the record and the swap. While a worktree has the plan ref checked out the amendment is refused as checked-out, because that writer left the worktree at the old head; with none, a moved head with the same plan is recomputed, and one whose plan changed is stale. Neither leaves a record.
head3=$(git -C "$am_a" rev-parse feat)
adv_am=$(git -C "$am_a" commit-tree "$(git -C "$am_a" rev-parse "feat^{tree}")" -p "$head3" -m "advance" 2>/dev/null)
sed 's/^### Task 1: A$/### Task 1: A1/' "$TEST_ROOT/am.cand3" > "$TEST_ROOT/am.cand4"
idx_am=$(git -C "$am_a" ls-files -s)
out=$(cd "$am_a" && HYPERPOWERS_TEST_WRITER_AT="amend-before-swap:$adv_am" bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/am.cand4" --base "$base3" --accept 'tasks=1,2 path=src/x.sh' --message "a1" 2>"$TEST_ROOT/am.lost.err"); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$am_a" ] && grep -qF "the plan ref feat moved during the amendment while $am_a has it checked out; bring that worktree to the new head, then run the same amend again" "$TEST_ROOT/am.lost.err" && [ "$(git -C "$am_a" rev-parse feat)" = "$adv_am" ] && [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ] && [ "$(git -C "$am_a" ls-files -s)" = "$idx_am" ]; then pass "a lost swap while a worktree has the plan ref checked out is refused as checked-out, the index untouched"; else fail "a lost swap while a worktree has the plan ref checked out is refused as checked-out, the index untouched (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/am.lost.err"))"; fi
git -C "$am_a" switch -q --detach
adv2_am=$(git -C "$am_a" commit-tree "$(git -C "$am_a" rev-parse "feat^{tree}")" -p "$(git -C "$am_a" rev-parse feat)" -m "advance again" 2>/dev/null)
out=$(cd "$am_a" && HYPERPOWERS_TEST_WRITER_AT="amend-before-swap:$adv2_am" bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/am.cand4" --base "$base3" --accept 'tasks=1,2 path=src/x.sh' --message "a1" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$am_a" rev-parse "feat^")" = "$adv2_am" ] && [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ]; then pass "a lost swap is recomputed on the moved head"; else fail "amend lost swap (rc=$rc: $out parent=$(git -C "$am_a" rev-parse "feat^" 2>/dev/null))"; fi
# That call restated an acceptance the ledger already held: allowed, since the overlap is the candidate's, and written once.
if [ "$(grep -c '^scan: accepted-overlap tasks=1,2 path=src/x.sh$' "$wsam/progress.md")" = 1 ]; then pass "an acceptance the ledger already holds is allowed and not written twice"; else fail "restated acceptance ($(grep -c 'path=src/x.sh$' "$wsam/progress.md"))"; fi
base4=$(git -C "$am_a" rev-parse feat:docs/plan.md)
sed 's/^### Task 2: B$/### Task 2: B3/' "$TEST_ROOT/am.cand4" > "$TEST_ROOT/am.cand5"
sed 's/^### Task 2: B$/### Task 2: B9/' "$TEST_ROOT/am.cand4" > "$TEST_ROOT/am.other"
other_blob=$(git -C "$am_a" hash-object -w "$TEST_ROOT/am.other")
other_tree=$(GIT_INDEX_FILE="$TEST_ROOT/am.index" sh -c 'git -C "$1" read-tree "$2" && git -C "$1" update-index --add --cacheinfo 100644,"$3",docs/plan.md && git -C "$1" write-tree' _ "$am_a" feat "$other_blob")
other_commit=$(git -C "$am_a" commit-tree "$other_tree" -p "$(git -C "$am_a" rev-parse feat)" -m "other amendment")
out=$(cd "$am_a" && HYPERPOWERS_TEST_WRITER_AT="amend-before-swap:$other_commit" bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/am.cand5" --base "$base4" --accept 'tasks=1,2 path=src/x.sh' --message "b3" 2>/dev/null); rc=$?
if [ "$rc" -eq 14 ] && [ "${out%% current=*}" = "status=stale base=${base4:0:7}" ] && [ "$(git -C "$am_a" rev-parse feat)" = "$other_commit" ] && [ -z "$(ls -A "$wsam/amends" 2>/dev/null)" ]; then pass "a swap lost to a plan change is stale and leaves no record behind"; else fail "lost swap stale (rc=$rc: $out)"; fi
# An amendment record whose commit is not on the plan ref counts for nothing.
awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/z.sh`" }' "$TEST_ROOT/am.cand5" > "$TEST_ROOT/am.cand6"
dangling=$(git -C "$am_a" commit-tree "$(git -C "$am_a" rev-parse "feat^{tree}")" -p "$head3" -m dangling)
mkdir -p "$wsam/amends"; printf 'base=%s\nblob=%s\ncommit=%s\naccept=tasks=1,2 path=src/z.sh\n' "$base4" "$(git -C "$am_a" hash-object "$TEST_ROOT/am.cand6")" "$dangling" > "$wsam/amends/unpublished"
out=$(run_state "$am_a" deps --from "$TEST_ROOT/am.cand6" docs/plan.md --check 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=src/z.sh'; then pass "an amendment record whose commit is not on the plan ref suppresses nothing"; else fail "unpublished record (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
rm -f "$wsam/amends/unpublished"
# The refusals and recoveries around the plain flow, in a repository of their own.
make_pair ad; ad_a=$PAIR_A
mkdir -p "$ad_a/docs"; : > "$ad_a/docs/spec.md"
git -C "$am_a" show "$head_am:docs/plan.md" > "$ad_a/docs/plan.md"
git -C "$ad_a" add docs; git -C "$ad_a" commit -qm plan; git -C "$ad_a" push -q origin main 2>/dev/null; git -C "$ad_a" switch -q -c feat
run_state "$ad_a" sync docs/plan.md >/dev/null 2>&1; wsad=$(run_sdd_dir "$ad_a" docs/plan.md 2>/dev/null)
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md); h_ad=$(git -C "$ad_a" rev-parse feat)
sed 's/^### Task 1: A$/### Task 1: A1/' "$ad_a/docs/plan.md" > "$TEST_ROOT/ad.c1"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c1" --base "$b_ad" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace" ] && [ ! -e "$wsad/progress.md" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ]; then pass "an amendment without a ledger is no-workspace and creates none"; else fail "amend no-workspace (rc=$rc: $out)"; fi
printf '# SDD ledger — plan: docs/plan.md\n' > "$wsad/progress.md"; run_state "$ad_a" register docs/plan.md --session s1 --integration feat >/dev/null
# An acceptance in any spelling but the ledger's would suppress a conflict now that every later check reports again.
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c1" --base "$b_ad" --accept 'conflict tasks=1,2 shares=src/x.sh' 2>/dev/null); rc=$?
out2=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c1" --base "$b_ad" --accept "$(printf 'tasks=1,2 path=src/x.sh\nplan: amended')" 2>/dev/null); rc2=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$rc2" -eq 2 ] && [ -z "$out2" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ]; then pass "an --accept not spelled tasks=A,B path=P or interface=I is a usage error"; else fail "accept spelling (rc=$rc/$rc2: $out$out2)"; fi
# The subject is written as a ledger line; a newline in it would write a second one.
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c1" --base "$b_ad" --message "$(printf 'x\nTask 1: complete')" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && ! grep -q '^Task 1: complete' "$wsad/progress.md" && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ]; then pass "a --message with a newline is a usage error"; else fail "newline message (rc=$rc: $out)"; fi
# A relative --from is read from the caller's directory, for the hash and the parse alike.
mkdir -p "$TEST_ROOT/ad-rel"; cp "$TEST_ROOT/ad.c1" "$TEST_ROOT/ad-rel/c1.md"
out=$(cd "$TEST_ROOT/ad-rel" && bash "$SDD_STATE" amend "$ad_a/docs/plan.md" --from c1.md --base "$b_ad" --code-repo "$ad_a" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c1")" ]; then pass "a relative --from is read from the caller's directory"; else fail "relative --from (rc=$rc: $out)"; fi
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
# An acceptance matches a whole conflict line: with src/x.sh and src/x.shell both shared, accepting the first leaves the second.
sed 's/^- Modify: `src\/y.sh`$/- Modify: `src\/x.sh`/' "$TEST_ROOT/ad.c1" | awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/x.shell`" }' > "$TEST_ROOT/ad.prefix"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.prefix" --base "$b_ad" --accept 'tasks=1,2 path=src/x.sh' 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "status=conflicts plan=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.prefix" | cut -c1-7) count=1
conflict tasks=1,2 shares=src/x.shell" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$b_ad" ]; then pass "an acceptance suppresses only the whole conflict line it names"; else fail "whole-line accept (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# An abbreviation two objects share cannot be compared: node finds a blob whose id begins like the base's.
pre_ad=${b_ad:0:4}
node -e 'const c=require("crypto");const p=process.argv[1];for(let i=0;;i++){const s="x"+i+"\n";if(c.createHash("sha1").update("blob "+Buffer.byteLength(s)+"\0"+s).digest("hex").startsWith(p)){process.stdout.write(s);break;}}' "$pre_ad" > "$TEST_ROOT/ad.collide"
git -C "$ad_a" hash-object -w "$TEST_ROOT/ad.collide" >/dev/null
sed 's/^### Task 2: B$/### Task 2: B1/' "$TEST_ROOT/ad.c1" > "$TEST_ROOT/ad.c2"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c2" --base "$pre_ad" 2>"$TEST_ROOT/ad.amb.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'is ambiguous; pass the full blob id' "$TEST_ROOT/ad.amb.err" && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$b_ad" ]; then pass "an ambiguous --base is an error with the full-id command"; else fail "ambiguous base (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.amb.err"))"; fi
# A lease without session= names no holder: an error naming the file, never a free branch.
lease_ad="$STATE_ROOT/$(state_key "$ad_a").final-$(printf 'refs/heads/feat' | git -C "$ad_a" hash-object --stdin | cut -c1-12)"
printf 'host=h\nplan=%s\nbranch=feat\ntime=t\nclosing=0\n' "$(basename "$wsad")" > "$lease_ad"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c2" --base "$b_ad" 2>"$TEST_ROOT/ad.lease.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "$lease_ad" "$TEST_ROOT/ad.lease.err" && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$b_ad" ]; then pass "a lease without session= refuses the amendment as an error naming the file"; else fail "sessionless lease (rc=$rc: $out)"; fi
rm -f "$lease_ad"
# A plan ref that does not carry the plan file is an error, not a stale base.
h_ad=$(git -C "$ad_a" rev-parse feat); git -C "$ad_a" update-ref refs/heads/feat "$(git -C "$ad_a" rev-list --max-parents=0 feat)"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c2" --base "$b_ad" 2>"$TEST_ROOT/ad.carry.err"); rc=$?
git -C "$ad_a" update-ref refs/heads/feat "$h_ad"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'does not carry docs/plan.md' "$TEST_ROOT/ad.carry.err" && [ -z "$(ls -A "$wsad/amends" 2>/dev/null)" ]; then pass "a plan ref without the plan file is an error"; else fail "plan ref without the plan (rc=$rc: $out)"; fi
# A crash between the swap and the worktree refresh is finished by the same amend run again.
( cd "$ad_a" && HYPERPOWERS_TEST_CRASH_AT=amend-after-swap bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/ad.c2" --base "$b_ad" --message c2 >/dev/null 2>&1 ); rc=$?
n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c2")
if [ "$rc" -eq 99 ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$n_ad" ] && [ "$(git -C "$ad_a" rev-parse :docs/plan.md)" = "$b_ad" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$b_ad" ]; then pass "after the crash the worktree still holds the base"; else fail "crash leaves the base (rc=$rc)"; fi
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c2" --base "$b_ad" --message c2 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && [ "$(git -C "$ad_a" rev-parse :docs/plan.md)" = "$n_ad" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$n_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "the retry refreshes the worktree and finishes the record"; else fail "retry refreshes (rc=$rc: $out: $(git -C "$ad_a" status --porcelain | tr '\n' '|'))"; fi
# A refresh that fails after the swap keeps the record, so the same amend run again finishes it.
b_ad=$n_ad; sed 's/^### Task 2: B1$/### Task 2: B2/' "$TEST_ROOT/ad.c2" > "$TEST_ROOT/ad.c3"; n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c3"); h_ad=$(git -C "$ad_a" rev-parse feat)
# A lock held before the call is a refusal the refresh would make, so it is predicted before the swap, with nothing moved.
: > "$ad_a/.git/index.lock"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c3" --base "$b_ad" --message c3 2>/dev/null); rc=$?
rm -f "$ad_a/.git/index.lock"
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$ad_a" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a held index lock in the worktree on the plan ref is refused before the swap"; else fail "held index lock (rc=$rc: $out)"; fi
# The same lock taken once the swap commits, by a reference-transaction hook, fails the refresh itself.
hook_ad="$ad_a/.git/hooks/reference-transaction"; mark_ad="$TEST_ROOT/ad.lock-fired"
printf '#!/bin/sh\nlines=$(cat)\n[ "$1" = committed ] || exit 0\ncase "$lines" in *" refs/heads/feat") ;; *) exit 0 ;; esac\n[ -e "%s" ] && exit 0\n: > "%s"\n: > "%s"\n' "$mark_ad" "$mark_ad" "$ad_a/.git/index.lock" > "$hook_ad"; chmod 755 "$hook_ad"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c3" --base "$b_ad" --message c3 2>"$TEST_ROOT/ad.refresh.err"); rc=$?
rm -f "$hook_ad" "$ad_a/.git/index.lock"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -e "$mark_ad" ] && grep -qF "but the worktree $ad_a could not be refreshed" "$TEST_ROOT/ad.refresh.err" && grep -q 'run the same amend again' "$TEST_ROOT/ad.refresh.err" && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$n_ad" ] && [ -f "$wsad/amends/$n_ad" ]; then pass "a failed refresh after the swap is an error that keeps the record"; else fail "failed refresh (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.refresh.err"))"; fi
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c3" --base "$b_ad" --message c3 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$n_ad" ] && grep -q ': c3$' "$wsad/progress.md" && [ -z "$(ls -A "$wsad/amends")" ]; then pass "the retry after a failed refresh finishes it"; else fail "retry after failed refresh (rc=$rc: $out)"; fi
# An update-ref that fails with the ref where it was is no lost race, and says so.
b_ad=$n_ad; sed 's/^### Task 2: B2$/### Task 2: B3/' "$TEST_ROOT/ad.c3" > "$TEST_ROOT/ad.c4"; h_ad=$(git -C "$ad_a" rev-parse feat)
: > "$ad_a/.git/refs/heads/feat.lock"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c4" --base "$b_ad" 2>"$TEST_ROOT/ad.ref.err"); rc=$?
rm -f "$ad_a/.git/refs/heads/feat.lock"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "update-ref failed and the plan ref feat is unchanged at ${h_ad:0:7}" "$TEST_ROOT/ad.ref.err" && ! grep -q 'three attempts' "$TEST_ROOT/ad.ref.err" && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a failed update-ref on an unmoved ref is reported as such"; else fail "update-ref failure (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.ref.err"))"; fi
# The same text amended again from another base is a new amendment, never a retry: it publishes, and the crashed record's acceptance reaches the ledger.
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
sed 's/^- Modify: `src\/y.sh`$/- Modify: `src\/x.sh`/' "$TEST_ROOT/ad.c3" > "$TEST_ROOT/ad.B"
( cd "$ad_a" && HYPERPOWERS_TEST_CRASH_AT=amend-after-swap bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/ad.B" --base "$b_ad" --accept 'tasks=1,2 path=src/x.sh' --message B >/dev/null 2>&1 )
bB_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
sed 's/^### Task 2: B2$/### Task 2: C/' "$TEST_ROOT/ad.B" > "$TEST_ROOT/ad.C"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.C" --base "$bB_ad" --message C 2>/dev/null); rc=$?
bC_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.B" --base "$bC_ad" --message B-again 2>/dev/null); rcb=$?
if [ "$rc" -eq 0 ] && [ "$rcb" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$out" = "${out% already=1}" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$bB_ad" ] && grep -q '^scan: accepted-overlap tasks=1,2 path=src/x.sh$' "$wsad/progress.md" && [ -z "$(ls -A "$wsad/amends")" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && run_state "$ad_a" deps docs/plan.md --check >/dev/null 2>&1; then pass "the same text from another base publishes as a new amendment and keeps the earlier acceptance"; else fail "same blob, other base (rc=$rc/$rcb: $out)"; fi
# An interface name is keyed as written, spaces included, so its acceptance keeps them.
awk '/^### Task 1:/ { t = 1 } /^### Task 2:/ { t = 2 } { print } /^\*\*Depends on:\*\*/ { if (t == 1) print "\n**Interfaces:**\n- Produces: `my api`"; if (t == 2) print "\n**Interfaces:**\n- Consumes: `my api`" }' "$TEST_ROOT/ad.B" > "$TEST_ROOT/ad.iface"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.iface" --base "$bB_ad" --accept 'tasks=1,2 interface=my api' --message iface 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && grep -q '^scan: accepted-overlap tasks=1,2 interface=my api$' "$wsad/progress.md" && run_state "$ad_a" deps docs/plan.md --check >/dev/null 2>&1; then pass "an interface acceptance whose name holds a space is accepted as written"; else fail "interface acceptance (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# An acceptance must name an overlap the candidate has: one for an overlap that does not exist yet would reach the ledger and clear that overlap, unasked, when a later amendment introduced it.
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
sed 's/^### Task 1: A1$/### Task 1: A2/' "$TEST_ROOT/ad.iface" > "$TEST_ROOT/ad.clean"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.clean" --base "$b_ad" --accept 'tasks=1,2 path=src/q.sh' 2>"$TEST_ROOT/ad.surplus.err"); rc=$?
out2=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.clean" --base "$b_ad" --accept 'tasks=1,2 interface=no such api' 2>"$TEST_ROOT/ad.surplus2.err"); rc2=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "'tasks=1,2 path=src/q.sh' names no overlap" "$TEST_ROOT/ad.surplus.err" && [ "$rc2" -eq 2 ] && [ "$out2" = "status=error" ] && grep -qF "'tasks=1,2 interface=no such api' names no overlap" "$TEST_ROOT/ad.surplus2.err" && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && ! grep -q 'q.sh\|no such api' "$wsad/progress.md" && [ -z "$(ls -A "$wsad/amends")" ]; then pass "an acceptance, path or interface, that names no overlap of the candidate is refused with nothing published or recorded"; else fail "surplus acceptance (rc=$rc/$rc2: $out/$out2)"; fi
# One surplus value refuses the whole call: the matched acceptance beside it is not recorded either.
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/m.sh`" }' "$TEST_ROOT/ad.iface" > "$TEST_ROOT/ad.mixed"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.mixed" --base "$b_ad" --accept 'tasks=1,2 path=src/m.sh' --accept 'tasks=1,2 path=src/q.sh' 2>"$TEST_ROOT/ad.mixed.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "'tasks=1,2 path=src/q.sh' names no overlap" "$TEST_ROOT/ad.mixed.err" && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && ! grep -q 'm.sh\|q.sh' "$wsad/progress.md" && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a matched acceptance beside a surplus one is refused whole"; else fail "mixed acceptances (rc=$rc: $out)"; fi
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/q.sh`" }' "$TEST_ROOT/ad.iface" > "$TEST_ROOT/ad.q"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.q" --base "$b_ad" 2>/dev/null); rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'conflict tasks=1,2 shares=src/q.sh' && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ]; then pass "a later amendment that introduces the refused acceptance's overlap is reported as a conflict"; else fail "pre-accepted overlap (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
# An edit to the checked-out plan between the check and the refresh, made by a reference-transaction hook when the swap commits: the refresh refuses instead of overwriting it, keeps the record and names the worktree.
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
sed 's/^### Task 1: A1$/### Task 1: A3/' "$TEST_ROOT/ad.iface" > "$TEST_ROOT/ad.c5"; n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c5")
hook_ad="$ad_a/.git/hooks/reference-transaction"; mark_ad="$TEST_ROOT/ad.hook-fired"
printf '#!/bin/sh\nlines=$(cat)\n[ "$1" = committed ] || exit 0\ncase "$lines" in *" refs/heads/feat") ;; *) exit 0 ;; esac\n[ -e "%s" ] && exit 0\n: > "%s"\nprintf "edit in the interval\\n" >> "%s"\n' "$mark_ad" "$mark_ad" "$ad_a/docs/plan.md" > "$hook_ad"; chmod 755 "$hook_ad"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c5" --base "$b_ad" --message c5 2>"$TEST_ROOT/ad.interval.err"); rc=$?
rm -f "$hook_ad"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -e "$mark_ad" ] && grep -qF "but the worktree $ad_a could not be refreshed" "$TEST_ROOT/ad.interval.err" && grep -q '^edit in the interval$' "$ad_a/docs/plan.md" && [ "$(git -C "$ad_a" rev-parse :docs/plan.md)" = "$b_ad" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$n_ad" ] && [ -f "$wsad/amends/$n_ad" ]; then pass "an edit made between the check and the refresh is kept, and the call is an error that keeps the record"; else fail "edit in the interval (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.interval.err"))"; fi
# Once the edit is settled (here, dropped), the same amend run again refreshes the worktree and finishes.
git -C "$ad_a" show :docs/plan.md > "$ad_a/docs/plan.md"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c5" --base "$b_ad" --message c5 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$n_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "after the edit is settled the retry refreshes the worktree and finishes"; else fail "retry after the interval edit (rc=$rc: $out: $(git -C "$ad_a" status --porcelain | tr '\n' '|'))"; fi
# A retry whose published commit a later commit has undone: a commit from the worktree a crash left at the base puts the base back on the plan ref. The plan is back at exactly the base, so the retry is no already=1; it finishes the record's ledger lines and goes on as a fresh amendment, which publishes again.
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
git -C "$ad_a" show feat:docs/plan.md | sed 's/^### Task 1: \(.*\)$/### Task 1: \1 again/' > "$TEST_ROOT/ad.c7"; n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c7")
( cd "$ad_a" && HYPERPOWERS_TEST_CRASH_AT=amend-after-swap bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/ad.c7" --base "$b_ad" --message c7 >/dev/null 2>&1 ); rcc=$?
git -C "$ad_a" commit -qm "commit from the worktree the crash left at the base"; r_ad=$(git -C "$ad_a" rev-parse feat)
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c7" --base "$b_ad" --message c7 2>/dev/null); rc=$?
if [ "$rcc" -eq 99 ] && [ "$(git -C "$ad_a" rev-parse "$r_ad:docs/plan.md")" = "$b_ad" ] && [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$out" = "${out% already=1}" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$n_ad" ] && [ "$(git -C "$ad_a" rev-parse feat^)" = "$r_ad" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$n_ad" ] && [ "$(grep -c "^plan: amended ${n_ad:0:7} by .*: c7\$" "$wsad/progress.md")" = 1 ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a retry whose commit a later commit undid is no already=1 and publishes the candidate again"; else fail "retry after an undoing commit (rc=$rcc/$rc: $out)"; fi
# A conflicted merge on another file in the worktree on the plan ref: git's own update refuses any index with an unmerged entry, so the refusal is predicted before the swap, with the ref and the merge left as they were.
printf 'one\n' > "$ad_a/conf.txt"; git -C "$ad_a" add conf.txt; git -C "$ad_a" commit -qm conf; git -C "$ad_a" branch ad-side
printf 'two\n' > "$ad_a/conf.txt"; git -C "$ad_a" commit -qam conf-feat
side_ad=$(printf 'three\n' | git -C "$ad_a" hash-object -w --stdin)
side_ad=$(GIT_INDEX_FILE="$TEST_ROOT/ad.side.index" sh -c 'git -C "$1" read-tree "$2" && git -C "$1" update-index --cacheinfo 100644,"$3",conf.txt && git -C "$1" write-tree' _ "$ad_a" ad-side "$side_ad")
git -C "$ad_a" update-ref refs/heads/ad-side "$(git -C "$ad_a" commit-tree "$side_ad" -p ad-side -m conf-side)"
git -C "$ad_a" merge -q ad-side >/dev/null 2>&1
unm_ad=$(git -C "$ad_a" ls-files -u); h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
git -C "$ad_a" show feat:docs/plan.md | sed 's/^### Task 2: \(.*\)$/### Task 2: \1 merged/' > "$TEST_ROOT/ad.c6"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c6" --base "$b_ad" --message c6 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$ad_a" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && [ -n "$unm_ad" ] && [ -f "$ad_a/.git/MERGE_HEAD" ] && [ "$(git -C "$ad_a" ls-files -u)" = "$unm_ad" ] && [ "$(git -C "$ad_a" rev-parse :docs/plan.md)" = "$b_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a worktree on the plan ref mid conflicted merge on another file is refused before the swap, the merge untouched"; else fail "mid-merge worktree (rc=$rc: $out)"; fi
git -C "$ad_a" merge --abort
# A plan file deleted in the worktree on the plan ref before the call is refused before the swap, with nothing moved. The call comes from a session's own worktree on another branch, as a task's would: through the deleted copy it could not name the plan at all.
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
git -C "$ad_a" worktree add -q -b ad-other "$TEST_ROOT/ad-other" feat >/dev/null 2>&1
git -C "$ad_a" show feat:docs/plan.md | sed 's/^### Task 2: \(.*\)$/### Task 2: \1 kept/' > "$TEST_ROOT/ad.c9"; n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c9")
rm -f "$ad_a/docs/plan.md"
out=$(run_state "$TEST_ROOT/ad-other" amend docs/plan.md --from "$TEST_ROOT/ad.c9" --base "$b_ad" --message c9 2>/dev/null); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$ad_a" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ] && [ ! -e "$ad_a/docs/plan.md" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a plan file deleted before the call is refused before the swap"; else fail "deleted before the call (rc=$rc: $out)"; fi
git -C "$ad_a" show :docs/plan.md > "$ad_a/docs/plan.md"
# The same deletion made once the swap commits, by a reference-transaction hook: git's update would recreate the file, so the refresh refuses instead, keeps the record and names the worktree; the file stays deleted.
hook_ad="$ad_a/.git/hooks/reference-transaction"; mark_ad="$TEST_ROOT/ad.del-fired"
printf '#!/bin/sh\nlines=$(cat)\n[ "$1" = committed ] || exit 0\ncase "$lines" in *" refs/heads/feat") ;; *) exit 0 ;; esac\n[ -e "%s" ] && exit 0\n: > "%s"\nrm -f "%s"\n' "$mark_ad" "$mark_ad" "$ad_a/docs/plan.md" > "$hook_ad"; chmod 755 "$hook_ad"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c9" --base "$b_ad" --message c9 2>"$TEST_ROOT/ad.del.err"); rc=$?
rm -f "$hook_ad"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -e "$mark_ad" ] && grep -qF "but the worktree $ad_a could not be refreshed" "$TEST_ROOT/ad.del.err" && [ ! -e "$ad_a/docs/plan.md" ] && [ "$(git -C "$ad_a" rev-parse feat:docs/plan.md)" = "$n_ad" ] && [ -f "$wsad/amends/$n_ad" ]; then pass "a deletion made between the check and the refresh stays deleted, and the call is an error that keeps the record"; else fail "deleted in the interval (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.del.err"))"; fi
# Once the file is restored, the same amend run again refreshes the worktree and finishes.
git -C "$ad_a" show :docs/plan.md > "$ad_a/docs/plan.md"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c9" --base "$b_ad" --message c9 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$ad_a" status --porcelain)" ] && [ "$(git -C "$ad_a" hash-object docs/plan.md)" = "$n_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "after the deleted file is restored the retry refreshes the worktree and finishes"; else fail "retry after the interval deletion (rc=$rc: $out: $(git -C "$ad_a" status --porcelain | tr '\n' '|'))"; fi
# Path keys escape a literal percent first: an acceptance of src/a b, keyed src/a%20b, does not cover a later overlap on the distinct path src/a%20b, keyed src/a%2520b.
h_ad=$(git -C "$ad_a" rev-parse feat); b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
git -C "$ad_a" show feat:docs/plan.md | awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/a b`" }' > "$TEST_ROOT/ad.ab1"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.ab1" --base "$b_ad" --accept 'tasks=1,2 path=src/a%20b' --message ab1 2>/dev/null); rc=$?
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md); h_ad=$(git -C "$ad_a" rev-parse feat)
awk '{ print } /^- Modify: `src\/x.sh`$/ { print "- Modify: `src/a%20b`" }' "$TEST_ROOT/ad.ab1" > "$TEST_ROOT/ad.ab2"
out2=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.ab2" --base "$b_ad" --message ab2 2>/dev/null); rc2=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && grep -q '^scan: accepted-overlap tasks=1,2 path=src/a%20b$' "$wsad/progress.md" && [ "$rc2" -eq 1 ] && [ "$out2" = "status=conflicts plan=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.ab2" | cut -c1-7) count=1
conflict tasks=1,2 shares=src/a%2520b" ] && [ "$(git -C "$ad_a" rev-parse feat)" = "$h_ad" ]; then pass "an acceptance of src/a b does not suppress a later overlap on src/a%20b"; else fail "percent-encoded acceptance (rc=$rc/$rc2: $out / $(printf '%s' "$out2" | tr '\n' '|'))"; fi
# A retry whose plan a later commit deleted from the plan ref: a ref without the plan is never already=1. The call finishes the record's ledger lines, then refuses as the fresh path does, with the ref left where it is. Last in this repository, which it leaves without a plan on feat.
b_ad=$(git -C "$ad_a" rev-parse feat:docs/plan.md)
git -C "$ad_a" show feat:docs/plan.md | sed 's/^### Task 1: \(.*\)$/### Task 1: \1 gone/' > "$TEST_ROOT/ad.c8"; n_ad=$(git -C "$ad_a" hash-object "$TEST_ROOT/ad.c8")
( cd "$ad_a" && HYPERPOWERS_TEST_CRASH_AT=amend-after-swap bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/ad.c8" --base "$b_ad" --message c8 >/dev/null 2>&1 ); rcc=$?
del_ad=$(GIT_INDEX_FILE="$TEST_ROOT/ad.del.index" sh -c 'git -C "$1" read-tree feat && git -C "$1" update-index --force-remove docs/plan.md && git -C "$1" write-tree' _ "$ad_a")
del_ad=$(git -C "$ad_a" commit-tree "$del_ad" -p feat -m "delete the plan"); git -C "$ad_a" update-ref refs/heads/feat "$del_ad"
out=$(run_state "$ad_a" amend docs/plan.md --from "$TEST_ROOT/ad.c8" --base "$b_ad" --message c8 2>"$TEST_ROOT/ad.gone.err"); rc=$?
if [ "$rcc" -eq 99 ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'does not carry docs/plan.md' "$TEST_ROOT/ad.gone.err" && grep -q "^plan: amended ${n_ad:0:7} by .*: c8\$" "$wsad/progress.md" && [ "$(git -C "$ad_a" rev-parse feat)" = "$del_ad" ] && [ -z "$(ls -A "$wsad/amends")" ]; then pass "a retry whose plan a later commit deleted is no already=1: its ledger lines are finished and it refuses, the ref unmoved"; else fail "retry after the plan was deleted (rc=$rcc/$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/ad.gone.err"))"; fi
# The plan in one repository and the code in another: the amendment moves the plan repository's ref, refreshes its checkout and leaves the code repository alone.
make_repo "$TEST_ROOT/asp"; make_repo "$TEST_ROOT/asc"; asp="$TEST_ROOT/asp"; asc="$TEST_ROOT/asc"
git -C "$asc" commit -q --amend --allow-empty -m "code root"
mkdir -p "$asp/docs"; cp "$ad_a/docs/spec.md" "$asp/docs/spec.md"; git -C "$am_a" show "$head_am:docs/plan.md" > "$asp/docs/plan.md"
git -C "$asp" add docs; git -C "$asp" commit -qm plan; git -C "$asp" switch -q -c plans; git -C "$asc" switch -q -c feat
wsasp=$(run_sdd_dir "$asp" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsasp/progress.md"
run_state "$asp" register docs/plan.md --session s1 --integration feat --code-repo "$asc" >/dev/null
b_sp=$(git -C "$asp" rev-parse plans:docs/plan.md); h_sp=$(git -C "$asp" rev-parse plans); refs_sc=$(git -C "$asc" for-each-ref; git -C "$asc" rev-parse HEAD)
sed 's/^### Task 2: B$/### Task 2: B-split/' "$asp/docs/plan.md" > "$TEST_ROOT/asp.c1"; n_sp=$(git -C "$asp" hash-object "$TEST_ROOT/asp.c1")
out=$(run_state "$asp" amend docs/plan.md --from "$TEST_ROOT/asp.c1" --base "$b_sp" --code-repo "$asc" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$asp" rev-parse plans^)" = "$h_sp" ] && [ "$(git -C "$asp" rev-parse plans:docs/plan.md)" = "$n_sp" ] && [ "$(git -C "$asc" for-each-ref; git -C "$asc" rev-parse HEAD)" = "$refs_sc" ] && [ -z "$(git -C "$asc" status --porcelain)" ] && [ -z "$(git -C "$asp" status --porcelain)" ] && [ "$(git -C "$asp" rev-parse :docs/plan.md)" = "$n_sp" ] && [ "$(git -C "$asp" hash-object docs/plan.md)" = "$n_sp" ]; then pass "a split amendment publishes on the plan repository's ref, refreshes its checkout and leaves the code repository alone"; else fail "split amend (rc=$rc: $out)"; fi

# Amend and the worktrees on the plan ref: a lost swap while one has the ref checked out, a registered worktree whose directory is gone, and the refresh that moves the plan file aside before git writes the new plan.
aw="$TEST_ROOT/aw"; make_repo "$aw"; git -C "$aw" switch -q -c feat
mkdir -p "$aw/docs"; : > "$aw/docs/spec.md"
printf '# W\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n\n### Task 2: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$aw/docs/plan.md"
git -C "$aw" add docs; git -C "$aw" commit -qm plan
wsaw=$(run_sdd_dir "$aw" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsaw/progress.md"
run_state "$aw" register docs/plan.md --session s1 --integration feat >/dev/null
git -C "$aw" switch -q --detach
seam_aw="$TEST_ROOT/aw.seam"
# aw_amend <label> [VAR=value...]: renames Task 2 to B-<label> in the plan ref's current plan, from that plan's blob; out, rc and aw.err hold the answer.
aw_amend() {
  local label=$1; shift
  aw_base=$(git -C "$aw" rev-parse feat:docs/plan.md)
  git -C "$aw" show feat:docs/plan.md | sed "s/^### Task 2: .*/### Task 2: B-$label/" > "$TEST_ROOT/aw.$label"
  rm -f "$seam_aw"
  out=$(cd "$aw" && env HYPERPOWERS_TEST_SEAM_MARK="$seam_aw" "$@" bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/aw.$label" --base "$aw_base" --message "$label" 2>"$TEST_ROOT/aw.err"); rc=$?
}
# aw_retry <label>: the same amend again, with the same --from and --base.
aw_retry() {
  out=$(cd "$aw" && bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/aw.$1" --base "$aw_base" --message "$1" 2>"$TEST_ROOT/aw.err"); rc=$?
}
mv_aw=$(git -C "$aw" commit-tree "$(git -C "$aw" rev-parse "feat^{tree}")" -p "$(git -C "$aw" rev-parse feat)" -m "moved by another writer")
aw_amend late "HYPERPOWERS_TEST_WRITER_AT=amend-wt-before-swap:$mv_aw:$TEST_ROOT/aw-late"
if [ -f "$seam_aw" ] && [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$TEST_ROOT/aw-late" ] && grep -qF "the plan ref feat moved during the amendment while $TEST_ROOT/aw-late has it checked out" "$TEST_ROOT/aw.err" && [ "$(git -C "$aw" rev-parse feat)" = "$mv_aw" ] && [ -z "$(ls -A "$wsaw/amends" 2>/dev/null)" ]; then pass "a worktree that checks the plan ref out after the scan, before a lost swap, refuses the amendment by name"; else fail "a worktree that checks the plan ref out after the scan, before a lost swap, refuses the amendment by name (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" worktree remove --force "$TEST_ROOT/aw-late" >/dev/null 2>&1
# A registered worktree on the plan ref whose directory is gone blocks the amendment until it is restored or pruned; a locked one needs git worktree unlock before git worktree prune removes it.
git -C "$aw" worktree add -q "$TEST_ROOT/aw-gone" feat >/dev/null 2>&1; mv "$TEST_ROOT/aw-gone" "$TEST_ROOT/aw-gone.away"
h_aw=$(git -C "$aw" rev-parse feat)
aw_amend gone
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$TEST_ROOT/aw-gone" ] && grep -qF "the worktree $TEST_ROOT/aw-gone has the plan ref feat checked out but its directory is missing; restore it or run git worktree prune, then run the same amend again" "$TEST_ROOT/aw.err" && [ "$(git -C "$aw" rev-parse feat)" = "$h_aw" ]; then pass "a worktree on the plan ref whose directory is missing refuses the amendment by name, the ref unmoved"; else fail "a worktree on the plan ref whose directory is missing refuses the amendment by name, the ref unmoved (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" worktree prune
aw_retry gone
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ]; then pass "after git worktree prune the same amend succeeds"; else fail "after git worktree prune the same amend succeeds (rc=$rc: $out)"; fi
rm -rf "$TEST_ROOT/aw-gone.away"
git -C "$aw" worktree add -q "$TEST_ROOT/aw-lock" feat >/dev/null 2>&1; git -C "$aw" worktree lock "$TEST_ROOT/aw-lock"; mv "$TEST_ROOT/aw-lock" "$TEST_ROOT/aw-lock.away"
h_aw=$(git -C "$aw" rev-parse feat)
aw_amend locked
if [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$TEST_ROOT/aw-lock" ] && grep -qF "the worktree $TEST_ROOT/aw-lock has the plan ref feat checked out but its directory is missing and the worktree is locked; restore it, or run git worktree unlock $TEST_ROOT/aw-lock and then git worktree prune, then run the same amend again" "$TEST_ROOT/aw.err" && [ "$(git -C "$aw" rev-parse feat)" = "$h_aw" ]; then pass "a locked worktree whose directory is missing refuses with the unlock-and-prune line"; else fail "a locked worktree whose directory is missing refuses with the unlock-and-prune line (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" worktree prune
aw_retry locked
if [ "$rc" -eq 13 ] && [ "$(git -C "$aw" rev-parse feat)" = "$h_aw" ]; then pass "git worktree prune alone leaves a locked missing worktree refusing the amendment"; else fail "git worktree prune alone leaves a locked missing worktree refusing the amendment (rc=$rc: $out)"; fi
git -C "$aw" worktree unlock "$TEST_ROOT/aw-lock"; git -C "$aw" worktree prune
aw_retry locked
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ]; then pass "after git worktree unlock and git worktree prune the same amend succeeds"; else fail "after git worktree unlock and git worktree prune the same amend succeeds (rc=$rc: $out)"; fi
mv2_aw=$(git -C "$aw" commit-tree "$(git -C "$aw" rev-parse "feat^{tree}")" -p "$(git -C "$aw" rev-parse feat)" -m "moved again by another writer")
aw_amend lategone "HYPERPOWERS_TEST_WRITER_AT=amend-gone-before-swap:$mv2_aw:$TEST_ROOT/aw-lategone"
if [ -f "$seam_aw" ] && [ "$rc" -eq 13 ] && [ "$out" = "status=checked-out worktree=$TEST_ROOT/aw-lategone" ] && grep -qF "the plan ref feat moved during the amendment while $TEST_ROOT/aw-lategone has it checked out" "$TEST_ROOT/aw.err" && [ "$(git -C "$aw" rev-parse feat)" = "$mv2_aw" ] && [ ! -e "$wsaw/amends/$(git -C "$aw" hash-object "$TEST_ROOT/aw.lategone")" ]; then pass "a worktree whose directory goes missing after the scan, before a lost swap, refuses the amendment by name"; else fail "a worktree whose directory goes missing after the scan, before a lost swap, refuses the amendment by name (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$TEST_ROOT/aw-lategone.away"; git -C "$aw" worktree prune
rm -rf "$TEST_ROOT/aw-lock.away"
# The refresh moves the plan file aside and checks it there before git writes the new plan: a deletion fails the rename, a file created meanwhile is left alone, and a changed file is put back unchanged.
awt="$TEST_ROOT/aw-wt"; git -C "$aw" worktree add -q "$awt" feat >/dev/null 2>&1
aw_asides() { find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | grep -c .; }
aw_amend plain
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$aw" rev-parse feat:docs/plan.md)" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ]; then pass "a refresh leaves the new plan in the worktree and no copy aside"; else fail "a refresh leaves the new plan in the worktree and no copy aside (rc=$rc: $out: $(git -C "$awt" status --porcelain | tr '\n' '|'))"; fi
aw_amend del HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:delete
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.del")
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$awt/docs/plan.md" ] && [ -f "$wsaw/amends/$n_aw" ] && grep -qF "the worktree $awt could not be refreshed to it: its copy of docs/plan.md is missing or differs from its index entry" "$TEST_ROOT/aw.err" && [ "$(aw_asides)" = 0 ]; then pass "a plan file deleted during the refresh stays deleted, the record kept"; else fail "a plan file deleted during the refresh stays deleted, the record kept (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$awt" checkout-index -f -- docs/plan.md
aw_retry del
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ]; then pass "once the deleted file is restored the same amend finishes the refresh"; else fail "once the deleted file is restored the same amend finishes the refresh (rc=$rc: $out)"; fi
aw_amend new HYPERPOWERS_TEST_WRITER_AT=amend-refresh-after-rename
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.new")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$(cat "$awt/docs/plan.md")" = "created during the refresh" ] && [ -n "$aside_aw" ] && grep -qF "a file appeared at $awt/docs/plan.md while its copy was aside at $aside_aw" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a file created at the plan path during the refresh is left alone, the copy kept aside and both named"; else fail "a file created at the plan path during the refresh is left alone, the copy kept aside and both named (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$awt/docs/plan.md"; [ -z "$aside_aw" ] || rm -f "$aside_aw"; git -C "$awt" checkout-index -f -- docs/plan.md
aw_retry new
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ]; then pass "the same amend finishes once the created file is settled"; else fail "the same amend finishes once the created file is settled (rc=$rc: $out)"; fi
aw_amend mode HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:chmod
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.mode")
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ -x "$awt/docs/plan.md" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$awt" rev-parse :docs/plan.md)" ] && [ "$(aw_asides)" = 0 ] && [ -f "$wsaw/amends/$n_aw" ]; then pass "a plan file whose executable bit flipped during the refresh is put back unchanged"; else fail "a plan file whose executable bit flipped during the refresh is put back unchanged (rc=$rc: $out)"; fi
chmod -x "$awt/docs/plan.md"
aw_retry mode
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ]; then pass "the same amend finishes once the executable bit is restored"; else fail "the same amend finishes once the executable bit is restored (rc=$rc: $out)"; fi
# A crash after the rename aside leaves the plan path empty and the copy aside; the worktree's journal names the copy, and the same amend run again puts it back and finishes.
aw_jn=$(git -C "$awt" rev-parse --git-path sdd-amend-asides)
case "$aw_jn" in /*) ;; *) aw_jn="$awt/$aw_jn" ;; esac
aw_amend crash1 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-aside
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash1")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 99 ] && [ ! -e "$awt/docs/plan.md" ] && [ -n "$aside_aw" ] && grep -qF "$aside_aw" "$aw_jn" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a crash after the rename aside leaves the plan path empty, the copy aside and journaled"; else fail "a crash after the rename aside leaves the plan path empty, the copy aside and journaled (rc=$rc: $out)"; fi
aw_retry crash1
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "the same amend after a crash past the rename restores the copy, finishes the refresh and clears the journal"; else fail "the same amend after a crash past the rename restores the copy, finishes the refresh and clears the journal (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
# A crash after git wrote the new plan leaves the old copy aside; the retry removes it once it still matches the old plan.
aw_amend crash2 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-read-tree
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash2")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 99 ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ] && [ -n "$aside_aw" ] && grep -qF "$aside_aw" "$aw_jn"; then pass "a crash after git wrote the new plan leaves the old copy aside and journaled"; else fail "a crash after git wrote the new plan leaves the old copy aside and journaled (rc=$rc: $out)"; fi
aw_retry crash2
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "the same amend after a crash past git's write removes the old copy and clears the journal"; else fail "the same amend after a crash past git's write removes the old copy and clears the journal (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
# An edit that lands in the copy while the run is dead is put back with it and then refused like any other edit, never lost.
aw_amend crash3 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-aside
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash3")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
printf 'interval edit\n' >> "$aside_aw"
aw_retry crash3
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(tail -n 1 "$awt/docs/plan.md")" = "interval edit" ] && grep -qF "the worktree $awt could not be refreshed to it: its copy of docs/plan.md is missing or differs from its index entry" "$TEST_ROOT/aw.err" && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && [ -f "$wsaw/amends/$n_aw" ]; then pass "an edit made in the copy while the run was dead is put back at the plan path and refused, the record kept"; else fail "an edit made in the copy while the run was dead is put back at the plan path and refused, the record kept (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$awt" checkout-index -f -- docs/plan.md
aw_retry crash3
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ]; then pass "the same amend finishes once the interval edit is settled"; else fail "the same amend finishes once the interval edit is settled (rc=$rc: $out)"; fi
# A write that reaches the copy aside after its check, as through a descriptor opened before the rename, is never deleted with it: the copy is kept and named, and the record stays.
aw_amend late2 HYPERPOWERS_TEST_WRITER_AT=amend-refresh-after-check
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.late2")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ] && [ -n "$aside_aw" ] && [ "$(tail -n 1 "$aside_aw")" = "written through an open descriptor" ] && grep -qF "its old copy at $aside_aw changed during the refresh" "$TEST_ROOT/aw.err" && grep -qF "$aside_aw" "$aw_jn" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a write to the copy aside after its check keeps the copy, names it and keeps the record"; else fail "a write to the copy aside after its check keeps the copy, names it and keeps the record (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$aside_aw"
aw_retry late2
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ ! -e "$aw_jn" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "the same amend finishes once the changed copy is settled"; else fail "the same amend finishes once the changed copy is settled (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
# A worktree whose index already holds the new plan is checked again after git's update: a plan file deleted between the check and the update is an error, and the file is not written back.
aw_amend idx HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-read-tree
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.idx")
rm -f "$seam_aw"
out=$(cd "$aw" && env HYPERPOWERS_TEST_SEAM_MARK="$seam_aw" HYPERPOWERS_TEST_WRITER_AT=amend-refresh-new-index-before-read-tree bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/aw.idx" --base "$aw_base" --message idx 2>"$TEST_ROOT/aw.err"); rc=$?
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$awt/docs/plan.md" ] && grep -qF "the worktree $awt could not be refreshed to it: its copy of docs/plan.md is missing or differs from its index entry" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a plan file deleted before the update of an already-refreshed index is an error, the record kept"; else fail "a plan file deleted before the update of an already-refreshed index is an error, the record kept (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$awt" checkout-index -f -- docs/plan.md
aw_retry idx
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "the same amend finishes once the deleted file is restored"; else fail "the same amend finishes once the deleted file is restored (rc=$rc: $out)"; fi
# The journal names asides the refresh may remove, so every line is checked before anything is touched: the aside must sit in the plan's own directory under the name the refresh gives its copies. A line for the plan itself, or for any other file, is dropped with a note and the file is left alone.
printf '%s\n' "$awt/docs/plan.md" > "$aw_jn"
aw_amend jself
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$aw" rev-parse feat:docs/plan.md)" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ ! -e "$aw_jn" ] && grep -qF "sdd-state: ignoring the journal line for $awt/docs/plan.md" "$TEST_ROOT/aw.err"; then pass "a journal line naming the plan file itself is dropped with a note and the plan is kept"; else fail "a journal line naming the plan file itself is dropped with a note and the plan is kept (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
: > "$awt/docs/empty.txt"
printf '%s\n' "$awt/docs/empty.txt" > "$aw_jn"
aw_amend jempty
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ -f "$awt/docs/empty.txt" ] && [ ! -s "$awt/docs/empty.txt" ] && [ ! -e "$aw_jn" ] && grep -qF "sdd-state: ignoring the journal line for $awt/docs/empty.txt" "$TEST_ROOT/aw.err"; then pass "a journal line naming an empty file outside the aside pattern is dropped and the file is left alone"; else fail "a journal line naming an empty file outside the aside pattern is dropped and the file is left alone (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$awt/docs/empty.txt"
: > "$awt/.plan.md.sdd-amend-ABCDEF"; : > "$awt/docs/.plan.md.sdd-amend-ABCDEFG"
printf '%s\n%s\n' "$awt/.plan.md.sdd-amend-ABCDEF" "$awt/docs/.plan.md.sdd-amend-ABCDEFG" > "$aw_jn"
aw_amend jshape
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ -f "$awt/.plan.md.sdd-amend-ABCDEF" ] && [ -f "$awt/docs/.plan.md.sdd-amend-ABCDEFG" ] && [ ! -e "$aw_jn" ] && grep -qF "sdd-state: ignoring the journal line for $awt/.plan.md.sdd-amend-ABCDEF" "$TEST_ROOT/aw.err" && grep -qF "sdd-state: ignoring the journal line for $awt/docs/.plan.md.sdd-amend-ABCDEFG" "$TEST_ROOT/aw.err"; then pass "journal lines for another directory or a name of the wrong length are dropped and their files left alone"; else fail "journal lines for another directory or a name of the wrong length are dropped and their files left alone (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$awt/.plan.md.sdd-amend-ABCDEF" "$awt/docs/.plan.md.sdd-amend-ABCDEFG"
# A journal left in the amendment's own state by an earlier layout is never read: its empty file is not removed and the file stays.
: > "$awt/docs/empty2.txt"
printf '%s\t%s\n' "$awt" "$awt/docs/empty2.txt" > "$wsaw/amends/.asides"
aw_amend jold
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ -f "$awt/docs/empty2.txt" ] && [ -f "$wsaw/amends/.asides" ] && ! grep -qF "ignoring" "$TEST_ROOT/aw.err"; then pass "a journal in the amendment's own state is ignored and the file it names is left alone"; else fail "a journal in the amendment's own state is ignored and the file it names is left alone (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$awt/docs/empty2.txt" "$wsaw/amends/.asides"
# The plan moves aside with one exact rename, which fails on a directory instead of moving the plan into it: another process that turned the aside name into an empty directory gets a refresh error, the plan stays at its path and the directory is left alone.
aw_amend dirrace HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:dir
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.dirrace")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$awt" rev-parse :docs/plan.md)" ] && [ -d "$aside_aw" ] && [ ! -L "$aside_aw" ] && [ -z "$(ls -A "$aside_aw")" ] && [ ! -e "$aw_jn" ] && grep -qF "could not be refreshed to it: the plan could not be moved to its reserved name $aside_aw; the plan was left in place" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "an aside name turned into a directory is refused, the plan left in place and the directory untouched"; else fail "an aside name turned into a directory is refused, the plan left in place and the directory untouched (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$aside_aw"
aw_retry dirrace
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ]; then pass "the same amend finishes once the directory is removed"; else fail "the same amend finishes once the directory is removed (rc=$rc: $out)"; fi
# A directory that already holds a file named like the plan is not overwritten: the exact rename fails, the plan keeps its place and the file inside keeps its content.
aw_amend dirfull HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:dirfull
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.dirfull")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$awt" rev-parse :docs/plan.md)" ] && [ -d "$aside_aw" ] && [ "$(cat "$aside_aw/plan.md")" = "racer content" ] && [ ! -e "$aw_jn" ] && grep -qF "the plan could not be moved to its reserved name $aside_aw; the plan was left in place" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a populated directory at the aside name keeps its file, the plan left in place"; else fail "a populated directory at the aside name keeps its file, the plan left in place (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$aside_aw"
aw_retry dirfull
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ]; then pass "the same amend finishes once the populated directory is removed"; else fail "the same amend finishes once the populated directory is removed (rc=$rc: $out)"; fi
# The exact rename replaces a link at the aside name and never follows it: the refresh goes through and the directory the link led to is left alone.
aw_amend dirlink HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:dirlink
if [ -f "$seam_aw" ] && [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$aw" rev-parse feat:docs/plan.md)" ] && [ -d "$awt/docs/racer" ] && [ -z "$(ls -A "$awt/docs/racer")" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ]; then pass "a link to a directory at the aside name is replaced by the copy, not followed, and the refresh goes through"; else fail "a link to a directory at the aside name is replaced by the copy, not followed, and the refresh goes through (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$awt/docs/racer"
# The same holds for a link to a directory outside the worktree that holds a file named like the plan: that file is not overwritten.
aw_amend linkext HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:linkext
if [ -f "$seam_aw" ] && [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$(git -C "$aw" rev-parse feat:docs/plan.md)" ] && [ "$(cat "$awt.outside/plan.md")" = "outside content" ] && [ "$(ls -A "$awt.outside")" = "plan.md" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ]; then pass "a link at the aside name to a directory outside the worktree leaves the file inside it untouched"; else fail "a link at the aside name to a directory outside the worktree leaves the file inside it untouched (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$awt.outside"
# A crash between the restore's hard link and its removal leaves two names for one file and the journal line; the retry removes the aside name and finishes.
aw_amend crash4 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-aside
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash4")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
ln -P "$aside_aw" "$awt/docs/plan.md"
aw_retry crash4
if [ -f "$seam_aw" ] && [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "a retry after a crash between the restore's link and its removal drops the second name and finishes"; else fail "a retry after a crash between the restore's link and its removal drops the second name and finishes (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
# A journaled aside that has become a directory holding the plan is settled through the plan inside it: restored when the plan path is empty, kept and named when a file stands there.
aw_amend crash5 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-aside
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash5")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
mv "$aside_aw" "$awt/docs/racer.tmp"; mkdir "$aside_aw"; mv "$awt/docs/racer.tmp" "$aside_aw/plan.md"
aw_retry crash5
if [ -f "$seam_aw" ] && [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ "$(git -C "$awt" hash-object docs/plan.md)" = "$n_aw" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ ! -e "$aside_aw/plan.md" ] && [ ! -e "$aw_jn" ] && [ ! -e "$wsaw/amends/$n_aw" ]; then pass "a retry settles a journaled aside that became a directory by restoring the plan from inside it"; else fail "a retry settles a journaled aside that became a directory by restoring the plan from inside it (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$aside_aw"
aw_amend crash6 HYPERPOWERS_TEST_CRASH_AT=amend-refresh-after-aside
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash6")
aside_aw=$(find "$awt/docs" -name '.plan.md.sdd-amend-*' ! -name '*EARLY1' | head -n 1)
mv "$aside_aw" "$awt/docs/racer.tmp"; mkdir "$aside_aw"; mv "$awt/docs/racer.tmp" "$aside_aw/plan.md"
printf 'file at the plan path\n' > "$awt/docs/plan.md"
aw_retry crash6
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$awt/docs/plan.md")" = "file at the plan path" ] && [ -f "$aside_aw/plan.md" ] && grep -qF "a copy of the old plan aside at $aside_aw/plan.md" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a retry keeps and names the plan inside a journaled directory aside while a file stands at the plan path"; else fail "a retry keeps and names the plan inside a journaled directory aside while a file stands at the plan path (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -rf "$aside_aw"; git -C "$awt" checkout-index -f -- docs/plan.md
aw_retry crash6
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && [ -z "$(git -C "$awt" status --porcelain)" ] && [ ! -e "$aw_jn" ]; then pass "the same amend finishes once the directory aside is settled"; else fail "the same amend finishes once the directory aside is settled (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
printf 'early\n' > "$awt/docs/.plan.md.sdd-amend-EARLY1"
aw_amend early
if [ "$rc" -eq 0 ] && [ "$(cat "$awt/docs/.plan.md.sdd-amend-EARLY1")" = early ] && [ "$(aw_asides)" = 0 ]; then pass "a file left at an earlier run's aside name stays untouched"; else fail "a file left at an earlier run's aside name stays untouched (rc=$rc: $out)"; fi
rm -f "$awt/docs/.plan.md.sdd-amend-EARLY1"; git -C "$aw" worktree remove --force "$awt" >/dev/null 2>&1
# amend and a symbolic plan ref: refused at the check, and a ref made symbolic after the check is overwritten as itself by the swap.
hs_aw=$(git -C "$aw" rev-parse feat); git -C "$aw" update-ref refs/heads/aw-other "$hs_aw"; git -C "$aw" symbolic-ref refs/heads/feat refs/heads/aw-other
lg_awsym=$(cksum < "$wsaw/progress.md"); am_awsym=$(ls -A "$wsaw/amends" 2>/dev/null)
aw_amend sym
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the plan ref feat is a symbolic ref; amend writes only a branch that holds a commit" "$TEST_ROOT/aw.err" && [ "$(git -C "$aw" rev-parse aw-other)" = "$hs_aw" ] && [ "$(cksum < "$wsaw/progress.md")" = "$lg_awsym" ] && [ "$(ls -A "$wsaw/amends" 2>/dev/null)" = "$am_awsym" ]; then pass "amend refuses a symbolic plan ref and leaves the branch it points to unmoved"; else fail "amend refuses a symbolic plan ref and leaves the branch it points to unmoved (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" update-ref --no-deref refs/heads/feat "$hs_aw"; git -C "$aw" update-ref refs/heads/aw-other "$hs_aw"
aw_amend sym2 HYPERPOWERS_TEST_WRITER_AT=amend-symref-before-swap:aw-other
if [ -f "$seam_aw" ] && [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ "$(git -C "$aw" rev-parse aw-other)" = "$hs_aw" ] && ! git -C "$aw" symbolic-ref -q refs/heads/feat >/dev/null 2>&1 && [ "$(git -C "$aw" rev-parse "feat^")" = "$hs_aw" ]; then pass "a plan ref made symbolic after amend's check is overwritten as itself, the branch it pointed to unmoved"; else fail "a plan ref made symbolic after amend's check is overwritten as itself, the branch it pointed to unmoved (rc=$rc: $out aw-other=$(git -C "$aw" rev-parse aw-other))"; fi
git -C "$aw" update-ref -d refs/heads/aw-other
# The recovery reads the plan ref's commit from the same read as the symbolic check: a ref made symbolic between them would be read through, and an amendment found on the branch it names would be finished as if the plan ref carried it. No worktree has the plan ref checked out here.
aw_amend crashrec HYPERPOWERS_TEST_CRASH_AT=amend-after-swap
c_aw=$(git -C "$aw" rev-parse feat); git -C "$aw" update-ref refs/heads/aw-pub "$c_aw"; git -C "$aw" update-ref --no-deref refs/heads/feat "$c_aw^"
lg_awpub=$(cksum < "$wsaw/progress.md"); am_awpub=$(ls -A "$wsaw/amends" 2>/dev/null)
aw_amend crashrec HYPERPOWERS_TEST_WRITER_AT=amend-symref-before-recovery:aw-pub
if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the plan ref feat is a symbolic ref; amend writes only a branch that holds a commit" "$TEST_ROOT/aw.err" && [ "$(cksum < "$wsaw/progress.md")" = "$lg_awpub" ] && [ "$(ls -A "$wsaw/amends" 2>/dev/null)" = "$am_awpub" ] && [ -n "$am_awpub" ] && [ "$(git -C "$aw" rev-parse aw-pub)" = "$c_aw" ]; then pass "a plan ref made symbolic before amend's recovery reads it is refused before any write, never read through to an amendment on the branch it names"; else fail "a plan ref made symbolic before amend's recovery reads it is refused (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" update-ref --no-deref refs/heads/feat "$c_aw"; git -C "$aw" update-ref -d refs/heads/aw-pub
aw_retry crashrec
if [ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] && ! git -C "$aw" symbolic-ref -q refs/heads/feat >/dev/null 2>&1; then pass "the same amend finishes once the plan ref is direct again"; else fail "the same amend finishes once the plan ref is direct again (rc=$rc: $out)"; fi
# The overlap scan checks the amendment records against the plan ref's commit as amend read it, not the ref by name again: a leftover record whose commit is on another branch carries an acceptance of a conflict this plan really has, and a plan ref switched to that branch for the scan and back after must not count it.
hs_aba=$(git -C "$aw" rev-parse feat)
git -C "$aw" update-ref refs/heads/aw-aba "$(git -C "$aw" commit-tree "$(git -C "$aw" rev-parse "feat^{tree}")" -p "$hs_aba" -m "off the plan ref")"
git -C "$aw" show feat:docs/plan.md | awk '{ print } /^\*\*Depends on:\*\*/ { print ""; print "**Files:**"; print "- Modify: `src/aba.sh`" }' > "$TEST_ROOT/aw.aba"
n_aba=$(git -C "$aw" hash-object "$TEST_ROOT/aw.aba")
printf 'base=%s\nblob=%s\ncommit=%s\naccept=tasks=1,2 path=src/aba.sh\n' "$(git -C "$aw" rev-parse feat:docs/plan.md)" "$n_aba" "$(git -C "$aw" rev-parse aw-aba)" > "$wsaw/amends/leftover-aba"
lg_awaba=$(cksum < "$wsaw/progress.md"); am_awaba=$(ls -A "$wsaw/amends" 2>/dev/null)
rm -f "$seam_aw"
out=$(cd "$aw" && env HYPERPOWERS_TEST_SEAM_MARK="$seam_aw" HYPERPOWERS_TEST_WRITER_AT=amend-overlaps-aba:aw-aba bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/aw.aba" --base "$(git -C "$aw" rev-parse feat:docs/plan.md)" --message aba 2>"$TEST_ROOT/aw.err"); rc=$?
if [ -f "$seam_aw" ] && [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | sed -n 1p)" = "status=conflicts plan=${n_aba:0:7} count=1" ] && [ "$(printf '%s\n' "$out" | sed -n 2p)" = "conflict tasks=1,2 shares=src/aba.sh" ] && [ "$(git -C "$aw" rev-parse refs/heads/feat)" = "$hs_aba" ] && ! git -C "$aw" symbolic-ref -q refs/heads/feat >/dev/null 2>&1 && [ "$(cksum < "$wsaw/progress.md")" = "$lg_awaba" ] && [ "$(ls -A "$wsaw/amends" 2>/dev/null)" = "$am_awaba" ]; then pass "amend's overlap scan does not count a leftover record's acceptance when the plan ref is switched to the branch carrying its commit"; else fail "amend's overlap scan does not count a leftover record's acceptance when the plan ref is switched to the branch carrying its commit (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $(printf '%s' "$out" | tr '\n' '|'): $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
rm -f "$wsaw/amends/leftover-aba"; git -C "$aw" update-ref -d refs/heads/aw-aba
# The link variant: where the index holds a symbolic link, a regular file holding the link's target text hashes to the same blob, and is still no match. hp_plan_dir refuses a linked plan path, so the plan line is written by hand and the caller stays on main, where the plan is a regular file.
al="$TEST_ROOT/al"; make_repo "$al"
mkdir -p "$al/docs"; : > "$al/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n' > "$al/docs/plan.md"; git -C "$al" add docs; git -C "$al" commit -qm plan
git -C "$al" switch -q -c feat; rm "$al/docs/plan.md"; ln -s plan-target "$al/docs/plan.md"; printf 'plan-target' > "$al/docs/plan-target"; git -C "$al" add docs; git -C "$al" commit -qm "plan as a link"; git -C "$al" switch -q main
wsal=$(run_sdd_dir "$al" docs/plan.md 2>/dev/null); r7_al=$(git -C "$al" rev-list --max-parents=0 HEAD | cut -c1-7)
printf '# SDD ledger — plan: docs/plan.md\nplan: integration feat code-root %s plan-ref feat plan-root %s spec docs/spec.md\n' "$r7_al" "$r7_al" > "$wsal/progress.md"
git -C "$al" worktree add -q "$TEST_ROOT/al-wt" feat >/dev/null 2>&1
b_al=$(git -C "$al" rev-parse feat:docs/plan.md)
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A2\n\n**Depends on:** none\n' > "$TEST_ROOT/al.cand"
rm -f "$TEST_ROOT/al.seam"
out=$(cd "$al" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/al.seam" HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:unlink bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/al.cand" --base "$b_al" --message link 2>"$TEST_ROOT/al.err"); rc=$?
if [ -f "$TEST_ROOT/al.seam" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "but the worktree $TEST_ROOT/al-wt could not be refreshed to it" "$TEST_ROOT/al.err" && [ -f "$TEST_ROOT/al-wt/docs/plan.md" ] && [ ! -L "$TEST_ROOT/al-wt/docs/plan.md" ] && [ "$(cat "$TEST_ROOT/al-wt/docs/plan.md")" = plan-target ]; then pass "a regular file holding a link's target text where the index holds the link is no match, and it is put back unchanged"; else fail "a regular file holding a link's target text where the index holds the link is no match, and it is put back unchanged (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/al.err"))"; fi
# A link whose target ends in a newline is compared whole: $(readlink) would drop the newline, read the clean link as changed, and put it back without it.
an="$TEST_ROOT/an"; make_repo "$an"
mkdir -p "$an/docs"; : > "$an/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Depends on:** none\n' > "$an/docs/plan.md"; git -C "$an" add docs; git -C "$an" commit -qm plan
t_an=$(printf 'plan-target\nx'); t_an=${t_an%x}
git -C "$an" switch -q -c feat; rm "$an/docs/plan.md"; ln -s "$t_an" "$an/docs/plan.md"; printf '%s' "$t_an" > "$an/docs/$t_an"; git -C "$an" add docs; git -C "$an" commit -qm "plan as a link whose target ends in a newline"; git -C "$an" switch -q main
wsan=$(run_sdd_dir "$an" docs/plan.md 2>/dev/null); r7_an=$(git -C "$an" rev-list --max-parents=0 HEAD | cut -c1-7)
printf '# SDD ledger — plan: docs/plan.md\nplan: integration feat code-root %s plan-ref feat plan-root %s spec docs/spec.md\n' "$r7_an" "$r7_an" > "$wsan/progress.md"
git -C "$an" worktree add -q "$TEST_ROOT/an-wt" feat >/dev/null 2>&1
b_an=$(git -C "$an" rev-parse feat:docs/plan.md)
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A2\n\n**Depends on:** none\n' > "$TEST_ROOT/an.cand"
out=$(cd "$an" && bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/an.cand" --base "$b_an" --message nl 2>"$TEST_ROOT/an.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ -z "$(git -C "$TEST_ROOT/an-wt" status --porcelain)" ]; then pass "a clean link whose target ends in a newline takes the refresh"; else fail "a clean link whose target ends in a newline takes the refresh (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/an.err"))"; fi
# Path fields escape control characters: a worktree path holding a newline prints as %0A, so the status line stays one line; a space still prints as %20 and a % as itself.
en="$TEST_ROOT/enc-repo"; make_repo "$en"; git -C "$en" switch -q -c feat
mkdir -p "$en/docs"; : > "$en/docs/spec.md"; printf '# N\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$en/docs/plan.md"; git -C "$en" add docs; git -C "$en" commit -qm plan
wsen=$(run_sdd_dir "$en" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsen/progress.md"
run_state "$en" register docs/plan.md --session s1 --integration feat >/dev/null; git -C "$en" switch -q --detach
sed 's/^### Task 1: A$/### Task 1: A1/' "$en/docs/plan.md" > "$TEST_ROOT/en.c1"; b_en=$(git -C "$en" rev-parse feat:docs/plan.md)
# en_case <worktree dir> <expected worktree= field> <label>: a worktree on the plan ref with a local edit refuses the amendment as checked-out, naming it.
en_case() {
  git -C "$en" worktree add -q "$1" feat >/dev/null 2>&1
  printf 'local edit\n' >> "$1/docs/plan.md"
  out=$(cd "$en" && bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/en.c1" --base "$b_en" --message enc 2>/dev/null); rc=$?
  if [ "$rc" -eq 13 ] && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] && [ "$out" = "status=checked-out worktree=$2" ]; then pass "$3"; else fail "$3 (rc=$rc: $(printf '%s' "$out" | tr '\n' '|'))"; fi
  git -C "$en" worktree remove --force "$1" >/dev/null 2>&1
}
en_case "$TEST_ROOT/enc"$'\n'"wt" "$TEST_ROOT/enc%0Awt" "a worktree path holding a newline prints as %0A and its status line stays one line"
en_case "$TEST_ROOT/enc wt" "$TEST_ROOT/enc%20wt" "a worktree path holding a space still prints as %20"
en_case "$TEST_ROOT/enc%wt" "$TEST_ROOT/enc%wt" "a worktree path holding % prints unchanged"
state_suite_status
