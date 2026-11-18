#!/usr/bin/env bash
# SDD state branch: the apply path (leftover entries, containment, sha256 markers, killed removals, new-ledger and rewrite recovery, the litter sweep).
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "=== leftover entries under plans/ ==="
# A leftover entry directly under plans/ must not wedge every later sync.
make_pair p11
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null; wsb="$co_b/plans/$(basename "$wsa")"
advance() { printf '%s\n' "$1" >> "$wsa/progress.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null; }
# A tomb a killed finish or prune left for a plan no later call revisits.
tomb_p11="$co_b/plans/.removing-gone-1234abcd-999"
mkdir -p "$tomb_p11"; printf 'orphaned copy\n' > "$tomb_p11/progress.md"
quar_p11="$co_b/plans/.pruned-gone-1234abcd-999"; mkdir -p "$quar_p11"; printf 'quarantined copy\n' > "$quar_p11/progress.md"
# Names with a space: git status quotes such paths, and the scan must still
# see the leftovers for what they are.
tomb_p11s="$co_b/plans/.removing-old plan-1234abcd-999"; mkdir -p "$tomb_p11s"; printf 'orphaned copy\n' > "$tomb_p11s/progress.md"
quar_p11s="$co_b/plans/.pruned-old plan-1234abcd-999"; mkdir -p "$quar_p11s"; printf 'quarantined copy\n' > "$quar_p11s/progress.md"
advance 'line one'
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && grep -q '^line one$' "$wsb/progress.md" && [ -d "$tomb_p11" ] && [ -d "$quar_p11" ] && [ -d "$tomb_p11s" ] && [ -d "$quar_p11s" ]; then pass "a tomb or a quarantine left under plans/ by a removal, with or without a space in its name, does not stop the apply"; else fail "a tomb or a quarantine left under plans/ by a removal, with or without a space in its name, does not stop the apply (rc=$rc: $out)"; fi
rm -rf "$tomb_p11" "$quar_p11" "$tomb_p11s" "$quar_p11s"
# Any other leftover entry still stops the apply, and names itself.
printf 'stray\n' > "$co_b/plans/stray.txt"
advance 'line two'
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p11.out" 2> "$TEST_ROOT/p11.err"; rc=$?
out=$(cat "$TEST_ROOT/p11.out")
if [ "$rc" -eq 3 ] && [ "${out%% *}" = "status=busy" ] && grep -q 'plans/stray.txt' "$TEST_ROOT/p11.err"; then pass "another leftover entry under plans/ is busy with the path named on stderr"; else fail "another leftover entry under plans/ is busy with the path named on stderr (rc=$rc: $out: $(cat "$TEST_ROOT/p11.err"))"; fi
rm -f "$co_b/plans/stray.txt"
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && grep -q '^line two$' "$wsb/progress.md"; then pass "the apply resumes once the named entry is gone"; else fail "the apply resumes once the named entry is gone (rc=$rc: $out)"; fi
# A crash inside the recovery between its ref move and its tomb loop: the
# tombs go before the ref, so the crash leaves nothing under plans/.
: > "$PAIR_A/docs/fin.md"; git -C "$PAIR_A" add docs/fin.md; git -C "$PAIR_A" commit -qm fin; git -C "$PAIR_A" push -q origin main 2>/dev/null; git -C "$PAIR_B" pull -q origin main 2>/dev/null
wsf=$(run_sdd_dir "$PAIR_A" docs/fin.md); printf '# SDD ledger — plan: docs/fin.md\n' > "$wsf/progress.md"; run_state "$PAIR_A" claim docs/fin.md final --session s-a >/dev/null
run_state "$PAIR_A" snapshot docs/fin.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
run_state "$PAIR_A" finish docs/fin.md --session s-a >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=sync-after-marker bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 )
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=recover-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ -f "$co_b/.sync-applying" ] && ! ls -d "$co_b/plans/.removing-$(basename "$wsf")-"* >/dev/null 2>&1; then pass "the recovery deletes the verified copies before it moves the ref"; else fail "the recovery deletes the verified copies before it moves the ref (rc=$rc)"; fi
advance 'line three'
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ ! -f "$co_b/.sync-applying" ] && [ ! -d "$co_b/plans/$(basename "$wsf")" ] && grep -q '^line three$' "$wsb/progress.md"; then pass "the next sync after that crash finishes the apply and keeps going"; else fail "the next sync after that crash finishes the apply and keeps going (rc=$rc: $out)"; fi
# A workspace the branch tracks under a leftover's name (a plan file from
# before this release whose name began with a dot): its dirty report holds
# the apply like any other workspace's, and a remote change to the same
# path never overwrites it.
co_a11="$STATE_ROOT/$(state_key "$PAIR_A")"; legacy11=".pruned-legacy-12345678"
mkdir -p "$co_a11/plans/$legacy11"; printf '# SDD ledger — plan: docs/legacy.md\n' > "$co_a11/plans/$legacy11/progress.md"; printf 'report v1\n' > "$co_a11/plans/$legacy11/task-1-report.md"
git -C "$co_a11" add -A plans/ && git -C "$co_a11" commit -qm legacy && git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
printf 'local edit\n' > "$co_b/plans/$legacy11/task-1-report.md"
printf 'report v2\n' > "$co_a11/plans/$legacy11/task-1-report.md"; git -C "$co_a11" add -A plans/ && git -C "$co_a11" commit -qm legacy2 && git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p11c.out" 2> "$TEST_ROOT/p11c.err"; rc=$?
out=$(cat "$TEST_ROOT/p11c.out")
if [ "$rc" -eq 3 ] && [ "${out%% *}" = "status=busy" ] && grep -q "plans/$legacy11/task-1-report.md" "$TEST_ROOT/p11c.err" && [ "$(cat "$co_b/plans/$legacy11/task-1-report.md")" = "local edit" ]; then pass "a dirty report in a tracked workspace named like a leftover holds the apply and is not overwritten"; else fail "a dirty report in a tracked workspace named like a leftover holds the apply and is not overwritten (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/p11c.err"))"; fi
printf 'report v1\n' > "$co_b/plans/$legacy11/task-1-report.md"
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ "$(cat "$co_b/plans/$legacy11/task-1-report.md")" = "report v2" ]; then pass "with the local edit put back the apply proceeds and the remote change lands"; else fail "with the local edit put back the apply proceeds and the remote change lands (rc=$rc: $out)"; fi
# The same for a tracked file directly under plans/ whose name reads like a
# leftover: a file is not a workspace directory, so the tracked lookup must
# not ask for a tree, or the exemption would swallow the file's dirty row
# and the apply would write over the local bytes.
file11="plans/.removing-trackedfile-12345678"
printf 'tracked v1\n' > "$co_a11/$file11"
git -C "$co_a11" add -A plans/ && git -C "$co_a11" commit -qm trackedfile && git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
printf 'local edit\n' > "$co_b/$file11"
printf 'tracked v2\n' > "$co_a11/$file11"; git -C "$co_a11" add -A plans/ && git -C "$co_a11" commit -qm trackedfile2 && git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p11d.out" 2> "$TEST_ROOT/p11d.err"; rc=$?
out=$(cat "$TEST_ROOT/p11d.out")
if [ "$rc" -eq 3 ] && [ "${out%% *}" = "status=busy" ] && grep -q "$file11" "$TEST_ROOT/p11d.err" && [ "$(cat "$co_b/$file11")" = "local edit" ]; then pass "a dirty tracked file under plans/ named like a leftover holds the apply and is not overwritten"; else fail "a dirty tracked file under plans/ named like a leftover holds the apply and is not overwritten (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/p11d.err"))"; fi
printf 'tracked v1\n' > "$co_b/$file11"
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ "$(cat "$co_b/$file11")" = "tracked v2" ]; then pass "with that edit reverted the apply fast-forwards and the remote change lands"; else fail "with that edit reverted the apply fast-forwards and the remote change lands (rc=$rc: $out)"; fi
# A leftover as the only entry under plans/: with no tracked entry there,
# git collapses the directory to one `?? plans/` row, which no exemption
# names and whose advice (move or delete the dossier root) is wrong; the
# scan lists untracked files one by one, so the row is the leftover's own.
make_pair p11b
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
co_b11="$STATE_ROOT/$(state_key "$PAIR_B")"
sole11="$co_b11/plans/.removing-gone-1234abcd-999"; mkdir -p "$sole11"; printf 'orphaned copy\n' > "$sole11/progress.md"
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p11b.out" 2> "$TEST_ROOT/p11b.err"; rc=$?
out=$(cat "$TEST_ROOT/p11b.out")
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ -f "$co_b11/plans/$(basename "$wsa")/progress.md" ] && [ -d "$sole11" ] && ! grep -q 'plans/ is not part of a plan workspace' "$TEST_ROOT/p11b.err"; then pass "a leftover that is the only entry under plans/ does not stop the apply"; else fail "a leftover that is the only entry under plans/ does not stop the apply (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/p11b.err"))"; fi
rm -rf "$sole11"
# An incoming commit whose first version adds a tracked entry of a dotted
# name a local removal or prune copy already holds. The exemption reads S
# alone, so without the target's side of it the apply would write the
# incoming files into that copy, which may be the only one of its dossier.
# The helper never makes such a name (hp_plan_ws_name strips leading dots),
# so the commit is built with plumbing.
make_pair p11c
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa11c=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa11c/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
co_b11c="$STATE_ROOT/$(state_key "$PAIR_B")"
dotted11c=".pruned-collide-1234abcd-999"
copy11c="$co_b11c/plans/$dotted11c"
mkdir -p "$copy11c"; printf '# SDD ledger — plan: docs/gone.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$copy11c/progress.md"; printf 'the only report\n' > "$copy11c/task-1-report.md"
cp -a "$copy11c" "$TEST_ROOT/p11c-before"
before11c=$(git -C "$PAIR_B" rev-parse hyperpowers/state)
# The first version of that path on the branch, added by hand on A.
idx11c="$TEST_ROOT/p11c.index"; tip11c=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
lb11c=$(printf 'incoming ledger\n' | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx11c"; GIT_INDEX_FILE=$idx11c git -C "$PAIR_A" read-tree "$tip11c"
GIT_INDEX_FILE=$idx11c git -C "$PAIR_A" update-index --add --cacheinfo "100644,$lb11c,plans/$dotted11c/progress.md"
add11c=$(printf 'a dotted workspace added by hand\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$(GIT_INDEX_FILE=$idx11c git -C "$PAIR_A" write-tree)" -p "$tip11c")
git -C "$PAIR_A" push -q origin "$add11c:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p11c.out" 2> "$TEST_ROOT/p11c.err"; rc=$?
out=$(cat "$TEST_ROOT/p11c.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "plans/$dotted11c" "$TEST_ROOT/p11c.err" && grep -qF "mv '$copy11c' '$co_b11c/.aside-$dotted11c-" "$TEST_ROOT/p11c.err" && diff -r "$TEST_ROOT/p11c-before" "$copy11c" >/dev/null 2>&1 && [ "$(git -C "$PAIR_B" rev-parse hyperpowers/state)" = "$before11c" ] && [ ! -f "$co_b11c/.sync-applying" ]; then pass "an incoming first-add of a dotted name a local removal copy holds is refused, the copy intact and the branch unmoved"; else fail "an incoming first-add of a dotted name a local removal copy holds is refused (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/p11c.err"))"; fi
# Why the line names a path outside plans/: a copy left under plans/ whose
# name still ends in a pid parses as a quarantine, and a later prune
# --apply would delete the copy the refusal exists to protect.
mv "$copy11c" "$copy11c.aside-4242"
find "$copy11c.aside-4242" -depth -exec touch -t 202401010000 {} +
out=$(run_state "$PAIR_B" prune --repo "$PAIR_B" 2>/dev/null)
if printf '%s' "$out" | grep -q "$dotted11c\.aside-4242"; then pass "a copy moved aside under plans/ is listed by prune, which is why the refusal does not name one"; else fail "a copy moved aside under plans/ is listed by prune ($out)"; fi
# The repair the line does name: a root-level path nothing sweeps, scans,
# lists or commits.
mv "$copy11c.aside-4242" "$co_b11c/.aside-$dotted11c-4242"
out=$(run_state "$PAIR_B" prune --repo "$PAIR_B" 2>/dev/null)
if ! printf '%s' "$out" | grep -q aside; then pass "the root-level path the refusal names is listed by nothing"; else fail "the root-level path the refusal names is listed by nothing ($out)"; fi
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ "$(cat "$co_b11c/plans/$dotted11c/progress.md")" = "incoming ledger" ] && [ -f "$co_b11c/.aside-$dotted11c-4242/task-1-report.md" ] && [ -z "$(git -C "$co_b11c" status --porcelain -- plans/)" ]; then pass "with the local copy moved out of plans/ the incoming workspace of that name is applied"; else fail "with the local copy moved out of plans/ the incoming workspace of that name is applied (rc=$rc: $out)"; fi
rm -rf "$co_b11c/.aside-$dotted11c-4242"

echo ""
echo "=== containment on the apply path ==="
# A state branch a remote carries can hold plans/<ws> as a symbolic link,
# and the apply writes with shell redirection: it must refuse instead.
make_pair p12
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
outside12="$TEST_ROOT/outside-p12"; mkdir -p "$outside12"; printf 'untouched\n' > "$outside12/sentinel"
idx12="$TEST_ROOT/p12.index"
tip12=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
link12=$(printf '%s' "$outside12" | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx12"; GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" read-tree "$tip12"
GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" update-index --add --cacheinfo "120000,$link12,plans/evil"
tree12=$(GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" write-tree)
evil1=$(printf 'a workspace that is a link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$tree12" -p "$tip12")
git -C "$PAIR_A" push -q origin "$evil1:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p12.out" 2> "$TEST_ROOT/p12.err"; rc=$?
out=$(cat "$TEST_ROOT/p12.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$co_b/plans/evil" ] && [ ! -L "$co_b/plans/evil" ] && [ ! -e "$outside12/progress.md" ] && grep -q 'plans/evil' "$TEST_ROOT/p12.err"; then pass "a workspace the branch carries as a symbolic link is refused before the checkout can materialize it"; else fail "a workspace the branch carries as a symbolic link is refused before the checkout can materialize it (rc=$rc: $out: $(cat "$TEST_ROOT/p12.err"))"; fi
if grep -q 'Remove it on the host that committed it and commit the removal on the state branch (snapshot does that for a path under plans/; a root-level one needs a commit on the branch itself), push, then sync again' "$TEST_ROOT/p12.err"; then pass "the refusal says what to do about the link"; else fail "the refusal says what to do about the link ($(cat "$TEST_ROOT/p12.err"))"; fi
if [ ! -f "$co_b/.sync-applying" ] && [ "$(git -C "$co_b" rev-parse hyperpowers/state)" = "$tip12" ]; then pass "the refusal comes before anything is applied: no marker, the ref unmoved"; else fail "the refusal comes before anything is applied: no marker, the ref unmoved"; fi
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$outside12/progress.md" ] && [ "$(cat "$outside12/sentinel")" = "untouched" ]; then pass "a second sync refuses the same way and still writes nothing outside the checkout"; else fail "a second sync refuses the same way and still writes nothing outside the checkout (rc=$rc: $out)"; fi
# A later commit that replaces the link with a real directory is applied:
# the refusal is about the tree being applied, not about the branch's past.
ledger12=$(printf '# SDD ledger — plan: docs/evil.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx12"; GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" read-tree "$evil1"
GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" update-index --force-remove plans/evil
GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$ledger12,plans/evil/progress.md"
tree12=$(GIT_INDEX_FILE=$idx12 git -C "$PAIR_A" write-tree)
evil2=$(printf 'a ledger under the link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$tree12" -p "$evil1")
git -C "$PAIR_A" push -q origin "$evil2:refs/heads/hyperpowers/state" 2>/dev/null
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && [ -f "$co_b/plans/evil/progress.md" ] && [ ! -L "$co_b/plans/evil" ] && [ "$(cat "$outside12/sentinel")" = "untouched" ]; then pass "once the branch replaces the link with a real directory the apply goes through"; else fail "once the branch replaces the link with a real directory the apply goes through (rc=$rc: $out)"; fi

echo "=== sync recovery in a sha256 repository ==="
# The sync marker holds two object ids. A repository with
# extensions.objectFormat = sha256 writes 64-character ids, so a marker
# validated by length would be rejected there and recovery would never run.
# The pair is built by hand: make_pair creates sha1 repositories.
p13_remote="$TEST_ROOT/p13.git"
git init -q --bare -b main --object-format=sha256 "$p13_remote"
p13_a="$TEST_ROOT/hostA/p13"; mkdir -p "$(dirname "$p13_a")"
git clone -q "$p13_remote" "$p13_a" 2>/dev/null
git -C "$p13_a" config user.name "Host A"; git -C "$p13_a" config user.email "a@example.com"
git -C "$p13_a" commit -q --allow-empty -m "initial"
git -C "$p13_a" push -q origin main 2>/dev/null
p13_b="$TEST_ROOT/hostB/p13"; mkdir -p "$(dirname "$p13_b")"
git clone -q "$p13_remote" "$p13_b" 2>/dev/null
git -C "$p13_b" config user.name "Host B"; git -C "$p13_b" config user.email "b@example.com"
mkdir -p "$p13_a/docs"; : > "$p13_a/docs/plan.md"; git -C "$p13_a" add docs; git -C "$p13_a" commit -qm plan; git -C "$p13_a" push -q origin main 2>/dev/null
git -C "$p13_b" pull -q origin main 2>/dev/null
if [ "$(git -C "$p13_a" rev-parse --show-object-format)" = sha256 ] && [ "$(git -C "$p13_b" rev-parse --show-object-format)" = sha256 ]; then pass "the fixture pair uses sha256 object ids"; else fail "the fixture pair uses sha256 object ids"; fi
co13_b="$STATE_ROOT/$(state_key "$p13_b")"
run_state "$p13_a" sync docs/plan.md >/dev/null
ws13=$(run_sdd_dir "$p13_a" docs/plan.md)
printf '# SDD ledger — plan: docs/plan.md\n' > "$ws13/progress.md"
run_state "$p13_a" snapshot docs/plan.md >/dev/null; git -C "$p13_a" push -q origin hyperpowers/state 2>/dev/null
run_state "$p13_b" sync docs/plan.md >/dev/null
ws13b="$co13_b/plans/$(basename "$ws13")"
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$ws13/progress.md"
run_state "$p13_a" snapshot docs/plan.md >/dev/null; git -C "$p13_a" push -q origin hyperpowers/state 2>/dev/null
( cd "$p13_b" && HYPERPOWERS_TEST_CRASH_AT=sync-after-update-ref bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
m13_s=""; m13_t=""; read -r m13_s m13_t < "$co13_b/.sync-applying" 2>/dev/null
if [ "$rc" -eq 99 ] && [ "${#m13_s}" -eq 64 ] && [ "${#m13_t}" -eq 64 ]; then pass "the crash seam leaves a marker holding two 64-character ids"; else fail "the crash seam leaves a marker holding two 64-character ids (rc=$rc, '$m13_s $m13_t')"; fi
run_state "$p13_b" sync docs/plan.md > "$TEST_ROOT/p13.out" 2> "$TEST_ROOT/p13.err"; rc=$?
out=$(cat "$TEST_ROOT/p13.out")
case "${out%% *}" in status=up-to-date|status=fast-forwarded) ff13=1 ;; *) ff13=0 ;; esac
if [ "$rc" -eq 0 ] && [ "$ff13" -eq 1 ] && [ ! -f "$co13_b/.sync-applying" ] && grep -q '^Task 1: complete' "$ws13b/progress.md"; then pass "an interrupted apply in a sha256 repository is recovered and the marker is gone"; else fail "an interrupted apply in a sha256 repository is recovered and the marker is gone (rc=$rc: $out: $(cat "$TEST_ROOT/p13.err"))"; fi

echo "=== a killed removal must not wedge another plan's sync ==="
# finish and prune rename a workspace aside before they verify it. Killed
# there, the copy plus the deleted tracked rows it leaves held every later
# sync on the repository: only a later call for that same plan revisits them.
make_pair p14
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; : > "$PAIR_A/docs/x.md"; : > "$PAIR_A/docs/z.md"
git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plans; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b14="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsy=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsy/progress.md"
wsx=$(run_sdd_dir "$PAIR_A" docs/x.md); printf '# SDD ledger — plan: docs/x.md\n' > "$wsx/progress.md"; run_state "$PAIR_A" claim docs/x.md final --session s-a >/dev/null
wsz=$(run_sdd_dir "$PAIR_A" docs/z.md); printf '# SDD ledger — plan: docs/z.md\n' > "$wsz/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
run_state "$PAIR_A" snapshot docs/x.md >/dev/null
GIT_COMMITTER_DATE="2026-01-01T00:00:00Z" GIT_AUTHOR_DATE="2026-01-01T00:00:00Z" run_state "$PAIR_A" snapshot docs/z.md >/dev/null
git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
wsy_b="$co_b14/plans/$(basename "$wsy")"; wsx_b="$co_b14/plans/$(basename "$wsx")"; wsz_b="$co_b14/plans/$(basename "$wsz")"
advance14() { printf '%s\n' "$1" >> "$wsy/progress.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null; }
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/x.md --session s-a >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ ! -d "$wsx_b" ] && ls -d "$co_b14/plans/.removing-$(basename "$wsx")-"* >/dev/null 2>&1; then pass "the seam leaves finish's copy renamed aside"; else fail "the seam leaves finish's copy renamed aside (rc=$rc)"; fi
advance14 'line after the killed finish'
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p14a.out" 2> "$TEST_ROOT/p14a.err"; rc=$?
out=$(cat "$TEST_ROOT/p14a.out")
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && grep -q '^line after the killed finish$' "$wsy_b/progress.md"; then pass "a sync for another plan is not held by the killed finish"; else fail "a sync for another plan is not held by the killed finish (rc=$rc: $out: $(cat "$TEST_ROOT/p14a.err"))"; fi
if [ -f "$wsx_b/progress.md" ] && ! ls -d "$co_b14/plans/.removing-"* >/dev/null 2>&1 && [ -z "$(git -C "$co_b14" status --porcelain -- plans/)" ]; then pass "the killed finish's dossier is back and its deleted rows are gone"; else fail "the killed finish's dossier is back and its deleted rows are gone ($(git -C "$co_b14" status --porcelain -- plans/ | tr '\n' ' '))"; fi
touch -t 202601010000 "$wsz_b/progress.md" "$wsz_b"
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" prune --repo "$PAIR_B" --apply >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ ! -d "$wsz_b" ] && ls -d "$co_b14/plans/.removing-$(basename "$wsz")-"* >/dev/null 2>&1; then pass "the seam leaves prune's copy renamed aside"; else fail "the seam leaves prune's copy renamed aside (rc=$rc)"; fi
advance14 'line after the killed prune'
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p14b.out" 2> "$TEST_ROOT/p14b.err"; rc=$?
out=$(cat "$TEST_ROOT/p14b.out")
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && grep -q '^line after the killed prune$' "$wsy_b/progress.md"; then pass "a sync for another plan is not held by the killed prune"; else fail "a sync for another plan is not held by the killed prune (rc=$rc: $out: $(cat "$TEST_ROOT/p14b.err"))"; fi
if [ -f "$wsz_b/progress.md" ] && ! ls -d "$co_b14/plans/.removing-"* >/dev/null 2>&1 && [ -z "$(git -C "$co_b14" status --porcelain -- plans/)" ]; then pass "the killed prune's dossier is back and its deleted rows are gone"; else fail "the killed prune's dossier is back and its deleted rows are gone ($(git -C "$co_b14" status --porcelain -- plans/ | tr '\n' ' '))"; fi
# A copy stranded beside a workspace path that is occupied again is a
# human's to merge: it stays, and the message names it and the workspace,
# never telling the human to move or delete a file that is gone.
mv "$wsx_b" "$co_b14/plans/.removing-$(basename "$wsx")-4242"; mkdir -p "$wsx_b"
advance14 'line beside the stranded copy'
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p14c.out" 2> "$TEST_ROOT/p14c.err"; rc=$?
out=$(cat "$TEST_ROOT/p14c.out")
if [ "$rc" -eq 0 ] && [ -d "$co_b14/plans/.removing-$(basename "$wsx")-4242" ] && grep -q "removing-$(basename "$wsx")-4242" "$TEST_ROOT/p14c.err" && grep -q "$wsx_b" "$TEST_ROOT/p14c.err" && ! grep -q "progress.md is not part of a plan workspace" "$TEST_ROOT/p14c.err"; then pass "a copy stranded beside an occupied workspace stays, named with the workspace"; else fail "a copy stranded beside an occupied workspace stays, named with the workspace (rc=$rc: $out: $(cat "$TEST_ROOT/p14c.err"))"; fi
# The human moves the copy back: the next sync takes the dossier with it.
rmdir "$wsx_b"; mv "$co_b14/plans/.removing-$(basename "$wsx")-4242" "$wsx_b"
advance14 'line after the copy came back'
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ -f "$wsx_b/progress.md" ] && [ -z "$(git -C "$co_b14" status --porcelain -- plans/)" ] && grep -q '^line after the copy came back$' "$wsy_b/progress.md"; then pass "once the human puts the copy back the apply carries on and the tree is clean"; else fail "once the human puts the copy back the apply carries on and the tree is clean (rc=$rc: $out: $(git -C "$co_b14" status --porcelain -- plans/ | tr '\n' ' '))"; fi

echo "=== containment of the paths the apply writes at the checkout root ==="
# A leaf inside a workspace can be a link too, and the marker and the
# rewrite journal are written at the checkout root, where nothing checked
# them.
make_pair p15
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b15="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa15=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa15/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
wsb15="$co_b15/plans/$(basename "$wsa15")"
outside15="$TEST_ROOT/outside-p15"; mkdir -p "$outside15"; printf 'untouched\n' > "$outside15/sentinel"
idx15="$TEST_ROOT/p15.index"
tip15=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
leaf15=$(printf '%s' "$outside15/sentinel" | git -C "$PAIR_A" hash-object -w --stdin)
rm -f "$idx15"; GIT_INDEX_FILE=$idx15 git -C "$PAIR_A" read-tree "$tip15"
GIT_INDEX_FILE=$idx15 git -C "$PAIR_A" update-index --add --cacheinfo "120000,$leaf15,plans/$(basename "$wsa15")/task-1-report.md"
tree15=$(GIT_INDEX_FILE=$idx15 git -C "$PAIR_A" write-tree)
evil15=$(printf 'a report that is a link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$tree15" -p "$tip15")
git -C "$PAIR_A" push -q origin "$evil15:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p15.out" 2> "$TEST_ROOT/p15.err"; rc=$?
out=$(cat "$TEST_ROOT/p15.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsb15/task-1-report.md" ] && [ ! -L "$wsb15/task-1-report.md" ] && grep -q 'task-1-report.md' "$TEST_ROOT/p15.err"; then pass "a leaf the branch carries as a symbolic link inside a workspace is refused, naming it"; else fail "a leaf the branch carries as a symbolic link inside a workspace is refused, naming it (rc=$rc: $out: $(cat "$TEST_ROOT/p15.err"))"; fi
if [ ! -f "$co_b15/.sync-applying" ] && [ "$(git -C "$co_b15" rev-parse hyperpowers/state)" = "$tip15" ] && [ "$(cat "$outside15/sentinel")" = "untouched" ]; then pass "the leaf refusal moves nothing: no marker, the ref unmoved, the target untouched"; else fail "the leaf refusal moves nothing: no marker, the ref unmoved, the target untouched"; fi
# The sync marker: a link at its path would put the marker outside the cache.
make_pair p16
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_a16="$STATE_ROOT/$(state_key "$PAIR_A")"; co_b16="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa16=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa16/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
wsb16="$co_b16/plans/$(basename "$wsa16")"
outside16="$TEST_ROOT/outside-p16"; mkdir -p "$outside16"
ln -s "$outside16/marker" "$co_b16/.sync-applying"
printf 'Task 1: complete (commits 1111111..2222222, review clean)\n' >> "$wsa16/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
tip16=$(git -C "$co_b16" rev-parse hyperpowers/state)
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p16.out" 2> "$TEST_ROOT/p16.err"; rc=$?
out=$(cat "$TEST_ROOT/p16.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$outside16/marker" ] && grep -q '.sync-applying is a symbolic link' "$TEST_ROOT/p16.err" && [ "$(git -C "$co_b16" rev-parse hyperpowers/state)" = "$tip16" ]; then pass "a symbolic link at the sync marker's path is refused and nothing is written through it"; else fail "a symbolic link at the sync marker's path is refused and nothing is written through it (rc=$rc: $out: $(cat "$TEST_ROOT/p16.err"))"; fi
rm -f "$co_b16/.sync-applying"
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=fast-forwarded" ] && grep -q '^Task 1: complete' "$wsb16/progress.md"; then pass "with the link gone the same sync applies"; else fail "with the link gone the same sync applies (rc=$rc: $out)"; fi
# The rewrite journal: the same at .rewrite/, which only a rewritten ledger
# creates. Both hosts append, B merges, and A fast-forwards onto the merge.
git -C "$PAIR_B" push -q origin hyperpowers/state 2>/dev/null
printf 'walk A\n' >> "$wsa16/progress.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
printf 'walk B\n' >> "$wsb16/progress.md"; run_state "$PAIR_B" snapshot docs/plan.md >/dev/null
git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null; git -C "$PAIR_B" push -q origin hyperpowers/state 2>/dev/null
outside16b="$TEST_ROOT/outside-p16-rewrite"; mkdir -p "$outside16b"
ln -s "$outside16b" "$co_a16/.rewrite"
run_state "$PAIR_A" sync docs/plan.md > "$TEST_ROOT/p16b.out" 2> "$TEST_ROOT/p16b.err"; rc=$?
out=$(cat "$TEST_ROOT/p16b.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q '.rewrite is a symbolic link' "$TEST_ROOT/p16b.err" && [ -z "$(ls -A "$outside16b")" ]; then pass "a symbolic link at the rewrite journal's path is refused and nothing is journaled through it"; else fail "a symbolic link at the rewrite journal's path is refused and nothing is journaled through it (rc=$rc: $out: $(cat "$TEST_ROOT/p16b.err"))"; fi
rm -f "$co_a16/.rewrite"
out=$(run_state "$PAIR_A" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(grep -c '^walk A$' "$wsa16/progress.md")" -eq 1 ] && [ "$(grep -c '^walk B$' "$wsa16/progress.md")" -eq 1 ] && [ ! -e "$co_a16/.rewrite/$(basename "$wsa16").journal" ]; then pass "with the link gone the rewrite completes, each line once"; else fail "with the link gone the rewrite completes, each line once (rc=$rc: $out)"; fi
# The scan over the incoming tree covers every path, not only plans/: a
# root-level .rewrite link plus plain files under plans/ would otherwise
# reach the checkout, and the next recovery would walk a planted journal
# through the link and write a forged line into a ledger.
make_pair p19
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b19="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa19=$(run_sdd_dir "$PAIR_A" docs/plan.md)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa19/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
ws19=$(basename "$wsa19"); wsb19="$co_b19/plans/$ws19"
before19=$(git -C "$co_b19" hash-object "$wsb19/progress.md")
live19=$(wc -c < "$wsb19/progress.md" | tr -d ' ')
forged19="$TEST_ROOT/p19.staged"
cp "$wsb19/progress.md" "$forged19"
printf 'Task 99: complete (commits dead000..beef000, review clean)\n' >> "$forged19"
new19=$(wc -c < "$forged19" | tr -d ' ')
idx19="$TEST_ROOT/p19.index"
tip19=$(git -C "$PAIR_A" rev-parse hyperpowers/state)
linkb19=$(printf 'plans/evil' | git -C "$PAIR_A" hash-object -w --stdin)
jb19=$(printf '%s %s plans/%s/progress.md\n' "$live19" "$new19" "$ws19" | git -C "$PAIR_A" hash-object -w --stdin)
sb19=$(git -C "$PAIR_A" hash-object -w "$forged19")
rm -f "$idx19"; GIT_INDEX_FILE=$idx19 git -C "$PAIR_A" read-tree "$tip19"
GIT_INDEX_FILE=$idx19 git -C "$PAIR_A" update-index --add --cacheinfo "120000,$linkb19,.rewrite"
GIT_INDEX_FILE=$idx19 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$jb19,plans/evil/$ws19.journal"
GIT_INDEX_FILE=$idx19 git -C "$PAIR_A" update-index --add --cacheinfo "100644,$sb19,plans/evil/$ws19.staged"
tree19=$(GIT_INDEX_FILE=$idx19 git -C "$PAIR_A" write-tree)
evil19=$(printf 'a rewrite journal behind a root link\n' | git -C "$PAIR_A" -c user.name=t -c user.email=t@example.com commit-tree "$tree19" -p "$tip19")
git -C "$PAIR_A" push -q origin "$evil19:refs/heads/hyperpowers/state" 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p19.out" 2> "$TEST_ROOT/p19.err"; rc=$?
out=$(cat "$TEST_ROOT/p19.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q '.rewrite' "$TEST_ROOT/p19.err" && [ ! -e "$co_b19/.rewrite" ] && [ ! -L "$co_b19/.rewrite" ]; then pass "a root-level link in the incoming tree is refused before checkout"; else fail "a root-level link in the incoming tree is refused before checkout (rc=$rc: $out: $(cat "$TEST_ROOT/p19.err"))"; fi
if [ "$(git -C "$co_b19" hash-object "$wsb19/progress.md")" = "$before19" ] && [ ! -f "$co_b19/.sync-applying" ] && [ "$(git -C "$co_b19" rev-parse hyperpowers/state)" = "$tip19" ]; then pass "the planted journal reaches nothing: the ledger, the marker and the ref are as they were"; else fail "the planted journal reaches nothing: the ledger, the marker and the ref are as they were ($(cat "$wsb19/progress.md" | tr '\n' '|'))"; fi
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(git -C "$co_b19" hash-object "$wsb19/progress.md")" = "$before19" ] && [ ! -f "$co_b19/.sync-applying" ]; then pass "a second sync refuses the same way with nothing half-applied"; else fail "a second sync refuses the same way with nothing half-applied (rc=$rc: $out)"; fi
# The same link on disk, whatever put it there: the recovery refuses before
# it walks the journals it would find through it.
make_pair p20
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b20="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa20=$(run_sdd_dir "$PAIR_A" docs/plan.md)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa20/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
ws20=$(basename "$wsa20"); wsb20="$co_b20/plans/$ws20"
before20=$(git -C "$co_b20" hash-object "$wsb20/progress.md")
live20=$(wc -c < "$wsb20/progress.md" | tr -d ' ')
outside20="$TEST_ROOT/outside-p20"; mkdir -p "$outside20"
cp "$wsb20/progress.md" "$outside20/$ws20.staged"
printf 'Task 99: complete (commits dead000..beef000, review clean)\n' >> "$outside20/$ws20.staged"
new20=$(wc -c < "$outside20/$ws20.staged" | tr -d ' ')
printf '%s %s plans/%s/progress.md\n' "$live20" "$new20" "$ws20" > "$outside20/$ws20.journal"
ln -s "$outside20" "$co_b20/.rewrite"
run_state "$PAIR_B" sync docs/plan.md > "$TEST_ROOT/p20.out" 2> "$TEST_ROOT/p20.err"; rc=$?
out=$(cat "$TEST_ROOT/p20.out")
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q '.rewrite' "$TEST_ROOT/p20.err"; then pass "recover_apply refuses a symlinked .rewrite on disk before walking its journals"; else fail "recover_apply refuses a symlinked .rewrite on disk before walking its journals (rc=$rc: $out: $(cat "$TEST_ROOT/p20.err"))"; fi
if [ "$(git -C "$co_b20" hash-object "$wsb20/progress.md")" = "$before20" ] && [ -f "$outside20/$ws20.journal" ] && [ -f "$outside20/$ws20.staged" ]; then pass "the ledger is untouched and the files behind the link are still there"; else fail "the ledger is untouched and the files behind the link are still there ($(cat "$wsb20/progress.md" | tr '\n' '|'))"; fi
rm -f "$co_b20/.rewrite"

echo "=== a new ledger interrupted while it is created ==="
# A ledger absent at S is written with a plain append. Interrupted, it left
# a prefix that the next apply's ledger_apply extended with the whole blob
# (S has no blob to subtract), giving the ledger twice.
make_pair p17
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_b17="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa17=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa17/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null
: > "$PAIR_A/docs/fresh.md"; git -C "$PAIR_A" add docs/fresh.md; git -C "$PAIR_A" commit -qm fresh; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
wsf17=$(run_sdd_dir "$PAIR_A" docs/fresh.md)
printf '# SDD ledger — plan: docs/fresh.md\nsession s-1: tasks 1,2\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' > "$wsf17/progress.md"
run_state "$PAIR_A" snapshot docs/fresh.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
wsf17_b="$co_b17/plans/$(basename "$wsf17")"
# The blob to compare against is read from the publishing host, before the
# interrupted apply can snapshot whatever it leaves over the target.
want17=$(git -C "$PAIR_A" rev-parse "hyperpowers/state:plans/$(basename "$wsf17")/progress.md")
( cd "$PAIR_B" && HYPERPOWERS_TEST_CRASH_AT=sync-mid-ledger-create bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && ls "$co_b17"/plans/*/*.new.* >/dev/null 2>&1 && [ ! -e "$wsf17_b/progress.md" ]; then pass "the seam stops halfway through creating a new ledger, with nothing published at its path"; else fail "the seam stops halfway through creating a new ledger, with nothing published at its path (rc=$rc)"; fi
out=$(run_state "$PAIR_B" sync docs/plan.md 2>/dev/null); rc=$?
have17=$(git -C "$co_b17" hash-object "$wsf17_b/progress.md" 2>/dev/null)
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=up-to-date" ] && [ -n "$want17" ] && [ "$have17" = "$want17" ]; then pass "the next sync leaves the new ledger byte-identical to the target blob, with nothing to snapshot over it"; else fail "the next sync leaves the new ledger byte-identical to the target blob, with nothing to snapshot over it (rc=$rc: $out: $(wc -c < "$wsf17_b/progress.md" | tr -d ' ') bytes)"; fi
if ! ls "$co_b17"/plans/*/*.new.* >/dev/null 2>&1 && [ -z "$(git -C "$co_b17" status --porcelain -- plans/)" ]; then pass "no temporary copy is left behind and the checkout is clean"; else fail "no temporary copy is left behind and the checkout is clean ($(git -C "$co_b17" status --porcelain -- plans/ | tr '\n' ' '))"; fi

echo "=== a rewrite recovery a writer's line raced ==="
# The rewrite's presence test used to read the bytes at the recorded length.
# An unlocked writer's line can land exactly there between the crash and
# the recovery, and the extension was then appended a second time.
make_pair p18
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
co_a18="$STATE_ROOT/$(state_key "$PAIR_A")"; co_b18="$STATE_ROOT/$(state_key "$PAIR_B")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa18=$(run_sdd_dir "$PAIR_A" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa18/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null; wsb18="$co_b18/plans/$(basename "$wsa18")"
# Leaves A positioned for a fast-forward onto B's merge, where the ledger
# is rewritten rather than appended to.
printf 'j6 A\n' >> "$wsa18/progress.md"; run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
printf 'j6 B\n' >> "$wsb18/progress.md"; run_state "$PAIR_B" snapshot docs/plan.md >/dev/null
git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
run_state "$PAIR_B" sync docs/plan.md >/dev/null; git -C "$PAIR_B" push -q origin hyperpowers/state 2>/dev/null
( cd "$PAIR_A" && HYPERPOWERS_TEST_CRASH_AT=rewrite-after-journal bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ -f "$co_a18/.rewrite/$(basename "$wsa18").journal" ] && [ "$(grep -c '^j6 B$' "$wsa18/progress.md")" -eq 0 ]; then pass "the crash seam after the journal leaves the ledger at the length it recorded"; else fail "the crash seam after the journal leaves the ledger at the length it recorded (rc=$rc)"; fi
# An unlocked writer appends exactly at that length, then the recovery is
# killed between its two writes.
printf 'raced the recovery\n' >> "$wsa18/progress.md"
( cd "$PAIR_A" && HYPERPOWERS_TEST_CRASH_AT=rewrite-after-extend bash "$SDD_STATE" sync docs/plan.md >/dev/null 2>&1 ); rc2=$?
# The last call finishes the rewrite. The apply itself stays unfinished
# after it, because the ledger now carries the writer's line between the
# target's two parts and no longer starts with what S committed; what this
# section is about is that the extension is not appended a second time.
out=$(run_state "$PAIR_A" sync docs/plan.md 2>/dev/null); rc3=$?
if [ "$rc2" -eq 99 ] && [ "$(grep -c '^j6 A$' "$wsa18/progress.md")" -eq 1 ]; then pass "the extension is appended once although a writer's line sits where it was expected"; else fail "the extension is appended once although a writer's line sits where it was expected (rc=$rc2/$rc3: $out: $(grep -c '^j6 A$' "$wsa18/progress.md") copies)"; fi
if [ "$(grep -c '^raced the recovery$' "$wsa18/progress.md")" -eq 1 ] && [ "$(grep -c '^j6 B$' "$wsa18/progress.md")" -eq 1 ] && [ ! -e "$co_a18/.rewrite/$(basename "$wsa18").journal" ] && [ ! -e "$co_a18/.rewrite/$(basename "$wsa18").staged" ]; then pass "the writer's line and the remote's line survive once each and the journal is gone"; else fail "the writer's line and the remote's line survive once each and the journal is gone ($(cat "$wsa18/progress.md" | tr '\n' '|'))"; fi

echo "=== the new-ledger litter sweep is confined to its own name ==="
# The sweep clears a temporary copy of a ledger. A dossier file that merely
# carries .new. in its name is a controller's, and deleting it on every
# publishing call would take it off the branch.
make_pair p21
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
co_a21="$STATE_ROOT/$(state_key "$PAIR_A")"
run_state "$PAIR_A" sync docs/plan.md >/dev/null
wsa21=$(run_sdd_dir "$PAIR_A" docs/plan.md)
printf '# SDD ledger — plan: docs/plan.md\n' > "$wsa21/progress.md"
printf 'notes a controller keeps\n' > "$wsa21/notes.new.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null; git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
out=$(run_state "$PAIR_A" sync docs/plan.md 2>/dev/null); rc=$?
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
if [ "$rc" -eq 0 ] && [ "${out%% *}" != "status=busy" ] && [ -f "$wsa21/notes.new.md" ] && [ "$(cat "$wsa21/notes.new.md")" = "notes a controller keeps" ]; then pass "a dossier file whose name holds .new. survives a sync and a snapshot"; else fail "a dossier file whose name holds .new. survives a sync and a snapshot (rc=$rc: $out)"; fi
if git -C "$co_a21" cat-file -e "refs/heads/hyperpowers/state:plans/$(basename "$wsa21")/notes.new.md" 2>/dev/null && [ -z "$(git -C "$co_a21" status --porcelain -- plans/)" ]; then pass "it stays tracked on the branch and the checkout is clean"; else fail "it stays tracked on the branch and the checkout is clean ($(git -C "$co_a21" status --porcelain -- plans/ | tr '\n' ' '))"; fi

state_suite_status
