#!/usr/bin/env bash
# SDD state branch: a hostile tree is refused on every route to disk (checkout creation, apply, plain extraction).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "=== a hostile tree is refused before any of it reaches disk ==="
# The branch is foreign content. Every way a tree reaches this host is
# validated the same way: when the checkout is created at a tip, and when a
# commit is applied to an existing one.
# a. A fresh host whose tip carries the ledger as a link out of the cache.
make_pair p22
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa22=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws22=$(basename "$wsa22")
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa22/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
outside22="$TEST_ROOT/outside-p22"; mkdir -p "$outside22"; printf 'untouched\n' > "$outside22/victim"
idx22="$TEST_ROOT/p22.index"; tip22=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
lb22=$(printf '%s' "$outside22/victim" | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx22"; GIT_INDEX_FILE=$idx22 git -C "$PAIR_A" read-tree "$tip22"
GIT_INDEX_FILE=$idx22 git -C "$PAIR_A" update-index --force-remove "plans/$ws22/progress.md"
GIT_INDEX_FILE=$idx22 git -C "$PAIR_A" update-index --add --cacheinfo "120000,$lb22,plans/$ws22/progress.md"
evil22=$(printf 'the ledger is a link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx22 git -C "$PAIR_A" write-tree)" -p "$tip22")
git -C "$PAIR_A" push -q origin "$evil22:refs/heads/hyperpowers/state" 2>/dev/null
co_b22="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p22.out" 2> "$TEST_ROOT/p22.err"; rc=$?
out=$(cat "$TEST_ROOT/p22.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'symbolic link' "$TEST_ROOT/p22.err" && grep -q "plans/$ws22/progress.md" "$TEST_ROOT/p22.err"; then pass "a tip whose ledger is a symbolic link is refused when the checkout would be created"; else fail "a tip whose ledger is a symbolic link is refused when the checkout would be created (rc=$rc: $out: $(cat "$TEST_ROOT/p22.err"))"; fi
if [ ! -e "$co_b22/.git" ] && ! ls -d "$co_b22".tmp-* >/dev/null 2>&1 && [ "$(cat "$outside22/victim")" = "untouched" ]; then pass "no checkout and no temporary one is left behind, and the link's target is untouched"; else fail "no checkout and no temporary one is left behind, and the link's target is untouched"; fi
rc=0; out=$(run_sdd_dir "$PAIR_B" docs/plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(cat "$outside22/victim")" = "untouched" ]; then pass "sdd-dir on that host prints no path and exits 2"; else fail "sdd-dir on that host prints no path and exits 2 (rc=$rc: $out)"; fi
# b. A fresh host whose tip carries a recovery journal as plain files.
make_pair p23
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa23=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws23=$(basename "$wsa23")
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa23/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
live23=$(wc -c < "$wsa23/progress.md" | tr -d ' ')
forged23="$TEST_ROOT/p23.staged"; cp "$wsa23/progress.md" "$forged23"
printf 'Task 99: complete (commits dead000..beef000, review clean)\n' >> "$forged23"
new23=$(wc -c < "$forged23" | tr -d ' ')
idx23="$TEST_ROOT/p23.index"; tip23=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
jb23=$(printf '%s %s plans/%s/progress.md\n' "$live23" "$new23" "$ws23" | git -C "$PAIR_A" hash-object -w --stdin)
sb23=$(git -C "$PAIR_A" hash-object -w "$forged23")
rm -f "$idx23"; GIT_INDEX_FILE=$idx23 git -C "$PAIR_A" read-tree "$tip23"
GIT_INDEX_FILE=$idx23 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$jb23,.rewrite/$ws23.journal"
GIT_INDEX_FILE=$idx23 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$sb23,.rewrite/$ws23.staged"
evil23=$(printf 'a journal in the tree\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx23 git -C "$PAIR_A" write-tree)" -p "$tip23")
git -C "$PAIR_A" push -q origin "$evil23:refs/heads/hyperpowers/state" 2>/dev/null
co_b23="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p23.out" 2> "$TEST_ROOT/p23.err"; rc=$?
out=$(cat "$TEST_ROOT/p23.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar' "$TEST_ROOT/p23.err"; then pass "a tip carrying a committed recovery journal is refused when the checkout would be created"; else fail "a tip carrying a committed recovery journal is refused when the checkout would be created (rc=$rc: $out: $(cat "$TEST_ROOT/p23.err"))"; fi
if [ ! -e "$co_b23/.git" ] && ! ls -d "$co_b23".tmp-* >/dev/null 2>&1 && ! grep -rq 'Task 99' "$co_b23" 2>/dev/null; then pass "no checkout is created and no ledger on this host holds the forged line"; else fail "no checkout is created and no ledger on this host holds the forged line"; fi
# c. The same pair of files arriving at a host that already has a checkout.
make_pair p24
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa24=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws24=$(basename "$wsa24")
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa24/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
co_b24="$STATE_ROOT/$(state_key "$PAIR_B")"; wsb24="$co_b24/plans/$ws24"
before24=$(git -C "$co_b24" hash-object "$wsb24/progress.md")
live24=$(wc -c < "$wsb24/progress.md" | tr -d ' ')
forged24="$TEST_ROOT/p24.staged"; cp "$wsb24/progress.md" "$forged24"
printf 'Task 99: complete (commits dead000..beef000, review clean)\n' >> "$forged24"
new24=$(wc -c < "$forged24" | tr -d ' ')
idx24="$TEST_ROOT/p24.index"; tip24=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
jb24=$(printf '%s %s plans/%s/progress.md\n' "$live24" "$new24" "$ws24" | git -C "$PAIR_A" hash-object -w --stdin)
sb24=$(git -C "$PAIR_A" hash-object -w "$forged24")
rm -f "$idx24"; GIT_INDEX_FILE=$idx24 git -C "$PAIR_A" read-tree "$tip24"
GIT_INDEX_FILE=$idx24 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$jb24,.rewrite/$ws24.journal"
GIT_INDEX_FILE=$idx24 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$sb24,.rewrite/$ws24.staged"
evil24=$(printf 'a journal in the tree\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx24 git -C "$PAIR_A" write-tree)" -p "$tip24")
git -C "$PAIR_A" push -q origin "$evil24:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p24.out" 2> "$TEST_ROOT/p24.err"; rc=$?
out=$(cat "$TEST_ROOT/p24.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar' "$TEST_ROOT/p24.err"; then pass "a committed recovery journal arriving by fast-forward is refused on apply"; else fail "a committed recovery journal arriving by fast-forward is refused on apply (rc=$rc: $out: $(cat "$TEST_ROOT/p24.err"))"; fi
if [ ! -f "$co_b24/.sync-applying" ] && [ ! -e "$co_b24/.rewrite" ] && [ "$(git -C "$co_b24" hash-object "$wsb24/progress.md")" = "$before24" ]; then pass "nothing is applied: no marker, no sidecar on disk, the ledger as it was"; else fail "nothing is applied: no marker, no sidecar on disk, the ledger as it was"; fi
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(git -C "$co_b24" hash-object "$wsb24/progress.md")" = "$before24" ]; then pass "a second sync refuses it the same way"; else fail "a second sync refuses it the same way (rc=$rc: $out)"; fi
# d. A checkout created before this fix, whose HEAD already tracks the pair.
make_pair p25
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa25=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws25=$(basename "$wsa25")
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa25/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
co_a25="$STATE_ROOT/$(state_key "$PAIR_A")"
before25=$(git -C "$co_a25" hash-object "$wsa25/progress.md")
live25=$(wc -c < "$wsa25/progress.md" | tr -d ' ')
mkdir -p "$co_a25/.rewrite"
cp "$wsa25/progress.md" "$co_a25/.rewrite/$ws25.staged"
printf 'Task 99: complete (commits dead000..beef000, review clean)\n' >> "$co_a25/.rewrite/$ws25.staged"
new25=$(wc -c < "$co_a25/.rewrite/$ws25.staged" | tr -d ' ')
printf '%s %s plans/%s/progress.md\n' "$live25" "$new25" "$ws25" > "$co_a25/.rewrite/$ws25.journal"
git -C "$co_a25" add -f .rewrite >/dev/null 2>&1
git -C "$co_a25" -c user.name=t -c user.email=t@example.com commit -qm "a sidecar on the branch" >/dev/null 2>&1
run_state "$PAIR_A" snapshot docs/plan.md > "$TEST_ROOT/p25.out" 2> "$TEST_ROOT/p25.err"; rc=$?
out=$(cat "$TEST_ROOT/p25.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar' "$TEST_ROOT/p25.err"; then pass "a snapshot refuses to run recovery from files the branch tracks"; else fail "a snapshot refuses to run recovery from files the branch tracks (rc=$rc: $out: $(cat "$TEST_ROOT/p25.err"))"; fi
out=$(run_state "$PAIR_A" sync docs/plan.md 2>"$TEST_ROOT/p25b.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar' "$TEST_ROOT/p25b.err"; then pass "sync refuses the same tracked sidecar"; else fail "sync refuses the same tracked sidecar (rc=$rc: $out: $(cat "$TEST_ROOT/p25b.err"))"; fi
if [ "$(git -C "$co_a25" hash-object "$wsa25/progress.md")" = "$before25" ] && [ -f "$co_a25/.rewrite/$ws25.journal" ] && [ -f "$co_a25/.rewrite/$ws25.staged" ]; then pass "the ledger is unchanged and the tracked journal is neither run nor removed"; else fail "the ledger is unchanged and the tracked journal is neither run nor removed ($(cat "$wsa25/progress.md" | tr '\n' '|'))"; fi
# e. A submodule entry inside a workspace.
make_pair p26
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa26=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws26=$(basename "$wsa26")
printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa26/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
co_b26="$STATE_ROOT/$(state_key "$PAIR_B")"
idx26="$TEST_ROOT/p26.index"; tip26=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
rm -f "$idx26"; GIT_INDEX_FILE=$idx26 git -C "$PAIR_A" read-tree "$tip26"
GIT_INDEX_FILE=$idx26 git -C "$PAIR_A" update-index --add --cacheinfo "160000,$tip26,plans/$ws26/vendor"
evil26=$(printf 'a submodule in a workspace\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx26 git -C "$PAIR_A" write-tree)" -p "$tip26")
git -C "$PAIR_A" push -q origin "$evil26:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p26.out" 2> "$TEST_ROOT/p26.err"; rc=$?
out=$(cat "$TEST_ROOT/p26.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'submodule entry' "$TEST_ROOT/p26.err" && [ ! -e "$co_b26/plans/$ws26/vendor" ]; then pass "a submodule entry inside a workspace is refused and never materialized"; else fail "a submodule entry inside a workspace is refused and never materialized (rc=$rc: $out: $(cat "$TEST_ROOT/p26.err"))"; fi
# f. A plain-backend host, where git archive writes the tip's entries
# straight into the plain cache. Nothing inspected that tree, so the link
# landed; sdd-dir then refused the workspace it had just written, and the
# remedy it printed could not clear the tip it keeps re-extracting.
make_pair p27
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
wsa27=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws27=$(basename "$wsa27")
# Host B fails its worktree add once, against a branch that holds no
# workspace yet: backend=plain is recorded and nothing is materialized.
git -C "$PAIR_B" fetch -q origin "+refs/heads/hyperpowers/state:refs/remotes/origin/hyperpowers/state" 2>/dev/null
keyb27=$(state_key "$PAIR_B"); plainb27="$XDG_CACHE_HOME/hyperpowers/sdd/$keyb27"
out=$(cd "$PAIR_B" && HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 bash "$SDD_DIR" docs/plan.md 2>/dev/null)
if [ "$out" = "$plainb27/plans/$ws27" ] && [ "$(head -n1 "$STATE_ROOT/$keyb27.backend")" = plain ]; then pass "the plain host records its backend before the branch carries the plan"; else fail "the plain host records its backend before the branch carries the plan ($out)"; fi
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa27/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
outside27="$TEST_ROOT/outside-p27"; mkdir -p "$outside27"; printf 'untouched\n' > "$outside27/victim"
idx27="$TEST_ROOT/p27.index"; tip27=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
lb27=$(printf '%s' "$outside27/victim" | git -C "$PAIR_A" hash-object -w --stdin)
rb27=$(git -C "$PAIR_A" rev-parse "hyperpowers/state:plans/$ws27/progress.md")
rm -f "$idx27"; GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" read-tree "$tip27"
GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" update-index --force-remove "plans/$ws27/progress.md"
GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" update-index --add --cacheinfo "120000,$lb27,plans/$ws27/progress.md"
evil27=$(printf 'the ledger is a link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" write-tree)" -p "$tip27")
git -C "$PAIR_A" push -q origin "$evil27:refs/heads/hyperpowers/state" 2>/dev/null
# The host fetches for itself: sync returns on the backend file alone.
git -C "$PAIR_B" fetch -q origin "+refs/heads/hyperpowers/state:refs/remotes/origin/hyperpowers/state" 2>/dev/null
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=plain" ]; then pass "sync on the plain host reports the backend"; else fail "sync on the plain host reports the backend (rc=$rc: $out)"; fi
rc=0; out=$(run_sdd_dir "$PAIR_B" docs/plan.md 2> "$TEST_ROOT/p27.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'symbolic link' "$TEST_ROOT/p27.err" && grep -q "plans/$ws27/progress.md" "$TEST_ROOT/p27.err" && grep -q 'hyperpowers/state' "$TEST_ROOT/p27.err"; then pass "the plain fallback refuses a tip whose ledger is a symbolic link, naming the branch to repair"; else fail "the plain fallback refuses a tip whose ledger is a symbolic link, naming the branch to repair (rc=$rc: $out: $(cat "$TEST_ROOT/p27.err"))"; fi
if [ "$(grep -c '^sdd-dir:' "$TEST_ROOT/p27.err")" -eq 1 ]; then pass "a specific refusal is the only sdd-dir line on stderr"; else fail "a specific refusal is the only sdd-dir line on stderr ($(grep -c '^sdd-dir:' "$TEST_ROOT/p27.err") lines)"; fi
if [ -z "$(find "$plainb27" -type l 2>/dev/null)" ] && ! ls -d "$plainb27"/.materialize.* >/dev/null 2>&1 && [ "$(cat "$outside27/victim")" = "untouched" ]; then pass "no link and no staging directory reach the plain cache, and the link's target is untouched"; else fail "no link and no staging directory reach the plain cache, and the link's target is untouched ($(find "$plainb27" -type l 2>/dev/null | tr '\n' ' '))"; fi
# The remedy it prints is reachable: the branch gets the regular file back.
rm -f "$idx27"; GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" read-tree "$evil27"
GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" update-index --force-remove "plans/$ws27/progress.md"
GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$rb27,plans/$ws27/progress.md"
fixed27=$(printf 'the ledger is a file again\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx27 git -C "$PAIR_A" write-tree)" -p "$evil27")
git -C "$PAIR_A" push -q origin "$fixed27:refs/heads/hyperpowers/state" 2>/dev/null
git -C "$PAIR_B" fetch -q origin "+refs/heads/hyperpowers/state:refs/remotes/origin/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
rc=0; out=$(run_sdd_dir "$PAIR_B" docs/plan.md 2>/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$plainb27/plans/$ws27" ] && [ ! -L "$out/progress.md" ] && [ "$(sed -n 2p "$out/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ]; then pass "with the link replaced on the branch the same call materializes the workspace"; else fail "with the link replaced on the branch the same call materializes the workspace (rc=$rc: $out)"; fi
# A second plan, to exercise the publish itself. This host's state branch is
# behind origin (the forged tips above were pushed straight to it), so A
# syncs before it snapshots: an unsynced push is rejected and the tip B reads
# would never carry the plan.
: > "$PAIR_A/docs/plan2.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan2; git -C "$PAIR_A" push -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan2.md >/dev/null
wsa27b=$(run_sdd_dir "$PAIR_A" docs/plan2.md); printf '# SDD ledger — plan: docs/plan2.md\n' > "$wsa27b/progress.md"
run_state "$PAIR_A" snapshot docs/plan2.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null; git -C "$PAIR_B" fetch -q origin hyperpowers/state 2>/dev/null
plain27="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$PAIR_B")"; ws27b=$(basename "$wsa27b")
# The materialization above recorded its source in the backend file, which
# the checks below read for a source no failed call may write.
printf 'plain\n' > "$STATE_ROOT/$(state_key "$PAIR_B").backend"
# The destination reappears after it was cleared: the publish refuses rather
# than nesting the staged copy inside it, and nothing is recorded.
rc=0; out=$(HYPERPOWERS_TEST_WRITER_AT="materialize-before-publish:$ws27b" run_sdd_dir "$PAIR_B" docs/plan2.md 2> "$TEST_ROOT/p27c.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(grep -c '^sdd-dir:' "$TEST_ROOT/p27c.err")" -eq 1 ] && grep -q 'could not materialize' "$TEST_ROOT/p27c.err" && [ ! -e "$plain27/plans/$ws27b/$ws27b" ] && [ ! -f "$plain27/plans/$ws27b/progress.md" ] && [ -f "$plain27/plans/$ws27b/stray" ] && ! grep -q "source=" "$STATE_ROOT/$(state_key "$PAIR_B").backend"; then pass "a destination that reappears right before the rename is refused, not nested, its contents kept, and nothing recorded"; else fail "a destination that reappears right before the rename is refused (rc=$rc; $(tr '\n' '|' < "$TEST_ROOT/p27c.err"))"; fi
# The occupied destination is never cleared by the helper: a human removes
# it, and the next call materializes.
rm -rf "$plain27/plans/$ws27b"
out=$(run_sdd_dir "$PAIR_B" docs/plan2.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ -f "$out/progress.md" ]; then pass "once the occupied destination is cleared the next call materializes the same plan"; else fail "once the occupied destination is cleared the next call materializes (rc=$rc: $out)"; fi
rm -rf "$plain27/plans/$ws27b"; printf 'plain\n' > "$STATE_ROOT/$(state_key "$PAIR_B").backend"
# A destination that already holds something (no ledger) before the call is
# refused with its contents intact; an empty one is replaced.
mkdir -p "$plain27/plans/$ws27b"; printf 'theirs\n' > "$plain27/plans/$ws27b/notes.txt"
rc=0; out=$(run_sdd_dir "$PAIR_B" docs/plan2.md 2> "$TEST_ROOT/p27d.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(cat "$plain27/plans/$ws27b/notes.txt")" = "theirs" ] && [ ! -f "$plain27/plans/$ws27b/progress.md" ] && [ "$(grep -c '^sdd-dir:' "$TEST_ROOT/p27d.err")" -eq 1 ] && ! grep -q "source=" "$STATE_ROOT/$(state_key "$PAIR_B").backend"; then pass "a destination that already holds files is refused with every byte intact"; else fail "a destination that already holds files is refused with every byte intact (rc=$rc: $out)"; fi
rm -f "$plain27/plans/$ws27b/notes.txt"
out=$(run_sdd_dir "$PAIR_B" docs/plan2.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ -f "$out/progress.md" ]; then pass "an empty pre-existing destination is replaced by the publish"; else fail "an empty pre-existing destination is replaced by the publish (rc=$rc: $out)"; fi
rm -rf "$plain27/plans/$ws27b"; printf 'plain\n' > "$STATE_ROOT/$(state_key "$PAIR_B").backend"
if [ "$(id -u)" -ne 0 ]; then
  mkdir -p "$plain27/plans"; chmod 0555 "$plain27"
  rc=0; out=$(run_sdd_dir "$PAIR_B" docs/plan2.md 2> "$TEST_ROOT/p27b.err") || rc=$?
  chmod 0755 "$plain27"
  if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(grep -c '^sdd-dir:' "$TEST_ROOT/p27b.err")" -eq 1 ] && grep -q 'could not materialize' "$TEST_ROOT/p27b.err"; then pass "an unreported materialization failure gets exactly one generic sdd-dir line"; else fail "an unreported materialization failure gets exactly one generic sdd-dir line (rc=$rc; $(tr '\n' '|' < "$TEST_ROOT/p27b.err"))"; fi
else
  pass "an unreported materialization failure gets exactly one generic sdd-dir line (skipped: root ignores directory modes)"
fi
# g. A root blob at a sidecar's own name. A tree at .restore/ was already
# refused; a blob at exactly .restore passed, reached disk, and had the
# next recover_apply refuse every publishing subcommand on the sidecar the
# branch tracks. All three routes a tree takes to disk refuse it.
make_pair p28
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa28=$(run_sdd_dir "$PAIR_A" docs/plan.md); ws28=$(basename "$wsa28")
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa28/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
clean28=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
idx28="$TEST_ROOT/p28.index"
bb28=$(printf 'a restore copy the branch carries\n' | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx28"; GIT_INDEX_FILE=$idx28 git -C "$PAIR_A" read-tree "$clean28"
GIT_INDEX_FILE=$idx28 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$bb28,.restore"
evil28=$(printf 'the restore sidecar as a root blob\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx28 git -C "$PAIR_A" write-tree)" -p "$clean28")
git -C "$PAIR_A" push -q origin "$evil28:refs/heads/hyperpowers/state" 2>/dev/null
co_b28="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p28.out" 2> "$TEST_ROOT/p28.err"; rc=$?
out=$(cat "$TEST_ROOT/p28.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar at \.restore' "$TEST_ROOT/p28.err" && [ ! -e "$co_b28/.git" ] && [ ! -e "$co_b28/.restore" ]; then pass "a root blob at .restore is refused when the checkout would be created"; else fail "a root blob at .restore is refused when the checkout would be created (rc=$rc: $out: $(cat "$TEST_ROOT/p28.err"))"; fi
# The same blob arriving by fast-forward at a host that already has a checkout.
git -C "$PAIR_A" push -q -f origin "$clean28:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null 2>&1
wsb28="$co_b28/plans/$ws28"; before28=$(git -C "$co_b28" hash-object "$wsb28/progress.md")
git -C "$PAIR_A" push -q origin "$evil28:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p28b.out" 2> "$TEST_ROOT/p28b.err"; rc=$?
out=$(cat "$TEST_ROOT/p28b.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'recovery sidecar at \.restore' "$TEST_ROOT/p28b.err" && [ ! -e "$co_b28/.restore" ] && [ ! -f "$co_b28/.sync-applying" ] && [ "$(git -C "$co_b28" hash-object "$wsb28/progress.md")" = "$before28" ]; then pass "a root blob at .restore arriving by fast-forward is refused on apply, with nothing written"; else fail "a root blob at .restore arriving by fast-forward is refused on apply (rc=$rc: $out: $(cat "$TEST_ROOT/p28b.err"))"; fi
# And on the plain backend, where git archive would write it straight into
# the cache. The remote tip B just fetched carries the blob.
plain28="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$PAIR_B")"
err=$(materialize "$PAIR_B" "$ws28" "$plain28/plans/$ws28" 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$err" | grep -q 'recovery sidecar at .restore' && [ ! -e "$plain28/plans/$ws28" ] && [ ! -e "$plain28/.restore" ]; then pass "a root blob at .restore is refused before the plain fallback extracts the tip"; else fail "a root blob at .restore is refused before the plain fallback extracts the tip (rc=$rc: $err)"; fi

state_suite_status
