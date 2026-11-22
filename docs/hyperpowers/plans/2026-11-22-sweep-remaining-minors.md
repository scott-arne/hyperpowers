# Sweep Remaining Minors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close what the sweep-open-items plan (branch `sweep-open-items`, finished 2026-11-22, receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-21-sweep-open-items-93bae354-20261122T170809Z`) left open: the over-width comment lines it named out of scope, the three inline renames it left off `hp_rename`, its final review's recommendation for an untested fallback, its Task 3 reviewer's Minor, and the remaining weakness of its closing-race fix.

**Architecture:** That plan recorded no deferred minors. The items below come from its out-of-scope paragraph, its final review (receipt `final-review-findings.md` is gone with the workspace; the reviewer's text is quoted here), its Task 3 review line, and its closing report.

| Source | Finding | Resolution | Task |
|---|---|---|---|
| out of scope | comment lines past 79 columns in the SDD scripts (the merge-back-symref seam headers among them): 12 in sdd-state, 7 in sdd-common.sh, 1 in sdd-dir | rewrap them, words unchanged; the `#   sdd-state ...` usage synopsis lines stay as they are | 1 |
| out of scope | the claim publish, the final-claim publish and import's staging publish keep their own node rename, mapping ENOTEMPTY and EEXIST to 4 and everything else to 2 | route them through `hp_rename` behind one guard that keeps their answer for a non-directory at the destination | 2 |
| final review recommendation | "hp_rename's `e.message` fallback has no unit check ... fixed by construction, not by test" | add the check, with a preloaded module that makes renameSync throw an error without a code | 3 |
| Task 3 review Minor | the hp_rename EACCES check fails when the suite runs as root | decided, no change: see below | none |
| closing report | the seven pause-marker waits now give up after 4000 polls, so a background process that dies before its marker makes the check wait 400 s before it fails | end each wait as soon as the background process has exited, keeping the 4000-poll bound | 4 |

Why the three renames need a guard, measured on 2026-11-22 at 8bfab4eb with probe scripts in `/Users/johnss51/.cache/hyperpowers/probe-renames/` (`probe.sh`, `probe2.sh`, `probe3.sh`; variants `unguarded/`, a bare `hp_rename`, `nol/`, the guard without its link test, and `guarded/`, the guard below): each of the three renames moves a directory. `hp_rename` answers 4 for ENOTDIR, which rename(2) returns when a file or a symbolic link stands at the destination; the inline renames answer 2 there. Swapping in a bare `hp_rename` changes three observable outcomes:

- A final claim made while a sibling plan's final holds the branch lease, with a file at `claims/final`, answers `status=held task=final lease=s2 ...` (rc 4) where it answered `status=error` (rc 2).
- An import onto a file at the workspace path still answers `status=import-failed`, but prints `cp: ...: Not a directory` and `rm: ...` errors that it did not print before.
- An import onto a symbolic link to a directory outside the state tree answers `status=moved` (rc 0) and writes `progress.md` and `task-1-report.md` through the link into that outside directory, where it answered a quiet `status=import-failed` (rc 2) and wrote nothing. The guard without its link test (`nol/`) does the same, so this is the check that needs the `[ -L "$2" ]` arm.

Two cases show no difference. A task claim with a file at `claims/task-1` answers `status=error` either way: after a 4 it reads the owner record, which a file does not have. And neither claim path reaches the rename when a link to a directory stands at the claim path: both test `-d "$target"`, which follows the link, before publishing, so today a task claim there answers `status=held` with the linked directory's owner and a final claim answers `status=claimed`, under every variant. That behaviour predates this plan and stays as it is. The guard, `publish_dir`, turns a 4 into a 2 unless a real directory (not a link) stands at the destination, which gives exactly the old answers: the old 4 (ENOTEMPTY, EEXIST) only ever meant a non-empty directory there.

The root Minor stays as it is. The repository's tests make files unwritable in 15 places (`chmod 555`, `chmod 000`, `chmod -w`; `grep -rcE 'chmod (0?555|0?000|a-w|-w)' tests/`) across 11 files, and none of them skips for root; a root run fails all of them, so the property belongs to the whole suite, not to one check. Guarding only the hp_rename check would leave it unlike the others; no test runs as root.

**Tech Stack:** bash, node (already required by sdd-state and sdd-dir), git, `skills/subagent-driven-development/scripts/{sdd-state,sdd-common.sh,sdd-dir}`, `tests/sdd/state/*.sh`, `tests/sdd/test-sdd-common.sh`, `tests/docs/docs-check.sh`.

## Global Constraints

- Work lands on the integration branch `sweep-remaining-minors`, which starts at 8bfab4eb (the head of `sweep-open-items`, on top of main at ed593642) plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: grep `tests/` for it before you commit.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line, never inside `( ... )`, and print no pass.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). A suite that runs past the 600000 ms tool limit is not a failure: wait for it to finish and report its result.
- Line numbers below are as of 8bfab4eb. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state`, `sdd-common.sh` or `sdd-dir` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`; a commit that changes `sdd-common.sh` also refreshes `docs/site/skills/using-hyperpowers.md`. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change: `bash -n` on every changed script, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` or in `tests/sdd/test-sdd-common.sh` is at most 79 columns: `git diff -U0 -- skills tests/sdd/test-sdd-common.sh | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The state suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-merge-back.sh:227`).
- A behaviour test is run red first and the report quotes the failing line. Tasks that add no behaviour say so and why, and a check that only pins today's answer, which no variant of the change can turn red, is labelled so in its comment and in the report.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `docs/site/skills/using-hyperpowers.md`, `skills/subagent-driven-development/scripts/sdd-state`

## Grounding

- Block comment above a function, full sentences, at most 79 columns: `skills/subagent-driven-development/scripts/sdd-state:1678-1691` (restore_tomb's header).
- Seam header comment, token then sentence: `skills/subagent-driven-development/scripts/sdd-state:1699-1700` (`restore-tomb-before-rename`).
- Section rule, 78 columns: `skills/subagent-driven-development/scripts/sdd-common.sh:663` (`# --- one rename(2) ---`).
- The rename helper and its contract: `skills/subagent-driven-development/scripts/sdd-common.sh:663-674` (hp_rename).
- A caller of hp_rename that reads its 4: `skills/subagent-driven-development/scripts/sdd-state:256-272` (record_publish).
- A registered three-task plan for a check: `tests/sdd/state/lib.sh:73-79` (mkreg).
- Two plans on one integration branch: `tests/sdd/state/test-final.sh:7-14`.
- A legacy workspace for import: `tests/sdd/state/test-import.sh:95-101` (i7).
- Unit checks of hp_rename: `tests/sdd/test-sdd-common.sh:458-473`.
- A wait that a background process's exit code file follows: `tests/sdd/state/test-final.sh:105-112` (`fn.closerc`).
- Digest refresh in a fix commit: commit 16eee24b (three `source-digest:` lines, prose unchanged).

---

### Task 1: Rewrap the over-width comment lines in the SDD scripts

**Risk tier:** standard — comment-only, but across three scripts, with the rewrapped text left to the implementer.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (lines 28, 29, 39, 42, 185, 187, 217, 1542, 1543, 3096, 3142, 4399)
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh` (lines 6, 27, 204, 366, 370, 601, 1037)
- Modify: `skills/subagent-driven-development/scripts/sdd-dir` (line 4)
- Modify: the three docs pages' `source-digest:` lines

**Interfaces:**
- Consumes: nothing.
- Produces: nothing; no code line changes.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:1678-1691` for a rewrapped block comment; `:1699-1700` for a seam header (the token on the first line, its sentence after).

No behaviour changes, so no red run applies.

- [ ] **Step 1: List the lines**

Run:

```bash
awk 'length > 79 && /^[ \t]*#/ && !/^#   sdd-state / {print FILENAME":"FNR": "length}' skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-dir
```

Expected: the 20 lines under Files.

- [ ] **Step 2: Rewrap them**

For each listed line, break the comment into lines of at most 79 columns, each starting with the same indentation and `# ` as the original (a continuation of an indented exit-code list in sdd-state's header keeps that list's indentation, `#       `). Keep every word, in order; only line breaks and the leading `#` of new lines change. Where the next comment line continues the same sentence, refill the paragraph so no line is left very short. Two lines are not prose:

- `sdd-common.sh:27` is a section rule, `# --- lookup memo ---...` at 81 columns: shorten its dashes so it is 78 columns, as the file's other section rules are.
- `sdd-state:3096` and `:3142` are seam headers (`# Test seam: HYPERPOWERS_TEST_WRITER_AT=merge-back-symref-before-read:<branch>` and `...-before-swap:<branch>`): put `# Test seam:` on its own line and the `HYPERPOWERS_TEST_WRITER_AT=...` token on the next, as `:1699-1700` does when the token does not fit.

Leave the `#   sdd-state ...` usage synopsis lines (11 of them, 7 to 23) alone: each is one command form and a wrapped synopsis reads worse.

- [ ] **Step 3: Check the result**

Run the Step 1 command again: expected no output. Then check that only line breaks changed:

```bash
git diff --word-diff=porcelain --word-diff-regex='[^[:space:]]+' -- skills/subagent-driven-development/scripts | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vxE '\+#'
```

Expected: exactly two lines, `-` followed by the old dash run of the lookup-memo section rule and `+` followed by the new, shorter one. Run `bash -n` on the three scripts and the shell lint.

- [ ] **Step 4: Run the suites that read these files**

Run: `bash tests/sdd/test-sdd-common.sh`, then `bash tests/sdd/test-sdd-contract.sh`
Expected: each exits 0 and ends with its passing summary line. A comment change cannot change behaviour; these confirm nothing else moved.

- [ ] **Step 5: Refresh the three digests, check, commit**

Run `bash tests/docs/docs-check.sh --digest <page>` for `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md` and `docs/site/skills/using-hyperpowers.md`; write each value into the page's `source-digest:` line; run `bash tests/docs/docs-check.sh` (expected `docs-check: OK`).

```bash
git add skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-dir docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md docs/site/skills/using-hyperpowers.md
git commit -m "docs(sdd-state): wrap every SDD script comment line within 79 columns"
```

---

### Task 2: The claim, final-claim and import publishes go through hp_rename

**Risk tier:** high — changes how a task claim, the final claim and an import publish a directory, under the plan lock.

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:272` (new function after record_publish), `:835` (publish_final_claim), `:984` (task claim), `:1596` (import's staging publish)
- Test: `tests/sdd/state/test-claim-branches.sh` (before its last line, `state_suite_status`)
- Test: `tests/sdd/state/test-final.sh` (before its last line, `state_suite_status`; Task 4 edits line 106 of this file and depends on this task)
- Test: `tests/sdd/state/test-import.sh` (before its last line, `state_suite_status`)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_rename <src> <dest> [<prefix>]` from sdd-common.sh (0 renamed; 4 refused as occupied, for EISDIR, ENOTEMPTY, EEXIST or ENOTDIR; 2 otherwise).
- Produces: `publish_dir <src-dir> <dest>` in sdd-state: 0 renamed; 4 only when a real directory (not a symbolic link) stands at dest after the refusal; 2 for anything else, a file or a link at dest included. Prints nothing.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:242-272` (record_publish: a header comment, then a short function around hp_rename).

- [ ] **Step 1: Check that the new names are free**

Before adding anything, run each of these; each must print nothing:

```bash
grep -rnF -e "a file where a task's claim directory goes" -e "a file where the final claim's directory goes" -e "an import onto a file where the workspace goes" -e "an import onto a link to an outside directory" tests/
grep -nwE 'cfile|wscfile' tests/sdd/state/test-claim-branches.sh
grep -nwE 'fq_a|wsfq|wsfq2' tests/sdd/state/test-final.sh
grep -nwE 'i40|wsi40|legacy_i40|i41|wsi41|legacy_i41' tests/sdd/state/test-import.sh
```

If one prints a line, pick another name and use it everywhere this task uses the old one.

- [ ] **Step 2: Add the four checks**

In `tests/sdd/state/test-claim-branches.sh`, directly before its last line `state_suite_status`, add this check. It only pins today's answer: after a refused rename the task claim reads the owner record, which a file does not have, so it answers `status=error` under a bare `hp_rename` too. It is here so the one publish site without a distinguishing input still runs through `publish_dir` with a refusal.

```bash
# A file where a task's claim directory goes is an error that leaves the file as it was, never a claim held by nobody (pins today's answer: no variant of the publish turns it red, because the claim reads the owner record after a refusal).
mkreg cfile; cfile=$MR_REPO; wscfile=$MR_WS
mkdir -p "$wscfile/claims"; printf 'not a claim\n' > "$wscfile/claims/task-1"
out=$(run_state "$cfile" claim docs/plan.md 1 --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$wscfile/claims/task-1")" = "not a claim" ]; then pass "a file where a task's claim directory goes is an error and stays as it was"; else fail "a file where a task's claim directory goes is an error and stays as it was (rc=$rc: $out)"; fi
```

In `tests/sdd/state/test-final.sh`, directly before its last line `state_suite_status`, add:

```bash
# A file where the final claim's directory goes, while a sibling plan's final holds the branch lease, is an error that leaves the file as it was, never a wait on the sibling.
make_pair fq; fq_a=$PAIR_A
mkdir -p "$fq_a/docs"; : > "$fq_a/docs/spec.md"
printf '# P\n\n**Spec:** docs/spec.md\n\n### Task 1: A\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fq_a/docs/plan.md"
printf '# Q\n\n**Spec:** docs/spec.md\n\n### Task 1: B\n\n**Risk tier:** standard\n\n**Depends on:** none\n' > "$fq_a/docs/plan2.md"
git -C "$fq_a" add docs; git -C "$fq_a" commit -qm plans; git -C "$fq_a" push -q origin main 2>/dev/null; git -C "$fq_a" switch -q -c feature/fq
run_state "$fq_a" sync docs/plan.md >/dev/null 2>&1; wsfq=$(run_sdd_dir "$fq_a" docs/plan.md 2>/dev/null); wsfq2=$(run_sdd_dir "$fq_a" docs/plan2.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsfq/progress.md"
printf '# SDD ledger — plan: docs/plan2.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' > "$wsfq2/progress.md"
run_state "$fq_a" register docs/plan.md --session s1 --integration feature/fq >/dev/null; run_state "$fq_a" register docs/plan2.md --session s2 --integration feature/fq >/dev/null
run_state "$fq_a" claim docs/plan2.md final --session s2 >/dev/null 2>&1
[ -d "$wsfq2/claims/final" ] || fail "precondition: the sibling plan's final claim was published"
mkdir -p "$wsfq/claims"; printf 'not a claim\n' > "$wsfq/claims/final"
out=$(run_state "$fq_a" claim docs/plan.md final --session s1 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$wsfq/claims/final")" = "not a claim" ]; then pass "a file where the final claim's directory goes is an error beside a sibling's lease and stays as it was"; else fail "a file where the final claim's directory goes is an error beside a sibling's lease and stays as it was (rc=$rc: $out)"; fi
```

In `tests/sdd/state/test-import.sh`, directly before its last line `state_suite_status`, add:

```bash
# A file where the workspace goes refuses the import with nothing on stderr, and the file and the legacy workspace stay as they were.
i40="$TEST_ROOT/i40"; make_repo "$i40"
mkdir -p "$i40/docs"; : > "$i40/docs/plan.md"; git -C "$i40" add docs; git -C "$i40" commit -qm plan
wsi40=$(ws_path "$i40" "$i40/docs/plan.md"); mkdir -p "$(dirname "$wsi40")"; printf 'not a workspace\n' > "$wsi40"
legacy_i40="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i40")/plans/$(basename "$wsi40")"
mkdir -p "$legacy_i40"; printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' "$i40" > "$legacy_i40/progress.md"; printf 'report\n' > "$legacy_i40/task-1-report.md"
out=$(run_state "$i40" import docs/plan.md 2>"$TEST_ROOT/i40.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "${out%% *}" = "status=import-failed" ] && [ ! -s "$TEST_ROOT/i40.err" ] && [ "$(cat "$wsi40")" = "not a workspace" ] && [ -f "$legacy_i40/progress.md" ] && [ -f "$legacy_i40/task-1-report.md" ]; then pass "an import onto a file where the workspace goes fails quietly and moves nothing"; else fail "an import onto a file where the workspace goes fails quietly and moves nothing (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/i40.err"))"; fi
# A symbolic link to a directory outside the state tree, where the workspace goes, refuses the import with nothing on stderr: nothing is written through the link, and the link and the legacy workspace stay as they were.
i41="$TEST_ROOT/i41"; make_repo "$i41"
mkdir -p "$i41/docs"; : > "$i41/docs/plan.md"; git -C "$i41" add docs; git -C "$i41" commit -qm plan
wsi41=$(ws_path "$i41" "$i41/docs/plan.md"); mkdir -p "$(dirname "$wsi41")" "$TEST_ROOT/i41-outside"; printf 'theirs\n' > "$TEST_ROOT/i41-outside/keep"; ln -s "$TEST_ROOT/i41-outside" "$wsi41"
legacy_i41="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$i41")/plans/$(basename "$wsi41")"
mkdir -p "$legacy_i41"; printf '# SDD ledger — plan: %s/docs/plan.md\nTask 1: complete (commits 1111111..2222222, review clean)\n' "$i41" > "$legacy_i41/progress.md"; printf 'report\n' > "$legacy_i41/task-1-report.md"
out=$(run_state "$i41" import docs/plan.md 2>"$TEST_ROOT/i41.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "${out%% *}" = "status=import-failed" ] && [ ! -s "$TEST_ROOT/i41.err" ] && [ "$(ls -A "$TEST_ROOT/i41-outside")" = keep ] && [ "$(readlink "$wsi41")" = "$TEST_ROOT/i41-outside" ] && [ ! -L "$legacy_i41" ] && [ -f "$legacy_i41/progress.md" ] && [ -f "$legacy_i41/task-1-report.md" ]; then pass "an import onto a link to an outside directory fails quietly and writes nothing through it"; else fail "an import onto a link to an outside directory fails quietly and writes nothing through it (rc=$rc: $out: outside=$(ls -A "$TEST_ROOT/i41-outside" | tr '\n' ' '))"; fi
```

- [ ] **Step 3: Run them against today's script**

Run: `bash tests/sdd/state/test-claim-branches.sh`, `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-import.sh`
Expected: each ends `STATUS: PASSED`. The change is a refactor that must keep today's answers, so the four checks pass before it; Steps 4 and 5 show which of them the change's wrong variants turn red.

- [ ] **Step 4: Swap in a bare hp_rename and run red**

In sdd-state, replace each of the three lines

```bash
    node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(e.code==="ENOTEMPTY"||e.code==="EEXIST"?4:2);}' "$tmpl" "$target"; prc=$?
```

```bash
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(e.code==="ENOTEMPTY"||e.code==="EEXIST"?4:2);}' "$tmp" "$target"; rc=$?
```

```bash
    node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.exit(e.code==="ENOTEMPTY"||e.code==="EEXIST"?4:2);}' "$stage" "$dest"; rc=$?
```

with, respectively, `    hp_rename "$tmpl" "$target"; prc=$?`, `  hp_rename "$tmp" "$target"; rc=$?` and `    hp_rename "$stage" "$dest"; rc=$?`. Run `bash tests/sdd/state/test-final.sh` and `bash tests/sdd/state/test-import.sh`.
Expected FAILs, each quoted in the report:

- the final-claim check, with `rc=4: status=held task=final lease=s2 ...`;
- the import-onto-a-file check, with `cp: ...: Not a directory` in its stderr;
- the import-onto-a-link check, with `rc=0: status=moved ...` and `outside=keep progress.md task-1-report.md`.

- [ ] **Step 5: Add publish_dir without its link test and run red**

In sdd-state, directly after record_publish's closing `}` and before `write_activity() { # <sid>`, add:

```bash
# <src-dir> <dest>: publish a directory onto a path only a directory may
# take, with hp_rename. hp_rename answers 4 for a file or a link at dest too
# (ENOTDIR); these callers read 4 as "a directory stands there" and go on to
# read its records, so a 4 counts only when a real directory, not a link to
# one, is at dest, and anything else stays the error it always was.
publish_dir() { # <src-dir> <dest>
  local rc=0
  hp_rename "$1" "$2" || rc=$?
  if [ "$rc" -eq 4 ] && [ ! -d "$2" ]; then rc=2; fi
  return "$rc"
}
```

Then change the three Step 4 lines to `    publish_dir "$tmpl" "$target"; prc=$?`, `  publish_dir "$tmp" "$target"; rc=$?` and `    publish_dir "$stage" "$dest"; rc=$?`. Leave the comments above those lines as they are: each still describes one rename(2). Run `bash tests/sdd/state/test-import.sh`.
Expected: the import-onto-a-link check FAILs with `rc=0: status=moved ...` and `outside=keep progress.md task-1-report.md` (quote it); every other check passes.

- [ ] **Step 6: Add the link test, run green and the covering suites, one at a time**

In publish_dir, change `[ ! -d "$2" ]` to `{ [ ! -d "$2" ] || [ -L "$2" ]; }`, so the line reads:

```bash
  if [ "$rc" -eq 4 ] && { [ ! -d "$2" ] || [ -L "$2" ]; }; then rc=2; fi
```

Run: `bash tests/sdd/state/test-claim-branches.sh`, `bash tests/sdd/state/test-final.sh`, `bash tests/sdd/state/test-import.sh`, `bash tests/sdd/state/test-next.sh`
Expected: each ends `STATUS: PASSED`. Then `grep -c 'e.code==="ENOTEMPTY"||e.code==="EEXIST"' skills/subagent-driven-development/scripts/sdd-state` prints `0`, and `grep -c 'publish_dir "' skills/subagent-driven-development/scripts/sdd-state` prints `3`.

- [ ] **Step 7: Refresh the two digests, check, commit**

Run `bash tests/docs/docs-check.sh --digest <page>` for `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`; write each value; run `bash tests/docs/docs-check.sh` (expected `docs-check: OK`).

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-claim-branches.sh tests/sdd/state/test-final.sh tests/sdd/state/test-import.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "refactor(sdd-state): publish claims and imports through hp_rename, keeping a non-directory at the destination an error"
```

---

### Task 3: Test hp_rename's fallback for an error without a code

**Risk tier:** low — one test check in one file, its text given here; the plan gate reviews the tier.

**Depends on:** none

**Files:**
- Test: `tests/sdd/test-sdd-common.sh` (after the check named `hp_rename answers 2 for EACCES, naming the prefix and the code, and prints nothing without a prefix`, line 473)

**Interfaces:**
- Consumes: `hp_rename` (sdd-common.sh:672), which prints `<prefix>: <e.code||e.message>`.
- Produces: nothing.

**Mirror:** `tests/sdd/test-sdd-common.sh:458-473` (the hp_rename checks, which define `$rn`).

- [ ] **Step 1: Check that the name is free, then add the check**

Run `grep -rnF "hp_rename names an error without a code" tests/` and `grep -nF 'rn-nocode' tests/sdd/test-sdd-common.sh`: each must print nothing.

Directly after the line that ends the EACCES check (`... prints nothing without a prefix (rc=$rc rc2=$rc2: ...)"; fi`), add:

```bash
# An error that carries no code is named by its message, where it printed
# "undefined"; a preloaded module makes renameSync throw one.
printf 'require("fs").renameSync=function(){throw new Error("no code here");};\n' > "$TEST_ROOT/rn-nocode.js"
printf 'c\n' > "$rn/nc"
NODE_OPTIONS="--require $TEST_ROOT/rn-nocode.js" hp_rename "$rn/nc" "$rn/nc2" "sdd-test: could not move" 2>"$TEST_ROOT/rn3.err"; rc=$?
if [ "$rc" -eq 2 ] && [ "$(cat "$TEST_ROOT/rn3.err")" = "sdd-test: could not move: no code here" ] && [ -f "$rn/nc" ] && [ ! -e "$rn/nc2" ]; then pass "hp_rename names an error without a code by its message"; else fail "hp_rename names an error without a code by its message (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn3.err"))"; fi
```

- [ ] **Step 2: Run red against a temporary edit**

The fallback exists since 16eee24b, so red needs the code as it was before it: temporarily change `(e.code||e.message)` to `e.code` in `skills/subagent-driven-development/scripts/sdd-common.sh`. Run `bash tests/sdd/test-sdd-common.sh`.
Expected: the new check FAILs with `sdd-test: could not move: undefined` in its message; quote that line in the report.

- [ ] **Step 3: Restore and run green**

Restore sdd-common.sh by undoing the Step 2 edit (`git diff -- skills` must then print nothing). Run `bash tests/sdd/test-sdd-common.sh`.
Expected: `STATUS: PASSED`, the new check passing.

- [ ] **Step 4: Commit**

```bash
git add tests/sdd/test-sdd-common.sh
git commit -m "test(sdd-common): cover hp_rename naming an error without a code"
```

---

### Task 4: Pause-marker waits end when the background process exits

**Risk tier:** standard — test-only, seven waits in four files, with a temporary break per file to show a failing run no longer waits out the bound.

**Depends on:** Task 2

Both tasks edit `tests/sdd/state/test-final.sh`: Task 2 appends a check before its last line, this task changes line 106.

**Files:**
- Modify: `tests/sdd/state/test-final.sh:106` (after Task 2's check is appended at the end of the file)
- Modify: `tests/sdd/state/test-snapshot-claim.sh:33-35`, `:39`
- Modify: `tests/sdd/state/test-verify-handoff.sh:133-134`, `:146-147`
- Modify: `tests/sdd/state/test-deps-register.sh:429`, `:463`

**Interfaces:**
- Consumes: nothing.
- Produces: three new exit-code files, `$TEST_ROOT/rps.hrc`, `$TEST_ROOT/p7.handoffrc` and `$TEST_ROOT/p7.leaserc`; the others (`fn.closerc`, `rg.1rc`, `f1.rc`) exist already.

**Mirror:** `tests/sdd/state/test-final.sh:105-112`: the background subshell writes `echo $? > <file>`, and the check reads it after `wait`.

Each of the seven waits polls for a marker a background process writes when it reaches a pause or a lock. Since 8bfab4eb each gives up after 4000 polls (at least 400 s). A process that exits without writing its marker (a crash, a refusal, a broken seam) now ends the wait at once: every wait also stops when that process's exit-code file has content. The bound stays as the backstop for a process that hangs.

- [ ] **Step 1: Change the seven waits**

In `tests/sdd/state/test-final.sh`, replace line 106

```bash
n=0; while [ ! -e "$co_fn/.lease-before-close-paused" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
n=0; while [ ! -e "$co_fn/.lease-before-close-paused" ] && [ ! -s "$TEST_ROOT/fn.closerc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

In `tests/sdd/state/test-deps-register.sh`, replace line 429

```bash
n=0; while [ ! -e "$co_r/.register-before-write-paused" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
n=0; while [ ! -e "$co_r/.register-before-write-paused" ] && [ ! -s "$TEST_ROOT/rg.1rc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

and line 463

```bash
n=0; while [ ! -e "$co_f1/.register-before-write-paused" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
n=0; while [ ! -e "$co_f1/.register-before-write-paused" ] && [ ! -s "$TEST_ROOT/f1.rc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

In `tests/sdd/state/test-verify-handoff.sh`, replace lines 133-134

```bash
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.handoff" 2>/dev/null ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.handoff" 2>/dev/null; echo $? > "$TEST_ROOT/p7.handoffrc" ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ ! -s "$TEST_ROOT/p7.handoffrc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

and lines 146-147

```bash
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.lease" 2>/dev/null ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
( cd "$PAIR_A" && HYPERPOWERS_TEST_PAUSE_AT=handoff-after-scan bash "$SDD_STATE" handoff docs/plan.md --push > "$TEST_ROOT/p7.lease" 2>/dev/null; echo $? > "$TEST_ROOT/p7.leaserc" ) &
n=0; while [ ! -e "$co_a7/.handoff-paused" ] && [ ! -s "$TEST_ROOT/p7.leaserc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

In `tests/sdd/state/test-snapshot-claim.sh`, replace lines 33-35

```bash
: > "$root_rps/.snapshot-plain-before-stamp-pause"; rm -f "$TEST_ROOT/rps.held" "$TEST_ROOT/rps.go" "$TEST_ROOT/rps.done"
bash -c '. "$1"; hp_lock "$2" || exit 2; : > "$3.held"; while [ ! -e "$3.go" ]; do sleep 0.1; done; rm -rf "$4"; hp_unlock; : > "$3.done"' _ "$LIB" "$rps" "$TEST_ROOT/rps" "$wsrps" &
n=0; while [ ! -e "$TEST_ROOT/rps.held" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
: > "$root_rps/.snapshot-plain-before-stamp-pause"; rm -f "$TEST_ROOT/rps.held" "$TEST_ROOT/rps.go" "$TEST_ROOT/rps.done" "$TEST_ROOT/rps.hrc"
( bash -c '. "$1"; hp_lock "$2" || exit 2; : > "$3.held"; while [ ! -e "$3.go" ]; do sleep 0.1; done; rm -rf "$4"; hp_unlock; : > "$3.done"' _ "$LIB" "$rps" "$TEST_ROOT/rps" "$wsrps"; echo $? > "$TEST_ROOT/rps.hrc" ) &
n=0; while [ ! -e "$TEST_ROOT/rps.held" ] && [ ! -s "$TEST_ROOT/rps.hrc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

and line 39

```bash
n=0; while [ ! -e "$TEST_ROOT/rps.done" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

with

```bash
n=0; while [ ! -e "$TEST_ROOT/rps.done" ] && [ ! -s "$TEST_ROOT/rps.hrc" ] && [ "$n" -lt 4000 ]; do sleep 0.1; n=$((n + 1)); done
```

Leave `test-snapshot-claim.sh:37` (`-lt 20`) and `test-final.sh:110` (`-lt 50`) alone, as the previous plan did: the first is a pause no check asserts, the second a deliberate 5 s hold. Then `git diff --stat` shows 11 insertions and 11 deletions across the four files.

Each exit-code file is written once per suite run, by the background subshell the wait follows, under the suite's own fresh `$TEST_ROOT`; nothing writes it earlier in the same suite (`grep -n 'rg\.1rc\|f1\.rc\|fn\.closerc' tests/sdd/state/*.sh` shows only the writer and the reader), so a leftover file cannot end a wait early. `-s` tests for content, so the moment between the shell creating the file and writing the code does not count as an exit.

- [ ] **Step 2: Run the four suites, one at a time, and time them**

For each of `final`, `snapshot-claim`, `verify-handoff` and `deps-register`, run:

```bash
start=$(date +%s); bash tests/sdd/state/test-<name>.sh > "$TMPDIR/t4-<name>.log" 2>&1; echo "rc=$? secs=$(( $(date +%s) - start ))"
```

Expected: each `rc=0`, and each log ends `STATUS: PASSED`. Note each `secs` value: Step 4 compares against them.

- [ ] **Step 3: Commit**

```bash
git add tests/sdd/state/test-final.sh tests/sdd/state/test-snapshot-claim.sh tests/sdd/state/test-verify-handoff.sh tests/sdd/state/test-deps-register.sh
git commit -m "test(sdd-state): end pause-marker waits when the background process exits"
```

- [ ] **Step 4: Show a dead background process no longer waits out the bound, for each shape**

Each break below makes the background process exit without writing the marker its wait polls for. Before the change, each broken wait would have run its full 4000 polls, at least 400 s. Make one file's break at a time, run that suite as in Step 2, and put the file back before the next.

Back the file up first, for example `cp tests/sdd/state/test-final.sh "$TMPDIR/t4-final.bak"`, and restore it afterwards with `cp "$TMPDIR/t4-final.bak" tests/sdd/state/test-final.sh`.

| Suite | Temporary break | Waits it kills |
|---|---|---|
| `test-final.sh` | delete the line `: > "$co_fn/.lease-before-close-pause"` (line 104) | the closing race wait (`fn.closerc`) |
| `test-deps-register.sh` | delete the line `: > "$co_r/.register-before-write-pause"` (line 427), and on line 460 delete `; : > "$co_f1/.register-before-write-pause"`, leaving `co_f1=$(dirname "$(dirname "$wsf1")")` | both register waits (`rg.1rc`, `f1.rc`) |
| `test-verify-handoff.sh` | delete both lines `: > "$co_a7/.handoff-pause"` (lines 132 and 145) | both hand-off waits (`p7.handoffrc`, `p7.leaserc`) |
| `test-snapshot-claim.sh` | in the holder's `bash -c` script, change `hp_lock "$2" || exit 2` to `false || exit 2` | both holder waits (`rps.hrc`) |

Expected for each: the suite finishes with `secs` under its Step 2 value plus 200, where the bound alone would have added at least 400 s per broken wait. Some of its checks may fail (the closing race check, for example, fails with `closing race (paused=0 ...`); that is the break, not a finding. Report each suite's `secs` beside its Step 2 value, and the first failing line of each log if any.

After the last restore, `git status --short tests/` prints nothing.
