# Quick Check Doubts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-12-quick-check-doubts-design.md

**Goal:** `tests/run-quick.sh` fails on a doubt instead of falling back to the full offline set, and SDD's templates tell the implementer to fix the cause and run it again.

**Architecture:** `run-quick.sh` collects every map doubt, runs (or lists) what the readable rules select, and exits 1; a command doubt exits 2 and runs nothing. The fallback to `tests/run-offline.sh` is deleted. Task 1 carries the script, its three tests and the testing docs; Task 2 carries the three SDD template files, their contract pins and the SDD site page.

**Tech Stack:** bash (run-quick.sh and its shell tests), Markdown (skill text, docs).

## Global Constraints

- A doubt never starts the full offline set, and no map rule may name it, so a per-task check never runs it.
- Map doubt stderr prefix, exact: `run-quick: map doubt: `. Command doubt stderr prefix, exact: `run-quick: `.
- Exit statuses: 0 every suite passed and no doubt (or `--list` with no doubt); 1 a suite failed or a map doubt; 2 usage or a command doubt.
- With a map doubt, a run's last line is `run-quick: <N> suites, <F> failed, <D> map doubt(s)`, followed by ` (logs: <dir>)` when a suite failed. Without a doubt the last line is unchanged from today.
- Log ownership is unchanged: only a log directory the script made itself is removed, and only when no suite failed; a caller-supplied `OUT` is never removed, doubt or not.
- No heredocs in `tests/run-quick.sh` or in the tests under `tests/run-quick/` (`tests/hooks/test-no-heredocs-in-hooks.sh` checks both; fixtures are written with `printf`).
- Site pages' `source-digest:` lines are left alone; the release step refreshes them.
- Evaluation is offline tests only (spec decision 4); no campaign.
- **Merge-expected files:** none

## Review Focus

- A task that adds a file in a directory no rule covers and stages it: the check names that path in a map doubt and exits 1, and the suites for the task's other paths still run (Task 1, "unmatched" list and "map-doubt" run cases).
- A task that deletes or renames a suite the map names: the doubt names the map line and the suite, and the rule's other suites still run (Task 1, "missing suite" list case).
- A path whose only rule lost its only suite: one doubt (the dropped suite), not a second "no rule matches" doubt for the path (Task 1, "only suite missing" list case).
- An invalid `RUN_QUICK_JOBS` or `RUN_QUICK_SLOW_SECS` on a change with a map doubt: still a usage error, exit 2, nothing runs (Task 1, the existing bad-jobs-doubt and bad-slow-secs-doubt run cases, relabelled).
- A caller that reads `--list`'s stdout on a command doubt: stdout is empty, never `tests/run-offline.sh` (Task 1, every command-doubt list case checks empty stdout).

## Grounding

- `tests/run-quick.sh:1-38`: header comment style (usage block, rules, `# exit:` line) to update in place.
- `tests/run-quick.sh:77-113`: `doubt()` plus a function printing either its answer or a reason; the current command-substitution pattern that the rewrite replaces (doubts must survive into the caller, so selection runs in the main shell).
- `tests/run-quick.sh:115-151`: `read_map`'s per-line parse checks and their reasons, the parse rules to keep.
- `tests/run-quick/test-run-quick-list.sh:95-118`: `expect_full`, the helper shape to mirror (status captured, stderr to `$TEST_ROOT/stderr`, a `--- stdout`/`--- stderr` dump on failure).
- `tests/run-quick/test-run-quick-run.sh:300-305`: the run-mode doubt case to rewrite; `run_quick` at `:100`, `has_line` at `:118`, `check` at `:149`.
- `tests/run-quick.sh:215-224,276-284`: log-directory ownership today: only a directory the script made itself (`made_out=1`) is removed, and only after every suite passed; a caller's `OUT` is never removed.
- `tests/run-quick/test-quick-map.sh:31-75,84-93,147-156,205-212`: `list_for`, `selects`, `leaves_out`, the two top-level map checks that compare against `$FULL`, the offline-set reachability check that reads `$FULL` as a path, and the call sites that run `list_for` in a substitution.
- `tests/sdd/test-sdd-contract.sh:1026-1032,1051,1060,1062` (`SITE_SDD=` is set at `:1044`): `assert_contains`/`assert_not_contains` pins on the quick-check text (whitespace is normalized, so a pin may span a line break).
- `skills/subagent-driven-development/implementer-prompt.md:48-61`, `task-reviewer-prompt.md:104-112`, `task-loop.md:166-173`: the fallback text to replace.

---

### Task 1: run-quick.sh fails on a doubt

**Risk tier:** high — `run-quick.sh`'s exit status and output are what every SDD task's per-task check trusts, and Task 2 relies on them

The map test and the testing docs are in this task because `tests/quick-map.tsv` maps `tests/run-quick.sh` to `tests/run-quick/test-quick-map.sh`: changing the script without it would fail this task's own quick check.

**Depends on:** none

**Files:**
- Modify: `tests/run-quick.sh` (header comment `:1-38`, `FULL` `:44`, `doubt`/`changed_paths`/`read_map`/`select_suites` `:77-178`, the fallback `:201-209`, the summary `:261-285`)
- Modify: `tests/quick-map.tsv` (comment `:5-9` only)
- Modify: `docs/testing.md` (the `tests/run-quick/` row `:36` and the doubt paragraph `:108-115`)
- Modify: `docs/site/advanced/testing-skills.md:20`
- Test: `tests/run-quick/test-run-quick-list.sh`
- Test: `tests/run-quick/test-run-quick-run.sh`
- Test: `tests/run-quick/test-quick-map.sh` (`:13`, `:31-93`, `:147-156`, `:205-212`)

**Interfaces:**
- Produces: the stderr lines, exact:
  - `run-quick: map doubt: no rule matches <path>`
  - `run-quick: map doubt: map line <n> does not parse (<why>): <line>`, `<why>` one of `no tab`, `more than one tab`, `no glob`, `no suite`
  - `run-quick: map doubt: map line <n> names <suite>, which is not a file`
  - `run-quick: map doubt: map line <n> names tests/run-offline.sh, which a per-task check never runs` (checked before existence, so it fires whether or not the file exists)
  - command doubts keep today's reasons after `run-quick: `: `range <r> is not <base>..<head>`, `git cannot resolve <ref>`, `git diff <range> failed`, `no merge base with main`, `git diff against the merge base failed`, `no path list at <file>`, `no map at <file>`, `always-run suite <path> is not a file`
- Produces: exit statuses and summary line as in Global Constraints. Task 2 relies on these exactly.

**Mirror:** `tests/run-quick/test-run-quick-list.sh:95-118` for the new list helpers.

- [ ] **Step 1: Rewrite the list test's doubt cases**

In `test-run-quick-list.sh`, delete `FULL` and `expect_full`, and add two helpers:
- `expect_doubt LABEL DIR WANT COUNT REASON... [-- ARGS...]`: `--list` exits 1, stdout equals `WANT`, stderr has exactly `COUNT` lines starting `run-quick: map doubt: `, and for each `REASON` a line `run-quick: map doubt: <REASON>`.
- `expect_command_doubt LABEL DIR REASON [ARGS...]`: `--list` exits 2, stdout is empty, stderr has a line starting `run-quick: ` that contains `REASON`.

Every existing `expect_full` call becomes one of these:

| Case (existing label, reworded "selects the full set" to "is a map doubt"/"exits 2") | Call |
|---|---|
| rename-out (`lib/x.txt` to `other/x.txt`) | `expect_doubt`, WANT `$(expected tests/a.sh tests/c.sh)`, COUNT 1, `no rule matches other/x.txt` |
| unmatched `other/z.txt` alone | WANT `$(expected)`, COUNT 1, `no rule matches other/z.txt` |
| unmatched plus `src/two.txt` | WANT `$(expected tests/a.sh)`, COUNT 1, same reason |
| no-tab map with `--paths-from` listing `src/two.txt` and `lib/x.txt` | WANT `$(expected tests/a.sh)`, COUNT 2, `map line 2 does not parse (no tab): lib/* tests/c.sh` and `no rule matches lib/x.txt` |
| two-tabs, no-suite, no-glob maps (empty path list) | WANT `$(expected)`, COUNT 1, `map line 1 does not parse (more than one tab)` / `(no suite)` / `(no glob)` (match the reason up to the colon) |
| missing suite: map `src/*` -> `tests/a.sh tests/missing.sh`, paths `src/two.txt` | WANT `$(expected tests/a.sh)`, COUNT 1, `map line 1 names tests/missing.sh, which is not a file` |
| absent map | `expect_command_doubt`, `no map at` |
| always-run suite removed | `expect_command_doubt`, `always-run suite tests/skill-size/test-skill-size.sh is not a file` |
| bad base, bad head, not a range, no `main` branch, absent `--paths-from` | `expect_command_doubt` with today's reasons |

Add these new cases:
- "every unmatched path is reported": paths `other/z.txt` and `other/y.txt` give COUNT 2, both reasons, WANT `$(expected)`.
- "a path listed twice is reported once": paths `other/z.txt` twice give COUNT 1.
- "a rule whose only suite is missing still matches its paths": map `src/*` -> `tests/missing.sh`, paths `src/two.txt` give WANT `$(expected)`, COUNT 1, reason `map line 1 names tests/missing.sh, which is not a file`.
- "a suite named twice on one line is reported once": map `src/*` -> `tests/missing.sh tests/missing.sh` gives COUNT 1.
- "a rule naming the full set is a map doubt": map `src/*` -> `tests/a.sh tests/run-offline.sh` (no such file in the fixture), paths `src/two.txt` give WANT `$(expected tests/a.sh)`, COUNT 1, reason `map line 1 names tests/run-offline.sh, which a per-task check never runs`.
- "a range whose diff fails exits 2": in a fresh fixture, commit a change on `work`, then delete the loose object file of `work`'s root tree (`git rev-parse work^{tree}`, path `.git/objects/<first 2>/<rest>`); `expect_command_doubt` with `main..work` and reason `git diff main..work failed`. Check first that `git rev-parse --verify work^{commit}` still succeeds, so the case reaches the diff.
- "a merge-base diff that fails exits 2": in a fresh fixture, delete the loose object file of `main`'s root tree; `expect_command_doubt` with no range and reason `git diff against the merge base failed`.
- Both helpers fail the case when stdout contains the line `tests/run-offline.sh`.

The `--paths-from` arguments go after `--` in `expect_doubt` so the variable-length reason list stays unambiguous.

- [ ] **Step 2: Rewrite the run test's doubt cases**

In `test-run-quick-run.sh`, replace the `full-set` case (`:300-305`) with:
- `map-doubt`: change `src/none.txt` and `src/ok.txt`; `run_quick_split`; check exit 1, stdout has `PASS tests/ok.sh (`, stdout has the line `run-quick: 6 suites, 0 failed, 1 map doubt(s)`, stderr has `run-quick: map doubt: no rule matches src/none.txt`, and `tests/full.ran` does not exist.
- `map-doubt-fail`: change `src/none.txt` and `src/bad.txt` with `OUT="$TEST_ROOT/logs-doubt"`; check exit 1 and the line `run-quick: 6 suites, 1 failed, 1 map doubt(s) (logs: $TEST_ROOT/logs-doubt)`.
- `map-doubt-logs`: change `src/none.txt` and `src/ok.txt` with `TMPDIR="$TEST_ROOT/tmp-doubt"`; check exit 1 and that `$TEST_ROOT/tmp-doubt` is empty afterwards.
- `map-doubt-out`: change `src/none.txt` and `src/ok.txt` with `OUT="$TEST_ROOT/logs-doubt-pass"`; check exit 1 and that `$TEST_ROOT/logs-doubt-pass/tests_ok.sh.log` still exists (a caller's `OUT` is never removed).
- `command-doubt`: `run_quick "$d" nosuch..work`; check exit 2, no line starting `PASS ` or `FAIL ` in the output, and `tests/full.ran` does not exist.
- `diff-doubt`: change `src/ok.txt` on `work` and commit, delete the loose object file of `work`'s root tree as in the list test, `run_quick "$d" main..work`; check exit 2, the line `run-quick: git diff main..work failed`, and no `PASS ` line.

Relabel the `bad-jobs-doubt` and `bad-slow-secs-doubt` cases "on a map doubt"; their checks stay. Update the fixture comment at `:48-50` (`src/none.txt -> no rule, so a map doubt`; the stub `tests/run-offline.sh` stays, to prove it never runs).

- [ ] **Step 3: Rewrite the map test's checks**

In `test-quick-map.sh`, rename `FULL` to `OFFLINE` (still `tests/run-offline.sh`): the offline-set reachability check at `:84-93` reads it as a path and keeps working; every comparison of `--list` output against it goes. `list_for PATH...` runs in the current shell and sets two globals, `list_out` (stdout) and `list_status` (exit status, captured without tripping `set -e`); every caller, including `selects`, `leaves_out` and the call sites at `:147-156` and `:207`, calls it directly and then reads both globals, never through `$(...)` or `<(...)`. Then:
- "the map parses and every suite it names is a file": `--list` with an empty path list exits 0 and stderr has no `run-quick: map doubt:` line.
- "every tracked path matches a rule": `--list` over `git ls-files` exits 0; on failure print stderr.
- `selects` and `leaves_out` require `list_status` 0 instead of `out != $FULL`.
- new "no rule names tests/run-offline.sh": no rule's suite field in `tests/quick-map.tsv` contains the word `tests/run-offline.sh`.
- "a new suite under tests/ that no rule names is a map doubt" (replacing the full-set check at `:207-212`): `list_for tests/sdd/test-unmapped-suite.sh` gives `list_status` 1 and stderr has `run-quick: map doubt: no rule matches tests/sdd/test-unmapped-suite.sh`.

- [ ] **Step 4: Run the three tests to verify they fail**

Run: `bash tests/run-quick/test-run-quick-list.sh; bash tests/run-quick/test-run-quick-run.sh; bash tests/run-quick/test-quick-map.sh`
Expected: each ends `FAILED: <n>`, with the new and rewritten cases failing (the script still prints `tests/run-offline.sh` and exits 0 on a doubt).

- [ ] **Step 5: Implement the doubt rules in `tests/run-quick.sh`**

Selection runs in the main shell, not in a command substitution, so the doubts survive. It fills two globals, `selected` (newline-separated suites, sorted bytewise, no repeats) and `doubts` (an array of reasons without the prefix, deduplicated, map-line doubts in line order, then unmatched paths in the order they came). A command doubt prints `run-quick: <reason>` on stderr and exits 2 at once. Keep:
- the `RUN_QUICK_JOBS` and `RUN_QUICK_SLOW_SECS` checks before selection (a bad value is exit 2 even on a doubt);
- `read_map`'s parse checks, but a bad line is recorded as a doubt and skipped, not returned on;
- per suite: `tests/run-offline.sh` is a doubt and dropped (checked first), a suite that is not a file is a doubt and dropped, the rule keeps its other suites, and a rule left with none still matches.

Print every doubt as `run-quick: map doubt: <reason>` on stderr before listing or running. `--list` then prints `selected` and exits 1 when there was a doubt, otherwise 0. A run executes `selected` exactly as today and builds the summary from Global Constraints; it exits 1 when a suite failed or there was a doubt. Log ownership is as in Global Constraints: only a directory the script made itself is removed, and only when no suite failed; a caller's `OUT` stays. Delete `FULL` and the `exec bash "$FULL"` branch. Update the header comment: the design reference (`:4-6`) names `docs/hyperpowers/specs/2026-12-12-quick-check-doubts-design.md` for the doubt rules beside the 2026-11-30 spec's Part 2 for the rest, and the doubt paragraph (`:30-35`) and the `# exit:` line (`:37`) say what Global Constraints says.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `bash tests/run-quick/test-run-quick-list.sh; bash tests/run-quick/test-run-quick-run.sh; bash tests/run-quick/test-quick-map.sh; bash tests/hooks/test-no-heredocs-in-hooks.sh; bash tests/shell-lint/test-lint-shell.sh`
Expected: `All run-quick --list tests passed`, `All run-quick execution tests passed`, and the other three pass.

- [ ] **Step 7: See the new map check fail once**

Append the line `x/*<TAB>tests/run-offline.sh` to `tests/quick-map.tsv`, run `bash tests/run-quick/test-quick-map.sh`, and confirm it fails on "no rule names tests/run-offline.sh" and on "the map parses". Remove the line again and confirm `git diff tests/quick-map.tsv` shows no change.

- [ ] **Step 8: Update the map comment and the docs**

`tests/quick-map.tsv:5-9`: a path no rule matches, a line that does not parse, a suite that is not a file and a rule naming `tests/run-offline.sh` are each a map doubt, which fails the quick check until the map is fixed. `docs/testing.md:108-115`: replace "Every doubt selects the full offline set ... `tests/run-offline.sh`." with the two kinds from the spec (map doubts run the readable selection, print `run-quick: map doubt: <reason>` and exit 1; command doubts exit 2 and run nothing) and the summary line with `<D> map doubt(s)`, keeping the sentence that a new suite or top-level path needs a rule. The `:36` row: `test-run-quick-list.sh` covers the selection rules and the doubts. `docs/site/advanced/testing-skills.md:20`: replace "and runs the whole offline set when it is in doubt" with "and fails, naming the cause, when the map does not cover a change".

- [ ] **Step 9: Run the checks**

Run: `bash tests/run-quick.sh`
Expected: its last line is `run-quick: <N> suites, 0 failed` and it exits 0 (the map covers every path this task changed). Then `bash tests/docs/docs-check.sh` prints `docs-check: OK` or only stale-digest warnings.

- [ ] **Step 10: Commit**

```bash
git add tests/run-quick.sh tests/run-quick/test-run-quick-list.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh tests/quick-map.tsv docs/testing.md docs/site/advanced/testing-skills.md
git commit -m "run-quick: fail on a doubt instead of running the full offline set"
```

### Task 2: SDD templates fix the cause of a doubt

**Risk tier:** standard — skill text that changes a behaviour rule in the implementer and reviewer templates

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/implementer-prompt.md:55-60`
- Modify: `skills/subagent-driven-development/task-reviewer-prompt.md:110-112`
- Modify: `skills/subagent-driven-development/task-loop.md:168-173`
- Modify: `docs/site/skills/subagent-driven-development.md:48`
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: Task 1's exit statuses and the `run-quick: map doubt:` prefix.

**Mirror:** `tests/sdd/test-sdd-contract.sh:1026-1032`, the pin style.

- [ ] **Step 1: Rewrite the contract pins**

In `tests/sdd/test-sdd-contract.sh`, delete the pins at `:1027`, `:1051`, `:1060` and `:1062` and add:
- `assert_contains "$IMPL"` with: ``When `run-quick.sh` exits 1 with `run-quick: map doubt:` lines, fix `tests/quick-map.tsv` in this task (a rule for each new path, naming the suites that test it, or the corrected line or suite name) and run the check again.``
- `assert_contains "$IMPL"` with: ``When it exits 2, nothing was selected: fix the cause its message names (a wrong range, or a map the task moved or deleted) and run it again.``
- `assert_contains "$REVW"` with: ``A report whose quick check ended on a map doubt or on exit 2 is incomplete, and a change to `tests/quick-map.tsv` is reviewed like code: a new rule names suites that test the path.``
- `assert_contains "$SDD_TASK_LOOP"` with: ``The per-task check never runs the full offline set: when `run-quick.sh` names a map doubt or exits 2, the implementer fixes the cause in the task and runs the check again.``
- `assert_not_contains` for `fell back` in `$IMPL`, `$REVW` and `$SDD_TASK_LOOP`, and for `run-quick.sh --list` in `$IMPL` and `$SDD_TASK_LOOP`.
- `assert_contains "$SITE_SDD"` (placed after `SITE_SDD=` is set, near `:1046`) with: ``When the quick check reports a map doubt, it fails, and the implementer fixes `tests/quick-map.tsv` in the task and runs it again.``

- [ ] **Step 2: Run it to verify it fails**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the new pins fail and nothing else does.

- [ ] **Step 3: Edit the templates and the site page**

Each new sentence is the pinned text above, verbatim. `implementer-prompt.md`: the two implementer sentences replace everything from "Run `bash tests/run-quick.sh --list` first:" through "fell back." and sit before "When the project names a quick check, the full suite is not yours to run", which stays. `task-reviewer-prompt.md`: the reviewer sentence replaces "A report that says the quick check fell back ... is complete too." `task-loop.md`: the task-loop sentence replaces "When `run-quick.sh --list` printed `tests/run-offline.sh`, ... still waits for Final Review." `docs/site/skills/subagent-driven-development.md:48`: the site sentence replaces "When the quick check falls back to the full offline set, the implementer runs the suites the quick map names for its changed files instead."

- [ ] **Step 4: Run the checks**

Run: `bash tests/sdd/test-sdd-contract.sh; bash tests/sdd/test-sdd-layout.sh; bash tests/docs/docs-check.sh`
Expected: both SDD suites pass; docs-check prints `docs-check: OK` or only stale-digest warnings.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/implementer-prompt.md skills/subagent-driven-development/task-reviewer-prompt.md skills/subagent-driven-development/task-loop.md docs/site/skills/subagent-driven-development.md tests/sdd/test-sdd-contract.sh
git commit -m "sdd: a quick-check doubt is fixed in the task"
```
