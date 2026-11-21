# Sweep-Open-Findings Deferred Minors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close the 21 deferred minors of the sweep-open-findings plan (executed 2026-11-09/10, merged at ff3fde2) that are still present on main at 4ca1282d: fix the ones with a small honest fix, and record the rest as known limits in a comment at the code they describe.

**Architecture:** The minors come from that plan's ledger, kept in the receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-09-sweep-open-findings-86774f8e-20261110T222825Z/progress.md`; "ledger line N" below is a line of that file. Its final reviewer left 32 minors open; a triage against 4ca1282d found three fixed since (43, 74, 159), two moot (107, 130), two that describe past reports only (99, 131), and these 21 present:

| Ledger line | Finding | Resolution | Task |
|---|---|---|---|
| 63 | amend_refresh_one's seam blocks are indented 6 spaces; two header comment lines run past 79 columns | re-indent, rewrap | 1 |
| 75 | settle restores a journaled link to a directory as plan.md | known-limit comment | 1 |
| 80 | the refresh's `ln -P` restore lands inside a directory placed at the plan path | known-limit comment | 1 |
| 115 | direct_ref_commit's comment claims one read of the ref on every git version | comment correction | 1 |
| 122 | amend judges the overlap scan on `pref` and swaps onto a re-read `P` | known-limit comment | 1 |
| 141 | register's root_of walk runs under both locks | known-limit comment | 1 |
| 142 | register reads `cur` and `plan_root` before the lock | known-limit comment | 1 |
| 106 | a NUL byte in a ledger makes bash print "ignored null byte" | strip NUL before the snapshot | 2 |
| 108 | a newest `Task N: approved` with no token lets an older full id govern | match the bare line as the newest record | 2 |
| 108 | hp_ledger_records' comment omits merge-back's approval reader | comment correction | 2 |
| 121 | hp_plan_overlaps' comment says every caller passes a commit | comment correction | 2 |
| 90 | record_publish's rename prints nothing on EACCES/EPERM | name the destination and the error code | 3 |
| 114 | a dangling symbolic plan ref reads "does not exist" | name both possibilities | 3 |
| 62 | a worktree gone after the swap gets the settle-the-copy message | print the restore-or-prune advice | 4 |
| 79 | a plan-side rename failure tells the user to remove an aside already removed | name the rename error | 4 |
| 138 | `$(amend_wt_blocker ...)` strips a trailing newline from a worktree path | sentinel character | 4 |
| 67 | six red-run checks fold the seam marker into the pass condition with no `seam=` in the fail text | add `seam=` | 4 |
| 64 | amend_wt_blocker hashes the plan through a link | compare with amend_aside_matches | 5 |
| 182 | restore_tomb publishes with mv and then checks for nesting | one renameSync | 6 |
| 182 | sdd-dir's restore loop is check-then-mv, failures silent | one renameSync, refuse on failure | 6 |
| 54 | a takeover restores a copy beside a skipped leftover copy that sorts first | busy when any copy remains after a restore | 7 |

Ledger line 182 is the final re-run reviewer's recommendation, not a numbered minor; it is the same class as the Codex final gate's high finding that 0254887f (8e3bb38 before the 2026-11-11 history rewrite) fixed for the takeover restore only.

**Tech Stack:** bash, node (already required by sdd-state and sdd-dir's plan form), git, `skills/subagent-driven-development/scripts/{sdd-state,sdd-common.sh,sdd-dir}`, `tests/sdd/state/*.sh`, `tests/sdd/test-sdd-common.sh`, `tests/docs/docs-check.sh`.

## Global Constraints

- Work lands on the integration branch `sweep-deferred-minors`, on top of main at 4ca1282d plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: grep `tests/` for it before you commit.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line, never inside `( ... )`, and print no pass.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`.
- Line numbers below are as of 4ca1282d. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state`, `sdd-common.sh` or `sdd-dir` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`; a commit that changes `sdd-common.sh` also refreshes `docs/site/skills/using-hyperpowers.md`. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change: `bash -n` on every changed script, and `bash tests/shell-lint/test-lint-shell.sh` reports nothing new for the changed files (compare with its output on 4ca1282d if it fails).
- A behaviour test is run red first, against the unfixed script, and the report quotes the failing line. When the red run needs a test seam the fix adds, add the seam alone first, run red, then add the fix.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `skills/subagent-driven-development/scripts/sdd-state`

## Grounding

- Check shape with a seam marker in the fail detail: `tests/sdd/state/test-amend.sh:335-336`.
- Precondition guard: `tests/sdd/state/test-finish-prune.sh:52`.
- Test seam that fires once and marks itself: `skills/subagent-driven-development/scripts/sdd-state:262-264` (`record-publish-after-check`).
- One rename(2) through node with the directory error codes mapped to 4: `skills/subagent-driven-development/scripts/sdd-state:1724-1738` (restore_removed_copy, takeover branch).
- Error message to stderr, then the status line: `skills/subagent-driven-development/scripts/sdd-state:2356-2359`.
- Block comment above a function, full sentences, at most 79 columns: `skills/subagent-driven-development/scripts/sdd-state:1667-1673`.
- Digest refresh in a fix commit: commit 0aa6b57f (two `source-digest:` lines, prose unchanged).
- A plan tracked as a symbolic link in a worktree, with a hand-written plan line: the cut fixture at `git show 210696af:tests/sdd/state/test-amend.sh`, lines 520-531.
- A test that runs only where a tool exists: none in `tests/sdd/state/`; Task 4 adds the first, printing a `[SKIP]` line.

---

### Task 1: Comments, known limits and the amend_refresh_one reflow

**Risk tier:** low — comment and whitespace changes in one script, every new line of text given here; `git diff -w` shows comment lines only; the digest lines are printed by a script.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (register :384-412, direct_ref_commit :2228-2234, cmd_amend loop :2410-2414, amend_settle_asides header :2700-2723, amend_refresh_one :2759-2843)
- Modify: `docs/site/advanced/sdd-internals.md:3`, `docs/site/skills/subagent-driven-development.md:3` (digests)

**Interfaces:**
- Consumes: nothing.
- Produces: no code change; later tasks edit amend_refresh_one at the indentation this task sets.

- [ ] **Step 1: Re-indent the seam blocks in amend_refresh_one (ledger line 63)**

Each `# Test seam:` block in amend_refresh_one moves left so that its first line starts in the column of the code line right after the block; lines inside a block keep their indentation relative to its first line. As of 4ca1282d:
- :2778-2780 (`amend-refresh-new-index-before-read-tree`): 6 spaces to 4, aligned with `git -C "$w" read-tree -m -u "$2" "$3" || ...` at :2781.
- :2792-2812 (`amend-refresh-before-rename`, through its closing `esac`): first line 6 spaces to 2, every line in the block 4 fewer, aligned with the `# One exact rename(2)` comment at :2813.
- :2827-2832 (`amend-refresh-after-aside` and `amend-refresh-after-rename`): 6 spaces to 2, aligned with `why=differs` at :2833.
- :2835-2838 (`amend-refresh-after-check`): 6 spaces to 4, aligned with `if git -C "$w" read-tree -m -u "$2" "$3"; then` at :2839.

Leave :2840-2843 (`amend-refresh-after-read-tree`) at 6 spaces: it is inside two `if` blocks and already aligned.

- [ ] **Step 2: Rewrap the two over-width comment lines (ledger line 63)**

Replace sdd-state:2718-2721:

```bash
# A journaled name that has become a directory (not a link to one, which is
# never followed) is settled through the plan file inside it when there is
# one, and the directory itself is left alone. A crash between the restore's hard link and its removal
# leaves two names for one file; the aside name is then removed.
```

with:

```bash
# A journaled name that has become a directory (not a link to one, which is
# never followed) is settled through the plan file inside it when there is
# one, and the directory itself is left alone. A crash between the
# restore's hard link and its removal leaves two names for one file; the
# aside name is then removed.
```

Replace sdd-state:2767-2770:

```bash
# path meanwhile; when one was, both are named. ln -P links a symbolic link
# itself, so a link comes back with its target byte for byte. A worktree whose index
# already holds the new plan (an earlier refresh that a crash cut short)
# needs no write, and is checked and updated in place.
```

with:

```bash
# path meanwhile; when one was, both are named. ln -P links a symbolic link
# itself, so a link comes back with its target byte for byte. A worktree
# whose index already holds the new plan (an earlier refresh that a crash
# cut short) needs no write, and is checked and updated in place.
```

- [ ] **Step 3: Record the settle link limit (ledger line 75)**

In amend_settle_asides' header, after the paragraph ending `aside name is then removed.` (Step 2) and before `# An empty regular file beside a present plan`, insert:

```bash
# A journaled name that is a symbolic link is linked back as the plan when
# the plan path is empty, whatever it points to, a directory included.
# Reaching that takes a crash and then two outside actions, one replacing
# the aside with a link and one deleting the plan; this accepts it as a
# known limit, and what comes back is the link that stood at the aside.
```

- [ ] **Step 4: Record the restore-into-a-directory limit (ledger line 80)**

In amend_refresh_one's header, after the paragraph ending `needs no write, and is checked and updated in place.` (Step 2) and before `amend_refresh_one() {`, insert:

```bash
# A directory, or a link to one, that another process puts at the plan
# path while the copy is aside receives the copy inside it under the
# aside's random name when the hard link goes back, and no message names
# it; nothing is overwritten. No single portable call links a symbolic
# link itself and refuses a directory at the destination (BSD ln has no
# -T, and node's linkSync follows a link on macOS), so this is a known
# limit.
```

- [ ] **Step 5: Correct direct_ref_commit's comment (ledger line 115)**

Replace sdd-state:2228-2231:

```bash
# <repo> <full refname> -> the commit a direct ref names, from one read of
# the ref, so its symbolic status and its value cannot come from two
# moments. 3 when the ref is symbolic, 1 when it does not exist or names no
# commit (a symbolic ref whose target is missing is not listed at all).
```

with:

```bash
# <repo> <full refname> -> the commit a direct ref names, from one
# for-each-ref call, so its symbolic status and its value come from one git
# process rather than two commands. Older git versions may resolve a
# symbolic ref a second time inside that process to fill %(symref); that
# window lies inside one git process, and this accepts it. 3 when the ref
# is symbolic, 1 when it does not exist or names no commit (a symbolic ref
# whose target is missing is not listed at all).
```

- [ ] **Step 6: Record the pref/P limit in cmd_amend (ledger line 122)**

In cmd_amend's swap loop, the comment above `P=$(direct_ref_commit "$REPO" "refs/heads/$ref"); rc=$?` (:2410-2413) ends `Checked on every attempt, as another writer can make it one between attempts.` Append to that comment block:

```bash
    # The overlap scan above judged the records against pref, and P is read
    # again here: a rewrite of the plan ref to a commit that keeps the plan
    # blob but drops a leftover record's commit, made between the two reads,
    # would let that record's acceptances stand. Only a writer that moves
    # the plan ref outside sdd-state while amend holds the plan lock can do
    # that; this is a known limit.
```

- [ ] **Step 7: Record register's two limits (ledger lines 141 and 142)**

In cmd_register, directly above `plan_root=$(root_of "$REPO")` (:395), insert:

```bash
  # cur above and plan_root here are read from the plan checkout's HEAD
  # before the lock, on purpose: the sdd lock does not hold that checkout
  # still (git switch takes no sdd lock), so reading them under it would
  # close nothing. A checkout switched to an unrelated history while it
  # registers can record a stale plan root; this is a known limit.
```

At the end of the comment block that ends `re-registration; a first registration refuses it below.` (:412), append:

```bash
  # root_of walks the history back to its root commits, here under both
  # locks; in a very large repository without a commit-graph that holds the
  # locks longer, a cost accepted for reading the branch once, under them.
```

- [ ] **Step 8: Check the change is comments and whitespace only**

Run: `bash -n skills/subagent-driven-development/scripts/sdd-state && git diff -w -U0 -- skills/subagent-driven-development/scripts/sdd-state | grep '^[-+][^-+]' | grep -v '^[-+][[:space:]]*#'`
Expected: no output (every changed line, ignoring whitespace, is a comment).

Run: `git diff -U0 -- skills/subagent-driven-development/scripts/sdd-state | grep -v '^+++' | grep '^+[[:space:]]*#' | awk 'length($0) > 80'`
Expected: no output (no comment line this task added or rewrapped runs past 79 columns; the leading `+` is the 80th).

- [ ] **Step 9: Refresh the digests and check**

Run: `bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md` and `bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md`; write each value into the page's `source-digest:` line; run `bash tests/docs/docs-check.sh`.
Expected: `docs-check: OK`.

Run: `bash tests/sdd/state/test-amend.sh` and `bash tests/sdd/state/test-deps-register.sh`
Expected: both end `STATUS: PASSED`.

- [ ] **Step 10: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "docs(sdd-state): record five known limits, correct direct_ref_commit's one-read claim, reindent amend_refresh_one's seams"
```

---

### Task 2: Ledger readers: NUL bytes, a bare approval line, two caller comments

**Risk tier:** high — changes the shared ledger reader every record decision goes through and merge-back's approval reader, whose answer authorizes a merge.

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:215-228` (hp_ledger_records), `:431-436` (hp_plan_overlaps comment)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2946-2960` (merge-back approval reader)
- Test: `tests/sdd/test-sdd-common.sh`, `tests/sdd/state/test-merge-back.sh`
- Modify: the three docs pages' `source-digest:` lines (sdd-internals, subagent-driven-development, using-hyperpowers)

**Interfaces:**
- Consumes: nothing from Task 1.
- Produces: `hp_ledger_records <ledger>` unchanged in signature and output, except that a NUL byte is dropped without a warning; merge-back's `status=not-approved approved=none` now also answers a newest bare `Task N: approved` line.

**Mirror:** `tests/sdd/state/test-merge-back.sh:157-159` (a newer malformed approval line outweighs an older full id).

- [ ] **Step 1: Write the NUL test (ledger line 106)**

In `tests/sdd/test-sdd-common.sh`, directly above the final `echo ""` (before the STATUS lines), add:

```bash
# A NUL byte in the ledger is dropped without a warning, as bash already
# dropped it, and the lines around it are still records.
printf 'Task 1: report DONE a\nTask 2: x\000y\nTask 3: report DONE c\n' > "$TEST_ROOT/nul-ledger"
nul_out=$(hp_ledger_records "$TEST_ROOT/nul-ledger" 2>"$TEST_ROOT/nul.err"); rc=$?
if [ "$rc" -eq 0 ] && [ ! -s "$TEST_ROOT/nul.err" ] && [ "$nul_out" = "$(printf 'Task 1: report DONE a\nTask 2: xy\nTask 3: report DONE c')" ]; then pass "a NUL byte in the ledger is dropped without a warning and its lines stay records"; else fail "a NUL byte in the ledger is dropped without a warning and its lines stay records (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/nul.err"))"; fi
```

- [ ] **Step 2: Write the bare-approval test (ledger line 108)**

In `tests/sdd/state/test-merge-back.sh`, the check `a full-id approval glued to the next ledger append reads as no approval` is followed by `printf 'Task 7: approved %s\n' "$z1" >> "$wsmb2/progress.md"` and then the comment `# Three lost swaps: ...`. Between that printf and the comment, add:

```bash
# A newest approval line with no token, or with a tab where the space goes, is the newest record and names no commit: an older full id does not govern past it.
printf 'Task 7: approved\n' >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a newest approval line with no token reads as no approval"; else fail "a newest approval line with no token reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved\t%s\n' "$z1" >> "$wsmb2/progress.md"
out=$(run_state "$mb_a" merge-back docs/plan2.md 7 --session s3 --commit "$z1" 2>/dev/null); rc=$?
if [ "$rc" -eq 12 ] && [ "$out" = "status=not-approved approved=none" ] && [ "$(git -C "$mb_a" rev-parse feat)" = "$h7" ]; then pass "a newest approval line with a tab before its id reads as no approval"; else fail "a newest approval line with a tab before its id reads as no approval (rc=$rc: $out)"; fi
printf 'Task 7: approved %s\n' "$z1" >> "$wsmb2/progress.md"
```

- [ ] **Step 3: Run both red**

Run: `bash tests/sdd/test-sdd-common.sh`
Expected on bash 4.4 or newer: FAIL `a NUL byte in the ledger is dropped without a warning ...` with `ignored null byte` in the detail. (On bash 3.2 there is no warning and the check passes; say so in the report.)

Run: `bash tests/sdd/state/test-merge-back.sh`
Expected: FAIL `a newest approval line with no token reads as no approval` (rc=0, a merge). Later checks in this file may fail as a consequence of that merge in this red run only; list them in the report.

- [ ] **Step 4: Fix hp_ledger_records and its comment (ledger lines 106 and 108)**

In sdd-common.sh replace the comment lines:

```bash
# one. Every reader of a ledger line goes through here: sdd-state's
# completion readers and tracked-job's once-key check. 2 when unreadable.
```

with:

```bash
# one. Every reader of a ledger line goes through here: sdd-state's
# completion readers, merge-back's approval reader, the writers'
# idempotence checks (ledger_has) and verify, all through ledger_records,
# and tracked-job's once-key check. 2 when unreadable. A NUL byte is
# dropped before the snapshot, as the substitution would drop it anyway,
# so bash prints no warning for it.
```

and replace:

```bash
  snap=$(cat -- "$1" && printf x) || return 2
```

with:

```bash
  snap=$(LC_ALL=C tr -d '\000' < "$1" && printf x) || return 2
```

- [ ] **Step 5: Fix merge-back's approval reader (ledger line 108)**

In sdd-state's merge-back, replace:

```bash
  approved=$(printf '%s\n' "$recs" | grep "^Task $n: approved " | tail -n 1 | grep -E "^Task $n: approved [0-9a-f]{${#sha}}([[:space:]]|\$)" | cut -d' ' -f4 | cut -c1-"${#sha}")
```

with:

```bash
  approved=$(printf '%s\n' "$recs" | grep -E "^Task $n: approved([[:space:]]|\$)" | tail -n 1 | grep -E "^Task $n: approved [0-9a-f]{${#sha}}([[:space:]]|\$)" | cut -d' ' -f4 | cut -c1-"${#sha}")
```

and in the comment above it, replace `glued to that text, and such a line is no approval. A note after a space` with `glued to that text, and such a line is no approval. A newest line with no token, or with a tab where the space goes, is a record too, and is no approval. A note after a space`; rewrap that paragraph to at most 79 columns.

- [ ] **Step 6: Correct hp_plan_overlaps' comment (ledger line 121)**

In sdd-common.sh replace:

```bash
# "accept=" lines in amendment records whose commit is an ancestor of the
# given revision, the plan ref's commit as the caller read it (a record a
# failed attempt left behind must not hide a conflict). The revision is never
# a ref name read again here: a ref switched to symbolic and back during the
# scan would count a record the plan ref does not carry. Exit 1 when any line
# was printed.
```

with:

```bash
# "accept=" lines in amendment records whose commit is an ancestor of the
# given revision (a record a failed attempt left behind must not hide a
# conflict). amend passes the plan ref's commit as it read it, so a ref
# switched to symbolic and back during the scan cannot count a record the
# plan ref does not carry; deps --check, which only reports, passes the ref
# name, resolved again for each record. Exit 1 when any line was printed.
```

- [ ] **Step 7: Run green**

Run: `bash tests/sdd/test-sdd-common.sh`, `bash tests/sdd/state/test-merge-back.sh`, `bash tests/sdd/state/test-amend.sh`, `bash tests/sdd/test-tracked-job.sh`
Expected: each ends `STATUS: PASSED` (tracked-job prints `STATUS: PASSED (0 skipped)` outside the sandbox).

- [ ] **Step 8: Refresh the three digests, check, commit**

Refresh `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md` and `docs/site/skills/using-hyperpowers.md` as in Global Constraints; `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-state tests/sdd/test-sdd-common.sh tests/sdd/state/test-merge-back.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md docs/site/skills/using-hyperpowers.md
git commit -m "fix(sdd-state): read a bare newest approval line as no approval, drop ledger NUL bytes without a warning, name every ledger reader"
```

---

### Task 3: Messages for a failed record rename and a dangling symbolic ref

**Risk tier:** high — touches record_publish, the writer of every waiting and activity record (message only; exit codes unchanged).

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:240-270` (record_publish), `:2359` (amend's pre-loop ref check), `:3019` (merge-back's integration ref check)
- Test: `tests/sdd/state/test-board.sh`, `tests/sdd/state/test-amend.sh`
- Modify: the two SDD docs pages' digests

**Interfaces:**
- Consumes: nothing.
- Produces: record_publish prints `sdd-state: could not publish <dest>: <code>` on stderr for a rename that fails with a code other than EISDIR, ENOTEMPTY, EEXIST or ENOTDIR; return values unchanged.

**Mirror:** `tests/sdd/state/test-board.sh:102-106` (the record_publish directory-race check).

- [ ] **Step 1: Write the EACCES test (ledger line 90)**

In `tests/sdd/state/test-board.sh`, directly after `rm -rf "$wsbd/waiting/srec" "$wsbd/activity/srec"`, add:

```bash
# A record rename refused for a reason other than a directory, here EACCES on a read-only waiting directory, names the record and the error code, where it printed only status=error.
mkdir -p "$wsbd/waiting"; chmod 555 "$wsbd/waiting"
out=$(run_state "$bd_a" wait docs/plan.md --session sacc --kind question --note acc 2>"$TEST_ROOT/bd.acc.err"); rc=$?
chmod 755 "$wsbd/waiting"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ ! -e "$wsbd/waiting/sacc" ] && grep -q "could not publish .*waiting/sacc: EACCES" "$TEST_ROOT/bd.acc.err"; then pass "a record rename refused with EACCES names the record and the error"; else fail "a record rename refused with EACCES names the record and the error (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/bd.acc.err"))"; fi
rm -rf "$wsbd/activity/sacc"
```

- [ ] **Step 2: Write the dangling-ref test (ledger line 114)**

In `tests/sdd/state/test-amend.sh`, directly after `git -C "$aw" update-ref -d refs/heads/aw-other` (which follows the check `a plan ref made symbolic after amend's check is overwritten as itself, ...`), add:

```bash
# A plan ref that is a symbolic ref to a missing branch is not listed by for-each-ref, so amend cannot tell it from a missing ref: the refusal names both.
hd_aw=$(git -C "$aw" rev-parse feat); bd_aw=$(git -C "$aw" rev-parse feat:docs/plan.md); git -C "$aw" symbolic-ref refs/heads/feat refs/heads/aw-nowhere
out=$(cd "$aw" && bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/aw.sym2" --base "$bd_aw" --message dangling 2>"$TEST_ROOT/aw.err"); rc=$?
git -C "$aw" update-ref --no-deref refs/heads/feat "$hd_aw"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the plan ref feat does not exist, or is a symbolic ref whose target is missing" "$TEST_ROOT/aw.err"; then pass "a plan ref that is a symbolic ref to a missing branch is refused naming both possibilities"; else fail "a plan ref that is a symbolic ref to a missing branch is refused naming both possibilities (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
```

- [ ] **Step 3: Run both red**

Run: `bash tests/sdd/state/test-board.sh` — Expected: FAIL `a record rename refused with EACCES names the record and the error` (rc=2, status=error, nothing on stderr about EACCES).
Run: `bash tests/sdd/state/test-amend.sh` — Expected: FAIL `a plan ref that is a symbolic ref to a missing branch is refused naming both possibilities` (stderr `the plan ref feat does not exist`).

If either red run fails for a different reason (for example `wait` refusing before it reaches record_publish), stop and report BLOCKED with the output.

- [ ] **Step 4: Name the error in record_publish (ledger line 90)**

Replace record_publish's node line:

```bash
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)?4:2);}' "$t" "$dest"; rc=$?
```

with:

```bash
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code))process.exit(4);process.stderr.write("sdd-state: could not publish "+process.argv[2]+": "+e.code+"\n");process.exit(2);}' "$t" "$dest"; rc=$?
```

In the comment above record_publish, after `the check stays for its message.`, add the sentence `A rename refused for any other reason (EACCES, EPERM) names the record and the error code, as mv -f named its reason.` and rewrap to at most 79 columns.

- [ ] **Step 5: Name both possibilities for a missing ref (ledger line 114)**

In cmd_amend replace:

```bash
    *) hp_unlock; echo "sdd-state: the plan ref $ref does not exist" >&2; echo "status=error"; return 2 ;;
```

with:

```bash
    *) hp_unlock; echo "sdd-state: the plan ref $ref does not exist, or is a symbolic ref whose target is missing" >&2; echo "status=error"; return 2 ;;
```

In merge-back replace:

```bash
      *) hp_unlock; echo "sdd-state: the integration branch $integ does not exist in $code" >&2; echo "status=error"; return 2 ;;
```

with:

```bash
      *) hp_unlock; echo "sdd-state: the integration branch $integ does not exist in $code, or is a symbolic ref whose target is missing" >&2; echo "status=error"; return 2 ;;
```

Each new message starts with the old one, so an existing test that greps the old text still matches.

- [ ] **Step 6: Run green**

Run: `bash tests/sdd/state/test-board.sh`, `bash tests/sdd/state/test-amend.sh`, `bash tests/sdd/state/test-merge-back.sh`
Expected: each ends `STATUS: PASSED`.

- [ ] **Step 7: Refresh the two digests, check, commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-board.sh tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): name the error of a refused record rename, and say a missing ref may be a dangling symbolic ref"
```

---

### Task 4: amend's refresh messages, the blocker's trailing newline, and seam markers in fail text

**Risk tier:** standard — error text and output encoding in amend; no lock, rename, record or refusal decision changes (the rename's node call only reports its error code).

**Depends on:** Task 3

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (amend_wt_blocker :2572-2600, the `wb=` caller :2442-2443, amend_refresh_differs :2607-2611, amend_refresh_one's rename branch :2813-2826 and its before-rename seam, amend_refresh :2862-2878)
- Test: `tests/sdd/state/test-amend.sh`
- Modify: the two SDD docs pages' digests

**Interfaces:**
- Consumes: Task 1's indentation of amend_refresh_one.
- Produces: `amend_wt_gone <worktree> <gone code 1|2>` (prints the missing-directory advice on stderr); amend_wt_blocker now prints the blocking path followed by one `x`, and its only caller strips it.

**Mirror:** `tests/sdd/state/test-amend.sh:274-279` (the missing-directory check before the swap).

- [ ] **Step 1: Add seam= to six fail messages (ledger line 67)**

In `tests/sdd/state/test-amend.sh`, these checks put `[ -f "$seam_aw" ]` in their pass condition but print no seam state when they fail (4ca1282d lines 271, 286, 292, 304, 311, 327):
- `a worktree that checks the plan ref out after the scan, before a lost swap, refuses the amendment by name`
- `a plan file deleted during the refresh stays deleted, the record kept`
- `a file created at the plan path during the refresh is left alone, the copy kept aside and both named`
- `a crash after the rename aside leaves the plan path empty, the copy aside and journaled`
- `a crash after git wrote the new plan leaves the old copy aside and journaled`
- `a write to the copy aside after its check keeps the copy, names it and keeps the record`

In each one's `fail "... (` detail, insert `seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) ` right after the opening parenthesis, so `(rc=$rc: ...` becomes `(seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: ...`, as the check at :336 already does. Change nothing else on those lines.

- [ ] **Step 2: Write the gone-after-swap test (ledger line 62)**

In `tests/sdd/state/test-amend.sh`, directly after `rm -rf "$TEST_ROOT/aw-gone.away"` (which follows the check `a worktree on the plan ref whose directory is missing refuses the amendment by name, the ref unmoved`), add:

```bash
# A worktree whose directory goes missing after the swap is named with the restore-or-prune advice when the same amend runs again, the record kept.
git -C "$aw" worktree add -q "$TEST_ROOT/aw-gw" feat >/dev/null 2>&1
aw_amend gw HYPERPOWERS_TEST_CRASH_AT=amend-after-swap
n_gw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.gw")
[ "$rc" -eq 99 ] && [ -f "$wsaw/amends/$n_gw" ] || fail "precondition: the amend stopped after its swap with its record kept (rc=$rc)"
mv "$TEST_ROOT/aw-gw" "$TEST_ROOT/aw-gw.away"
aw_retry gw
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "the worktree $TEST_ROOT/aw-gw has the plan ref feat checked out but its directory is missing; restore it or run git worktree prune, then run the same amend again" "$TEST_ROOT/aw.err" && ! grep -qF "settle that copy" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_gw" ]; then pass "a worktree missing after the swap is named with the restore-or-prune advice, the record kept"; else fail "a worktree missing after the swap is named with the restore-or-prune advice, the record kept (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
git -C "$aw" worktree prune; rm -rf "$TEST_ROOT/aw-gw.away"
aw_retry gw
[ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] || fail "precondition: the retry after the prune finished the amendment (rc=$rc: $out)"
```

- [ ] **Step 3: Write the trailing-newline test (ledger line 138)**

At the end of `tests/sdd/state/test-amend.sh`, directly after the existing `en_case "$TEST_ROOT/enc"$'\n'"wt" ...` line and before `state_suite_status`, add:

```bash
en_case "$TEST_ROOT/encwt"$'\n' "$TEST_ROOT/encwt%0A" "a worktree path ending in a newline keeps the newline, printed as %0A"
```

- [ ] **Step 4: Add the uchg seam option and write its test (ledger line 79)**

In amend_refresh_one's `amend-refresh-before-rename` seam, add the case `uchg) chflags uchg "$w/$rel" ;;` after the `chmod)` case, and in the seam's comment add `sets the plan's user-immutable flag with BSD chflags (uchg), ` after `flips its executable bit, `; rewrap that comment to at most 79 columns. This is a seam-only change and goes in before the red run.

In `tests/sdd/state/test-amend.sh`, directly after `aw_retry dirrace` (which follows the check `an aside name turned into a directory is refused, the plan left in place and the directory untouched`), add:

```bash
# A rename refused because of the plan itself (the user-immutable flag makes rename(2) fail with EPERM) leaves no aside behind, so the message names the error instead of an aside to remove.
if command -v chflags >/dev/null 2>&1; then
  aw_amend uchg HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:uchg
  chflags nouchg "$awt/docs/plan.md" 2>/dev/null
  n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.uchg")
  if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && grep -qF "renaming $awt/docs/plan.md failed (EPERM); the plan was left in place" "$TEST_ROOT/aw.err" && ! grep -qF "remove or rename" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a plan the refresh cannot rename is named with the rename's error, not an aside to remove"; else fail "a plan the refresh cannot rename is named with the rename's error, not an aside to remove (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
  aw_retry uchg
else
  echo "  [SKIP] a plan the refresh cannot rename is named with the rename's error, not an aside to remove: chflags is not available"
fi
```

- [ ] **Step 5: Run red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: exactly three FAILs: `a worktree missing after the swap is named with the restore-or-prune advice, the record kept` (stderr has `settle that copy`), `a worktree path ending in a newline keeps the newline, printed as %0A` (worktree field without `%0A`), and on macOS `a plan the refresh cannot rename is named with the rename's error, not an aside to remove` (stderr has `remove or rename`). The six Step 1 checks pass.

- [ ] **Step 6: One helper for the missing-directory advice (ledger line 62)**

Directly above the comment `# <base blob> <old commit> <new commit> -> the first worktree on the plan ref`, add:

```bash
# <worktree> <gone code>: the advice for a worktree on the plan ref whose
# directory is missing (1) or missing and locked (2). The scan before the
# swap and the refresh after it both print it, so the same amend run again
# meets the same advice wherever it stops.
amend_wt_gone() {
  case "$2" in
    1) echo "sdd-state: the worktree $1 has the plan ref $ref checked out but its directory is missing; restore it or run git worktree prune, then run the same amend again" >&2 ;;
    *) echo "sdd-state: the worktree $1 has the plan ref $ref checked out but its directory is missing and the worktree is locked; restore it, or run git worktree unlock $1 and then git worktree prune, then run the same amend again" >&2 ;;
  esac
}
```

In amend_wt_blocker replace the two-branch `case "${AMEND_WT_GONE[$i]}" in 1) ... 2) ... esac` with:

```bash
    case "${AMEND_WT_GONE[$i]}" in
      1|2) amend_wt_gone "$w" "${AMEND_WT_GONE[$i]}"; printf '%sx' "$w"; return 0 ;;
    esac
```

In amend_refresh replace:

```bash
    if [ "${AMEND_WT_GONE[$i]}" != 0 ]; then amend_refresh_differs "$w"; return 1; fi
```

with:

```bash
    if [ "${AMEND_WT_GONE[$i]}" != 0 ]; then amend_wt_gone "$w" "${AMEND_WT_GONE[$i]}"; return 1; fi
```

Replace amend_refresh_differs' comment `# <worktree>: the refresh error for a copy that is missing or differs from` / `# its index entry, and for a worktree whose directory is gone.` with `# <worktree>: the refresh error for a copy that is missing or differs from` / `# its index entry.` In amend_refresh's header comment, change `so is one whose directory has gone since the scan, and the record stays` to `so is one whose directory has gone since the scan, named with amend_wt_gone's advice, and the record stays`, rewrapped to at most 79 columns.

- [ ] **Step 7: Keep a trailing newline in the blocker's path (ledger line 138)**

In amend_wt_blocker, change the two remaining `printf '%s\n' "$w"` (the index-mismatch line and the dry-run line) to `printf '%sx' "$w"`. In its header comment, change `-> the first worktree on the plan ref` / `# that the refresh after the swap could not bring over, or nothing.` so that it reads `-> the first worktree on the plan ref that the refresh after the swap could not bring over, followed by an x so that the caller's $(...) keeps a newline the path ends in, or nothing.`, rewrapped to at most 79 columns.

In cmd_amend, directly after the line `wb=$(amend_wt_blocker "$base" "$P" "$commit") || { ... }`, add:

```bash
    wb=${wb%x}
```

- [ ] **Step 8: Name a plan-side rename error (ledger line 79)**

In amend_refresh_one replace:

```bash
  if ! node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(2);}' "$p" "$aside" 2>/dev/null; then
```

with:

```bash
  if ! rerr=$(node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.stdout.write(String(e.code));process.exit(2);}' "$p" "$aside" 2>/dev/null); then
```

add `rerr` to the function's `local` line, and replace the block:

```bash
    if [ -e "$p" ] || [ -L "$p" ]; then
      echo "sdd-state: the plan ref $ref carries the amendment, but the worktree $w could not be refreshed to it: the plan could not be moved to its reserved name $aside; the plan was left in place; remove or rename $aside, then run the same amend again" >&2
      return 1
    fi
```

with:

```bash
    # With the plan in place, something left at the aside name is what
    # refused the rename; with nothing left there, the plan itself did (a
    # flag or a permission on it), and the error is what the user needs.
    if [ -e "$p" ] || [ -L "$p" ]; then
      if [ -e "$aside" ] || [ -L "$aside" ]; then
        echo "sdd-state: the plan ref $ref carries the amendment, but the worktree $w could not be refreshed to it: the plan could not be moved to its reserved name $aside; the plan was left in place; remove or rename $aside, then run the same amend again" >&2
      else
        echo "sdd-state: the plan ref $ref carries the amendment, but the worktree $w could not be refreshed to it: renaming $p failed (${rerr:-unknown error}); the plan was left in place; settle what kept it from moving, then run the same amend again" >&2
      fi
      return 1
    fi
```

- [ ] **Step 9: Run green**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `STATUS: PASSED`, with the uchg check passing on macOS.

- [ ] **Step 10: Refresh the two digests, check, commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): give a worktree missing after amend's swap the prune advice, name a plan-side rename error, keep a blocker path's trailing newline"
```

---

### Task 5: amend_wt_blocker compares a linked plan by its link text

**Risk tier:** high — changes a condition of amend's pre-swap refusal, which decides whether a worktree blocks the plan ref's move.

**Depends on:** Task 4

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (amend_wt_blocker's second loop, :2595-2599 as of 4ca1282d)
- Test: `tests/sdd/state/test-amend.sh`
- Modify: the two SDD docs pages' digests

**Interfaces:**
- Consumes: `amend_aside_matches <worktree> <path> <"mode blob">` (existing, sdd-state:2626) and `amend_wt_index <worktree>` (existing; prints `"<mode> <blob>"`).
- Produces: nothing new.

**Mirror:** the cut fixture `git show 210696af:tests/sdd/state/test-amend.sh` lines 520-531.

- [ ] **Step 1: Write the linked-plan test (ledger line 64)**

In `tests/sdd/state/test-amend.sh`, directly above the comment `# Path fields escape control characters: ...`, add:

```bash
# A worktree whose plan is tracked as a symbolic link is compared by its link text before the swap, as the refresh compares it, so a link whose target holds other text does not block the amendment. hp_plan_dir refuses a linked plan path, so the plan line is written by hand and the caller stays on main, where the plan is a regular file.
al="$TEST_ROOT/al"; make_repo "$al"
mkdir -p "$al/docs"; : > "$al/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$al/docs/plan.md"; git -C "$al" add docs; git -C "$al" commit -qm plan
git -C "$al" switch -q -c feat; rm "$al/docs/plan.md"; ln -s plan-target "$al/docs/plan.md"; printf 'other target text\n' > "$al/docs/plan-target"; git -C "$al" add docs; git -C "$al" commit -qm "plan as a link"; git -C "$al" switch -q main
wsal=$(run_sdd_dir "$al" docs/plan.md 2>/dev/null); r7_al=$(git -C "$al" rev-list --max-parents=0 HEAD | cut -c1-7)
printf '# SDD ledger — plan: docs/plan.md\nplan: integration feat code-root %s plan-ref feat plan-root %s spec docs/spec.md\n' "$r7_al" "$r7_al" > "$wsal/progress.md"
git -C "$al" worktree add -q "$TEST_ROOT/al-wt" feat >/dev/null 2>&1
b_al=$(git -C "$al" rev-parse feat:docs/plan.md)
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A2\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$TEST_ROOT/al.cand"
out=$(cd "$al" && bash "$SDD_STATE" amend docs/plan.md --from "$TEST_ROOT/al.cand" --base "$b_al" --message link 2>"$TEST_ROOT/al.err"); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && [ -L "$TEST_ROOT/al-wt/docs/plan.md" ] && [ "$(git -C "$al" rev-parse feat:docs/plan.md)" = "$(git -C "$al" hash-object "$TEST_ROOT/al.cand")" ] && [ -z "$(git -C "$TEST_ROOT/al-wt" status --porcelain)" ] && [ "$(cat "$TEST_ROOT/al-wt/docs/plan-target")" = "other target text" ]; then pass "a worktree whose plan is a link is compared by its link text before the swap and refreshed"; else fail "a worktree whose plan is a link is compared by its link text before the swap and refreshed (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/al.err"))"; fi
git -C "$al" worktree remove --force "$TEST_ROOT/al-wt" >/dev/null 2>&1
```

- [ ] **Step 2: Run red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: FAIL `a worktree whose plan is a link is compared by its link text before the swap and refreshed` with `rc=13: status=checked-out worktree=.../al-wt`. Any other answer (for example a refusal of the hand-written plan line) means the fixture does not reach the blocker: stop and report BLOCKED with the output.

- [ ] **Step 3: Compare with amend_aside_matches**

In amend_wt_blocker's second loop replace:

```bash
    if [ -z "$e" ] || [ "${e#* }" != "$1" ] || [ "$(git -C "$w" hash-object -- "$rel" 2>/dev/null)" != "$1" ]; then printf '%sx' "$w"; return 0; fi
```

with:

```bash
    if [ -z "$e" ] || [ "${e#* }" != "$1" ] || ! amend_aside_matches "$w" "$w/$rel" "$e"; then printf '%sx' "$w"; return 0; fi
```

In amend_wt_blocker's header comment, after `Its index entry and file for the plan must be the base,`, add `the file compared as the refresh compares it (amend_aside_matches: a symbolic link by its link text, never through what it points to, and a regular file with its executable bit, which amend_wt_plan_clean would refuse a step later anyway),` and rewrap to at most 79 columns.

- [ ] **Step 4: Run green**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 5: Refresh the two digests, check, commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): compare a worktree's plan before amend's swap as the refresh does, a link by its text"
```

---

### Task 6: restore_tomb and sdd-dir put a copy back with one rename

**Risk tier:** high — every removal and restore path of a workspace, under the plan lock (finish, remove_verified, prune, sync's restore_tombs, apply recovery, sdd-dir).

**Depends on:** Task 5

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1667-1689` (restore_tomb)
- Modify: `skills/subagent-driven-development/scripts/sdd-dir:319-325` (the restore loop)
- Test: `tests/sdd/state/test-finish-prune.sh`
- Modify: the two SDD docs pages' digests

**Interfaces:**
- Consumes: nothing.
- Produces: `restore_tomb <dir> <tomb>` keeps its signature and return values (0 restored, 1 not restored and the copy left at the tomb, named); it never nests the copy and never moves anything back out. sdd-dir exits 2, naming the copy, when the rename that restores a copy fails.

**Mirror:** sdd-state:1724-1738 (restore_removed_copy's takeover publish).

- [ ] **Step 1: Add the two seams alone**

In restore_tomb, directly before `mv "$tomb" "$dir" || return 1`, add:

```bash
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=restore-tomb-before-rename:<relpath>
  # recreates the path with that file between the check and the rename, once.
  case "${HYPERPOWERS_TEST_WRITER_AT:-}" in restore-tomb-before-rename:*) mkdir -p "$dir"; printf 'written before restore\n' > "$dir/${HYPERPOWERS_TEST_WRITER_AT#*:}"; HYPERPOWERS_TEST_WRITER_AT="" ;; esac
```

In sdd-dir's restore loop, directly before `mv "$t" "$dir" 2>/dev/null || true`, add:

```bash
    # Test seam: HYPERPOWERS_TEST_WRITER_AT=sdd-dir-before-restore:<relpath>
    # recreates the workspace with that file between the check and the
    # rename, once.
    case "${HYPERPOWERS_TEST_WRITER_AT:-}" in sdd-dir-before-restore:*) mkdir -p "$dir"; printf 'written before restore\n' > "$dir/${HYPERPOWERS_TEST_WRITER_AT#*:}"; HYPERPOWERS_TEST_WRITER_AT="" ;; esac
```

- [ ] **Step 2: Write the two tests**

In `tests/sdd/state/test-finish-prune.sh`, the check `sdd-dir brings back a copy left by an interrupted removal instead of creating an empty workspace` is followed by the line `run_state "$f1" claim docs/plan.md final --session s-f >/dev/null; run_state "$f1" finish docs/plan.md --session s-f >/dev/null`. Directly after that line, add:

```bash
# A workspace recreated between sdd-dir's check and its restore: one rename(2) refuses the occupied path, so the copy stays where the removal left it, named, and sdd-dir prints no workspace.
wsf13=$(run_sdd_dir "$f1" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\nkept at its tomb\n' > "$wsf13/progress.md"
tomb13="$(dirname "$wsf13")/.removing-$(basename "$wsf13")-464646"; mv "$wsf13" "$tomb13"
out=$(cd "$f1" && HYPERPOWERS_TEST_WRITER_AT="sdd-dir-before-restore:task-4-report.md" bash "$SDD_DIR" docs/plan.md 2>"$TEST_ROOT/wsf13.err"); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(sed -n 2p "$tomb13/progress.md" 2>/dev/null)" = "kept at its tomb" ] && [ "$(cat "$wsf13/task-4-report.md" 2>/dev/null)" = "written before restore" ] && [ ! -e "$wsf13/progress.md" ] && ! ls -d "$wsf13"/.removing-* >/dev/null 2>&1 && grep -qF "a copy from an interrupted removal remains at $tomb13" "$TEST_ROOT/wsf13.err"; then pass "a workspace recreated before sdd-dir's restore keeps the copy at its tomb, named, and sdd-dir prints no workspace"; else fail "a workspace recreated before sdd-dir's restore keeps the copy at its tomb, named, and sdd-dir prints no workspace (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/wsf13.err"))"; fi
rm -rf "$wsf13"; [ ! -d "$tomb13" ] || mv "$tomb13" "$wsf13"
run_state "$f1" claim docs/plan.md final --session s-f >/dev/null; run_state "$f1" finish docs/plan.md --session s-f >/dev/null
# A workspace recreated between finish's restore check and its rename: one rename(2) refuses the occupied path, so the killed finish's copy stays at its tomb, named, finish is an error, and nothing nests or is moved back out.
wsf14=$(run_sdd_dir "$f1" docs/plan.md); printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsf14/progress.md"; run_state "$f1" claim docs/plan.md final --session s-f >/dev/null
tomb14="$(dirname "$wsf14")/.removing-$(basename "$wsf14")-474747"; mv "$wsf14" "$tomb14"
out=$(cd "$f1" && HYPERPOWERS_TEST_WRITER_AT="restore-tomb-before-rename:task-5-report.md" bash "$SDD_STATE" finish docs/plan.md --session s-f 2>"$TEST_ROOT/wsf14.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(sed -n 2p "$tomb14/progress.md" 2>/dev/null)" = "Task 1: complete (commits 1111111..2222222, review clean)" ] && [ "$(cat "$wsf14/task-5-report.md" 2>/dev/null)" = "written before restore" ] && [ ! -e "$wsf14/progress.md" ] && ! ls -d "$wsf14"/.removing-* >/dev/null 2>&1 && ! ls -d "$wsf14".reappeared-* >/dev/null 2>&1 && grep -qF "the removed copy is at $tomb14" "$TEST_ROOT/wsf14.err"; then pass "a workspace recreated between finish's restore check and its rename keeps the copy at its tomb, named, and nothing nests"; else fail "a workspace recreated between finish's restore check and its rename keeps the copy at its tomb, named, and nothing nests (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/wsf14.err"))"; fi
rm -rf "$wsf14" "$wsf14".reappeared-*; [ ! -d "$tomb14" ] || mv "$tomb14" "$wsf14"
out=$(run_state "$f1" finish docs/plan.md --session s-f); rc=$?
[ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$wsf14" ] || fail "precondition: the finish after the refused restore cleared the workspace (rc=$rc: $out)"
```

- [ ] **Step 3: Run red (seams only)**

Run: `bash tests/sdd/state/test-finish-prune.sh`
Expected: exactly two FAILs, the two new checks. The sdd-dir one shows rc=0 and a workspace path (the copy nested inside the recreated directory); the finish one shows rc=0 `status=finished` (the old restore nested the copy, lifted it back out and moved the recreated directory to a `.reappeared-` name). The trailing precondition may also fail in this red run; list it.

- [ ] **Step 4: Publish with one rename in restore_tomb**

Replace restore_tomb's header comment and body from `# <dir> <tomb>: put a renamed-aside copy back.` through its closing `}` with:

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
restore_tomb() {
  local dir=$1 tomb=$2 aside="$1.reappeared-$$" rc=0
  if [ -e "$dir" ] || [ -L "$dir" ]; then
    mv "$dir" "$aside" 2>/dev/null && echo "sdd-state: $dir was recreated during its removal; the new files are at $aside" >&2
  fi
  # Still occupied: the copy stays at its tomb rather than nesting.
  if [ -e "$dir" ] || [ -L "$dir" ]; then echo "sdd-state: $dir is occupied; the removed copy is at $tomb" >&2; return 1; fi
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=restore-tomb-before-rename:<relpath>
  # recreates the path with that file between the check and the rename, once.
  case "${HYPERPOWERS_TEST_WRITER_AT:-}" in restore-tomb-before-rename:*) mkdir -p "$dir"; printf 'written before restore\n' > "$dir/${HYPERPOWERS_TEST_WRITER_AT#*:}"; HYPERPOWERS_TEST_WRITER_AT="" ;; esac
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)?4:2);}' "$tomb" "$dir" 2>/dev/null || rc=$?
  case $rc in
    0) return 0 ;;
    4) echo "sdd-state: $dir was recreated during its removal; the removed copy is at $tomb" >&2; return 1 ;;
    *) echo "sdd-state: the removed copy could not be put back at $dir; the removed copy is at $tomb" >&2; return 1 ;;
  esac
}
```

- [ ] **Step 5: Publish with one rename in sdd-dir**

Replace sdd-dir's restore block, from the comment `# A removal interrupted after its rename-aside left the dossier at` through the loop's `done`, with:

```bash
  # A removal interrupted after its rename-aside left the dossier at
  # plans/.removing-<ws>-<pid>; it comes back before an empty workspace
  # could take its place. One rename(2), through node's renameSync as
  # sdd-state's restores publish, refuses a non-empty directory, a file or
  # a link that took the path after the check, where mv moved the copy
  # inside it; the copy then stays where the removal left it, named, and no
  # workspace is printed. An empty directory there is replaced, which loses
  # nothing.
  for t in "$root/plans/.removing-$ws-"*; do
    [ -d "$t" ] && [ ! -d "$dir" ] || continue
    # Test seam: HYPERPOWERS_TEST_WRITER_AT=sdd-dir-before-restore:<relpath>
    # recreates the workspace with that file between the check and the
    # rename, once.
    case "${HYPERPOWERS_TEST_WRITER_AT:-}" in sdd-dir-before-restore:*) mkdir -p "$dir"; printf 'written before restore\n' > "$dir/${HYPERPOWERS_TEST_WRITER_AT#*:}"; HYPERPOWERS_TEST_WRITER_AT="" ;; esac
    node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(2);}' "$t" "$dir" 2>/dev/null && continue
    hp_unlock
    echo "sdd-dir: a copy from an interrupted removal remains at $t and could not be put back at $dir; move its files back into $dir or delete the copy" >&2
    exit 2
  done
```

- [ ] **Step 6: Run green and the neighbouring suites**

Run: `bash tests/sdd/state/test-finish-prune.sh`, `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-apply-recovery.sh`, `bash tests/sdd/state/test-sync.sh`, `bash tests/sdd/state/test-deps-register.sh`, `bash tests/sdd/test-sdd-state-finish-receipt.sh`, `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: each ends `STATUS: PASSED`. In particular the existing checks `a workspace recreated after the rename-aside is moved beside the restored copy and finish is busy` and `under the plain backend a changed copy restored over a recreated workspace is not nested either` still pass: their recreated directory is moved aside before the rename, as before.

- [ ] **Step 7: Re-read the docs pages, refresh the two digests, check, commit**

In `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`, read every passage about an interrupted removal, `.removing-`, or restoring a copy; fix any sentence that says a nested copy is lifted out or that sdd-dir always creates the workspace. Then refresh both digests and run `bash tests/docs/docs-check.sh`.

```bash
git add skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-dir tests/sdd/state/test-finish-prune.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): put a removed copy back with one rename in restore_tomb and sdd-dir, never nesting it"
```

---

### Task 7: a takeover restore answers busy while any copy remains

**Risk tier:** high — the final-train takeover's restore path under the plan lock, which decides whether a session takes a plan over.

**Depends on:** Task 6

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1690-1745` (restore_removed_copy)
- Test: `tests/sdd/state/test-final.sh`
- Modify: the two SDD docs pages' digests

**Interfaces:**
- Consumes: Task 6's restore_tomb (not called in takeover mode, which publishes on its own).
- Produces: `restore_removed_copy takeover` returns 3 when a copy restore succeeded and any `.removing-<ws>-*` directory remains, whatever order the names sort in; other returns unchanged.

**Mirror:** `tests/sdd/state/test-final.sh:174-189` (the killed-finish takeover tests).

- [ ] **Step 1: Write the test (ledger line 54)**

In `tests/sdd/state/test-final.sh`, directly after `rmdir "$wsfk"; mv "$fk_t2" "$wsfk"`, add:

```bash
# An unregistered plan has no plan line, so the claim settles in one pass and no second pass meets a copy the restore skipped. A takeover that restores the killed finish's copy still answers busy when a leftover copy (no ledger) that sorts before it remains, as finish would refuse beside it.
fu="$TEST_ROOT/fu"; make_repo "$fu"; git -C "$fu" switch -q -c feat
mkdir -p "$fu/docs"; : > "$fu/docs/spec.md"; printf '# T\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fu/docs/plan.md"; git -C "$fu" add docs; git -C "$fu" commit -qm plan
wsfu=$(run_sdd_dir "$fu" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsfu/progress.md"
run_state "$fu" claim docs/plan.md final --session s1 >/dev/null
( cd "$fu" && HYPERPOWERS_TEST_CRASH_AT=remove-after-rename bash "$SDD_STATE" finish docs/plan.md --session s1 >/dev/null 2>&1 ); rcf=$?
tomb_fu=""; for fu_f in "$(dirname "$wsfu")/.removing-$(basename "$wsfu")-"*; do [ -d "$fu_f" ] && tomb_fu=$fu_f; done
[ "$rcf" -eq 99 ] && [ -n "$tomb_fu" ] || fail "precondition: the killed finish left its copy at a tomb (rc=$rcf)"
left_fu="$(dirname "$wsfu")/.removing-$(basename "$wsfu")-0"; mkdir -p "$left_fu"; printf 'leftover\n' > "$left_fu/note.txt"
out=$(run_state "$fu" claim docs/plan.md final --session s2 --takeover 2>"$TEST_ROOT/fu.err"); rc=$?
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && grep -qF "a copy from an interrupted removal remains at $left_fu" "$TEST_ROOT/fu.err" && [ -f "$wsfu/progress.md" ] && [ ! -e "$tomb_fu" ] && [ -d "$left_fu" ]; then pass "a takeover that restores the plan beside a leftover copy sorting before it names the copy and is busy"; else fail "a takeover that restores the plan beside a leftover copy sorting before it names the copy and is busy (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/fu.err"))"; fi
```

- [ ] **Step 2: Run red**

Run: `bash tests/sdd/state/test-final.sh`
Expected: FAIL `a takeover that restores the plan beside a leftover copy sorting before it names the copy and is busy`, with rc=0 and a `status=claimed ... takeover=1` line (the takeover went on beside the leftover copy). If the red answer is anything other than a successful claim, stop and report BLOCKED with the output: the fixture does not reproduce ledger line 54.

- [ ] **Step 3: Check for a remaining copy after a takeover restore**

In restore_removed_copy, change `local mode=${1:-} t` to `local mode=${1:-} t restored=0`, change the takeover case's `0) continue ;;` to `0) restored=1; continue ;;`, and replace the function's final `return 0` with:

```bash
  # A copy skipped above as leftover (no ledger, or one the branch no longer
  # tracks) that sorts before the restored one never met the occupancy
  # check beside the restored workspace, and finish would refuse beside it.
  # So the takeover is busy whenever any copy remains after a restore,
  # whichever order the names sort in.
  if [ "$restored" -eq 1 ]; then
    for t in "$(dirname "$WSDIR")/.removing-$(basename "$WSDIR")-"*; do
      [ -d "$t" ] || continue
      echo "sdd-state: a copy from an interrupted removal remains at $t; move its files back into $WSDIR or delete it" >&2
      return 3
    done
  fi
  return 0
```

In the function's header comment, after `a copy whose removal was committed is leftover, not an open plan.`, add `A takeover that restores a copy is still busy while any other copy remains, as finish would refuse beside it.` and rewrap to at most 79 columns.

- [ ] **Step 4: Run green and the neighbouring suites**

Run: `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-finish-prune.sh`
Expected: both end `STATUS: PASSED`.

- [ ] **Step 5: Refresh the two digests, check, commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-final.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): keep a final takeover busy while a copy from an interrupted removal remains beside the restored plan"
```
