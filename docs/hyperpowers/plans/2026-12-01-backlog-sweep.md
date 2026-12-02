# Backlog Sweep Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md (Parts 1, 2 and 4)

**Goal:** Fix the mechanical test and tooling entries in BACKLOG.md, settle the two investigations, hand the Plan B and Plan C entries to the audit spec, and give every BACKLOG.md entry a status line or leave it open for a human decision.

**Architecture:** Tasks 1-6 are independent test and tooling fixes, each with a test that fails first. Tasks 7 and 8 are bounded investigations whose outcome decides whether code changes (Decisions 4 and 5). Task 9 edits the audit spec and BACKLOG.md once everything else has landed.

**Tech Stack:** bash test suites under `tests/`, BSD/GNU-portable sed and awk, headless Chrome for the show-forge suite.

## Global Constraints

- Execute after the evals plan (`docs/hyperpowers/plans/2026-12-01-backlog-sweep-evals.md`) has finished: Task 9 cites its merge commit in `evals/`.
- No skill text changes (spec, Out of scope). A task that finds it needs one stops and reports.
- No dollar figures and no organization details in any committed file.
- Test fixtures are written with `printf`, not heredocs, in new code (small macOS pipes can deadlock a heredoc under tests).
- The per-task check is `bash tests/run-quick.sh`; a suite that needs Chrome or a WebSocket (`tests/communication/test-show-forge.sh`, `tests/brainstorm-server/`) runs in an unsandboxed shell (docs/testing.md).
- A change to a script a `docs/site/` page lists in `sources:` re-reads that page and fixes what is stale, leaving `source-digest:` alone (CLAUDE.md). `skills/communication/scripts/show` is a source of `docs/site/skills/communication.md`.
- BACKLOG.md status lines follow `BACKLOG.md:5`: `Status (YYYY-MM-DD): <what happened>.`, a paragraph of its own after the entry's description and before its `Source:` line.
- **Merge-expected files:** none

## Grounding

- `tests/docs/test-changelog-version.sh:61`: the sed that reads `file = "..."` lines from vrzn.toml (Task 1).
- `tests/docs/test-changelog-version.sh:78-118`: `write_fixture`/`run_fixture` and the one-line `if ...; then pass ...; else fail ...; fi` case shape (test shape for Tasks 1).
- `tests/run-quick.sh:182-187`: the `RUN_QUICK_JOBS` check (Task 2).
- `tests/run-quick.sh:211-218`: the per-suite stale-record removal loop and its error message (Task 2).
- `tests/run-quick.sh:256-262`: removal of a log directory run-quick made (Task 2).
- `tests/run-quick/test-run-quick-run.sh:157-190`: `make_fixture`/`run_quick`/`check` cases for the job count and stale records (test shape for Task 2).
- `tests/quick-map.tsv:89-98`: the manifest rules and the two repeated globs (Task 2).
- `tests/docs/docs-check.sh:218-243`: `refresh_digests`, the `awk ... > tmp; mv tmp page` write (Task 3).
- `tests/docs/test-docs-check.sh:34-77`: `write_alpha_page`, `set_alpha_sources`, `make_fixture` (Task 3).
- `tests/docs/test-docs-check.sh:194-214`: the current `--refresh` case (Task 3).
- `tests/communication/test-show-forge.sh:55-79`: `visit()` and its exit detection (Task 4).
- `tests/communication/test-show-forge.sh:153-163`: the negative check after the last visit (Task 4).
- `tests/communication/test-show-diff.sh:65-78`: `check_form` and the argument-form cases (Task 5).
- `tests/communication/test-show-diff.sh:94-111`: difftool stub configuration with `difftool.stubtool.cmd` (Task 7).
- `skills/communication/scripts/show:157-182`: `cmd_diff`, where the name list is written before `difftool` runs (Task 7).
- `tests/sdd/test-plan-stages.sh:100-158`: the `bad()` helper and the malformed-plan cases (Task 6).
- `tests/sdd/test-sdd-state.sh:8-31`: running named state suites, `bash tests/sdd/test-sdd-state.sh <suite>...` (Task 8).
- `BACKLOG.md:5`: an existing status line, `Status (2026-11-16): fixed across 6.17.0 to 6.18.1 (...)`, placed after the description (Task 9).

---

### Task 1: The changelog check reads both vrzn.toml quote forms

**Risk tier:** low — one test file; the plan holds the complete regex and fixture lines

**Depends on:** none

**Files:**
- Modify: `tests/docs/test-changelog-version.sh:61` and the fixture cases after line 118

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `tests/docs/test-changelog-version.sh:110-118`, the drift case that appends a second `[[locations]]` block.

- [ ] **Step 1: Write the failing fixture cases**

After the `noheading` case (the line ending `fi` after `fx="$TEST_ROOT/noheading"`), add:

```bash
fx="$TEST_ROOT/single-quoted"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)"
printf "[[locations]]\nfile = 'package.json'\ntype = \"package-json\"\n" > "$fx/vrzn.toml"
if out="$(run_fixture "$fx")" && printf '%s\n' "$out" | grep -q 'PASS: package.json is 1.2.0'; then pass "a single-quoted file key is read"; else fail "a single-quoted file key is read ($out)"; fi

fx="$TEST_ROOT/commented"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)"
printf '[[locations]]\nfile = "package.json"  # the npm manifest\ntype = "package-json"\n' > "$fx/vrzn.toml"
if out="$(run_fixture "$fx")" && printf '%s\n' "$out" | grep -q 'PASS: package.json is 1.2.0'; then pass "a file key with a trailing comment is read"; else fail "a file key with a trailing comment is read ($out)"; fi
```

- [ ] **Step 2: Run to verify they fail**

Run: `bash tests/docs/test-changelog-version.sh`
Expected: both new cases FAIL with "vrzn.toml lists no file" in their output.

- [ ] **Step 3: Read both forms**

Replace the sed on line 61 (`done < <(sed -n 's/^file...' "$root/vrzn.toml")`) with:

```bash
  done < <(sed -nE "s/^file[[:space:]]*=[[:space:]]*(\"([^\"]*)\"|'([^']*)')[[:space:]]*(#.*)?$/\\2\\3/p" "$root/vrzn.toml")
```

Above the `while` loop, add the comment: `# A file key may use either TOML string quote and carry a trailing comment.`

- [ ] **Step 4: Run to verify they pass**

Run: `bash tests/docs/test-changelog-version.sh`
Expected: `STATUS: PASSED`, including the repository case.

- [ ] **Step 5: Commit**

```bash
git add tests/docs/test-changelog-version.sh
git commit -m "test(changelog): read a vrzn.toml file key in either quote form, with a comment"
```

### Task 2: run-quick job count, stale logs and log-directory removal

**Risk tier:** high — the per-task runner whose pass SDD trusts; two behavior changes plus a map comment

**Depends on:** none

**Files:**
- Modify: `tests/run-quick.sh:182-187` (job count) and `:211-218` (stale files)
- Modify: `tests/quick-map.tsv:97` (comment above the repeated rules)
- Test: `tests/run-quick/test-run-quick-run.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `tests/run-quick/test-run-quick-run.sh:176-190`, the `bad-jobs` and `stale-record` cases.

- [ ] **Step 1: Write the failing cases**

In `tests/run-quick/test-run-quick-run.sh`, after the `bad-jobs` case's `RUN_QUICK_JOBS=many` check, add:

```bash
RUN_QUICK_JOBS=00 run_quick "$d"
check "RUN_QUICK_JOBS=00 is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=05 run_quick "$d"
check "a RUN_QUICK_JOBS with a leading zero is a usage error" [ "$status" -eq 2 ]
```

After the `stale-record` case, add:

```bash
d="$(make_fixture stale-log)"
printf 'changed\n' >> "$d/src/ok.txt"
mkdir -p "$TEST_ROOT/logs-reused"
printf 'old\n' > "$TEST_ROOT/logs-reused/tests_gone.sh.log"
printf '0 1\n' > "$TEST_ROOT/logs-reused/tests_gone.sh.rc"
OUT="$TEST_ROOT/logs-reused" run_quick "$d"
check "a reused log directory passes" [ "$status" -eq 0 ]
check "a log from a suite this run did not select is removed" test ! -e "$TEST_ROOT/logs-reused/tests_gone.sh.log"
check "its record is removed too" test ! -e "$TEST_ROOT/logs-reused/tests_gone.sh.rc"
check "this run's own log is kept" test -f "$TEST_ROOT/logs-reused/tests_ok.sh.log"

d="$(make_fixture own-logs)"
printf 'changed\n' >> "$d/src/ok.txt"
mkdir -p "$TEST_ROOT/tmp-own"
TMPDIR="$TEST_ROOT/tmp-own" run_quick "$d"
check "an all-pass run with no OUT exits 0" [ "$status" -eq 0 ]
check "the log directory it made is removed" [ -z "$(ls -A "$TEST_ROOT/tmp-own")" ]
```

- [ ] **Step 2: Run to verify which fail**

Run: `bash tests/run-quick/test-run-quick-run.sh`
Expected: the `00` and `05` checks FAIL (they run with exit 0); the two stale-log removal checks FAIL; the own-logs checks PASS (that behavior exists and gains coverage).

- [ ] **Step 3: Reject a leading zero**

In `tests/run-quick.sh`, change the job-count `case` line to:

```bash
    '' | *[!0-9]* | 0*) echo "run-quick: RUN_QUICK_JOBS must be a positive integer" >&2; exit 2 ;;
```

and the comment above `jobs=` to add: `A value with a leading zero (0, 00, 05) is refused: only [1-9][0-9]* is a job count.`

- [ ] **Step 4: Remove an earlier run's suite files**

After the `done < <(printf '%s\n' "$selected")` that closes the per-suite `.rc` removal loop, add:

```bash
# A suite an earlier run selected and this one does not would leave its log
# and record beside this run's, read as part of it.
for f in "$OUT"/tests_*.log "$OUT"/tests_*.rc; do
  [ -e "$f" ] || continue
  rm -f "$f" || { echo "run-quick: cannot remove $f" >&2; exit 2; }
done
```

- [ ] **Step 5: Comment the repeated map rules**

In `tests/quick-map.tsv`, directly above the line `.codex-plugin/*	tests/brainstorm-server/package.json`, add:

```
# Deliberate repeats of two globs above: tests/brainstorm-server/branding.test.js
# reads .codex-plugin/plugin.json and package.json. Rules union, and the
# separate lines keep that reason beside the suite they add.
```

- [ ] **Step 6: Run the suites**

Run: `bash tests/run-quick/test-run-quick-run.sh` and `bash tests/run-quick/test-quick-map.sh`
Expected: both pass.

- [ ] **Step 7: Read the map diff**

Run: `git diff tests/quick-map.tsv`
Expected: three added `#` lines above the `.codex-plugin/*	tests/brainstorm-server/package.json` rule and no other change; the comment is verified by this reading and by `test-quick-map.sh` passing.

- [ ] **Step 8: Commit**

```bash
git add tests/run-quick.sh tests/run-quick/test-run-quick-run.sh tests/quick-map.tsv
git commit -m "fix(run-quick): refuse a zero-padded job count and clear an earlier run's suite logs"
```

### Task 3: docs-check --refresh keeps the page's mode, and its test proves the refresh

**Risk tier:** high — the release step that rewrites every site page's digest, and its fixture

**Depends on:** none

**Files:**
- Modify: `tests/docs/docs-check.sh:237-238`
- Test: `tests/docs/test-docs-check.sh:194-214`

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `tests/docs/test-docs-check.sh:53-59`, `set_alpha_sources` writing a page and then its matching digest.

- [ ] **Step 1: Rewrite the --refresh case**

Replace the block from `d="$(make_fixture refresh)"` through the `--refresh changes the front-matter digest line and nothing else` check's closing `fi` with:

```bash
d="$(make_fixture refresh)"
# A second page on the same sources, so the refresh must rewrite two pages;
# it is made executable to show the rewrite keeps a page's mode.
notes="$d/docs/site/advanced/notes.md"
printf '%s\n' '---' 'sources: skills/alpha' 'source-digest: 000000000000' '---' '# Notes' '' 'About alpha.' > "$notes"
digest="$(bash "$CHECK" --root "$d" --digest docs/site/advanced/notes.md)"
printf '%s\n' '---' 'sources: skills/alpha' "source-digest: $digest" '---' '# Notes' '' 'About alpha.' > "$notes"
chmod 755 "$notes"
git -C "$d" add -A
printf 'changed\n' >> "$d/skills/alpha/SKILL.md"
printf '%s\n' '' 'source-digest: a line in the body stays as written' >> "$d/docs/site/skills/alpha.md"
before="$(grep -v '^source-digest: [0-9a-f]*$' "$d/docs/site/skills/alpha.md")"
status=0
out="$(bash "$CHECK" --root "$d" --refresh 2>&1)" || status=$?
if [ "$status" -eq 0 ]; then pass "--refresh exits 0"; else fail "--refresh exits 0 (exit $status: $out)"; fi
case "$out" in
  *"refreshed: docs/site/advanced/notes.md "*) pass "--refresh names the second stale page" ;;
  *) fail "--refresh names the second stale page (got: $out)" ;;
esac
case "$out" in
  *"refreshed: docs/site/skills/alpha.md "*"docs-check: refreshed 2 digest(s)") pass "--refresh names the skill page and counts both" ;;
  *) fail "--refresh names the skill page and counts both (got: $out)" ;;
esac
expect_ok "after --refresh the site passes --release" "$d" --release
if [ -x "$notes" ]; then pass "--refresh keeps a page's file mode"; else fail "--refresh keeps a page's file mode ($(ls -l "$notes"))"; fi
if [ "$(grep -v '^source-digest: [0-9a-f]*$' "$d/docs/site/skills/alpha.md")" = "$before" ]; then
  pass "--refresh changes the front-matter digest line and nothing else"
else
  fail "--refresh changes the front-matter digest line and nothing else"
fi
```

The following `out="$(bash "$CHECK" --root "$d" --refresh 2>&1)" || true` block (refresh on a current site) stays as it is.

- [ ] **Step 2: Run to verify the mode check fails**

Run: `bash tests/docs/test-docs-check.sh`
Expected: "--refresh keeps a page's file mode" FAILS (the `mv` leaves the temporary file's 644); the other new checks pass. If the notes page fails the structure or sources checks instead, read `docs-check.sh`'s `requires_sources` and adjust the page until only the mode check fails.

- [ ] **Step 3: Write back over the page**

In `refresh_digests`, replace `mv "$page.refresh-tmp" "$page"` with:

```bash
    # Written back over the page rather than moved, so the page keeps its
    # own mode; a moved temporary file would carry the default one.
    cat "$page.refresh-tmp" > "$page"
    rm -f "$page.refresh-tmp"
```

- [ ] **Step 4: Run to verify it passes**

Run: `bash tests/docs/test-docs-check.sh`
Expected: all checks pass.

- [ ] **Step 5: Show the exit and every-page checks fail against broken copies**

The exit and two-page checks pass against today's script, so each is shown failing against a copy broken in its one way:

```bash
mkdir -p "$TMPDIR/dc"
cp tests/docs/test-docs-check.sh "$TMPDIR/dc/test.sh"
sed -i.bak "s#^CHECK=.*#CHECK=\"$TMPDIR/dc/docs-check.sh\"#; s#^SCRIPT_DIR=.*#SCRIPT_DIR=\"$PWD/tests/docs\"#" "$TMPDIR/dc/test.sh"
# a. --refresh exits 1 after doing its work.
sed 's/^  echo "docs-check: refreshed $count digest(s)"$/&; return 1/' tests/docs/docs-check.sh > "$TMPDIR/dc/docs-check.sh"
bash "$TMPDIR/dc/test.sh" | grep -- '--refresh exits 0'
# b. --refresh stops after the first stale page.
sed 's/^    count=$((count + 1))$/&; break/' tests/docs/docs-check.sh > "$TMPDIR/dc/docs-check.sh"
bash "$TMPDIR/dc/test.sh" | grep -- 'counts both\|second stale page\|passes --release'
rm -rf "$TMPDIR/dc"
```

Expected: (a) prints `[FAIL] --refresh exits 0 (exit 1 ...)`; (b) prints at least one `[FAIL]` among the counting, naming and `--release` checks. Confirm each sed changed a line (`grep -c 'return 1\|; break' "$TMPDIR/dc/docs-check.sh"` before running); if the line it targets has moved, edit the copy by hand. Record both outputs in the report.

- [ ] **Step 6: Commit**

```bash
git add tests/docs/docs-check.sh tests/docs/test-docs-check.sh
git commit -m "fix(docs-check): --refresh keeps a page's mode; its test checks the exit and every page"
```

### Task 4: show-forge's negative case cannot pass without a live frame

**Risk tier:** high — timing logic in the test whose pass is the claim that a shown page cannot forge a choice

**Depends on:** none

**Files:**
- Modify: `tests/communication/test-show-forge.sh:55-79` (`visit`) and `:153-163` (the negative check)

**Interfaces:**
- Consumes: nothing.
- Produces: `visit` sets the globals `MARK_AT` (the half-second check at which the marker was first seen, empty if never) and `ALIVE_TO` (the last check at which Chrome was alive).

**Mirror:** `tests/communication/test-show-forge.sh:65-79`, the current loop and exit handling.

- [ ] **Step 1: Replace `visit`**

Replace the `visit()` function, keeping its comment and adding two sentences to it, with:

```bash
# MARK_AT is the half-second check at which the marker first appeared and
# ALIVE_TO the last check that found Chrome running. When the loop runs to
# its end, its last sleep is followed by one more liveness check, counted as
# check 17, so a Chrome that died in that sleep fails and one that lived
# through it is credited with it.
visit() {
  local exited="" broke="" st i=0
  MARK_AT=""; ALIVE_TO=0
  : > "$T/marker.log"
  HOME="$REAL_HOME" "$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$T/chrome" "$1" >/dev/null 2>"$T/chrome.err" &
  CPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
    i=$((i + 1))
    kill -0 "$CPID" 2>/dev/null || { exited=yes; break; }
    ALIVE_TO=$i
    if [ -z "$MARK_AT" ] && grep -qxF "$2" "$T/marker.log"; then MARK_AT=$i; fi
    grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null && [ -n "$MARK_AT" ] && { broke=yes; break; }
    sleep 0.5
  done
  if [ -z "$exited" ] && [ -z "$broke" ]; then
    if kill -0 "$CPID" 2>/dev/null; then ALIVE_TO=$((i + 1)); else exited=yes; fi
  fi
  if [ -n "$exited" ]; then
    wait "$CPID"; st=$?
    fail "Chrome exited on its own (status $st) during the visit for $2 ($(head -c 200 "$T/chrome.err"))"
  else
    kill "$CPID" 2>/dev/null; wait "$CPID" 2>/dev/null
  fi
  CPID=""
}
```

- [ ] **Step 2: Require two live seconds after the frame rendered**

Replace the negative check (the `if ! grep -qxF /marker-shown.gif ...` block after the last `visit`) with:

```bash
# The frame must stay open at least two seconds (four checks) after its
# marker arrived: a frame closed the moment it rendered could not have
# forged in time, and its silence would prove nothing.
if ! grep -qxF /marker-shown.gif "$T/marker.log"; then
  fail "the shown page's frame never requested its marker, so the absence of a forged choice proves nothing"
elif [ -z "$MARK_AT" ] || [ $((ALIVE_TO - MARK_AT)) -lt 4 ]; then
  fail "the shown page's frame was open for $((ALIVE_TO - ${MARK_AT:-ALIVE_TO})) checks after its marker, under the four that show it cannot forge"
elif grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then
  fail "a page shown through show file forged a choice"
else
  pass "a page shown through show file rendered (marker requested), stayed open two seconds, and cannot forge a choice"
fi
```

- [ ] **Step 3: Show each new check fails when its condition is broken**

These need Chrome, so run them in an unsandboxed shell.

a. Copy the suite: `cp tests/communication/test-show-forge.sh "$TMPDIR/forge-short.sh"`, and in the copy change the loop list in `visit` to `for _ in 1 2 3; do`. Run `bash "$TMPDIR/forge-short.sh"` from the repository root with `SCRIPT_DIR` pointing at the real directory (edit the copy's `SCRIPT_DIR=` line to `SCRIPT_DIR="$PWD/tests/communication"`).
Expected: the last check FAILS with "under the four that show it cannot forge" (or the marker check fails if the frame had not rendered in 1.5 s; either is a failure, not a pass).

b. In a second copy, add `kill "$CPID" 2>/dev/null; sleep 0.2` directly before the new `if [ -z "$exited" ] && [ -z "$broke" ]; then` line.
Expected: a FAIL "Chrome exited on its own ... during the visit".

Delete both copies afterwards. Record both outputs in the task report.

- [ ] **Step 4: Run the real suite**

Run (unsandboxed): `bash tests/communication/test-show-forge.sh`
Expected: `STATUS: PASSED`, or `SKIP` lines if Chrome cannot start (then say so in the report; the task is not done until it has passed once on this host).

- [ ] **Step 5: Commit**

```bash
git add tests/communication/test-show-forge.sh
git commit -m "test(show-forge): fail a visit whose Chrome died in its last sleep, and a frame closed too soon"
```

### Task 5: show-diff covers the two-revision form

**Risk tier:** low — one test line whose text is in this plan

**Depends on:** none

**Files:**
- Test: `tests/communication/test-show-diff.sh:71`

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `tests/communication/test-show-diff.sh:71-72`, the `A..B` and `A...B` check_form lines.

- [ ] **Step 1: Add the case**

Directly before `check_form "A..B reads A and B" ...`, add:

```bash
check_form "A B reads A and B" "added.txt logo.bin modified.txt new name.txt " "$BASE" "$HEAD1"
```

- [ ] **Step 2: Show it fails against a broken copy**

Copy `skills/communication/scripts/show` to `$TMPDIR/show-broken` and in the copy change `[ "$n" -le 2 ]` in `check_args` to `[ "$n" -le 1 ]`. Run the suite with `SHOW` pointed at the copy: copy `tests/communication/test-show-diff.sh` to `$TMPDIR/show-diff-broken.sh`, set its `SHOW=` line to `SHOW="$TMPDIR/show-broken"` and its `SCRIPT_DIR=` line to `SCRIPT_DIR="$PWD/tests/communication"`, and run it from the repository root.
Expected: "A B reads A and B" FAILS. Delete both copies.

- [ ] **Step 3: Run the real suite**

Run: `bash tests/communication/test-show-diff.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 4: Commit**

```bash
git add tests/communication/test-show-diff.sh
git commit -m "test(show-diff): cover the two-revision form"
```

### Task 6: plan-stages runs malformed plans through the default output too

**Risk tier:** low — one test file; the plan holds the complete helper and case

**Depends on:** none

**Files:**
- Test: `tests/sdd/test-plan-stages.sh:101-104` (`bad`) and after line 158

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `tests/sdd/test-plan-stages.sh:101-104`, the current `bad()`.

- [ ] **Step 1: Run every malformed case both ways**

Replace `bad()` with:

```bash
bad() { # <description> <expected stderr fragment> <plan text>
    plan bad "$3"; local o form
    # The default output and --meta read the same plan, so a malformed plan
    # must fail both ways.
    for form in --meta default; do
        if [ "$form" = --meta ]; then graph --meta "$TEST_ROOT/bad.md"; else graph "$TEST_ROOT/bad.md"; fi
        o=$GOUT
        if [ "$GRC" -eq 2 ] && [ -z "$o" ] && printf '%s' "$GERR" | grep -Fq -- "$2"; then pass "$1 ($form)"; else fail "$1 ($form) (rc=$GRC: $o / $GERR)"; fi
    done
}
```

- [ ] **Step 2: Add the Kind-line-after-a-stage-heading case**

After the last `bad` call (`"a kind line on an ordinary heading"`), add:

```bash
bad "a kind line between a stage heading and the next task belongs to no task" "checkpoint heading without a kind line: task 2" '## Stage 1: A

### Task 1: A

**Depends on:** none

## Stage 2: B

**Kind:** checkpoint

### Task 2: Checkpoint: x

**Depends on:** Task 1
'
```

- [ ] **Step 3: Show the new case fails against a broken parser**

The case pins that a stage heading ends the task above it. Copy `skills/subagent-driven-development/scripts/sdd-common.sh` to `$TMPDIR/sdd-common-broken.sh` and, in the copy's `hp_plan_graph` awk rule `/^## Stage [0-9]+: / { ... stage = sn; cur = ""; next }`, delete `cur = "";`. Copy the suite to `$TMPDIR/plan-stages-broken.sh` with `LIB="$TMPDIR/sdd-common-broken.sh"` and `SCRIPT_DIR="$PWD/tests/sdd"`, and run it from the repository root.
Expected: the new case FAILS in both forms (the Kind line is read as Task 1's, so stderr says "kind checkpoint without a Checkpoint: heading: task 1"). Delete the copies.

- [ ] **Step 4: Run the real suite**

Run: `bash tests/sdd/test-plan-stages.sh`
Expected: `STATUS: PASSED`, with each malformed case listed twice.

- [ ] **Step 5: Commit**

```bash
git add tests/sdd/test-plan-stages.sh
git commit -m "test(plan-stages): run malformed plans through the default output, and a kind line after a stage heading"
```

### Task 7: Probe whether git hands a difftool a `..` or absolute path

**Risk tier:** high — settles a path-safety question in `show`, and may add a guard to it

**Depends on:** Task 5

**Files:**
- Probe only, outside the repository: `$TMPDIR/show-probe/`
- Conditional (Step 4): Modify `skills/communication/scripts/show:182`; Test `tests/communication/test-show-diff.sh` (difftool section); re-read `docs/site/skills/communication.md`

**Interfaces:**
- Consumes: Task 5's committed `tests/communication/test-show-diff.sh` (this task appends to the same file).
- Produces: a probe result recorded in the task report for Task 9: for each tree, whether git refused it, the names the stub received, and whether anything was written outside the difftool's temporary directory.

**Mirror:** `tests/communication/test-show-diff.sh:94-99`, the stub difftool configuration.

- [ ] **Step 1: Build the probe repository**

```bash
P="$TMPDIR/show-probe"; rm -rf "$P"; mkdir -p "$P"
git init -q -b main "$P/repo"
git -C "$P/repo" config user.name t; git -C "$P/repo" config user.email t@example.com
printf 'seed\n' > "$P/repo/a.txt"; git -C "$P/repo" add a.txt; git -C "$P/repo" commit -qm base
BASE=$(git -C "$P/repo" rev-parse HEAD)
big=$(seq 1 60 | git -C "$P/repo" hash-object -w --stdin)
seedb=$(git -C "$P/repo" rev-parse HEAD:a.txt)
# crafted <name>: a commit on BASE whose tree holds a.txt and <name>, 60 lines.
crafted() {
  local tree
  tree=$( { printf '100644 %s\0' "$1"; printf '%s' "$big" | xxd -r -p; printf '100644 a.txt\0'; printf '%s' "$seedb" | xxd -r -p; } \
    | git -C "$P/repo" hash-object -t tree --literally -w --stdin) || return 1
  git -C "$P/repo" commit-tree "$tree" -p "$BASE" -m "crafted $1"
}
DOTDOT=$(crafted ..); SLASH=$(crafted /probe-abs)
echo "dotdot=$DOTDOT slash=$SLASH"
```

Expected: two commit ids. If `hash-object` refuses either tree, record the refusal; that tree's question is answered (git will not store it).

- [ ] **Step 2: Point a recording stub at it**

```bash
printf '%s\n' '#!/bin/sh' "find \"\$1\" \"\$2\" > \"$P/stub.log\" 2>&1" 'exit 0' > "$P/stub.sh"; chmod +x "$P/stub.sh"
git -C "$P/repo" config diff.tool stubtool
git -C "$P/repo" config difftool.stubtool.cmd "$P/stub.sh \"\$LOCAL\" \"\$REMOTE\""
ls -la "$P" "$TMPDIR" > "$P/before.ls"
```

- [ ] **Step 3: Run `show diff` against each tree**

For each of `$DOTDOT` and `$SLASH`:

```bash
rm -f "$P/stub.log"
( cd "$P/repo" && timeout 30 bash "$OLDPWD/skills/communication/scripts/show" diff "$BASE" "<commit>" ); echo "rc=$?"
cat "$P/stub.log" 2>/dev/null
ls -la "$P" "$TMPDIR" > "$P/after.ls"; diff "$P/before.ls" "$P/after.ls"
ls -la / | grep probe-abs
```

Run it from the repository root so `$OLDPWD` is the repository. Record for each tree: show's output and exit (124 is the timeout), the stub log, the directory diff, and whether `/probe-abs` exists. Expected: either show exits 1 because git refuses the tree, or the stub log lists only names under git's temporary directories.

- [ ] **Step 4: Only if a `..` component or a leading `/` reached the stub, add the guard**

Skip this step when neither name reached the stub, and say so in the report.

In `cmd_diff`, after the `conflicts=` line, add:

```bash
  # A name with a .. component or a leading / could let a difftool write
  # outside its temporary directory, so such a diff is reported, not opened.
  unsafe=$(tr '\0' '\n' < "$names" | grep -E '(^|/)\.\.(/|$)|^/' | head -n 1)
```

add `unsafe` to the `local` line of `cmd_diff`, and change the difftool line to:

```bash
  if [ -z "$conflicts" ] && [ -z "$unsafe" ] && difftool "$@"; then echo "viewer=difftool"; else echo "viewer=files"; fi
```

Append to `tests/communication/test-show-diff.sh`, before the `echo "usage"` line, one case for each name kind Step 3 saw reach the stub (`..`, a leading `/`, or both): each rebuilds Step 1's crafted commit for that name inside `$T` with the same `crafted` helper, sets the `stubtool` difftool that logs to `$T/difftool.log`, runs `run_show` on it, and passes only when `$(line 1)` is `viewer=files` and `$T/difftool.log` is empty. A name kind git refused, or that never reached the stub, gets no case. Run the suite before the `show` change (each new case FAILS) and after (it passes). Re-read `docs/site/skills/communication.md` and add one sentence where it describes the difftool, if it describes when one is skipped.

- [ ] **Step 5: Commit (only if Step 4 ran)**

```bash
git add skills/communication/scripts/show tests/communication/test-show-diff.sh docs/site/skills/communication.md
git commit -m "fix(show): report, not open, a diff whose names leave the difftool's directory"
```

With no Step 4, nothing is committed; the report carries the probe results and Task 9 closes the entry with them.

### Task 8: Find the cause of the three state-suite failures

**Risk tier:** high — an investigation whose fix, if made, is in the SDD workspace code that writes durable state

**Depends on:** none

**Files:**
- Read: `tests/sdd/state/test-creation.sh`, `tests/sdd/state/test-hostile-tree.sh`, `tests/sdd/state/test-verify-handoff.sh`, `tests/sdd/state/lib.sh`, `skills/subagent-driven-development/scripts/sdd-dir`, `skills/subagent-driven-development/scripts/sdd-common.sh`
- Conditional: the one file the fix is in, and a regression check beside the failing case

**Interfaces:**
- Consumes: nothing.
- Produces: a root-cause statement with evidence in the task report, and one disposition (fixed here, a Plan B input, or taken to the human partner) for Task 9.

- [ ] **Step 1: Reproduce**

Use hyperpowers:systematic-debugging. Run, in an unsandboxed shell (the state suites write under a temporary cache and run git heavily):

```bash
bash tests/sdd/test-sdd-state.sh test-creation test-hostile-tree test-verify-handoff
```

Expected: the three suites fail, as at d72aa600. Save each failing check's name and output. If all three pass, run them twice more. Three passes are not one of Decision 5's outcomes: stop and report to the human partner (its third outcome), with the node and git versions and the three runs' output.

- [ ] **Step 2: Test the Node 26.14.0 lead first**

Record `node --version` and `git --version`. Find every `node` call on the failing paths (`grep -n 'node ' skills/subagent-driven-development/scripts/sdd-dir skills/subagent-driven-development/scripts/sdd-common.sh tests/sdd/state/lib.sh`). If a failing check goes through one, run that call by hand with the failing inputs and compare its output with what the check expects. If another Node is available (`ls /opt/homebrew/opt | grep node`), re-run one failing suite with it first on `PATH`.

- [ ] **Step 3: Trace the first failing check to its cause**

Follow systematic-debugging's root-cause steps from the first failing check in each suite. State the cause as one sentence with the evidence (the command, the observed output, the expected output).

- [ ] **Step 4: Choose the disposition (spec Decision 5)**

- **Fix here** only when all hold: the fault is in a script or test in this repository; Plan B keeps that file (Plan B removes the branch backend and rewrites `tests/sdd/state`; it keeps the plain backend, `sdd-dir` and `sdd-common.sh`'s ledger code); the fix changes no skill text; it fits this task. Write a regression check that fails first, make the fix, run the three suites and `bash tests/sdd/test-sdd-common.sh`, then stage exactly the fixed file and the file holding the regression check (`git add <fixed file> <regression test file>`; `git status --short` must show nothing else staged) and commit with `git commit -m "fix(sdd): <the cause in a few words>"`.
- **Plan B input** when the fault is in a `tests/sdd/state` file Plan B deletes or rewrites. Commit nothing; the report gives Task 9 the cause and evidence.
- **Human partner** otherwise. Commit nothing; stop the task and report the cause, the evidence and the fix you would propose.

- [ ] **Step 5: Record the full-suite length point**

Add to the report: the three suites' wall-clock times from Step 1's output. Task 9 hands the suite-length entry to Plan B with them.

### Task 9: Hand entries to Plans B and C, and close BACKLOG.md entries

**Risk tier:** standard — edits the audit spec Plans B and C are written from, and the backlog record

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7, Task 8

**Files:**
- Modify: `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md` (end of Parts 4, 5 and 6)
- Modify: `BACKLOG.md`

**Interfaces:**
- Consumes: the commit ids of Tasks 1-6 (`git log --format='%h %s' main..HEAD`), Task 7's probe result and its commit id when Step 4 ran (otherwise none), Task 8's disposition, and the evals plan's merge commit (`git -C evals log --format=%h -1 main`).
- Produces: nothing other tasks use.

**Mirror:** `BACKLOG.md:5`, an existing status line.

- [ ] **Step 1: Add the BACKLOG inputs to the audit spec**

At the end of Part 4 (directly before `## Part 5: Review by risk tier`), add:

```markdown
BACKLOG inputs (2026-12-01 backlog sweep): the full offline suite no
longer fits one 2-hour tracked job on this host, and the state suite is the
long part (Plan A's run needed three jobs); the checkpoint's stale retry and
its controller steps have no behavioral test, and the `amend` path they
exercise goes away here; `task-loop.md` must say how to fix a plan when
`task-brief` exits 4 on an unclosed code fence once `amend` is gone.
```

If Task 8's disposition was "Plan B input", append to that paragraph one sentence giving the cause and naming the failing suites. Before `## Part 6: Brainstorming`, add:

```markdown
BACKLOG inputs (2026-12-01 backlog sweep): when `bash tests/run-quick.sh
--list` falls back to `tests/run-offline.sh`, an implementer following the
SDD templates runs the full suite per task and the controller runs it again
at finish; a resumed Final Review does not check for an existing
`Full suite: green at <HEAD sha>` ledger line and can run the suite again;
the Final Review runs the full suite through the tracked background option,
which is sandboxed on this host, while `docs/testing.md` says the
brainstorm-server suite needs an unsandboxed shell; and six wording slips
in the SDD files and site pages (the BACKLOG.md entry "Six SDD wording slips
left by the final fix wave" lists them).
```

Before `## Part 7: Plans without code bodies`, add:

```markdown
BACKLOG inputs (2026-12-01 backlog sweep): brainstorming's record
instruction says a title and one paragraph but not the `# <title>` line,
blank line, paragraph layout the records follow; and the clause for
old-form record directories reads only the index, which nothing
regenerates, so a new-form record written into such a directory is missed.
```

- [ ] **Step 2: Add status lines to BACKLOG.md**

Give each entry below a line `Status (<today's date>): <text>.` directly after its description paragraph, before `Source:`, matching `BACKLOG.md:5`. Fill each `<sha>` from `git log --format='%h %s' main..HEAD`.

| Entry heading | Status text |
|---|---|
| Changelog check reads one vrzn.toml form | fixed in `<Task 1 sha>`: either quote form and a trailing comment are read |
| Skill-size exception list can grow back | closed without a change: the test already fails any exception name outside the starting three (backlog-sweep spec, decision 2) |
| run-quick log directory removal is untested | covered in `<Task 2 sha>` |
| Duplicate quick-map rules have no comment | commented in `<Task 2 sha>` |
| Stale suite log in a reused run-quick OUT | fixed in `<Task 2 sha>` |
| RUN_QUICK_JOBS=00 passes the check | fixed in `<Task 2 sha>`: only `[1-9][0-9]*` is accepted |
| docs-check --refresh drops a page's file mode | fixed in `<Task 3 sha>` |
| The --refresh fixture can mask a failed refresh | fixed in `<Task 3 sha>` |
| Test coverage gaps from the usability plan | the show-forge, show-diff and plan-stages gaps are covered in `<Task 4 sha>`, `<Task 5 sha>` and `<Task 6 sha>`; the checkpoint's stale retry and controller steps go to Plan B with `amend` (audit spec, Part 4 inputs) |
| show edge case needing a probe | the probe result from Task 7: either "fixed in `<Task 7 sha>`: git passed <which name> to the difftool, and show now reports such a diff" or "closed: <git refused the trees / the stub saw only names under git's temporary directories>; nothing was written outside it" |
| hyperpowers-evals cleanups from the usability campaign | fixed in evals `<evals merge sha>` |
| Full suite runs twice when run-quick falls back | moved to Plan B (audit spec, Part 5 inputs) |
| Full suite line is not a resume guard | moved to Plan B (audit spec, Part 5 inputs) |
| Full suite runs in the sandboxed background | moved to Plan B (audit spec, Part 5 inputs) |
| Six SDD wording slips left by the final fix wave | moved to Plan B (audit spec, Part 5 inputs) |
| task-loop does not point task-brief exit 4 at amend | moved to Plan B (audit spec, Part 4 inputs) |
| Record layout is not spelled out in brainstorming | moved to Plan C (audit spec, Part 6 inputs) |
| Old-form record directories miss records the index does not list | moved to Plan C (audit spec, Part 6 inputs) |
| Plan-removal retry and run-quick untracked files | closed without a change: both fail safe (backlog-sweep spec, decision 3) |
| Pre-existing state-suite failures and full-suite length | Task 8's disposition with its one-sentence cause ("fixed in `<sha>`", "moved to Plan B (audit spec, Part 4 inputs)", or "waiting on a decision: <the cause, or not reproduced on this host>", after the human partner has seen Task 8's report); the suite length moved to Plan B (audit spec, Part 4 inputs) |

Leave these entries without a new status line: "Attribute the b1 router sentinel drop", "Settlement paths the design leaves open", "Re-measure the usability fix wave at the final head", and "Parallel development on the same machine".

Append one new entry at the end of BACKLOG.md (the evals plan's pre-flight ruling, 2026-12-01), with no status line:

```markdown
# 2026-12-01: evals scenario-pinning test fails on main

`evals/test/scenario-pinning.test.ts` ("harness pins are exactly the explicitly intentional scenarios") fails on hyperpowers-evals main at `449c835637`, in and out of the sandbox: the scenarios that pin a harness have drifted from its intentional list (about 40 against 35). Settling it means deciding, scenario by scenario, which pins are intentional. Found by the backlog sweep's evals baseline; that plan's `bun run check` was accepted with this failure.

Source: [docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md), docs/hyperpowers/plans/2026-12-01-backlog-sweep-evals.md (pre-flight)
```

- [ ] **Step 3: Check the result**

Run: `grep -c '^# ' BACKLOG.md` and `grep -c '^Status (' BACKLOG.md`
Expected: the status count is the entry count minus four (b1 attribution, settlement paths, the re-measure and the new scenario-pinning entry have none; the parallel-development entry already has one). Then `bash tests/docs/docs-check.sh` (BACKLOG.md and the spec are not site sources, so it should pass unchanged).

- [ ] **Step 4: Read the diff**

Run: `git diff --stat` and `git diff BACKLOG.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`
Expected: only those two files; in the spec, three added `BACKLOG inputs` paragraphs, one at the end of each of Parts 4, 5 and 6, and no other line changed; in BACKLOG.md, only added `Status (` paragraphs, one per entry in the Step 2 table, each before its entry's `Source:` line, and the one new scenario-pinning entry at the end. These edits have no behavior, so this reading is their verification.

- [ ] **Step 5: Commit**

```bash
git add BACKLOG.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
git commit -m "docs: hand backlog entries to Plans B and C and record the sweep's outcomes"
```
