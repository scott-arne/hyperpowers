# Sweep-Deferred-Minors Open Items Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close the items the sweep-deferred-minors plan (merged into main at ed593642 on 2026-11-21) left open: its five deferred minors, its final review's Minor 2, its plan review's medium minor, and the closing-race check that failed under load in the finishing suite run.

**Architecture:** The items come from that plan's ledger, kept in the receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-20-sweep-deferred-minors-faca618c-20261121T122007Z/progress.md` ("ledger line N" below is a line of that file), from its plan review's round ledger `/Users/johnss51/.cache/hyperpowers/codex-review/193a951fd4f675975a919be372c5015a95aa0491/run-Hu00sXPI/codex-round-ledger.md` line 9, and from the finishing suite run's log `/Users/johnss51/.cache/hyperpowers/codex-review/193a951fd4f675975a919be372c5015a95aa0491/run-yWxzPs5k/logs/tests_sdd_test-sdd-state.sh.log` line 364.

| Source | Finding | Resolution | Task |
|---|---|---|---|
| ledger 30 | two seam header lines in amend_refresh_one run past 79 columns | put the long token on its own line | 1 |
| ledger 62 | the amend-refresh-before-rename seam header lists `<delete\|chmod\|unlink>` without uchg | name every action the seam takes | 1 |
| ledger 103, Minor 2 | restore_tomb leaves a writer that takes the path between its check and its rename at the path, the copy at its tomb | keep the behaviour (decided by the human partner on 2026-11-21); record why in restore_tomb's header | 1 |
| round ledger 9 | merge-back's missing-integration-ref message changed with no targeted test | add the test | 2 |
| ledger 51 | record_publish's message prints `: undefined` for an error with no code | fall back to the error's message, in the shared helper | 3 |
| ledger 86 | the node rename with its EISDIR/ENOTEMPTY/EEXIST/ENOTDIR to 4 mapping appears in restore_tomb, the takeover restore and record_publish, and once more mapping everything to 2 in sdd-dir | one helper, `hp_rename`, in sdd-common.sh | 3 |
| ledger 97 | restore_removed_copy prints the same copy-remains message three times | one function | 4 |
| suite log 364 | `closing race (paused=0 rcs 0 15 ...)`: the test gave up on the pause marker after 200 polls of 0.1 s while the parallel state runner ran the final suite at 3775 s against 291 s alone | raise the bound of every wait for a marker the test expects to appear to 4000 polls, and run the parallel runner once | 5 |

Minor 2's decision: when an unlocked writer creates the workspace path between restore_tomb's occupancy check and its rename, the rename is refused, the copy stays at its tomb and finish answers `status=error`; the next finish answers busy and names the copy. The reviewer's alternative, moving the newcomer aside and retrying once, would let that finish go on and complete the plan with the writer's files left in a `.reappeared-<pid>` directory outside the receipt. The behaviour stays; Task 1 writes the reason into the function's header comment.

Out of scope: the inline renames at sdd-state's claim publish, task publish and plain staging (`process.exit(e.code==="ENOTEMPTY"||e.code==="EEXIST"?4:2)`) map EISDIR and ENOTDIR to 2, not 4; moving them onto `hp_rename` would change what they answer. Other seam headers past 79 columns (for example the merge-back-symref ones) were not named by any finding.

**Tech Stack:** bash, node (already required by sdd-state and sdd-dir), git, `skills/subagent-driven-development/scripts/{sdd-state,sdd-common.sh,sdd-dir}`, `tests/sdd/state/*.sh`, `tests/sdd/test-sdd-common.sh`, `tests/docs/docs-check.sh`.

## Global Constraints

- Work lands on the integration branch `sweep-open-items`, on top of main at ed593642 plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: grep `tests/` for it before you commit.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line, never inside `( ... )`, and print no pass.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). The one exception is Task 5 Step 4, which the controller runs as a tracked job.
- Line numbers below are as of ed593642. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state`, `sdd-common.sh` or `sdd-dir` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`; a commit that changes `sdd-common.sh` also refreshes `docs/site/skills/using-hyperpowers.md`. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change: `bash -n` on every changed script, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` or in `tests/sdd/test-sdd-common.sh` is at most 79 columns: `git diff -U0 -- skills tests/sdd/test-sdd-common.sh | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The state suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-merge-back.sh:227`).
- A behaviour test is run red first, against the unfixed script, and the report quotes the failing line. Tasks that add no behaviour say so and why.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `docs/site/skills/using-hyperpowers.md`, `skills/subagent-driven-development/scripts/sdd-state`

## Grounding

- Seam header comment, token then sentence: `skills/subagent-driven-development/scripts/sdd-state:1695-1696` (`restore-tomb-before-rename`).
- Block comment above a function, full sentences, at most 79 columns: `skills/subagent-driven-development/scripts/sdd-state:1678-1687` (restore_tomb's header).
- Check shape with a seam marker and a refusal message: `tests/sdd/state/test-merge-back.sh:233-236` (the `mb.pub` check).
- sdd-common.sh helper with a section rule, a header comment and `# <args>` on the definition line: `skills/subagent-driven-development/scripts/sdd-common.sh:663-671` (hp_contained).
- One rename(2) through node with the four directory error codes mapped to 4: `skills/subagent-driven-development/scripts/sdd-state:1698` (restore_tomb).
- Unit check of an sdd-common.sh function in its own section: `tests/sdd/test-sdd-common.sh:453-457` (the NUL-byte ledger check).
- Record rename refused with EACCES, named on stderr: `tests/sdd/state/test-board.sh:107-112`.
- Bounded wait for a pause marker: `tests/sdd/state/test-final.sh:106`.
- Digest refresh in a fix commit: commit ed593642 (three `source-digest:` lines, prose unchanged).

---

### Task 1: Seam headers name every action within 79 columns, and restore_tomb says why it does not retry

**Risk tier:** low — comment-only changes in one script, every new line given here; `git diff -w` shows comment lines only; the digest lines are printed by a script.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1678-1687` (restore_tomb's header), `:2843-2844` and `:2857-2864` (amend_refresh_one's seam headers)
- Modify: `docs/site/advanced/sdd-internals.md:3`, `docs/site/skills/subagent-driven-development.md:3` (digests)

**Interfaces:**
- Consumes: nothing.
- Produces: restore_tomb's header text below, which Task 3 leaves as it is.

- [ ] **Step 1: Rewrap the new-index seam header (ledger line 30)**

In amend_refresh_one, replace:

```bash
    # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-new-index-before-read-tree
    # deletes the plan file between the clean check and read-tree, once.
```

with:

```bash
    # Test seam:
    # HYPERPOWERS_TEST_WRITER_AT=amend-refresh-new-index-before-read-tree
    # deletes the plan file between the clean check and read-tree, once.
```

- [ ] **Step 2: Rewrite the before-rename seam header (ledger lines 30 and 62)**

In amend_refresh_one, replace:

```bash
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<delete|chmod|unlink>
  # deletes the plan file, flips its executable bit, sets the plan's
  # user-immutable flag with BSD chflags (uchg), replaces a symbolic link
  # with a regular file holding its target text, or turns the reserved
  # aside name into an empty directory (dir), a directory holding a file
  # named like the plan (dirfull), a link to a directory beside it
  # (dirlink), or a link to one outside the worktree that holds such a
  # file (linkext), right before the rename aside, once.
```

with:

```bash
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>
  # deletes the plan file (delete), flips its executable bit (chmod), sets
  # its user-immutable flag with BSD chflags (uchg), replaces a symbolic
  # link with a regular file holding its target text (unlink), or turns the
  # reserved aside name into an empty directory (dir), a directory holding
  # a file named like the plan (dirfull), a link to a directory beside it
  # (dirlink), or a link to one outside the worktree that holds such a
  # file (linkext), right before the rename aside, once.
```

The eight names are the eight `case` labels below the header (`delete`, `chmod`, `uchg`, `unlink`, `dir`, `dirlink`, `dirfull`, `linkext`); check that they still match.

- [ ] **Step 3: Record why restore_tomb does not retry (Minor 2)**

Replace restore_tomb's header comment:

```bash
# <dir> <tomb>: put a renamed-aside copy back. An unlocked writer may have
# recreated the path meanwhile (the Write tool and mkdir -p create missing
# parents), so whatever appeared is moved beside the restored copy first and
# named. The copy is then published with one rename(2), through node's
# renameSync as restore_removed_copy's takeover publishes, which refuses a
# non-empty directory, a file or a link that took the path after the check:
# the copy never nests, nothing is moved back out, and a refused copy stays
# at its tomb, named, for a human to merge. An empty directory that appeared
# there is replaced, which loses nothing. 0 when the copy is back, 1 when it
# stays at its tomb.
```

with:

```bash
# <dir> <tomb>: put a renamed-aside copy back. An unlocked writer may have
# recreated the path meanwhile (the Write tool and mkdir -p create missing
# parents), so whatever appeared is moved beside the restored copy first and
# named. The copy is then published with one rename(2), through node's
# renameSync as restore_removed_copy's takeover publishes, which refuses a
# non-empty directory, a file or a link that took the path after the check:
# the copy never nests, nothing is moved back out, and a refused copy stays
# at its tomb, named, for a human to merge. A writer that takes the path in
# that window is not moved aside for a second try: a finish restoring an
# interrupted removal's copy would then go on and finish the plan with that
# writer's files set aside outside the receipt, where the refusal stops it
# until a human settles the copy. An empty directory that appeared there is
# replaced, which loses nothing. 0 when the copy is back, 1 when it stays at
# its tomb.
```

- [ ] **Step 4: Check**

Run: `bash -n skills/subagent-driven-development/scripts/sdd-state`, then `git diff -w -U0 skills/subagent-driven-development/scripts/sdd-state | grep '^[-+]' | grep -v '^[-+][-+]' | grep -v '^[-+][[:space:]]*#'`
Expected: no output from the second command (only comment lines changed). Run the width check from Global Constraints; expected: no output.

No behaviour changes, so no red run applies.

- [ ] **Step 5: Refresh the two digests, check, commit**

Run: `bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md` and `bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md`; write each value into the page's `source-digest:` line; run `bash tests/docs/docs-check.sh` (expected `docs-check: OK`).

```bash
git add skills/subagent-driven-development/scripts/sdd-state docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "docs(sdd-state): name every amend-refresh seam action within 79 columns, and say why restore_tomb does not retry"
```

---

### Task 2: A targeted test for merge-back's dangling-integration-ref message

**Risk tier:** low — one test check added to one file, its whole text given here; no script changes.

**Depends on:** none

**Files:**
- Test: `tests/sdd/state/test-merge-back.sh` (after line 236)

**Interfaces:**
- Consumes: the existing seam `HYPERPOWERS_TEST_WRITER_AT=merge-back-symref-before-read:<branch>` (`sdd-state:3086-3089`), which makes the integration ref a symbolic ref to `refs/heads/<branch>` once, right before merge-back reads its head, and touches `HYPERPOWERS_TEST_SEAM_MARK`. With a branch that does not exist, direct_ref_commit does not list the ref and returns 1, so merge-back prints its "does not exist" message (`sdd-state:3094`). A symbolic ref made before merge-back starts would be caught earlier by `git symbolic-ref -q` (`sdd-state:3074`) with the "is a symbolic ref" message, so the seam is the only way to reach this line.
- Produces: nothing.

**Mirror:** `tests/sdd/state/test-merge-back.sh:227-236` (the `mb.pub` check, the same task 12 state).

- [ ] **Step 1: Write the test (plan review round ledger line 9)**

In `tests/sdd/state/test-merge-back.sh`, directly after the line `git -C "$mb_a" update-ref --no-deref refs/heads/feat "$h12"; git -C "$mb_a" update-ref -d refs/heads/mb-pub` and before `# In a SHA-256 repository the approval names the 64-digit id, and the full id merges.`, add:

```bash
# The integration ref made a symbolic ref to a missing branch at the same point is not listed by for-each-ref, so merge-back cannot tell it from a missing branch: the refusal names both, and nothing is merged or recorded.
lg_mbdang=$(cksum < "$wsmb2/progress.md"); rm -f "$TEST_ROOT/mb.dang.seam"
out=$(cd "$mb_a" && HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/mb.dang.seam" HYPERPOWERS_TEST_WRITER_AT=merge-back-symref-before-read:mb-nowhere bash "$SDD_STATE" merge-back docs/plan2.md 12 --session s3 --commit "$p12" 2>"$TEST_ROOT/mb.dang.err"); rc=$?
dang_target=$(git -C "$mb_a" symbolic-ref -q refs/heads/feat 2>/dev/null); git -C "$mb_a" update-ref --no-deref refs/heads/feat "$h12"
if [ -f "$TEST_ROOT/mb.dang.seam" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$dang_target" = refs/heads/mb-nowhere ] && grep -q "the integration branch feat does not exist in .*, or is a symbolic ref whose target is missing" "$TEST_ROOT/mb.dang.err" && [ ! -e "$wsmb2/merges/task-12" ] && [ "$(cksum < "$wsmb2/progress.md")" = "$lg_mbdang" ] && ! git -C "$mb_a" rev-parse -q --verify refs/heads/mb-nowhere >/dev/null; then pass "an integration ref made a symbolic ref to a missing branch before merge-back reads its head is refused naming both possibilities"; else fail "an integration ref made a symbolic ref to a missing branch before merge-back reads its head is refused naming both possibilities (seam=$([ -f "$TEST_ROOT/mb.dang.seam" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mb.dang.err"))"; fi
```

- [ ] **Step 2: Run it**

Run: `bash tests/sdd/state/test-merge-back.sh`
Expected: `[PASS] an integration ref made a symbolic ref to a missing branch before merge-back reads its head is refused naming both possibilities` and `STATUS: PASSED`.

The message exists since 67afefb7, so this check covers present behaviour and has no red run against the current script. To show the check can fail, run it once against the old text: temporarily change `, or is a symbolic ref whose target is missing` in the `*)` arm after `H=$(direct_ref_commit "$code" "$ref"); rc=$?` in cmd_merge_back to nothing, run the suite, expect the new check to FAIL with `seam=1 rc=2: status=error: sdd-state: the integration branch feat does not exist in ...`, then restore the line (`git diff skills/` must be empty afterwards) and quote the failing line in the report. If the check fails for any other reason with the script unchanged (for example `seam=0`, or an "is a symbolic ref" message), stop and report BLOCKED with the output.

- [ ] **Step 3: Commit**

```bash
git add tests/sdd/state/test-merge-back.sh
git commit -m "test(sdd-state): cover merge-back's refusal of an integration ref made a dangling symbolic ref"
```

---

### Task 3: One rename helper, hp_rename, for the publish and restore renames

**Risk tier:** high — changes how record_publish, restore_tomb, the takeover restore and sdd-dir's restore publish durable records and workspaces.

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:663` (new section before `# --- containment ---`)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:267` (record_publish), `:1698` (restore_tomb), `:1750` (restore_removed_copy, takeover arm)
- Modify: `skills/subagent-driven-development/scripts/sdd-dir:333` (the interrupted-removal restore loop)
- Test: `tests/sdd/test-sdd-common.sh` (before its final `echo ""`)
- Modify: the three docs pages' `source-digest:` lines (sdd-internals, subagent-driven-development, using-hyperpowers)

**Interfaces:**
- Consumes: nothing from earlier tasks (Task 1 changes only comments in restore_tomb).
- Produces: `hp_rename <src> <dest> [<prefix>]` in sdd-common.sh. Exit 0 when renamed; 4 when the destination refused it as occupied (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR), printing nothing; 2 on any other error, printing `<prefix>: <code>` on stderr when a non-empty prefix is given (the error's message when it has no code), and nothing otherwise.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-common.sh:663-671` (section rule, header comment, `# <args>` on the definition line).

- [ ] **Step 1: Write the helper's tests**

In `tests/sdd/test-sdd-common.sh`, directly before the final `echo ""`, add:

```bash
# --- one rename(2) ---------------------------------------------------------
# hp_rename answers 0 for a rename, 4 when the destination refuses it as
# occupied, and 2 for any other refusal, which names the caller's prefix and
# the error code; without a prefix it prints nothing.
rn="$TEST_ROOT/rn"; mkdir -p "$rn/full" "$rn/dir" "$rn/ro"; printf 'a\n' > "$rn/src"; : > "$rn/full/x"; printf 'b\n' > "$rn/file"
hp_rename "$rn/src" "$rn/dst" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$rn/dst" 2>/dev/null)" = a ] && [ ! -e "$rn/src" ] && [ ! -s "$TEST_ROOT/rn.err" ]; then pass "hp_rename renames a file and answers 0"; else fail "hp_rename renames a file and answers 0 (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
hp_rename "$rn/dir" "$rn/full" "sdd-test: could not move" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -d "$rn/dir" ] && [ -f "$rn/full/x" ] && [ ! -e "$rn/full/dir" ] && [ ! -s "$TEST_ROOT/rn.err" ]; then pass "hp_rename refuses a directory onto a non-empty directory with 4, nesting nothing and printing nothing"; else fail "hp_rename refuses a directory onto a non-empty directory with 4, nesting nothing and printing nothing (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
hp_rename "$rn/file" "$rn/full" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -f "$rn/file" ] && [ ! -e "$rn/full/file" ]; then pass "hp_rename refuses a file onto a directory with 4"; else fail "hp_rename refuses a file onto a directory with 4 (rc=$rc)"; fi
chmod 555 "$rn/ro"
hp_rename "$rn/file" "$rn/ro/file" "sdd-test: could not move $rn/file" 2>"$TEST_ROOT/rn.err"; rc=$?
hp_rename "$rn/file" "$rn/ro/file" 2>"$TEST_ROOT/rn2.err"; rc2=$?
chmod 755 "$rn/ro"
if [ "$rc" -eq 2 ] && [ "$(cat "$TEST_ROOT/rn.err")" = "sdd-test: could not move $rn/file: EACCES" ] && [ "$rc2" -eq 2 ] && [ ! -s "$TEST_ROOT/rn2.err" ] && [ -f "$rn/file" ]; then pass "hp_rename answers 2 for EACCES, naming the prefix and the code, and prints nothing without a prefix"; else fail "hp_rename answers 2 for EACCES, naming the prefix and the code, and prints nothing without a prefix (rc=$rc rc2=$rc2: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
```

- [ ] **Step 2: Run red**

Run: `bash tests/sdd/test-sdd-common.sh`
Expected: the four new checks FAIL (`hp_rename: command not found`, rc=127); quote one failing line in the report. Every other check passes.

- [ ] **Step 3: Add the helper**

In `skills/subagent-driven-development/scripts/sdd-common.sh`, directly before the line `# --- containment ------------------------------------------------------------`, add:

```bash
# --- one rename(2) ----------------------------------------------------------
# <src> <dest> [<prefix>]: move src to dest with one rename(2), through
# node's renameSync. Where mv moves src inside a directory at dest, rename(2)
# refuses a non-empty directory, a file onto a directory and a directory
# onto a file or a link, so nothing nests; it replaces a file or a link with
# a file, and an empty directory with a directory. 0 when renamed; 4 when
# dest refused it that way (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR), printing
# nothing; 2 on any other error, printing "<prefix>: <code>" on stderr when
# a prefix is given (the error's message when it carries no code).
hp_rename() { # <src> <dest> [<prefix>]
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code))process.exit(4);if(process.argv[3])process.stderr.write(process.argv[3]+": "+(e.code||e.message)+"\n");process.exit(2);}' "$1" "$2" "${3:-}"
}

```

The section rule is 78 columns, as the file's other section rules are (`# --- containment ---...` included), and every other new line is at most 79: check with `awk 'length > 79'` on the new lines.

- [ ] **Step 4: Run green**

Run: `bash tests/sdd/test-sdd-common.sh`
Expected: `STATUS: PASSED`, the four new checks passing.

- [ ] **Step 5: Move the four callers onto hp_rename (ledger lines 51 and 86)**

In sdd-state's record_publish, replace:

```bash
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code))process.exit(4);process.stderr.write("sdd-state: could not publish "+process.argv[2]+": "+e.code+"\n");process.exit(2);}' "$t" "$dest"; rc=$?
```

with:

```bash
  hp_rename "$t" "$dest" "sdd-state: could not publish $dest"; rc=$?
```

In restore_tomb, replace:

```bash
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)?4:2);}' "$tomb" "$dir" 2>/dev/null || rc=$?
```

with:

```bash
  hp_rename "$tomb" "$dir" 2>/dev/null || rc=$?
```

In restore_removed_copy's takeover arm, replace:

```bash
      node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)?4:2);}' "$t" "$WSDIR" 2>/dev/null || rc=$?
```

with:

```bash
      hp_rename "$t" "$WSDIR" 2>/dev/null || rc=$?
```

In `skills/subagent-driven-development/scripts/sdd-dir`, replace:

```bash
    node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(2);}' "$t" "$dir" 2>/dev/null && continue
```

with:

```bash
    hp_rename "$t" "$dir" 2>/dev/null && continue
```

sdd-dir treats any non-zero answer as a failure, as before. The comments above these lines say the rename goes through node's renameSync, which stays true; leave them. Then run `grep -c 'EISDIR","ENOTEMPTY","EEXIST","ENOTDIR' skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-dir skills/subagent-driven-development/scripts/sdd-common.sh`; expected `0`, `0`, `1`.

- [ ] **Step 6: Run the covering suites, one at a time**

Run: `bash tests/sdd/test-sdd-common.sh`, `bash tests/sdd/state/test-board.sh`, `bash tests/sdd/state/test-finish-prune.sh`, `bash tests/sdd/state/test-final.sh`
Expected: each ends `STATUS: PASSED`. test-board.sh holds `a record rename refused with EACCES names the record and the error` and the record-publish-after-check check; test-finish-prune.sh holds the restore_tomb and sdd-dir race checks; test-final.sh holds the takeover restore checks.

- [ ] **Step 7: Refresh the three digests, check, commit**

Run `bash tests/docs/docs-check.sh --digest <page>` for `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md` and `docs/site/skills/using-hyperpowers.md`; write each value into the page's `source-digest:` line; run `bash tests/docs/docs-check.sh` (expected `docs-check: OK`).

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-dir tests/sdd/test-sdd-common.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md docs/site/skills/using-hyperpowers.md
git commit -m "refactor(sdd-state): publish and restore through one rename helper, and name an error that carries no code"
```

---

### Task 4: restore_removed_copy names a remaining copy through one function

**Risk tier:** high — a mechanical message refactor, every line given here, but inside restore_removed_copy, which publishes a workspace under the plan lock.

**Depends on:** Task 3

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1705-1771` (above restore_removed_copy's header, and its three message lines)
- Modify: the two SDD docs pages' `source-digest:` lines

**Interfaces:**
- Consumes: Task 3's restore_removed_copy, whose takeover arm calls `hp_rename "$t" "$WSDIR"`.
- Produces: `copy_remains <copy>`, which prints `sdd-state: a copy from an interrupted removal remains at <copy>; move its files back into $WSDIR or delete it` on stderr. The text is unchanged, so every test that greps it still matches.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:1773-1782` (discard_tomb: a short function with a header comment, between restore_removed_copy and remove_if_unchanged).

- [ ] **Step 1: Add the function (ledger line 97)**

Directly above restore_removed_copy's header comment (the line `# Puts back a copy an interrupted removal left at plans/.removing-<ws>-<pid>`), add:

```bash
# <copy>: name a copy from an interrupted removal that stays beside WSDIR,
# and what a human does with it.
copy_remains() {
  echo "sdd-state: a copy from an interrupted removal remains at $1; move its files back into $WSDIR or delete it" >&2
}
```

- [ ] **Step 2: Use it in the three places**

In restore_removed_copy, replace the two lines that print the message on their own:

```bash
      echo "sdd-state: a copy from an interrupted removal remains at $t; move its files back into $WSDIR or delete it" >&2
```

(the occupancy check, and the rescan loop after `if [ "$restored" -eq 1 ]; then`) with:

```bash
      copy_remains "$t"
```

and in the takeover arm replace:

```bash
        4) echo "sdd-state: a copy from an interrupted removal remains at $t; move its files back into $WSDIR or delete it" >&2; return 3 ;;
```

with:

```bash
        4) copy_remains "$t"; return 3 ;;
```

Then `grep -c 'a copy from an interrupted removal remains at' skills/subagent-driven-development/scripts/sdd-state` must print `1`.

No behaviour changes (the same text goes to the same stream at the same points), so no red run applies.

- [ ] **Step 3: Run the covering suites, one at a time**

Run: `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-finish-prune.sh`
Expected: each ends `STATUS: PASSED`. test-final.sh greps the message in `a takeover that restores the plan beside a leftover copy sorting before it names the copy and is busy` and the killed-finish takeover checks.

- [ ] **Step 4: Refresh the two digests, check, commit**

Run `bash tests/docs/docs-check.sh --digest` for `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`; write each value; run `bash tests/docs/docs-check.sh` (expected `docs-check: OK`).

```bash
git add skills/subagent-driven-development/scripts/sdd-state docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "refactor(sdd-state): print restore_removed_copy's remaining-copy message from one function"
```

---

### Task 5: Pause-marker waits outlast the parallel state runner

**Risk tier:** standard — test-only, seven numbers changed, but across four files, with a controller-run load check.

**Depends on:** none

**Files:**
- Modify: `tests/sdd/state/test-final.sh:106`
- Modify: `tests/sdd/state/test-snapshot-claim.sh:35`, `:39`
- Modify: `tests/sdd/state/test-verify-handoff.sh:134`, `:147`
- Modify: `tests/sdd/state/test-deps-register.sh:429`, `:463`

**Interfaces:**
- Consumes: nothing.
- Produces: nothing.

**Mirror:** `tests/sdd/state/test-final.sh:106` itself.

Each of these lines waits, in 0.1 s polls, for a marker a background process is expected to write: a pause point reached (`.lease-before-close-paused`, `.handoff-paused`, `.register-before-write-paused`) or a lock holder's progress (`rps.held`, `rps.done`). The loop ends as soon as the marker appears, so a larger bound costs nothing when the run is healthy; it only lengthens the wait before a genuinely broken run fails.

Measured on 2026-11-21 at ed593642, each suite run alone from an instrumented copy that logged the loop's poll count (`/Users/johnss51/.cache/hyperpowers/wait-measure/run.sh`, results beside it):

| Line | Marker | Old bound (polls) | Polls alone |
|---|---|---|---|
| test-final.sh:106 | `.lease-before-close-paused` | 200 | 5 |
| test-snapshot-claim.sh:35 | `rps.held` | 100 | 1 |
| test-snapshot-claim.sh:39 | `rps.done` | 100 | 2 |
| test-verify-handoff.sh:134 | `.handoff-paused` | 300 | 56 |
| test-verify-handoff.sh:147 | `.handoff-paused` | 300 | 18 |
| test-deps-register.sh:429 | `.register-before-write-paused` | 100 | 5 |
| test-deps-register.sh:463 | `.register-before-write-paused` | 100 | 12 |

Under the parallel state runner the suites ran 9 to 14 times longer than alone (final 3775 s, verify-handoff 1809 s, deps-register 3100 s, snapshot-claim 463 s, against 291-417 s, 177 s, 224 s and 51 s), and the closing marker took more than 200 polls where it takes 5 alone, a stretch past 40x at that moment. The handoff wait's 56 polls stretched 13x is 728, past its bound of 300. The new bound, 4000 polls (at least 400 s), covers a 71x stretch of the slowest marker (56 polls) and a 13x stretch of each old bound (at most 390 s).

Leave these alone: `tests/sdd/state/test-snapshot-claim.sh:37` (`-lt 20`, a pause the snapshot may reach only after the lock the test holds, whose outcome no check asserts) and `tests/sdd/state/test-final.sh:110` (`-lt 50`, the deliberate 5 s hold of the closing pause while the register tries to run).

- [ ] **Step 1: Raise the seven bounds**

On each line listed under Files, change the bound in `[ "$n" -lt 100 ]`, `[ "$n" -lt 200 ]` or `[ "$n" -lt 300 ]` to `[ "$n" -lt 4000 ]`, and nothing else on the line. The seven lines are:

```bash
n=0; while [ ! -e "$co_fn/.lease-before-close-paused" ] && [ "$n" -lt 200 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$TEST_ROOT/rps.held" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$TEST_ROOT/rps.done" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 300 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 300 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$co_r/.register-before-write-paused" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
n=0; while [ ! -e "$co_f1/.register-before-write-paused" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
```

Then `git diff --stat` must show 7 insertions and 7 deletions across the four files, and `git diff -U0 | grep '^+[^+]' | grep -vc 'lt 4000 \]; do sleep 0.1'` must print `0`.

No red run applies: the failure needs the parallel runner's load at an unlucky moment, which no single suite run reproduces on demand. The measured table above stands in for it.

- [ ] **Step 2: Run the four suites, one at a time**

Run: `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-snapshot-claim.sh`, `bash tests/sdd/state/test-verify-handoff.sh`, `bash tests/sdd/state/test-deps-register.sh`
Expected: each ends `STATUS: PASSED`.

- [ ] **Step 3: Commit**

```bash
git add tests/sdd/state/test-final.sh tests/sdd/state/test-snapshot-claim.sh tests/sdd/state/test-verify-handoff.sh tests/sdd/state/test-deps-register.sh
git commit -m "test(sdd-state): give pause-marker waits room for the parallel state runner's load"
```

- [ ] **Step 4: Run the parallel state runner once (controller)**

This step is the controller's, after the implementer's commit: the run takes about 70 minutes, past any one tool call. Start it as a tracked job, `scripts/tracked-job new PLAN_FILE t5-state-runner --budget-ms 7200000`, run `bash tests/sdd/test-sdd-state.sh` through `scripts/tracked-job run <jobdir> -- ...` in the background, and watch it with `scripts/tracked-job wait <jobdir> --max-ms 570000` until it exits. Expected: exit 0, the runner's last line `STATUS: PASSED`, and the four suites above among its 17 `PASSED` lines. One pass under load is the condition the failure needs, not proof it cannot recur: the closing race passed under the same runner before it failed once. A failure of any check is a Task 5 finding for the fix loop, with the runner's log.
