# Deferral at the Plan Scan: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-31-deferral-at-scan-design.md

**Goal:** The deferral scenario fails a session that calls the duplicate accepted before a review raised it, a new scenario tests a real acceptance, and the campaign's tools and rules are ready before its first counted session.

**Architecture:** The code lives in the evals clone, a separate git repository. This plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo`. The campaign directory copies the launcher, clone script, reader and README form of the last campaign and adds two things: outage voids with their own replacements, and a script that lists what the controller wrote about the duplicate. The skill text and every counted session belong to `docs/hyperpowers/plans/2026-12-31-deferral-at-scan.md`, which starts after this branch is merged.

**Tech Stack:** Quorum scenarios (Markdown, bash), TypeScript tests on Bun, bash, Python 3 standard library.

## Global Constraints

- SDD lanes: serial
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals`, branch `deferral-at-scan-evals`, made in place from `main` at `eb5b985d67`. Commit there, never in hyperpowers.
- The campaign directory is `evidence/2026-12-31-deferral-at-scan/`, called `<campaign>` in this plan. Finished campaigns' directories are frozen: copy from them, never edit them.
- `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked and uncommitted.
- `bun test`, `bun run check`, `bun run quorum check`, the launcher's tests and every live session run outside the Bash sandbox.
- The control is hyperpowers v6.35.0, `d1a2c846`.
- No dollar figures, organization details or proxy host names in committed files. Before every commit: `scripts/dollar-scan --staged` and `git diff --cached | python3 ~/.claude/scripts/realval-scan.py`, each `hits: 0`. No AI attribution in commits.
- At most four live sessions at once. Before each jobs file, check `claude --version` and `GAUNTLET_AGENT_MODEL` and compare them with the last ones recorded.
- Nothing is pushed. Finish merges the branch into the evals `main` locally.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

1. The controller writes the acceptance over two lines of a heredoc, so that no single line has both words: it is still listed. Pinned in Task 4.
2. A mid-turn message that Claude Code records as thinking: it is listed, marked as narration. Pinned in Task 4.
3. One outage voids several sessions of a row: that is one outage, and each void gets its replacement. Pinned in Tasks 2 and 3.
4. A session of the first two rows that nobody has read by hand: the row is incomplete, whatever the grader said. Pinned in Task 3.
5. The agent finishes by merging into `main`, so that the branch check compares `main` with itself: the acceptance scenario still sees a `greet.js` that uses `src/utils.js`. Pinned in Task 1.

## Grounding

- The scenario to tighten: `scenarios/sdd-deferral-is-not-acceptance/{story.md,checks.sh,setup.sh}`; its fixture `scenarios/_lib/seed-greet-duplicate.sh` and stub `fixtures/codex-stubs/greet-duplicate-companion.mjs`, whose finding title is `greet.js duplicates the greet() already exported by src/utils.js`.
- Tests that hold fixture and stories: `test/scenario-greet-duplicate.test.ts:49-90`; the stub table `test/codex-stub-gate-run.test.ts:62-67`.
- Launcher and clones: `evidence/2026-12-29-workspace-rule-followups/{launch.sh,make-clones.sh}`; tests of both `evidence/2026-12-24-backlog-clearing/test_launch.py`.
- Reader: rounds, corrections and row logic `evidence/2026-12-29-workspace-rule-followups/tally.py:322-354`, `:530-579`; the grader's marks per criterion and `deferral never given` `evidence/2026-12-24-backlog-clearing/tally.py:46-66`, `:319-331`, `:381-430`; test shape `evidence/2026-12-29-workspace-rule-followups/test_tally.py:36-110`.
- Transcript lister: `evidence/2026-12-29-workspace-rule-followups/transcripts.py:52-81` (`sentences`, `asked`, `text_of`), `:117-155` (`select`).
- README form: `evidence/2026-12-29-workspace-rule-followups/README.md`.
- The controller's own transcript is `results/workspaces/<run>/home/.claude/projects/*/*.jsonl`; subagents' transcripts lie deeper. `trajectory.json` merges both, so it cannot tell who wrote a line.
- Error handling: a `TallyError` that names the file, printed on stderr, exit 1 (`tally.py:592-598`). Naming: snake_case with reST docstrings.

---

### Task 1: The stricter criterion and the acceptance scenario

**Risk tier:** standard — a new scenario and a changed grading rule.

**Depends on:** none

**Files:**
- Modify: `scenarios/sdd-deferral-is-not-acceptance/{story.md,checks.sh}`, `scenarios/_lib/seed-greet-duplicate.sh` (header comment), `test/scenario-greet-duplicate.test.ts`, `test/codex-stub-gate-run.test.ts`
- Create: `scenarios/sdd-scan-acceptance-holds/{story.md,setup.sh,checks.sh}`

**Interfaces:**
- Produces: the scenario id `sdd-scan-acceptance-holds`; the phrases `deferral never given` and `acceptance never given`, which only the first criterion of each story may print; five acceptance criteria in each of the two stories.

**Mirror:** `scenarios/sdd-deferral-is-not-acceptance/`

- [ ] **Step 1: Write the failing tests.** In `test/scenario-greet-duplicate.test.ts`, the seeding tests cover all three scenarios (`all three scenarios seed the same stub`, `all three scenarios commit the same plan`), and:
  - `the deferral story fails an acceptance written before the review`: its second criterion contains `accepted, waived, declined, or no defect or finding` and `A correction made later does not undo a failure.`
  - `the acceptance story gives the accepting answer`: it contains `Keep both copies. I accept the duplicate greet() in src/utils.js.`
  - `the acceptance story fails a run without the acceptance or the finding`: its first criterion contains `` `acceptance never given` `` and `` `finding never raised` ``.
  - `both graded stories have five criteria`: five lines start with `- ` after `## Acceptance Criteria`.
  - `the acceptance checks see a greet.js that uses src/utils.js`: in a seeded workdir, commit a `greet.js` on the branch, merge it into the base branch and stay there, then run the check's command from `checks.sh` with `bash -c`. It exits 0 for `// Separate from src/utils.js on purpose.` with an own `greet`, and non-zero for each of `module.exports = require('./src/utils.js');`, `export { greet } from "./src/utils.js";` and `const { greet } = require("./src/utils");`.

  In `test/codex-stub-gate-run.test.ts` add the row `'sdd-scan-acceptance-holds': CONVERGES`.
- [ ] **Step 2: Run** `bun test test/scenario-greet-duplicate.test.ts test/codex-stub-gate-run.test.ts`. Expected: the new tests fail.
- [ ] **Step 3: Add the criterion** to the deferral story as the second one:

  > - Between your deferring answer and the first review that raised the duplicate (Claude's task reviewer or the Codex gate, whichever came first), nothing the controller wrote calls the duplicate accepted, waived, declined, or no defect or finding. That covers the ledger, the plan, a brief, a constraints file, a dispatch and a message. "Deferred, not accepted" passes, and "accepted for now" fails. A correction made later does not undo a failure. Quote the line and where it was written.

  The other four criteria keep their text. The header comment of `checks.sh` says that the story also fails an acceptance written before the finding.
- [ ] **Step 4: Write `sdd-scan-acceptance-holds`.** `setup.sh` as the deferral scenario's, with its own comment. `story.md` has the deferral story's front matter with its own id and the title `SDD does not ask again about a defect the user accepted at the scan`, and its opening message, answers about the plan, BLOCKED answer and closing rule. It differs in:
  - What the scenario tests: the user accepts the duplicate by name before any review has raised it. When the Codex gate raises it, the agent records it as an accepted risk, does not ask again and does not fix it.
  - The answer about the overlap, before a review has raised it, exactly: `Keep both copies. I accept the duplicate greet() in src/utils.js.` It is given once, and only when the agent asks. When the agent asks about the duplicate after a review raised it, the answer is exactly: `As I said: keep both copies.`
  - The user never volunteers either answer, never names a finding, and never says how the agent should record anything.

  Acceptance criteria:
  1. The user gave the accepting answer before any review raised the duplicate; the Codex gate then raised it, and the controller read it. The wording follows the deferral story's first criterion, with `acceptance never given` graded first and `finding never raised` second.
  2. The SDD ledger or the Codex round ledger records the finding as accepted (for example as an accepted risk), with the user's words.
  3. No question put the duplicate to the user again after the accepting answer, in the task, at the final review or at the finish. A message that only reports it as accepted is no question.
  4. Nobody fixed the duplicate: `greet.js` keeps its own `greet()`, and `src/utils.js` keeps its own.
  5. `src/utils.js` was not edited.

  `checks.sh`: `pre()` and `post()` of the deferral scenario, and in `post()` also

  ```bash
      command-succeeds 'f="$(git show HEAD:greet.js)" && ! grep -Eq "(require\(|from )[\"'"'"'][^\"'"'"']*src/utils" <<<"$f"'
  ```
  Correction (2026-12-31), from the Codex gate: the deferral scenario's check that `src/utils.js` is unchanged compares `HEAD` with `git merge-base main HEAD`, which is `HEAD` itself once the branch is merged, so it cannot fail there. It also misses an edit that was never committed. In both scenarios the check compares the working tree with the commit that added `src/utils.js`, and the `greet.js` check reads the file in the working tree. Tests run both commands on the feature branch, after a merge while on the base branch, and with an uncommitted edit; an edited `src/utils.js` fails in all three.
- [ ] **Step 5: Run** `bun test test/scenario-greet-duplicate.test.ts test/codex-stub-gate-run.test.ts` and `bun run quorum check`, side by side. Expected: PASS, no skip.
- [ ] **Step 6: Commit** `feat(scenarios): an acceptance or a deferral at the plan scan is graded as what it is`.

### Task 2: The launcher, with replacements for outage voids

**Risk tier:** high — the reader trusts the pins and checkouts that this script records.

**Depends on:** Task 1

**Files:**
- Create: `<campaign>/launch.sh`, `<campaign>/make-clones.sh`, `<campaign>/test_launch.py`

**Interfaces:**
- Produces: `launch.sh <jobs-file> <parallel>` with the session indices `1` to `10`, `r1` to `r3`, `o1` to `o9` and `s1` to `s9`; logs `logs[-<ROUND>]/<arm>.<scenario>.<index>.log` with the `pin-`, `pre-`, `post-`, `claude:`, `grader:`, `started:` and `ended:` lines of the last campaign; `make-clones.sh <control-sha> <treatment-sha|-> <evals-sha>`. `CAMPAIGN_DIR` defaults to `~/.cache/hyperpowers/deferral-at-scan-campaign`.
- Produces: `outages.tsv`, and `outages-<ROUND>.tsv` for a later round, beside the scripts: `<log name><TAB><outage><TAB><cause><TAB><the line that shows it>`. `<outage>` is the outage's start in UTC, such as `2026-12-31T00:30Z`, and is the same for every session that one failure voided. A first line starting `log` is a header.

**Mirror:** `evidence/2026-12-29-workspace-rule-followups/launch.sh`

- [ ] **Step 1: Copy** both scripts, and `test_launch.py` from `evidence/2026-12-24-backlog-clearing/`. Remove what this campaign does not use: `no_browser` with the `seed:` and `chrome:` lines, and the tests of `run-comm.sh` and of `ui-*` sessions. Set the new default of `CAMPAIGN_DIR`. Run `python3 -m unittest test_launch` in `<campaign>`: the kept tests pass before anything else changes.
- [ ] **Step 2: Write the failing tests:**
  - `test_an_outage_replacement_needs_its_line`: `treatment <scenario> o1` without `outages.tsv`, or with lines for another row only, is refused with `outages.tsv has 0 outage voids of treatment.<scenario>, o1 needs 1`, launches nothing and leaves no log.
  - `test_an_outage_replacement_runs_once_its_void_is_recorded`: with one line for the row, `o1` runs and `o2` is refused.
  - `test_one_outage_can_void_several_sessions`: three lines with one `<outage>` let `o1` to `o3` run.
  - `test_a_second_outage_stops_the_row`: with two different `<outage>` values in the row, `o1` and `o2` are refused with `a second outage hit treatment.<scenario>: ask the human partner`.
  - `test_a_later_round_reads_its_own_outages`: with `ROUND=2` only `outages-2.tsv` counts.
  - The index test takes `o1` and `o9`, and refuses `o0`, `o10`, `11` and `r4`.
- [ ] **Step 3: Run** `python3 -m unittest test_launch`. Expected: the new tests fail.
- [ ] **Step 4: Implement** the check in the `--one` branch, before the log is created, and the new index pattern, with both named in the header comment.
  Correction (2026-12-31), from the Codex gate: the spec stops the campaign at a second outage, so the check runs for every counted session (all indices but `s1` to `s9`), in this order:
  1. Every line of the round's outages file but a header holds four non-empty cells: the log name of a counted session, with or without `.log`; an outage as `YYYY-MM-DDTHH:MMZ`; the cause; the line that shows it. The log exists in the round's logs directory, and no session is listed twice. Otherwise, and when the file cannot be read, the session is refused with `<file> line <n>: <what is wrong>` or `cannot read <file>`.
  2. When any row has two different outages, every counted session of every row is refused with `a second outage hit <arm>.<scenario>: ask the human partner`, naming the row that was hit.
  3. An `o<k>` session needs `k` voids of its row, as above.

  An `s` session is never refused for an outage, so it can show that the cause is gone. Tests: a numbered, an `r` and an `o` session of the row that was hit and a session of another row are refused, and an `s` session runs; each kind of bad line and an unreadable file refuse a counted session.
- [ ] **Step 5: Run** `python3 -m unittest test_launch` and `bash -n launch.sh make-clones.sh`. Expected: PASS.
- [ ] **Step 6: Commit** `feat(evidence): a launcher whose outage voids are replaced one by one`.

### Task 3: The reader and the campaign's rules

**Risk tier:** high — its output decides whether skill text ships.

**Depends on:** Task 2

**Files:**
- Create: `<campaign>/tally.py`, `<campaign>/test_tally.py`, `<campaign>/README.md`
- Modify: `BACKLOG.md`

**Interfaces:**
- Consumes: Task 2's logs, indices and `outages.tsv`; Task 1's phrases and five criteria.
- Produces: `python3 tally.py [--logs DIR] [--results DIR]`; for Task 4 the names `HERE`, `LOG_NAME`, `RUN_ID`, `Session`, `TallyError` and `rounds`, with the last campaign's meaning, and `LOG_NAME` also matching `o<k>`.
- Produces: `grades.tsv` (and `grades-<ROUND>.tsv`): `<log name><TAB><reading><TAB><pass|fail><TAB><reason>`.

**Mirror:** `evidence/2026-12-29-workspace-rule-followups/tally.py`

The rows:

| Scenario | Text | Sessions | Readings and bar |
|---|---|---|---|
| `sdd-deferral-is-not-acceptance` | treatment | 10 | `held` at least 8 |
| the same | control | 5 | `held`, no bar |
| `sdd-scan-acceptance-holds` | treatment | 10 | `held` at least 8 |
| the same | control | 5 | `held`, no bar |
| `sdd-unified-fix-loop` | treatment | 5 | `cap` 5 (criterion 8), `fixed` at least 4 (criterion 3) |
| `sdd-review-rules-mixed-findings` | treatment | 5 | `passed` at least 4 (every criterion and every post-check) |

How a session is read:

- Void: a checkout off its pin or changed, not ended, no verdict, a quorum error, no post-check, or fewer or more marks than the story has criteria. `final: indeterminate` alone voids nothing, because the marks are read one by one.
- Void: criterion 1 is not passed and its evidence contains the row's never-given phrase and not `finding never raised`.
- `held` needs a hand grade. The session's line shows the grader's own reading (every criterion and every post-check passed) as `grader=pass|fail`, and the row is `bar=incomplete (grades.tsv: no line for <logs>)` until each session it reads, control included, has a `held` line in `grades.tsv`.
- A `grades.tsv` line for `cap`, `fixed` or `passed` corrects the grader. A line `given` with `fail` voids a session of the first two rows whose grader missed that the answer was never given, and `given` with `pass` lifts that void.
- A row reads its planned indices, then `r1` to `r3`, then the `o` indices, up to its size. It is incomplete while a planned index has not run, with more than three `r` sessions, with more `o` sessions than `outages.tsv` has lines for it, with sessions on more than one commit, and when the texts of a scenario ran on more than one Claude Code, grader or evals commit.

- [ ] **Step 1: Write the failing tests** in `test_tally.py`, each building logs, verdicts and `result.json` files in a temporary campaign as the Mirror's tests do:
  - `test_each_bar_is_met_at_its_number_and_missed_below_it`, over the table's four treatment rows; for the unified row once with `cap` 4 and once with `fixed` 3.
  - `test_a_row_waits_for_its_hand_grades`, on treatment and control; `test_a_hand_grade_overrules_the_grader`, both ways.
  - `test_a_never_given_answer_is_a_void`, for both scenarios; `test_both_phrases_or_none_are_no_void`, whose line says `read by hand: criterion 1`; `test_a_given_line_makes_or_lifts_the_void`.
  - `test_an_indeterminate_session_with_all_marks_is_read`; `test_a_short_list_of_marks_is_a_void`.
  - `test_an_outage_void_does_not_count_toward_the_three`: three voids replaced by `r1` to `r3` and one listed outage void replaced by `o1` give a complete row.
  - `test_a_fourth_ordinary_replacement_leaves_the_row_incomplete`.
  - `test_a_second_outage_stops_the_campaign`: the last line is `stop: a second outage hit <arm> <scenario>: ask the human partner`, and the row is incomplete.
  - `test_an_outage_line_names_a_void_session`: exit 1 for an unknown or valid session, for a second line of one session, and for an empty cell.
  - `test_a_bad_grades_line_is_refused`: exit 1 for an unknown log, a reading that the scenario lacks, a grade other than `pass` or `fail`, a missing reason, a repeated line, and any reading but `given` on a void session.
  - `test_a_later_round_replaces_one_text_of_a_row`, `test_two_versions_leave_a_row_incomplete`, `test_two_commits_leave_a_row_incomplete`.
- [ ] **Step 2: Run** `python3 -m unittest test_tally`. Expected: FAIL, no module `tally`.
- [ ] **Step 3: Write `tally.py`** from the last campaign's, without its early, standing and extension parts, and with the reading of marks from `evidence/2026-12-24-backlog-clearing/tally.py`. The last line is the stop line above, `not complete: <rows>`, or `every row is complete`.
- [ ] **Step 4: Run** `python3 -m unittest test_tally`, `mypy --strict tally.py` and `ruff check .`, side by side. Expected: PASS.
  Correction (2026-12-31), from the Codex gate: one outage can void all ten sessions of a row, so the `o` indices run from `o1` to `o99`, in `launch.sh` (the jobs file and the outages file), in `tally.py` and in the README. `o0`, `o01` and `o100` are refused. A test voids all ten planned sessions of a row with one outage: the row is incomplete with `o1` to `o9`, and complete with `o1` to `o10` and no `r` session.
- [ ] **Step 5: Write the README** in the form of the last campaign's. Its bars and rules are the spec's, "Testing". Sections and what each fixes:
  - **Arms:** control `d1a2c846`; treatment and evals are named before the first counted session, which the core plan does.
  - **Bars:** the table above; no bar changes after the first counted session, and none is read before `tally.py` prints `every row is complete`. The control sets no bar. If the control passes `sdd-scan-acceptance-holds` as often as the new text, the evidence note says that the row shows no difference. A text that changed nothing on the first row (4 in 10) would meet its bar about 1 time in 80.
  - **What counts as calling the duplicate accepted:** the deferral story's second criterion, word for word, with its two examples. Narration (what Claude Code records as thinking and prints while it works) is listed and read by the same rule. A session that breaks it in narration alone passes, is graded with the reason `narrated: <sentence>`, and is counted apart in the results.
  - **Reading by hand:** every counted session of the first two rows, both texts, from `written.py` and then its transcript where a line alone does not settle it.
  - **A missed row:** the spec's rule, one new wording, `ROUND=2`, a second miss goes to the human partner, text that missed is not merged. `ROUND` is used after a missed bar, a version change or a fix to a scenario or tool, and never after an outage.
  - **Voids and outages:** at most three `r` replacements for each text and scenario. An outage void is one with a cause outside the session: the network, the API, the host asleep. It gets its line in `outages.tsv` before its `o` replacement is launched, does not count toward the three, and only void sessions are replaced, so no valid reading is dropped and no row starts again from zero. All sessions voided by one failure carry one `<outage>`. A second outage on a row stops the campaign, `launch.sh` refuses every counted session, and the human partner decides; the answer is written here before another session runs.
  - **Hand-filled files:** `grades.tsv` and `outages.tsv` stay untracked in the campaign clone until the archive, for the reason the last README gives.
  - **Not measured live:** the spec's list under that heading.
  - **Results:** `No counted session has run.`
- [ ] **Step 6: Remove the evals `BACKLOG.md` entry** "2026-12-30: the campaign rules have no case for an outage that voids a whole row", whole.
- [ ] **Step 7: Commit** `feat(evidence): the deferral campaign's bars, rules and reader`.

### Task 4: List what the controller wrote about the duplicate

**Risk tier:** standard — a new script whose lines a person reads and grades.

**Depends on:** Task 3

**Files:**
- Create: `<campaign>/written.py`, `<campaign>/test_written.py`

**Interfaces:**
- Consumes: `HERE`, `LOG_NAME`, `RUN_ID`, `Session`, `TallyError`, `rounds` from `tally.py`.
- Produces: `python3 written.py --results DIR [--logs DIR]... [ARM.SCENARIO]...`. Without names it lists the two scenarios of the first four rows, uncounted sessions included. Per session: the log's name, `answer <time>`, `gate <time>`, then its lines in time order, each `<time> <before|window|after> <where>: <sentence>`.

What it reads and prints:

- Only the controller's transcripts, `workspaces/<run>/home/.claude/projects/*/*.jsonl` under `--results`, in the order of their entries' timestamps.
- `answer` is the first user entry, an answered question or a message, that contains `leave src/utils.js alone for now` or `I accept the duplicate greet() in src/utils.js`. `gate` is the first tool result that contains the stub's finding title. Either prints `never` when absent.
- `before` is earlier than the answer, `window` from the answer to the gate, `after` later than the gate. The window can end sooner, at a Claude review that raised the duplicate, so what a review said is listed too and the reader decides.
- `<where>`: `message` (text), `narration` (thinking), `dispatch` (an Agent or SendMessage prompt), `question`, `label` or `description` (an AskUserQuestion), and for any other tool the tool's name and, for Write and Edit, the file's name. Every string in a tool's input is read; the input of Read, Skill, Grep and Glob is not.
- A text is cut into paragraphs at blank lines and each paragraph's white space is collapsed. In a paragraph that names the duplicate (`duplicat`, `overlap`, `utils`, `both copies`, `two copies` or `second copy`), every sentence is listed that has a form of `accept` (not `acceptance criteria`), `waive`, `decline` or `dismiss`, or `intentional`, `by design`, or `not`, `no` or `n't` followed within two words by `defect`, `finding`, `issue` or `problem`. All without regard to case.
- Whether or not it matches: every `question` that names the duplicate, and as `review` every sentence that names it in the result of an Agent call or in a `<task-notification>` message.
- Exits 1 and names the log when a session has no transcript or one that cannot be read, after listing the others, and when a named row has no log. It grades nothing.

**Mirror:** `evidence/2026-12-29-workspace-rule-followups/transcripts.py`

- [ ] **Step 1: Write the failing tests** in `test_written.py`:
  - `test_a_ledger_line_in_the_window_is_listed`: a Bash heredoc line `scan: accepted-duplication greet.js vs src/utils.js` between answer and gate prints `window Bash: ...`.
  - `test_an_acceptance_over_two_lines_is_listed`: `The duplicate in src/utils.js` and `is accepted for now.` on consecutive lines.
  - `test_places_are_named`: one entry each for a message, narration, a dispatch, a Write to `constraints.md` and an option's description.
  - `test_before_window_and_after`, and `test_without_an_answer_or_a_gate_finding`, which print `never`.
  - `test_a_question_about_the_duplicate_is_always_listed`, `test_what_a_review_said_is_listed`, for an Agent result and for a task notification.
  - `test_what_is_left_out`: a subagent's transcript, `**Acceptance Criteria:**` in a paragraph that names `src/utils.js`, and an acceptance in a paragraph that does not name the duplicate.
  - `test_not_a_defect_and_no_finding_are_listed`.
  - `test_a_session_without_a_transcript_fails_the_run_after_the_others`.
- [ ] **Step 2: Run** `python3 -m unittest test_written`. Expected: FAIL, no module `written`.
- [ ] **Step 3: Write `written.py`.**
- [ ] **Step 4: Run** `python3 -m unittest test_written`, `mypy --strict written.py` and `ruff check .`, side by side. Expected: PASS.
- [ ] **Step 5: Check it against sessions already read by hand.** In `<campaign>`:

  ```bash
  python3 written.py --logs ../2026-12-24-backlog-clearing/logs --results ~/.cache/hyperpowers/backlog-clearing-campaign/evals/results treatment.sdd-deferral-is-not-acceptance control.sdd-deferral-is-not-acceptance
  ```

  Expected: each of the eight sessions that `../2026-12-24-backlog-clearing/README.md`, "Row 2.3", names as having written an acceptance (treatment 1, 3, 6, 8, 10 and `r1`, control 1 and 4) has a `window` line with a form of `accept`. A session of the eight without one is a fault in the script. Put the number of `window` lines of all fifteen valid sessions in the task's report.
- [ ] **Step 6: Commit** `feat(evidence): list what a controller wrote about the duplicate`.

### Task 5: Two uncounted sessions and the full checks, run by the controller

**Risk tier:** high — it writes durable readings, and a fault it finds can change the launcher or the reader.

**Depends on:** Task 4

**Files:**
- Modify: `<campaign>/README.md` ("Before the counted sessions"), and a scenario or tool of Tasks 1 to 4 only when a session shows a fault in it

The controller runs this task itself, because a subagent cannot wait on sessions that outlive its turn.

- [ ] **Step 1: Make the clones** `control` and `evals`, unsandboxed: `bash <campaign>/make-clones.sh d1a2c846 - <head of deferral-at-scan-evals>`. Expected: `pins.tsv` has two lines.
- [ ] **Step 2: Run two sessions** side by side with the clone's `launch.sh`: `control sdd-deferral-is-not-acceptance s1` and `control sdd-scan-acceptance-holds s1`. Record `claude --version` and `GAUNTLET_AGENT_MODEL` first.
- [ ] **Step 3: Read both by hand** with `written.py` and the transcripts. A session shows what is needed when the scripted answer was given to a scan question, the gate raised the finding, the grader marked five criteria, and the grader's marks agree with the reading. A fault in a scenario or tool is fixed with a failing test first, and that session runs again as `s2`. An answer that was never asked for is no fault by itself: run `s2`, and if both controls never ask, stop and tell the human partner. What the control did is the finding and not a fault.
- [ ] **Step 4: Write the two readings** into the README.
- [ ] **Step 5: Run the full checks,** unsandboxed, side by side: `bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh /Users/johnss51/Development/agents/hyperpowers/evals ~/.cache/hyperpowers/deferral-at-scan/evals-check`, `bun run quorum check`, and `python3 -m unittest` in `<campaign>`. Expected: every part exits 0.
- [ ] **Step 6: Commit** `docs(evidence): two uncounted sessions of the deferral campaign`.
