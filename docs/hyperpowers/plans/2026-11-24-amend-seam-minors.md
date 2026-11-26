# Amend Seam Minors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close the two items plan 2026-11-24-amend-rename-message-minors left open: a blank line in node's stderr renders as `; ; ` in the amend refresh's rename error message, and three of the refresh's test seams are no longer driven by any test.

**Architecture:** Plan 2026-11-24-amend-rename-message-minors (commits d4a30caf and 7ec235c6, fast-forwarded into `main` at 7ec235c6; receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-24-amend-rename-message-minors-7a5fe3c7-20261124T171433Z`) made the amend refresh keep all of `hp_rename`'s stderr, its line breaks replaced by `; `, when the last line is not a `rename: <code>` line. Its final reviewer left one Minor open (a blank line becomes an empty segment, so the message reads `a; ; b`), and the hand-back named a gap that predates it (no test drives the `dirfull` and `linkext` seams). Your human partner has asked for both to be addressed. This plan adds two commits to a new branch from `main`.

Item (a). At `sdd-state:2946`, `*) rerr=${rerr//$'\n'/; } ;;` turns every line break into `; `, so an empty line in node's stderr (node prints one before a stack trace, for example) gives an empty segment. Command substitution already drops trailing line breaks; leading and inner empty lines stay. Task 1 collapses runs of line breaks to one and drops one leading line break before the join. Lines that hold only spaces are kept as they are: node does not print them, and stripping them would need a loop over lines or a subprocess. Measured on 2026-11-24 with `/Users/johnss51/.cache/hyperpowers/probe-minors/r3/exp.sh` under `/bin/bash` 3.2.57 and the PATH bash 5.3.20, with identical results: a warning plus `rename: EPERM` gives `EPERM`; `rename: EPERM` gives `EPERM`; `node: first line`, `node: second line` gives `node: first line; node: second line`; the same two lines with an empty line between them give the same; two leading empty lines, `node: a`, four empty lines, `node: b` give `node: a; node: b`; `line 678: node: command not found` is kept; empty gives `unknown error`. Task 1 makes the existing `crash` check's shim print a leading empty line and an empty line between its two lines, and keeps its expected message, so the check covers the case without adding suite time.

Item (b). The seam at `sdd-state:2912-2934` (`HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>`) has eight acts. Tests drive five: `delete`, `chmod`, `uchg`, `dir` and `dirlink` (`grep -rn 'before-rename:' tests`). The checks that drove `dirfull`, `linkext` and `unlink` were cut on 2026-11-19 by plan 2026-11-18-state-suite-trim-split, commit 37f462ac, whose committed cut list `docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv` classes them as row 796 `DUP(#794)` (`dirfull`, the same failed rename onto a directory as the kept `dir` check), row 799 `DUP(#798)` (`linkext`, the same link replacement as the kept `dirlink` check) and row 810 `DETAIL` (`unlink`). The seam code for those three acts was left behind. Restoring the checks would reverse that trim decision and add about 50 seconds to the amend suite (8.2, 9.0 and 36.0 seconds in the cut list), so Task 2 deletes the three dead acts instead, rewrites the seam comment to name the five that remain, and drops the local `lt`, which only `unlink` used. No behaviour changes outside a test run: each deleted line runs only when `HYPERPOWERS_TEST_WRITER_AT` names it.

**Tech Stack:** bash, node (already required), `skills/subagent-driven-development/scripts/sdd-state`, `tests/sdd/state/test-amend.sh`, `tests/docs/docs-check.sh`, `tests/shell-lint/test-lint-shell.sh`.

## Global Constraints

- Work lands on the integration branch `amend-seam-minors`, cut from `main` at 7ec235c6, plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. This plan adds no check.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). A suite that runs past the 600000 ms tool limit is not a failure: wait for it to finish and report its result.
- Line numbers below are as of 7ec235c6. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`, the two pages whose `sources:` list names it. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change to a script: `bash -n` on it, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` is at most 79 columns: `git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-amend.sh:398`).
- A behaviour test is run red first and the report quotes the failing line.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`

## Grounding

- The join being fixed and the message it feeds: `skills/subagent-driven-development/scripts/sdd-state:2935-2960` (comment, `if ! rerr=$(hp_rename ...)`, the `case` at 2944-2947, the message at 2959).
- The seam Task 2 trims: `skills/subagent-driven-development/scripts/sdd-state:2912-2934` (comment at 2912-2919, `case` at 2920-2934), inside `amend_refresh_one` (`sdd-state:2890-2998`, its `local` line at 2891).
- The check Task 1 hardens: `tests/sdd/state/test-amend.sh:398-410` (`crash`: comment, shim heredoc, assertion, retry, precondition).
- The five seam acts tests still drive: `tests/sdd/state/test-amend.sh:295` (`delete`), `:306` (`chmod`), `:365` (`dir`), `:373` and `:390` (`uchg`), `:412` (`dirlink`).
- Why the three acts lost their checks: `docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv` rows with `id` 796, 799 and 810; the cut itself is commit 37f462ac.
- Digest refresh in a fix commit: commit 7ec235c6 (two `source-digest:` lines).
- A seam comment that lists its acts in prose, each act's name in parentheses after what it does: `skills/subagent-driven-development/scripts/sdd-state:2912-2919`.

---

### Task 1: blank lines in node's stderr leave no empty segment

**Risk tier:** high — edits `sdd-state`'s amend refresh, which moves the user's plan file; only how one error message is built changes, and no outcome, return code or file operation does.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2935-2947` (the comment above the aside rename and the `*)` branch of the `case` after it)
- Test: `tests/sdd/state/test-amend.sh:398-402` (the `crash` check's comment and shim)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_rename <src> <dest> rename codes`, which on a failure inside node writes `rename: <code>` to stderr as its last line; the helpers `aw_amend <label> [VAR=value...]`, `aw_retry <label>`, `aw_asides` and the variables `$aw`, `$awt`, `$aw_jn`, `$wsaw`, `$TEST_ROOT` of `tests/sdd/state/test-amend.sh`.
- Produces: nothing other tasks use. The message at `sdd-state:2959` becomes `renaming <plan> failed (<non-empty stderr lines joined by "; ">)` when the last stderr line is not a `rename: ` line; the other two cases (code line, empty stderr) are unchanged.

**Mirror:** `tests/sdd/state/test-amend.sh:398-410`, the check this task changes; its assertion line stays as it is.

- [ ] **Step 1: Make the crash shim print empty lines**

In `tests/sdd/state/test-amend.sh`, replace the comment line above the `crash` block (it starts `# A rename that fails before node writes its code line (node missing from PATH, or dying first)`) with:

```bash
# A rename that fails before node writes its code line (node missing from PATH, or dying first) is named with what was written on stderr instead, its non-empty lines joined by "; ", so the cause is not lost and an empty line leaves no empty segment. The node shim on PATH stands in for that node: for the refresh's own rename it creates a marker, writes an empty line, a line, another empty line and a second line, and exits 3 without renaming; every other call runs the real node.
```

In the shim heredoc below it, replace the line

```bash
case "\$*" in *renameSync*" $awt/docs/plan.md "*" rename codes") : > "$TEST_ROOT/aw-crash.fired"; printf 'node: first line\nnode: second line\n' >&2; exit 3 ;; esac
```

with:

```bash
case "\$*" in *renameSync*" $awt/docs/plan.md "*" rename codes") : > "$TEST_ROOT/aw-crash.fired"; printf '\nnode: first line\n\nnode: second line\n' >&2; exit 3 ;; esac
```

Leave the assertion line, its expected text `failed (node: first line; node: second line); the plan was left in place`, the retry and the precondition line as they are. The check's name is unchanged and its assertions are unchanged; only its input is harder.

- [ ] **Step 2: Run it red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `[FAIL] a rename that fails before node names its code keeps node's stderr in the message (shim=1 rc=2: status=error: ...renaming .../docs/plan.md failed (; node: first line; ; node: second line); the plan was left in place...)`. Every other check passes. Quote the failing line in the report.

- [ ] **Step 3: Collapse empty lines before the join**

In `sdd-state`, replace the end of the comment above the rename:

```bash
  # that line is kept. A last line without the prefix means node failed
  # before its catch ran (missing, or killed), so all of stderr is kept, on
  # one line.
```

with:

```bash
  # that line is kept. A last line without the prefix means node failed
  # before its catch ran (missing, or killed), so all of stderr is kept, on
  # one line; empty lines are dropped first, so none leaves an empty "; "
  # segment.
```

and replace the `*)` branch of the `case` after `if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then`:

```bash
      *) rerr=${rerr//$'\n'/; } ;;
```

with:

```bash
      *)
        while [[ $rerr == *$'\n\n'* ]]; do rerr=${rerr//$'\n\n'/$'\n'}; done
        rerr=${rerr#$'\n'}; rerr=${rerr//$'\n'/; } ;;
```

Command substitution has already removed trailing line breaks, so after the loop at most one line break leads, and `${rerr#$'\n'}` removes it. Leave the `"rename: "*)` branch, the `if` line and the message line as they are.

- [ ] **Step 4: Run it green and check the rest**

Run each, one at a time:

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash -n tests/sdd/state/test-amend.sh
bash tests/sdd/state/test-amend.sh
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
```

Expected: both `bash -n` calls print nothing and exit 0; the `crash` check prints `[PASS]`; `test-amend.sh` ends with 0 failures, including the `uchg` check (code line alone), the `uchgwarn` check (warning, then code line) and the `dir` check (an rc 4 refusal, whose message names the aside); lint ends `All shell lint script tests passed`; the width command prints no comment line.

- [ ] **Step 5: Refresh the digests**

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Read the amend paragraphs of both pages (`grep -n "amend" docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md`). Neither quotes the rename error message, so no prose changes unless a sentence is now false. Put each printed digest on its page's `source-digest:` line. Then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): drop empty lines from node's stderr in the amend rename message"
```

### Task 2: delete the amend refresh seam acts no test drives

**Risk tier:** standard — edits `sdd-state`, but only lines that run when `HYPERPOWERS_TEST_WRITER_AT` names them, which no caller outside a test sets; this task carries the complete replacement text.

**Depends on:** Task 1

Task 1 edits `sdd-state` a few lines below this seam and refreshes the same two digests, so this task runs after it.

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2891` (the `local` line of `amend_refresh_one`)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2912-2934` (the seam comment and its `case`)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: nothing from Task 1 beyond its committed tree.
- Produces: nothing other tasks use. `HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>` accepts `delete`, `chmod`, `uchg`, `dir` and `dirlink`; any other act still marks the seam and clears the variable, and does nothing else, as an unknown act does today.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:2912-2919`, the comment this task rewrites: each act's name in parentheses after what it does.

- [ ] **Step 1: Confirm the three acts are undriven**

Run: `grep -rnE 'before-rename:(unlink|dirfull|linkext)' tests docs/site skills hooks`
Expected: no output. If any line prints, stop and report it: an act a test drives must stay.

Run: `grep -rnE 'before-rename:(delete|chmod|uchg|dir|dirlink)\b' tests | wc -l`
Expected: `6` (`delete`, `chmod`, `dir`, `dirlink` once each, `uchg` twice).

- [ ] **Step 2: Rewrite the seam comment and its case**

Replace the seam comment and `case` (from `  # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>` through the `  esac` that closes the outer `case`):

```bash
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>
  # deletes the plan file (delete), flips its executable bit (chmod), sets
  # its user-immutable flag with BSD chflags (uchg), replaces a symbolic
  # link with a regular file holding its target text (unlink), or turns the
  # reserved aside name into an empty directory (dir), a directory holding
  # a file named like the plan (dirfull), a link to a directory beside it
  # (dirlink), or a link to one outside the worktree that holds such a
  # file (linkext), right before the rename aside, once.
  case "${HYPERPOWERS_TEST_WRITER_AT:-}" in
    amend-refresh-before-rename:*)
      [ -z "${HYPERPOWERS_TEST_SEAM_MARK:-}" ] || : > "$HYPERPOWERS_TEST_SEAM_MARK"
      case "${HYPERPOWERS_TEST_WRITER_AT#amend-refresh-before-rename:}" in
        delete) rm -f "$w/$rel" ;;
        chmod) if [ -x "$w/$rel" ]; then chmod -x "$w/$rel"; else chmod +x "$w/$rel"; fi ;;
        uchg) chflags uchg "$w/$rel" ;;
        unlink) lt=$(readlink "$w/$rel"); rm -f "$w/$rel"; printf '%s' "$lt" > "$w/$rel" ;;
        dir) rm -f "$aside"; mkdir "$aside" ;;
        dirlink) rm -f "$aside"; mkdir "$(dirname "$aside")/racer"; ln -s racer "$aside" ;;
        dirfull) rm -f "$aside"; mkdir "$aside"; printf 'racer content\n' > "$aside/$(basename "$w/$rel")" ;;
        linkext) rm -f "$aside"; mkdir "$w.outside"; printf 'outside content\n' > "$w.outside/$(basename "$w/$rel")"; ln -s "$w.outside" "$aside" ;;
      esac
      HYPERPOWERS_TEST_WRITER_AT="" ;;
  esac
```

with:

```bash
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:<act>
  # deletes the plan file (delete), flips its executable bit (chmod), sets
  # its user-immutable flag with BSD chflags (uchg), or turns the reserved
  # aside name into an empty directory (dir) or a link to a directory
  # beside it (dirlink), right before the rename aside, once.
  case "${HYPERPOWERS_TEST_WRITER_AT:-}" in
    amend-refresh-before-rename:*)
      [ -z "${HYPERPOWERS_TEST_SEAM_MARK:-}" ] || : > "$HYPERPOWERS_TEST_SEAM_MARK"
      case "${HYPERPOWERS_TEST_WRITER_AT#amend-refresh-before-rename:}" in
        delete) rm -f "$w/$rel" ;;
        chmod) if [ -x "$w/$rel" ]; then chmod -x "$w/$rel"; else chmod +x "$w/$rel"; fi ;;
        uchg) chflags uchg "$w/$rel" ;;
        dir) rm -f "$aside"; mkdir "$aside" ;;
        dirlink) rm -f "$aside"; mkdir "$(dirname "$aside")/racer"; ln -s racer "$aside" ;;
      esac
      HYPERPOWERS_TEST_WRITER_AT="" ;;
  esac
```

- [ ] **Step 3: Drop the local only `unlink` used**

Replace the `local` line of `amend_refresh_one`:

```bash
  local w=$1 p="$1/$rel" e aside why lt rerr
```

with:

```bash
  local w=$1 p="$1/$rel" e aside why rerr
```

Then confirm nothing else in the function reads `lt`: `awk '/^amend_refresh_one\(\)/,/^}/' skills/subagent-driven-development/scripts/sdd-state | grep -nw lt` prints no output.

- [ ] **Step 4: Check syntax, the amend suite and the rest**

Run each, one at a time:

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
grep -rnE 'unlink\)|dirfull|linkext' skills/subagent-driven-development/scripts/sdd-state
bash tests/sdd/state/test-amend.sh
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
```

Expected: `bash -n` prints nothing and exits 0; the grep prints nothing; `test-amend.sh` ends with 0 failures, and the checks driving the five remaining acts pass (`delete`, `chmod`, `uchg`, `uchgwarn`, `dir` as `dirrace`, `dirlink`); lint ends `All shell lint script tests passed`; the width command prints no comment line. This task removes code no test reaches, so there is no red run; the grep in Step 1 and the passing suite are its evidence.

- [ ] **Step 5: Refresh the digests**

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Neither page names the amend refresh's test seams (`grep -rn 'before-rename' docs/site` prints nothing), so no prose changes. Put each printed digest on its page's `source-digest:` line. Then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "refactor(sdd-state): delete the amend refresh seam acts no test drives"
```
