#!/usr/bin/env bash
# SDD state branch: import of pre-6.17 plain-cache workspaces, the plain fallback over branch state, and import's recoveries.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "=== import ==="
i1="$TEST_ROOT/i1"; make_repo "$i1"
mkdir -p "$i1/docs"; : > "$i1/docs/plan.md"; git -C "$i1" add docs; git -C "$i1" commit -qm plan
wsi=$(ws_path "$i1" "$i1/docs/plan.md")
legacy_i1="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i1")/plans/$(basename "$wsi")"
mkdir -p "$legacy_i1"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' "$i1" > "$legacy_i1/progress.md"
printf 'report\n' > "$legacy_i1/task-1-report.md"
printf 'brief\n' > "$legacy_i1/task-1-brief.md"
out=$(run_state "$i1" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i1" ] && [ -f "$wsi/task-1-report.md" ] && [ -f "$wsi/task-1-brief.md" ]; then pass "import moves a legacy workspace into the checkout"; else fail "import moves a legacy workspace into the checkout (rc=$rc: $out)"; fi
if [ "$(head -n 1 "$wsi/progress.md")" = "# SDD ledger — plan: docs/plan.md" ] && [ "$(sed -n 2p "$wsi/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ]; then pass "an absolute identity line is rewritten to the repo-relative form"; else fail "an absolute identity line is rewritten to the repo-relative form ($(head -n 1 "$wsi/progress.md"))"; fi
if [ -L "$legacy_i1" ] && [ "$(cd "$legacy_i1" && pwd -P)" = "$(cd "$wsi" && pwd -P)" ]; then pass "the legacy location becomes a symlink to the new workspace"; else fail "the legacy location becomes a symlink to the new workspace"; fi
kept_i1=$(ls -d "$legacy_i1".imported-* 2>/dev/null | head -n 1)
if [ -n "$kept_i1" ] && [ -d "$kept_i1" ] && [ ! -L "$kept_i1" ] && [ "$(head -n 1 "$kept_i1/progress.md")" = "# SDD ledger — plan: $i1/docs/plan.md" ] && cmp -s <(tail -n +2 "$kept_i1/progress.md") <(tail -n +2 "$wsi/progress.md") && [ -f "$kept_i1/task-1-report.md" ] && [ -f "$kept_i1/task-1-brief.md" ] && [ -L "$legacy_i1" ]; then pass "a verified import keeps the legacy workspace as <path>.imported-<UTC>-<pid> beside the pointer, identity line unrewritten"; else fail "a verified import keeps the legacy workspace beside the pointer (kept='$kept_i1')"; fi
if ! ls -d "$legacy_i1".importing-* >/dev/null 2>&1; then pass "no .importing-* copy is left after a complete import"; else fail "no .importing-* copy is left after a complete import"; fi
out=$(run_state "$i1" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none" ] && [ -d "$kept_i1" ]; then pass "the kept copy is not an import candidate: the next import prints status=none and leaves it"; else fail "the kept copy is not an import candidate (rc=$rc: $out)"; fi
if [ "$(run_state "$i1" import docs/plan.md)" = "status=none" ]; then pass "a second import finds nothing"; else fail "a second import finds nothing"; fi
other="$XDG_CACHE_HOME/hyperpowers/sdd/otherkey00000000/plans/$(basename "$wsi")"
mkdir -p "$other"; printf '# SDD ledger — plan: docs/plan.md\n' > "$other/progress.md"
pointer="$XDG_CACHE_HOME/hyperpowers/sdd/cwdkey0000000000/plans/$(basename "$wsi")+$(state_key "$i1" | cut -c1-8)"
mkdir -p "$(dirname "$pointer")"; ln -s "$other" "$pointer"
out=$(run_state "$i1" import docs/plan.md)
if [ "$out" = "status=skipped reason=ledger-exists path=$pointer" ] && [ -d "$other" ]; then pass "a candidate behind an existing ledger is left alone and named"; else fail "a candidate behind an existing ledger is left alone and named ($out)"; fi

# A pointer candidate is relinked to the new workspace after the move.
i2="$TEST_ROOT/i2"; make_repo "$i2"
mkdir -p "$i2/docs"; : > "$i2/docs/plan.md"; git -C "$i2" add docs; git -C "$i2" commit -qm plan
wsi2=$(ws_path "$i2" "$i2/docs/plan.md")
real2="$XDG_CACHE_HOME/hyperpowers/sdd/legacykey0000000/plans/$(basename "$wsi2")"
ptr2="$XDG_CACHE_HOME/hyperpowers/sdd/cwdkey0000000001/plans/$(basename "$wsi2")+$(state_key "$i2" | cut -c1-8)"
mkdir -p "$real2" "$(dirname "$ptr2")"; printf '# SDD ledger — plan: docs/plan.md\n' > "$real2/progress.md"; ln -s "$real2" "$ptr2"
out=$(run_state "$i2" import docs/plan.md)
if [ "$out" = "status=moved from=$ptr2" ] && [ -f "$wsi2/progress.md" ] && [ -L "$ptr2" ] && [ "$(cd "$ptr2" && pwd -P)" = "$(cd "$wsi2" && pwd -P)" ] && [ ! -d "$real2" ]; then pass "a pointer candidate is moved and relinked"; else fail "a pointer candidate is moved and relinked ($out)"; fi

# A failed verification leaves the source intact.
i3="$TEST_ROOT/i3"; make_repo "$i3"
mkdir -p "$i3/docs"; : > "$i3/docs/plan.md"; git -C "$i3" add docs; git -C "$i3" commit -qm plan
wsi3=$(ws_path "$i3" "$i3/docs/plan.md")
legacy_i3="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i3")/plans/$(basename "$wsi3")"
mkdir -p "$legacy_i3"; printf '# SDD ledger — plan: docs/plan.md\n' > "$legacy_i3/progress.md"; printf 'secret\n' > "$legacy_i3/task-1-report.md"
chmod 000 "$legacy_i3/task-1-report.md"
out=$(run_state "$i3" import docs/plan.md 2>/dev/null); rc=$?
chmod 644 "$legacy_i3/task-1-report.md"
if [ "$rc" -eq 2 ] && [ "$out" = "status=import-failed from=$legacy_i3" ] && [ -d "$legacy_i3" ] && [ ! -L "$legacy_i3" ] && [ -f "$legacy_i3/progress.md" ] && [ ! -f "$wsi3/progress.md" ] && ! ls -d "$wsi3.import-"* >/dev/null 2>&1; then pass "a failed copy exits 2, keeps the source, and leaves no ledger or staging behind"; else fail "a failed copy exits 2, keeps the source, and leaves no ledger or staging behind (rc=$rc: $out)"; fi
out=$(run_state "$i3" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i3" ] && [ -f "$wsi3/task-1-report.md" ]; then pass "the next import succeeds once the source is readable"; else fail "the next import succeeds once the source is readable (rc=$rc: $out)"; fi

# An identity line written on another host (an absolute path that does not
# exist here) is rewritten by its suffix; one naming a different plan is left.
i4="$TEST_ROOT/i4"; make_repo "$i4"
mkdir -p "$i4/docs"; : > "$i4/docs/plan.md"; git -C "$i4" add docs; git -C "$i4" commit -qm plan
wsi4=$(ws_path "$i4" "$i4/docs/plan.md")
legacy_i4="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i4")/plans/$(basename "$wsi4")"
mkdir -p "$legacy_i4"; printf '# SDD ledger — plan: /home/someone/else/docs/plan.md\n' > "$legacy_i4/progress.md"
run_state "$i4" import docs/plan.md >/dev/null
if [ "$(head -n 1 "$wsi4/progress.md")" = "# SDD ledger — plan: docs/plan.md" ]; then pass "a foreign-host absolute identity ending in the plan's relative path is rewritten"; else fail "a foreign-host absolute identity ending in the plan's relative path is rewritten ($(head -n 1 "$wsi4/progress.md"))"; fi
i5="$TEST_ROOT/i5"; make_repo "$i5"
mkdir -p "$i5/docs"; : > "$i5/docs/plan.md"; git -C "$i5" add docs; git -C "$i5" commit -qm plan
wsi5=$(ws_path "$i5" "$i5/docs/plan.md")
legacy_i5="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i5")/plans/$(basename "$wsi5")"
mkdir -p "$legacy_i5"; printf '# SDD ledger — plan: /home/someone/else/docs/other.md\n' > "$legacy_i5/progress.md"
run_state "$i5" import docs/plan.md >/dev/null
if [ "$(head -n 1 "$wsi5/progress.md")" = "# SDD ledger — plan: /home/someone/else/docs/other.md" ]; then pass "an identity naming a genuinely different plan is left for the controller to flag"; else fail "an identity naming a genuinely different plan is left for the controller to flag"; fi

# A pointer that belongs to another repository with a plan at the same
# relative path is never a candidate.
j1="$TEST_ROOT/j1"; make_repo "$j1"; j2="$TEST_ROOT/j2"; make_repo "$j2"
for r in "$j1" "$j2"; do mkdir -p "$r/docs"; : > "$r/docs/plan.md"; git -C "$r" add docs; git -C "$r" commit -qm plan; done
wsj1=$(ws_path "$j1" "$j1/docs/plan.md"); wsj2=$(ws_path "$j2" "$j2/docs/plan.md")
if [ "$(basename "$wsj1")" = "$(basename "$wsj2")" ]; then pass "two repositories with one relative plan path share a workspace name"; else fail "two repositories with one relative plan path share a workspace name"; fi
foreign_real="$XDG_CACHE_HOME/hyperpowers/sdd/foreignkey000000/plans/$(basename "$wsj1")"
foreign_ptr="$XDG_CACHE_HOME/hyperpowers/sdd/somecwdkey00000/plans/$(basename "$wsj1")+$(state_key "$j2" | cut -c1-8)"
mkdir -p "$foreign_real" "$(dirname "$foreign_ptr")"; printf '# SDD ledger — plan: docs/plan.md\nforeign\n' > "$foreign_real/progress.md"; ln -s "$foreign_real" "$foreign_ptr"
out=$(run_state "$j1" import docs/plan.md)
if [ "$out" = "status=none" ] && [ -d "$foreign_real" ] && [ ! -f "$wsj1/progress.md" ]; then pass "a pointer with another repository's key suffix is not a candidate"; else fail "a pointer with another repository's key suffix is not a candidate ($out)"; fi
# The cwd repository's own legacy workspace of the same name is not a
# candidate for another repository's plan.
own_j2="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$j2")/plans/$(basename "$wsj2")"
mkdir -p "$own_j2"; printf '# SDD ledger — plan: docs/plan.md\nj2 own\n' > "$own_j2/progress.md"
out=$(cd "$j2" && bash "$SDD_STATE" import "$j1/docs/plan.md")
if [ "$out" = "status=none" ] && [ -d "$own_j2" ] && [ ! -L "$own_j2" ] && [ ! -f "$wsj1/progress.md" ]; then pass "the cwd repository's same-named workspace is not consumed for another repository's plan"; else fail "the cwd repository's same-named workspace is not consumed ($out)"; fi

# Two concurrent imports of one legacy workspace: one moves it, the other
# finds the ledger in place; nothing is copied twice or overwritten.
i6="$TEST_ROOT/i6"; make_repo "$i6"
mkdir -p "$i6/docs"; : > "$i6/docs/plan.md"; git -C "$i6" add docs; git -C "$i6" commit -qm plan
wsi6=$(ws_path "$i6" "$i6/docs/plan.md")
legacy_i6="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i6")/plans/$(basename "$wsi6")"
mkdir -p "$legacy_i6"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i6/progress.md"
( run_state "$i6" import docs/plan.md > "$TEST_ROOT/i6.o1" 2>/dev/null ) &
( run_state "$i6" import docs/plan.md > "$TEST_ROOT/i6.o2" 2>/dev/null ) &
wait
moved=$(cat "$TEST_ROOT/i6.o1" "$TEST_ROOT/i6.o2" | grep -c '^status=moved')
if [ "$moved" -eq 1 ] && [ "$(sed -n 2p "$wsi6/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ] && [ -L "$legacy_i6" ]; then pass "concurrent imports move the workspace once and leave the ledger intact"; else fail "concurrent imports move the workspace once and leave the ledger intact ($(cat "$TEST_ROOT/i6.o1") / $(cat "$TEST_ROOT/i6.o2"))"; fi
# A destination that already holds regenerable files (a brief written before
# the import ran) receives the ledger and reports moved: the identity line is
# rewritten in the stage and the installed tree is verified against the stage,
# not against the source's pre-rewrite sizes.
i7="$TEST_ROOT/i7"; make_repo "$i7"
mkdir -p "$i7/docs"; : > "$i7/docs/plan.md"; git -C "$i7" add docs; git -C "$i7" commit -qm plan
wsi7=$(ws_path "$i7" "$i7/docs/plan.md"); mkdir -p "$wsi7"; printf 'brief\n' > "$wsi7/task-9-brief.md"
legacy_i7="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i7")/plans/$(basename "$wsi7")"
mkdir -p "$legacy_i7/claims/task-1"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' "$i7" > "$legacy_i7/progress.md"
printf 'report\n' > "$legacy_i7/task-1-report.md"; printf 'session=s\n' > "$legacy_i7/claims/task-1/owner"
out=$(run_state "$i7" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i7" ] && [ "$(head -n 1 "$wsi7/progress.md")" = "# SDD ledger — plan: docs/plan.md" ] && [ -f "$wsi7/task-1-report.md" ] && [ -f "$wsi7/task-9-brief.md" ] && [ -f "$wsi7/claims/task-1/owner" ] && [ -L "$legacy_i7" ]; then pass "import into a destination that already holds files installs the ledger and rewrites its identity"; else fail "import into a destination that already holds files installs the ledger and rewrites its identity (rc=$rc: $out)"; fi
run_state "$i7" import >/dev/null 2>&1; rc=$?
run_state "$i7" import docs/plan.md extra >/dev/null 2>&1; rc2=$?
if [ "$rc" -eq 2 ] && [ "$rc2" -eq 2 ]; then pass "import with zero or two operands is a usage error"; else fail "import with zero or two operands is a usage error (rc=$rc/$rc2)"; fi
# An identity naming another repository's plan that EXISTS on this host is
# left alone (the SDD skill's identity check flags it); only a path that does
# not exist here is rewritten by its suffix.
i8a="$TEST_ROOT/i8a"; make_repo "$i8a"; mkdir -p "$i8a/docs"; : > "$i8a/docs/plan.md"; git -C "$i8a" add docs; git -C "$i8a" commit -qm plan
i8b="$TEST_ROOT/i8b"; make_repo "$i8b"; mkdir -p "$i8b/docs"; : > "$i8b/docs/plan.md"; git -C "$i8b" add docs; git -C "$i8b" commit -qm plan
wsi8b=$(ws_path "$i8b" "$i8b/docs/plan.md")
legacy_i8b="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i8b")/plans/$(basename "$wsi8b")"
mkdir -p "$legacy_i8b"; printf '# SDD ledger — plan: %s/docs/plan.md\n' "$i8a" > "$legacy_i8b/progress.md"
out=$(run_state "$i8b" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i8b" ] && [ "$(head -n 1 "$wsi8b/progress.md")" = "# SDD ledger — plan: $i8a/docs/plan.md" ]; then pass "an identity naming another repository's existing plan is not rewritten"; else fail "an identity naming another repository's existing plan is not rewritten (rc=$rc: $out: $(head -n 1 "$wsi8b/progress.md" 2>/dev/null))"; fi

# A failed relink is undone: the source is back as a real directory with its
# files, no backup remains, and the destination holds no ledger.
i9="$TEST_ROOT/i9"; make_repo "$i9"; mkdir -p "$i9/docs"; : > "$i9/docs/plan.md"; git -C "$i9" add docs; git -C "$i9" commit -qm plan
wsi9=$(ws_path "$i9" "$i9/docs/plan.md")
legacy_i9="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i9")/plans/$(basename "$wsi9")"
mkdir -p "$legacy_i9"; printf '# SDD ledger — plan: docs/plan.md\n' > "$legacy_i9/progress.md"; printf 'report\n' > "$legacy_i9/task-1-report.md"
out=$(HYPERPOWERS_TEST_FAIL_RELINK=1 run_state "$i9" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=import-failed from=$legacy_i9" ] && [ -d "$legacy_i9" ] && [ ! -L "$legacy_i9" ] && [ -f "$legacy_i9/progress.md" ] && [ -f "$legacy_i9/task-1-report.md" ] && ! ls -d "$legacy_i9.importing-"* >/dev/null 2>&1 && [ ! -f "$wsi9/progress.md" ]; then pass "a failed relink restores the source and leaves no ledger or backup"; else fail "a failed relink restores the source and leaves no ledger or backup (rc=$rc: $out)"; fi
out=$(run_state "$i9" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i9" ] && [ -L "$legacy_i9" ] && [ -f "$wsi9/progress.md" ]; then pass "the next import succeeds after a failed relink"; else fail "the next import succeeds after a failed relink (rc=$rc: $out)"; fi

# An import interrupted after the source was renamed aside is recovered on
# the next call: the backup is put back, then imported.
i10="$TEST_ROOT/i10"; make_repo "$i10"; mkdir -p "$i10/docs"; : > "$i10/docs/plan.md"; git -C "$i10" add docs; git -C "$i10" commit -qm plan
wsi10=$(ws_path "$i10" "$i10/docs/plan.md")
legacy_i10="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i10")/plans/$(basename "$wsi10")"
mkdir -p "$legacy_i10.importing-424242"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i10.importing-424242/progress.md"
out=$(run_state "$i10" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i10" ] && [ -L "$legacy_i10" ] && [ "$(sed -n 2p "$wsi10/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ] && ! ls -d "$legacy_i10.importing-"* >/dev/null 2>&1; then pass "an interrupted import's backup is recovered and imported on the next call"; else fail "an interrupted import's backup is recovered and imported on the next call (rc=$rc: $out)"; fi
# A cutover interrupted after publication (destination complete, source still
# in its backup) is finished on the next call; one whose destination differs
# from the source is left as ledger-exists with the source restored.
i11="$TEST_ROOT/i11"; make_repo "$i11"; mkdir -p "$i11/docs"; : > "$i11/docs/plan.md"; git -C "$i11" add docs; git -C "$i11" commit -qm plan
wsi11=$(ws_path "$i11" "$i11/docs/plan.md"); mkdir -p "$wsi11"
legacy_i11="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i11")/plans/$(basename "$wsi11")"
mkdir -p "$legacy_i11.importing-555"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' "$i11" > "$legacy_i11.importing-555/progress.md"
printf 'report\n' > "$legacy_i11.importing-555/task-1-report.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsi11/progress.md"
printf 'report\n' > "$wsi11/task-1-report.md"
out=$(run_state "$i11" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i11" ] && [ -L "$legacy_i11" ] && ! ls -d "$legacy_i11.importing-"* >/dev/null 2>&1 && [ "$(head -n 1 "$wsi11/progress.md")" = "# SDD ledger — plan: docs/plan.md" ]; then pass "a cutover interrupted after publication is finished on the next call"; else fail "a cutover interrupted after publication is finished on the next call (rc=$rc: $out)"; fi
i12="$TEST_ROOT/i12"; make_repo "$i12"; mkdir -p "$i12/docs"; : > "$i12/docs/plan.md"; git -C "$i12" add docs; git -C "$i12" commit -qm plan
wsi12=$(ws_path "$i12" "$i12/docs/plan.md"); mkdir -p "$wsi12"
legacy_i12="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i12")/plans/$(basename "$wsi12")"
mkdir -p "$legacy_i12.importing-556"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i12.importing-556/progress.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' > "$wsi12/progress.md"
out=$(run_state "$i12" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=skipped reason=ledger-exists path=$legacy_i12" ] && [ -d "$legacy_i12" ] && [ ! -L "$legacy_i12" ] && [ "$(wc -l < "$wsi12/progress.md" | tr -d ' ')" = 3 ]; then pass "a restored source that differs from the destination is reported, not merged"; else fail "a restored source that differs from the destination is reported, not merged (rc=$rc: $out)"; fi

# An empty pre-existing destination is replaced by the published stage (no
# nesting), and a ledger line appended to the source after the copy was
# taken is carried into the destination before the backup goes.
i13="$TEST_ROOT/i13"; make_repo "$i13"; mkdir -p "$i13/docs"; : > "$i13/docs/plan.md"; git -C "$i13" add docs; git -C "$i13" commit -qm plan
wsi13=$(ws_path "$i13" "$i13/docs/plan.md"); mkdir -p "$wsi13"
legacy_i13="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i13")/plans/$(basename "$wsi13")"
mkdir -p "$legacy_i13"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i13/progress.md"
out=$(HYPERPOWERS_TEST_LATE_APPEND='Task 2: complete (commits 3333333..4444444, review clean)' run_state "$i13" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i13" ] && [ -f "$wsi13/progress.md" ] && [ ! -d "$wsi13/$(basename "$wsi13")" ] && ! ls -d "$wsi13.import-"* >/dev/null 2>&1 && [ "$(tail -n 1 "$wsi13/progress.md")" = "Task 2: complete (commits 3333333..4444444, review clean)" ] && ! ls -d "$legacy_i13.importing-"* >/dev/null 2>&1; then pass "an empty destination is replaced in place and a late ledger append is carried over"; else fail "an empty destination is replaced in place and a late ledger append is carried over (rc=$rc: $out)"; fi

# An import interrupted while its candidate was a pointer leaves the pointer
# dangling (its referent is the backup); the next call recovers it and moves
# the referent, relinking the pointer to the new workspace.
i14="$TEST_ROOT/i14"; make_repo "$i14"; mkdir -p "$i14/docs"; : > "$i14/docs/plan.md"; git -C "$i14" add docs; git -C "$i14" commit -qm plan
wsi14=$(ws_path "$i14" "$i14/docs/plan.md")
ptr_dir="$XDG_CACHE_HOME/hyperpowers/sdd/otherkey00000014/plans"; mkdir -p "$ptr_dir"
ptr14="$ptr_dir/$(basename "$wsi14")+$(state_key "$i14" | cut -c1-8)"
referent14="$TEST_ROOT/ptrref14/$(basename "$wsi14")"; mkdir -p "$referent14.importing-777"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$referent14.importing-777/progress.md"
ln -s "$referent14" "$ptr14"
out=$(run_state "$i14" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$ptr14" ] && [ "$(sed -n 2p "$wsi14/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ] && [ -L "$ptr14" ] && [ "$(cd "$ptr14" && pwd -P)" = "$(cd "$wsi14" && pwd -P)" ] && ! ls -d "$referent14.importing-"* >/dev/null 2>&1; then pass "a dangling pointer whose referent is an interrupted import's backup is recovered and moved"; else fail "a dangling pointer whose referent is an interrupted import's backup is recovered and moved (rc=$rc: $out)"; fi

# A late change that is not an append (the ledger replaced after the copy)
# aborts the import: the source is restored with the new content, nothing
# is moved, and the next import starts over.
i15="$TEST_ROOT/i15"; make_repo "$i15"; mkdir -p "$i15/docs"; : > "$i15/docs/plan.md"; git -C "$i15" add docs; git -C "$i15" commit -qm plan
wsi15=$(ws_path "$i15" "$i15/docs/plan.md")
legacy_i15="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i15")/plans/$(basename "$wsi15")"
mkdir -p "$legacy_i15"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i15/progress.md"
out=$(HYPERPOWERS_TEST_LATE_REPLACE='# SDD ledger — plan: docs/plan.md' run_state "$i15" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=import-failed from=$legacy_i15" ] && [ -d "$legacy_i15" ] && [ ! -L "$legacy_i15" ] && [ "$(wc -l < "$legacy_i15/progress.md" | tr -d ' ')" = 1 ] && [ ! -f "$wsi15/progress.md" ] && ! ls -d "$legacy_i15.importing-"* >/dev/null 2>&1; then pass "a non-append late change aborts the import and restores the current source"; else fail "a non-append late change aborts the import and restores the current source (rc=$rc: $out)"; fi
out=$(run_state "$i15" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i15" ] && [ -L "$legacy_i15" ] && [ "$(wc -l < "$wsi15/progress.md" | tr -d ' ')" = 1 ]; then pass "the next import moves the current source"; else fail "the next import moves the current source (rc=$rc: $out)"; fi

# A cutover interrupted after publication whose source then gained a line
# (the destination is a published prefix of the source) is finished with
# the remainder reconciled, not reported as ledger-exists.
i16="$TEST_ROOT/i16"; make_repo "$i16"; mkdir -p "$i16/docs"; : > "$i16/docs/plan.md"; git -C "$i16" add docs; git -C "$i16" commit -qm plan
wsi16=$(ws_path "$i16" "$i16/docs/plan.md"); mkdir -p "$wsi16"
legacy_i16="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i16")/plans/$(basename "$wsi16")"
mkdir -p "$legacy_i16.importing-616"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' "$i16" > "$legacy_i16.importing-616/progress.md"
printf 'report\n' > "$legacy_i16.importing-616/task-1-report.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsi16/progress.md"
printf 'report\n' > "$wsi16/task-1-report.md"
out=$(run_state "$i16" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i16" ] && [ -L "$legacy_i16" ] && ! ls -d "$legacy_i16.importing-"* >/dev/null 2>&1 && [ "$(wc -l < "$wsi16/progress.md" | tr -d ' ')" = 3 ] && [ "$(tail -n 1 "$wsi16/progress.md")" = "Task 2: complete (commits 3333333..4444444, review clean)" ] && [ "$(head -n 1 "$wsi16/progress.md")" = "# SDD ledger — plan: docs/plan.md" ]; then pass "an interrupted cutover whose source gained a line is finished with the remainder reconciled"; else fail "an interrupted cutover whose source gained a line is finished with the remainder reconciled (rc=$rc: $out)"; fi

# import touches the legacy root before renaming the source aside, so the
# plain-cache reclaim of idle roots cannot take the backup during the cutover.
i17="$TEST_ROOT/i17"; make_repo "$i17"; mkdir -p "$i17/docs"; : > "$i17/docs/plan.md"; git -C "$i17" add docs; git -C "$i17" commit -qm plan
wsi17=$(ws_path "$i17" "$i17/docs/plan.md")
root_i17="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i17")"
legacy_i17="$root_i17/plans/$(basename "$wsi17")"
mkdir -p "$legacy_i17"; printf '# SDD ledger — plan: docs/plan.md\n' > "$legacy_i17/progress.md"
touch -t 202601010000 "$root_i17"
out=$(run_state "$i17" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i17" ] && [ -z "$(find "$root_i17" -maxdepth 0 -mtime +14 2>/dev/null)" ]; then pass "import refreshes the legacy root before the cutover"; else fail "import refreshes the legacy root before the cutover (rc=$rc: $out)"; fi

# An import killed between the set-aside and the relink leaves the kept copy
# and no pointer; the next import completes the relink.
i22="$TEST_ROOT/i22"; make_repo "$i22"
mkdir -p "$i22/docs"; : > "$i22/docs/plan.md"; git -C "$i22" add docs; git -C "$i22" commit -qm plan
wsi22=$(ws_path "$i22" "$i22/docs/plan.md")
legacy_i22="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i22")/plans/$(basename "$wsi22")"
mkdir -p "$legacy_i22"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i22/progress.md"
( cd "$i22" && HYPERPOWERS_TEST_CRASH_AT=import-after-set-aside bash "$SDD_STATE" import docs/plan.md >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ ! -e "$legacy_i22" ] && [ ! -L "$legacy_i22" ] && ls -d "$legacy_i22".imported-* >/dev/null 2>&1 && ! ls -d "$legacy_i22".importing-* >/dev/null 2>&1 && [ -f "$wsi22/progress.md" ]; then pass "the crash seam stops after the set-aside with the kept copy present and no pointer yet"; else fail "the crash seam stops after the set-aside (rc=$rc)"; fi
out=$(run_state "$i22" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i22" ] && [ -L "$legacy_i22" ] && [ "$(cd "$legacy_i22" && pwd -P)" = "$(cd "$wsi22" && pwd -P)" ] && ls -d "$legacy_i22".imported-* >/dev/null 2>&1; then pass "the next import completes the relink and prints status=moved"; else fail "the next import completes the relink (rc=$rc: $out)"; fi
out=$(run_state "$i22" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=none" ]; then pass "a completed relink is idempotent: status=none after it"; else fail "a completed relink is idempotent (rc=$rc: $out)"; fi
# The same crash when the candidate is a pointer: the copy sits beside the
# pointer's former referent under another root, not beside the pointer.
i23="$TEST_ROOT/i23"; make_repo "$i23"
mkdir -p "$i23/docs"; : > "$i23/docs/plan.md"; git -C "$i23" add docs; git -C "$i23" commit -qm plan
wsi23=$(ws_path "$i23" "$i23/docs/plan.md")
real_i23="$XDG_CACHE_HOME/hyperpowers/sdd/otherroot00000000000000000000000000000000/plans/$(basename "$wsi23")"
mkdir -p "$real_i23"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$real_i23/progress.md"
ptr_i23="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i23")/plans/$(basename "$wsi23")+$(state_key "$i23" | cut -c1-8)"
mkdir -p "$(dirname "$ptr_i23")"; ln -s "$real_i23" "$ptr_i23"
( cd "$i23" && HYPERPOWERS_TEST_CRASH_AT=import-after-set-aside bash "$SDD_STATE" import docs/plan.md >/dev/null 2>&1 ); rc=$?
if [ "$rc" -eq 99 ] && [ -L "$ptr_i23" ] && [ ! -e "$ptr_i23" ] && ls -d "$real_i23".imported-* >/dev/null 2>&1 && [ -f "$wsi23/progress.md" ]; then pass "a pointer candidate's crash leaves the kept copy beside its former referent and the pointer dangling"; else fail "a pointer candidate's crash leaves the kept copy beside its former referent (rc=$rc)"; fi
out=$(run_state "$i23" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$ptr_i23" ] && [ "$(cd "$ptr_i23" && pwd -P)" = "$(cd "$wsi23" && pwd -P)" ]; then pass "the next import relinks the dangling pointer to the destination"; else fail "the next import relinks the dangling pointer (rc=$rc: $out)"; fi

# A dangling pointer whose referent carries a kept copy is the interrupted
# import's only handle: another plan's cross-repository call must not prune
# it (sdd-dir's prune loop walks every pointer under the cwd's key).
i24="$TEST_ROOT/i24"; make_repo "$i24"; i24b="$TEST_ROOT/i24b"; make_repo "$i24b"
mkdir -p "$i24/docs"; : > "$i24/docs/plan.md"; : > "$i24/docs/plan2.md"; git -C "$i24" add docs; git -C "$i24" commit -qm plan
wsi24=$(ws_path "$i24" "$i24/docs/plan.md")
real_i24="$XDG_CACHE_HOME/hyperpowers/sdd/otherroot00000000000000000000000000000024/plans/$(basename "$wsi24")"
mkdir -p "$real_i24"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$real_i24/progress.md"
ptr_i24="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i24b")/plans/$(basename "$wsi24")+$(state_key "$i24" | cut -c1-8)"
mkdir -p "$(dirname "$ptr_i24")"; ln -s "$real_i24" "$ptr_i24"
( cd "$i24" && HYPERPOWERS_TEST_CRASH_AT=import-after-set-aside bash "$SDD_STATE" import docs/plan.md >/dev/null 2>&1 ); rc=$?
run_sdd_dir "$i24b" "$i24/docs/plan2.md" >/dev/null 2>&1
if [ "$rc" -eq 99 ] && [ -L "$ptr_i24" ] && [ ! -e "$ptr_i24" ]; then pass "a cross-repository call for another plan keeps the dangling pointer whose referent carries a kept copy"; else fail "a cross-repository call for another plan keeps the dangling pointer (rc=$rc, pointer: $([ -L "$ptr_i24" ] && echo kept || echo gone))"; fi
out=$(run_state "$i24" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$ptr_i24" ] && [ "$(cd "$ptr_i24" && pwd -P)" = "$(cd "$wsi24" && pwd -P)" ]; then pass "the import relinks the pointer the prune kept"; else fail "the import relinks the pointer the prune kept (rc=$rc: $out)"; fi

# The same pointer once the plain-cache reclaim has claimed the referent's
# root: the kept copy moves under <root>.reclaiming-*/plans/, and both the
# prune and the import must still recognize it there.
i25="$TEST_ROOT/i25"; make_repo "$i25"; i25b="$TEST_ROOT/i25b"; make_repo "$i25b"
mkdir -p "$i25/docs"; : > "$i25/docs/plan.md"; : > "$i25/docs/plan2.md"; git -C "$i25" add docs; git -C "$i25" commit -qm plan
wsi25=$(ws_path "$i25" "$i25/docs/plan.md")
root_i25="$XDG_CACHE_HOME/hyperpowers/sdd/otherroot00000000000000000000000000000025"
real_i25="$root_i25/plans/$(basename "$wsi25")"
mkdir -p "$real_i25"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$real_i25/progress.md"
ptr_i25="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i25b")/plans/$(basename "$wsi25")+$(state_key "$i25" | cut -c1-8)"
mkdir -p "$(dirname "$ptr_i25")"; ln -s "$real_i25" "$ptr_i25"
( cd "$i25" && HYPERPOWERS_TEST_CRASH_AT=import-after-set-aside bash "$SDD_STATE" import docs/plan.md >/dev/null 2>&1 ); rc=$?
find "$root_i25" -depth -exec touch -t 202601010000 {} +
# The first call claims the idle root; the second runs its pointer prune
# against the claimed tree.
run_sdd_dir "$i25b" "$i25/docs/plan2.md" >/dev/null 2>&1
run_sdd_dir "$i25b" "$i25/docs/plan2.md" >/dev/null 2>&1
if [ "$rc" -eq 99 ] && [ -L "$ptr_i25" ] && [ ! -e "$ptr_i25" ] && ls -d "$root_i25".reclaiming-*/plans/"$(basename "$wsi25")".imported-* >/dev/null 2>&1; then pass "a quarantined root's kept copy keeps the pointer the prune walks"; else fail "a quarantined root's kept copy keeps the pointer the prune walks (rc=$rc, pointer: $([ -L "$ptr_i25" ] && echo kept || echo gone))"; fi
out=$(run_state "$i25" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$ptr_i25" ] && [ "$(cd "$ptr_i25" && pwd -P)" = "$(cd "$wsi25" && pwd -P)" ]; then pass "the import completes the relink with the kept copy inside a quarantined root"; else fail "the import completes the relink with the kept copy inside a quarantined root (rc=$rc: $out)"; fi

# The same for a direct candidate: the relink has to recreate the legacy
# root's plans directory, which went with the root the reclaim claimed.
i26="$TEST_ROOT/i26"; make_repo "$i26"; i26b="$TEST_ROOT/i26b"; make_repo "$i26b"
mkdir -p "$i26/docs"; : > "$i26/docs/plan.md"; git -C "$i26" add docs; git -C "$i26" commit -qm plan
wsi26=$(ws_path "$i26" "$i26/docs/plan.md")
root_i26="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i26")"
legacy_i26="$root_i26/plans/$(basename "$wsi26")"
mkdir -p "$legacy_i26"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i26/progress.md"
( cd "$i26" && HYPERPOWERS_TEST_CRASH_AT=import-after-set-aside bash "$SDD_STATE" import docs/plan.md >/dev/null 2>&1 ); rc=$?
find "$root_i26" -depth -exec touch -t 202601010000 {} +
# Another repository's call claims the idle root; it never touches this one.
run_sdd_dir "$i26b" >/dev/null 2>&1
if [ "$rc" -eq 99 ] && [ ! -e "$root_i26" ] && ls -d "$root_i26".reclaiming-*/plans/"$(basename "$wsi26")".imported-* >/dev/null 2>&1; then pass "the legacy root of a crashed direct import is claimed with its kept copy"; else fail "the legacy root of a crashed direct import is claimed with its kept copy (rc=$rc)"; fi
out=$(run_state "$i26" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i26" ] && [ -L "$legacy_i26" ] && [ "$(cd "$legacy_i26" && pwd -P)" = "$(cd "$wsi26" && pwd -P)" ]; then pass "the import recreates the legacy root's plans directory and completes the relink"; else fail "the import recreates the legacy root's plans directory and completes the relink (rc=$rc: $out)"; fi
# A legacy workspace the plain-cache reclaim has already set aside is not
# an absent candidate: the dossier waits under the root's quarantine name,
# and an import that passed it by would let sdd-dir start an empty
# workspace beside it.
i27="$TEST_ROOT/i27"; make_repo "$i27"
mkdir -p "$i27/docs"; : > "$i27/docs/plan.md"; git -C "$i27" add docs; git -C "$i27" commit -qm plan
wsi27=$(ws_path "$i27" "$i27/docs/plan.md"); name_i27=$(basename "$wsi27")
root_i27="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i27")"
legacy_i27="$root_i27/plans/$name_i27"
mkdir -p "$legacy_i27"; printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$legacy_i27/progress.md"
mv "$root_i27" "$root_i27.reclaiming-424242"
out=$(run_state "$i27" import docs/plan.md 2>"$TEST_ROOT/i27.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "set aside at $root_i27.reclaiming-424242;" "$TEST_ROOT/i27.err" && grep -q "mv $root_i27.reclaiming-424242 $root_i27" "$TEST_ROOT/i27.err"; then pass "an import whose legacy root the reclaim set aside ends in error and names the quarantine and the move that repairs it"; else fail "an import whose legacy root the reclaim set aside ends in error and names the repair (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i27.err"))"; fi
rc=0; out=$(run_sdd_dir "$i27" docs/plan.md 2>"$TEST_ROOT/i27-dir.err") || rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q "set aside at $root_i27.reclaiming-424242;" "$TEST_ROOT/i27-dir.err" && grep -q "^sdd-dir: importing a legacy workspace failed" "$TEST_ROOT/i27-dir.err"; then pass "sdd-dir stops on it, printing the import's line and its own"; else fail "sdd-dir stops on it, printing the import's line and its own (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i27-dir.err"))"; fi
# A put-back meets its destination first: BSD mv would nest the quarantine
# inside a root that was recreated meanwhile.
[ ! -e "$root_i27" ] || rmdir "$root_i27"
mv "$root_i27.reclaiming-424242" "$root_i27"
out=$(run_state "$i27" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i27" ] && [ "$(sed -n 2p "$wsi27/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ]; then pass "moved back, the next import completes with the ledger in place"; else fail "moved back, the next import completes with the ledger in place (rc=$rc: $out)"; fi
# The same under the name a claim in progress carries.
i28="$TEST_ROOT/i28"; make_repo "$i28"
mkdir -p "$i28/docs"; : > "$i28/docs/plan.md"; git -C "$i28" add docs; git -C "$i28" commit -qm plan
wsi28=$(ws_path "$i28" "$i28/docs/plan.md")
root_i28="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i28")"
mkdir -p "$root_i28/plans/$(basename "$wsi28")"; printf '# SDD ledger — plan: docs/plan.md\n' > "$root_i28/plans/$(basename "$wsi28")/progress.md"
mv "$root_i28" "$root_i28.claiming-424242"
out=$(run_state "$i28" import docs/plan.md 2>"$TEST_ROOT/i28.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q "set aside at $root_i28.claiming-424242;" "$TEST_ROOT/i28.err"; then pass "a legacy root under a claim in progress is named the same way"; else fail "a legacy root under a claim in progress is named the same way (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i28.err"))"; fi
# The same once the root is back: on the plain backend sdd-dir recreates it,
# and the empty workspace directory with it, before it calls import, so the
# candidate exists and holds no ledger. The repair then moves the workspace
# and not the root, which a recreated root would nest inside itself.
i29="$TEST_ROOT/i29"; make_repo "$i29"
mkdir -p "$i29/docs"; : > "$i29/docs/plan.md"; git -C "$i29" add docs; git -C "$i29" commit -qm plan
wsi29=$(ws_path "$i29" "$i29/docs/plan.md"); name_i29=$(basename "$wsi29")
root_i29="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i29")"
mkdir -p "$root_i29.reclaiming-424242/plans/$name_i29"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$root_i29.reclaiming-424242/plans/$name_i29/progress.md"
mkdir -p "$root_i29/plans/$name_i29"
repair_i29="rmdir $root_i29/plans/$name_i29 && mv $root_i29.reclaiming-424242/plans/$name_i29 $root_i29/plans/$name_i29"
out=$(run_state "$i29" import docs/plan.md 2>"$TEST_ROOT/i29.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "set aside at $root_i29.reclaiming-424242;" "$TEST_ROOT/i29.err" && grep -qF "$repair_i29" "$TEST_ROOT/i29.err"; then pass "a recreated root with an empty workspace beside a quarantine is refused, with the repair that moves the workspace"; else fail "a recreated root with an empty workspace beside a quarantine is refused (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i29.err"))"; fi
rmdir "$root_i29/plans/$name_i29" && mv "$root_i29.reclaiming-424242/plans/$name_i29" "$root_i29/plans/$name_i29"
out=$(run_state "$i29" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$root_i29/plans/$name_i29" ] && [ "$(sed -n 2p "$wsi29/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ]; then pass "after that repair the import completes with the ledger in place"; else fail "after that repair the import completes with the ledger in place (rc=$rc: $out)"; fi
# The third state: the root is there but the workspace directory is not.
# The no-argument form of sdd-dir creates the root without plans/, so does
# the plan form's pointer bookkeeping, and a human who removed the empty
# directory after an earlier refusal lands here too. The rmdir form would
# fail at its first command and the && would stop the move.
i30="$TEST_ROOT/i30"; make_repo "$i30"
mkdir -p "$i30/docs"; : > "$i30/docs/plan.md"; git -C "$i30" add docs; git -C "$i30" commit -qm plan
wsi30=$(ws_path "$i30" "$i30/docs/plan.md"); name_i30=$(basename "$wsi30")
root_i30="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i30")"
mkdir -p "$root_i30.reclaiming-424242/plans/$name_i30"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$root_i30.reclaiming-424242/plans/$name_i30/progress.md"
mkdir -p "$root_i30"
repair_i30="mkdir -p $root_i30/plans && mv $root_i30.reclaiming-424242/plans/$name_i30 $root_i30/plans/$name_i30"
out=$(run_state "$i30" import docs/plan.md 2>"$TEST_ROOT/i30.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "$repair_i30" "$TEST_ROOT/i30.err" && grep -qF "rm -rf \"$root_i30.reclaiming-424242\"" "$TEST_ROOT/i30.err"; then pass "a root without its workspace directory is refused with the repair that creates plans/ first, and the line offers the stale-copy route"; else fail "a root without its workspace directory is refused with the repair that creates plans/ first (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i30.err"))"; fi
mkdir -p "$root_i30/plans" && mv "$root_i30.reclaiming-424242/plans/$name_i30" "$root_i30/plans/$name_i30"
out=$(run_state "$i30" import docs/plan.md 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$root_i30/plans/$name_i30" ] && [ "$(sed -n 2p "$wsi30/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ]; then pass "after that repair the import completes with the ledger in place"; else fail "after that repair the import completes with the ledger in place (rc=$rc: $out)"; fi

echo "=== sdd-dir and the plain fallback over branch state ==="
make_pair p5
mkdir -p "$PAIR_A/docs"; : > "$PAIR_A/docs/plan.md"; git -C "$PAIR_A" add docs; git -C "$PAIR_A" commit -qm plan; git -C "$PAIR_A" push -q origin main 2>/dev/null
printf 'origin hyperpowers/state %s\n' "$(fp "$PAIR_A")" > "$STATE_ROOT/$(state_key "$PAIR_A").fetched"
wsa=$(run_sdd_dir "$PAIR_A" docs/plan.md)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsa/progress.md"
run_state "$PAIR_A" snapshot docs/plan.md >/dev/null
git -C "$PAIR_A" push -q origin hyperpowers/state 2>/dev/null
git -C "$PAIR_B" pull -q origin main 2>/dev/null
git -C "$PAIR_B" fetch -q origin "+refs/heads/hyperpowers/state:refs/remotes/origin/hyperpowers/state" 2>/dev/null
out=$(cd "$PAIR_B" && HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 bash "$SDD_DIR" docs/plan.md 2>/dev/null)
keyb=$(state_key "$PAIR_B")
if [ "$out" = "$XDG_CACHE_HOME/hyperpowers/sdd/$keyb/plans/$(basename "$wsa")" ] && [ "$(sed -n 2p "$out/progress.md")" = "Task 1: complete (commits 1111111..2222222, review clean)" ] && grep -q "^plain source=$(git -C "$PAIR_B" rev-parse refs/remotes/origin/hyperpowers/state)$" "$STATE_ROOT/$keyb.backend"; then pass "the plain fallback materializes the branch workspace and records its source"; else fail "the plain fallback materializes the branch workspace and records its source ($out)"; fi
if [ ! -d "$STATE_ROOT/$keyb.lock" ]; then pass "the plain materialization released the lock"; else fail "the plain materialization released the lock"; fi
echo "=== import recovery when the source outgrew the published copy ==="
# A cutover interrupted after publication whose legacy source then gained a
# report and a ledger line: the extra entries are installed, not skipped.
i18="$TEST_ROOT/i18"; make_repo "$i18"; mkdir -p "$i18/docs"; : > "$i18/docs/plan.md"; git -C "$i18" add docs; git -C "$i18" commit -qm plan
wsi18=$(ws_path "$i18" "$i18/docs/plan.md"); mkdir -p "$wsi18"
legacy_i18="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i18")/plans/$(basename "$wsi18")"
mkdir -p "$legacy_i18.importing-557"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' "$i18" > "$legacy_i18.importing-557/progress.md"
printf 'report one\n' > "$legacy_i18.importing-557/task-1-report.md"
printf 'report two\n' > "$legacy_i18.importing-557/task-2-report.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsi18/progress.md"
printf 'report one\n' > "$wsi18/task-1-report.md"
out=$(run_state "$i18" import docs/plan.md); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy_i18" ] && [ -L "$legacy_i18" ] && ! ls -d "$legacy_i18.importing-"* >/dev/null 2>&1; then pass "a published destination the source outgrew is finished, not reported as ledger-exists"; else fail "a published destination the source outgrew is finished, not reported as ledger-exists (rc=$rc: $out)"; fi
if [ -f "$wsi18/task-2-report.md" ] && [ "$(sed -n 3p "$wsi18/progress.md")" = "Task 2: complete (commits 3333333..4444444, review clean)" ] && [ "$(head -n 1 "$wsi18/progress.md")" = "# SDD ledger — plan: docs/plan.md" ]; then pass "the entries the source gained after publication are installed, the ledger last"; else fail "the entries the source gained after publication are installed, the ledger last ($(cat "$wsi18/progress.md"))"; fi


echo "=== import recovery must not overwrite what the destination holds ==="
# The prefix recovery installs the legacy entries into a destination a
# controller is already working in: a report it revised must survive, and
# its ledger must be appended to, never replaced.
i19="$TEST_ROOT/i19"; make_repo "$i19"; mkdir -p "$i19/docs"; : > "$i19/docs/plan.md"; git -C "$i19" add docs; git -C "$i19" commit -qm plan
ws19=$(ws_path "$i19" "$i19/docs/plan.md"); mkdir -p "$ws19"
legacy19="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i19")/plans/$(basename "$ws19")"
mkdir -p "$legacy19.importing-558"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' "$i19" > "$legacy19.importing-558/progress.md"
printf 'report one\n' > "$legacy19.importing-558/task-1-report.md"
printf 'report two\n' > "$legacy19.importing-558/task-2-report.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$ws19/progress.md"
printf 'report one, revised where the dossier lives now\n' > "$ws19/task-1-report.md"
out=$(run_state "$i19" import docs/plan.md 2> "$TEST_ROOT/i19.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy19 conflicts=1" ]; then pass "the recovery reports what it moved and how many entries it could not"; else fail "the recovery reports what it moved and how many entries it could not (rc=$rc: $out)"; fi
if [ "$(cat "$ws19/task-1-report.md")" = "report one, revised where the dossier lives now" ] && [ "$(cat "$ws19/task-1-report.md.from-import")" = "report one" ] && grep -q 'task-1-report.md.from-import' "$TEST_ROOT/i19.err"; then pass "a destination report the source also carries survives and the legacy copy is beside it"; else fail "a destination report the source also carries survives and the legacy copy is beside it ($(cat "$ws19/task-1-report.md"): $(cat "$TEST_ROOT/i19.err"))"; fi
if [ -f "$ws19/task-2-report.md" ] && [ "$(grep -c '^Task 2: complete' "$ws19/progress.md")" -eq 1 ] && [ "$(grep -c '^Task 1: complete' "$ws19/progress.md")" -eq 1 ] && [ "$(head -n 1 "$ws19/progress.md")" = "# SDD ledger — plan: docs/plan.md" ]; then pass "the entries the destination lacked are installed and the ledger keeps each line once"; else fail "the entries the destination lacked are installed and the ledger keeps each line once ($(cat "$ws19/progress.md" | tr '\n' '|'))"; fi
# A line written into the destination's ledger while the recovery runs:
# it is never replaced, and an abort leaves it where it was written.
i20="$TEST_ROOT/i20"; make_repo "$i20"; mkdir -p "$i20/docs"; : > "$i20/docs/plan.md"; git -C "$i20" add docs; git -C "$i20" commit -qm plan
ws20=$(ws_path "$i20" "$i20/docs/plan.md"); mkdir -p "$ws20"
legacy20="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i20")/plans/$(basename "$ws20")"
mkdir -p "$legacy20.importing-559"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' "$i20" > "$legacy20.importing-559/progress.md"
printf 'report one\n' > "$legacy20.importing-559/task-1-report.md"
printf 'report two\n' > "$legacy20.importing-559/task-2-report.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$ws20/progress.md"
printf 'report one\n' > "$ws20/task-1-report.md"
out=$(cd "$i20" && HYPERPOWERS_TEST_DEST_APPEND='Task 9: complete (commits 7777777..8888888, review clean)' bash "$SDD_STATE" import docs/plan.md 2> "$TEST_ROOT/i20.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "${out%% *}" = "status=import-failed" ] && grep -q '^Task 9: complete' "$ws20/progress.md" && grep -q '^Task 1: complete' "$ws20/progress.md"; then pass "a ledger line written into the destination during the recovery is neither replaced nor deleted"; else fail "a ledger line written into the destination during the recovery is neither replaced nor deleted (rc=$rc: $out: $(cat "$ws20/progress.md" | tr '\n' '|'))"; fi
if grep -q 'kept its own ledger' "$TEST_ROOT/i20.err" && grep -q "progress.md for a human to merge" "$TEST_ROOT/i20.err" && ! grep -q 'nothing was moved' "$TEST_ROOT/i20.err"; then pass "the abort says the source-only files moved and names the ledger left for a human"; else fail "the abort says the source-only files moved and names the ledger left for a human ($(cat "$TEST_ROOT/i20.err"))"; fi
if [ -f "$legacy20/progress.md" ] && grep -q '^Task 2: complete' "$legacy20/progress.md" && ! ls -d "$legacy20.importing-"* >/dev/null 2>&1; then pass "the legacy source is put back whole for the next import"; else fail "the legacy source is put back whole for the next import"; fi

echo "=== import conflicts stay local to the host that found them ==="
# A copy beside a destination entry is for a human on this host to merge:
# the branch ignores it, and a regenerable entry gets no copy at all.
i21="$TEST_ROOT/i21"; make_repo "$i21"; mkdir -p "$i21/docs"; : > "$i21/docs/plan.md"; git -C "$i21" add docs; git -C "$i21" commit -qm plan
ws21=$(ws_path "$i21" "$i21/docs/plan.md"); mkdir -p "$ws21"
co21="$STATE_ROOT/$(state_key "$i21")"
legacy21="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i21")/plans/$(basename "$ws21")"
mkdir -p "$legacy21.importing-560"
printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\nTask 2: complete (commits 3333333..4444444, review clean)\n' "$i21" > "$legacy21.importing-560/progress.md"
printf 'report one\n' > "$legacy21.importing-560/task-1-report.md"
printf 'brief one\n' > "$legacy21.importing-560/task-1-brief.md"
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$ws21/progress.md"
printf 'report one, revised where the dossier lives now\n' > "$ws21/task-1-report.md"
printf 'brief one, regenerated here\n' > "$ws21/task-1-brief.md"
out=$(run_state "$i21" import docs/plan.md 2> "$TEST_ROOT/i21.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=moved from=$legacy21 conflicts=2" ]; then pass "both conflicting entries are reported"; else fail "both conflicting entries are reported (rc=$rc: $out: $(cat "$TEST_ROOT/i21.err"))"; fi
if [ ! -e "$ws21/task-1-brief.md.from-import" ] && [ "$(cat "$ws21/task-1-brief.md")" = "brief one, regenerated here" ] && grep -q 'regenerable, not copied' "$TEST_ROOT/i21.err"; then pass "a regenerable entry the branch ignores gets no copy and is named as such"; else fail "a regenerable entry the branch ignores gets no copy and is named as such ($(cat "$TEST_ROOT/i21.err"))"; fi
run_state "$i21" snapshot docs/plan.md >/dev/null
if [ -f "$ws21/task-1-report.md.from-import" ] && git -C "$co21" check-ignore -q "plans/$(basename "$ws21")/task-1-report.md.from-import" && ! git -C "$co21" cat-file -e "refs/heads/hyperpowers/state:plans/$(basename "$ws21")/task-1-report.md.from-import" 2>/dev/null && [ -z "$(git -C "$co21" status --porcelain | grep -F '.from-import')" ]; then pass "a report's copy stays beside it, ignored by the branch, uncommitted and out of the status"; else fail "a report's copy stays beside it, ignored by the branch, uncommitted and out of the status ($(git -C "$co21" status --porcelain | tr '\n' ' '))"; fi

state_suite_status
