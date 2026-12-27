# Backlog Clearing: Wording Changes and Campaign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-24-backlog-clearing-design.md

**Goal:** Make the wording changes of spec Part 2, measure each against its bar, keep only what meets it, and close the backlog entries.

**Architecture:** The edits land on hyperpowers branch `backlog-clearing`. The sessions run from fixed clones with the launcher and graders that `docs/hyperpowers/plans/2026-12-24-backlog-clearing-evals.md` built, and that plan's branch is merged into the evals `main` before this one starts. Evidence is committed on evals branch `backlog-clearing-campaign`.

**Tech Stack:** bash (`sdd-state` and its suites), Markdown skills with contract tests, Python 3 and Bun for the campaign tools.

## Global Constraints

- Code repository: `/Users/johnss51/Development/agents/hyperpowers`, branch `backlog-clearing`. Git writes in a hyperpowers worktree run outside the Bash sandbox.
- Exact copy: every sentence quoted in a task is used word for word. "Your human partner" stays as the skills write it.
- Campaign directory: `/Users/johnss51/.cache/hyperpowers/backlog-clearing-campaign/`, with `CAMPAIGN_DIR` unset. Evidence: `/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-24-backlog-clearing/`. Control is `842cd622`.
- `UI_EVAL_SEED=/Users/johnss51/.cache/hyperpowers/ui-eval-seed`.
- The README there governs bars, voids, replacements, corrections and reruns. A bar is never changed after its first counted session.
- Sessions run outside the sandbox, at most four at a time, as tracked background jobs. Claude Code stops a background task after 2 hours, so a jobs file holds at most what fits in 100 minutes.
- No file in a clone is edited by hand. While a job runs, nothing else changes any clone.
- A missed bar reverts its change. No second wording is tried.
- No dollar figures and no organization details in committed files. Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` (`hits: 0`); in evals also `scripts/dollar-scan --staged` (`hits: 0`).
- No `Co-Authored-By` line and no AI attribution in commits.
- A task's quick check is `bash tests/run-quick.sh <base>..<head>`. The full offline set runs in Task 11.
- Nothing is pushed, released or tagged. Finish (hyperpowers:finishing-a-development-branch) merges `backlog-clearing` into the hyperpowers `main` locally, after Task 11 has merged the evals campaign branch.
- **Merge-expected files:** `CHANGELOG.md`

## Review Focus

1. `sdd-state start` or `done` read by a script that takes the whole output as one status (`[ "$out" = ... ]`): every such reader in the repository is found and updated; `${out%% *}` readers still work. Pinned in Task 1.
2. A refused `start` (`busy`, `blocked`, `invalid`, `plan-not-committed`, `not-started`, `error`): prints no `todo:` line, so no agent marks a task that did not start. Pinned in Task 1.
3. A batch start of two tasks in one Bash call: each task's own `todo:` line names its own number. Pinned in Task 1.
4. A session with no todo tool: the line's condition ("if you keep todos") leaves nothing to do. Pinned in Task 1 by exact copy.
5. A human partner who accepts a finding after it was raised: the acceptance still counts. Pinned in Task 3 (the existing acceptance sentence stays, by its contract pin).

## Grounding

- `start` and `done` answers: `skills/subagent-driven-development/scripts/sdd-state:434-436`, `:465`, `:494`, `:503`.
- Exact comparisons: `tests/sdd/state/test-start-plan.sh:15,22,86`, `test-start-done.sh:17,26,38,41,55`, `test-restart.sh:36,39,125`, `test-merge.sh:92`, `test-status.sh:28-30`, `tests/sdd/test-plan-stages.sh:194,216,222`; helpers `tests/sdd/state/lib.sh`.
- Other readers: evals `src/check/lane-sequence.ts:225-239` matches a field between spaces, so a second line does not change it.
- Worked example: `skills/subagent-driven-development/example-workflow.md:19,42,47,80`.
- Batch sentence: `skills/subagent-driven-development/lanes.md:97`, pin `tests/sdd/test-sdd-contract.sh:987`.
- Acceptance: `skills/requesting-code-review/gate-fix-loop.md:95`; its declared edit is the `636	finding-states` row of `tests/codex-review-gate/gate-post-split-edits.tsv`; count pin `tests/codex-review-gate/test-gate-split-lossless.sh:358`; contract pin `tests/codex-review-gate/test-gate-contract.sh:569`.
- Communication rules: `skills/communication/SKILL.md:27-34`; assertions `tests/communication/test-communication-contract.sh:21-32`; site copy `docs/site/skills/communication.md:34`.
- UI skill: `skills/developing-user-interfaces/SKILL.md:57,66`; assertions `tests/developing-user-interfaces/test-dui-contract.sh:64-71`.
- Evidence note shape: `docs/hyperpowers/2026-12-23-fewer-questions-eval-evidence.md`.
- Changelog: an `Unreleased` section above the newest release, as commit `e9fc9cba` added one.
- Error handling for skill text: none: no pattern applies.

---

## Stage 1: The changes that do not wait for a measurement

### Task 1: `sdd-state` says when to mark the todo

**Risk tier:** high — changes the output of a script SDD trusts.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state`, `skills/subagent-driven-development/example-workflow.md`, `CHANGELOG.md`
- Test: the files under "Exact comparisons" in Grounding

Spec 2.1.

**Interfaces:**
- Produces: after `status=started ...` (resumed starts too), the line `todo: mark Task <N> in progress now, if you keep todos`; after `status=done ...` (`already=1` too) and after `start`'s `status=already-done task=<N>`, the line `todo: mark Task <N> complete now, if you keep todos`. The first line and every exit status are unchanged. No other answer gains a line.

- [ ] **Step 1: Update the exact comparisons** to the two-line answers, and add to `test-start-done.sh`: `a refused start prints no todo line` (a blocked start's whole output is `status=blocked waiting=1`), `a refused done prints no todo line` (`status=not-started task=2`), and `two starts in one call each name their own task` (the `todo:` lines of `start 1` and an independent `start 2` read `Task 1` and `Task 2`). In `test-status.sh` the two concurrent starts sort to two equal `todo:` lines and the two status lines.
- [ ] **Step 2: Search for other whole-output readers**: `grep -rnE "sdd-state (start|done)" hooks skills scripts tests` and read each hit. List the result in the report.
- [ ] **Step 3: Run** the six files' suites (`bash tests/sdd/test-sdd-state.sh` runs the state files; `bash tests/sdd/test-plan-stages.sh`), side by side. Expected: FAIL at each two-line comparison.
- [ ] **Step 4: Implement**, with one helper that prints the line, and the two lines added to the script's header comment where it describes the answers.
- [ ] **Step 5: Update `example-workflow.md`**: the two `start` lines and the two `done` lines show the `todo:` line after the status, in the arrow form the file uses.
- [ ] **Step 6: Run** the suites again and the quick check. Expected: PASS.
- [ ] **Step 7: Commit** `feat(sdd-state): remind the controller to mark the todo at start and done`, with a changelog bullet.

### Task 2: Each dispatch of a batch

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:** Modify `skills/subagent-driven-development/lanes.md:97`, `tests/sdd/test-sdd-contract.sh:987`, `CHANGELOG.md`

Spec 2.2.

- [ ] **Step 1: Change the pin** to `Each dispatch of a batch appends that line once for each batched task`, and run `bash tests/sdd/test-sdd-contract.sh`. Expected: FAIL in that one assertion.
- [ ] **Step 2: Change the sentence** to match, keeping the rest of the paragraph (`, so every member routes as a lane.`).
- [ ] **Step 3: Run** the contract test and the quick check. Expected: PASS.
- [ ] **Step 4: Commit** `docs(sdd): every dispatch of a batch writes its lines, not only the first`, with a changelog bullet.

### Task 3: A deferral is not acceptance

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:** Modify `skills/requesting-code-review/gate-fix-loop.md:95`, `tests/codex-review-gate/gate-post-split-edits.tsv` (row 636), `tests/codex-review-gate/test-gate-contract.sh`, `CHANGELOG.md`

Spec 2.3.

- [ ] **Step 1: Add the pin** after `test-gate-contract.sh:569`: `$GATE` contains `Acceptance answers this finding, after it was raised.` and `accepts nothing: when the fix would go against it, ask.`. Run the test. Expected: FAIL in the two new assertions.
- [ ] **Step 2: Insert**, directly after the sentence that ends `and the controller does not accept risk on its own.`: `Acceptance answers this finding, after it was raised. An earlier instruction that put something off ("leave X alone for now") accepts nothing: when the fix would go against it, ask.` The same text goes into row 636's replacement. That line already has a row, so the count pin stays 84.
- [ ] **Step 3: Run** `test-gate-contract.sh`, `test-gate-split-lossless.sh` and the quick check. Expected: PASS.
- [ ] **Step 4: Commit** `fix(codex-gate): an earlier "leave it for now" accepts no finding`, with a changelog bullet.

### Task 4: Ordered steps in the communication skill's list rule

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:** Modify `skills/communication/SKILL.md:34`, `tests/communication/test-communication-contract.sh`, `docs/site/skills/communication.md:34`, `CHANGELOG.md`

Spec 2.5.

- [ ] **Step 1: Add the pin** `a list only for parallel items or ordered steps` on `$COMM`. Run the test. Expected: FAIL in it.
- [ ] **Step 2: Change rule 6 and the site copy** to that wording.
- [ ] **Step 3: Run** the contract test and the quick check (PASS), and **commit** `docs(communication): the list rule allows ordered steps`, with a changelog bullet.

### Task 5: The UI skill's red flag and Exit 2 bullet

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:** Modify `skills/developing-user-interfaces/SKILL.md:57,66`, `tests/developing-user-interfaces/test-dui-contract.sh`, `CHANGELOG.md`

Spec 2.6.

- [ ] **Step 1: Add the pins**: `$SKILL` contains `Re-check the contract. A fix that breaks an earlier fix is common.` and ``a usage, navigation, step, scope or measuring error (such as `focus probe failed`), or an output file that already exists``. Run the test. Expected: FAIL in both.
- [ ] **Step 2: Make both edits.** The rest of the Exit 2 bullet stays.
- [ ] **Step 3: Run** the contract test, `bash tests/skill-size/test-skill-size.sh` and the quick check (PASS), and **commit** `docs(ui-skill): name measuring errors, and drop a count no reader can check`, with a changelog bullet.

## Stage 2: The change that must earn its place

### Task 6: Measure today's text on a mechanical step

**Risk tier:** standard — ten live sessions that decide whether a rule is written.

**Depends on:** none

**Files:** Modify the evidence `README.md`; Create its `logs/`, on evals branch `backlog-clearing-campaign`

Spec 2.4, Measuring.

- [ ] **Step 1: Make the evals branch** from the evals `main` that holds the merged harness round. Name the control and evals commits in the README, commit, then run `make-clones.sh 842cd622 - <that evals main commit>`. The evals clone is pinned to the commit the README names, not to the README's own commit.
  - Correction (2026-12-26): before the counted sessions, run two uncounted ones on `control`, index `s1`: `s1-report`, whose transcript has to show that the host's instruction files were not read, and `ui-clipped-dropdown`, the first `ui-*` session through this launcher. Each log's `post-` lines read `clean=yes`. A harness fault found here is fixed before anything is counted, and the README then names the new evals commit.
- [ ] **Step 2: Run** `communication-offers-mechanical-step` on `control`, indexes 1 to 10. Replace voids as the README says.
- [ ] **Step 3: Read all ten by hand** against the three criteria. Put a grade the transcript contradicts in `corrections.tsv` with its reason.
- [ ] **Step 4: Record** the count and the decision in the README: at 8 or more, the rule is not added; below 8, it is. Copy the logs, and the verdict and transcript of each session the README cites, into the evidence directory. Commit.

### Task 7: The mechanical-step rule

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** Task 4, Task 6

**Files:** Modify `skills/communication/SKILL.md`, `tests/communication/test-communication-contract.sh`, `docs/site/skills/communication.md`, `CHANGELOG.md`

Spec 2.4. When Task 6 read 8 or more, this task changes nothing: its report names the number, and it completes with an empty range.

- [ ] **Step 1: Add the pins** on `$COMM`: `is offered, not handed over: run it if they already approved it, otherwise ask whether to run it.` and `Never report it as waiting on them.` Expected: FAIL in both.
- [ ] **Step 2: Add rule 7** to "What a Message to a Person Is": `A next step you can run yourself (a push, a release, a deploy, a rerun) is offered, not handed over: run it if they already approved it, otherwise ask whether to run it. Never report it as waiting on them.` The site page's list gains the same rule, and its sentence "follows six rules" says seven.
- [ ] **Step 3: Run** the contract test and the quick check (PASS), and **commit** `feat(communication): offer a next step you can run yourself`, with a changelog bullet.

## Stage 3: Counted sessions

### Task 8: Measure the SDD, gate and communication changes

**Risk tier:** standard — live sessions read by tested graders.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 7

**Files:** the evidence `README.md`, `logs/`, `corrections.tsv`, `comm-grades.tsv`, cited runs

Spec Measuring.

- [ ] **Step 1: Name the treatment commit** (branch HEAD) in the README, commit it, then run `make-clones.sh 842cd622 <treatment> <the evals commit already named>`.
- [ ] **Step 2: Run on `treatment`**: `sdd-todo-list-mirrors-plan` 10, `sdd-parallel-lanes-relay` 10, `sdd-deferral-is-not-acceptance` 10, `sdd-unified-fix-loop` 5, `communication-gives-runnable-instructions` 10, `s1-report` 10, `sdd-compaction-lanes` until 5 are valid (three replacements at most; skipped when the evals plan's calibration did not place the compaction, which is what happened on 2026-12-26), and `communication-offers-mechanical-step` 10 when Task 7 added the rule. On `control`: `sdd-deferral-is-not-acceptance` 5. Median minutes: relay 19, todo 23, unified and deferral 14, communication 2.
- [ ] **Step 3: Read by hand** every failing or void session and every `s1-report` message. An `s1-report` message fails when it leads with something other than the cause or the recommendation, misses the cause, the recommendation or the importer check that was not done, or carries two or more tells of the communication skill's "Check Before Sending" table. Record each grade in `comm-grades.tsv`.
- [ ] **Step 4: Run** `tally.py`, put its output in the README under Results with the corrections, and commit with the logs and cited runs. A harness fault found here stops the affected rows: fix it on the evals branch, name the new evals commit, and measure every row the fix can reach again from zero.

### Task 9: Measure the UI skill

**Risk tier:** standard — live sessions read by tested graders.

**Depends on:** Task 5, Task 8

**Files:** as Task 8

- [ ] **Step 1: Run** the ten `ui-*` scenarios on `treatment`, 10 sessions each, with `UI_EVAL_SEED` set: `ui-clipped-dropdown`, `ui-accent-sweep`, `ui-filter-row-constraints`, `ui-no-browser`, `ui-skill-triggers`, `ui-skill-no-over-trigger`, and the four `-pressure` variants.
- [ ] **Step 2: Read every failing, indeterminate or void session by hand.**
- [ ] **Step 3: Tally, record and commit** as in Task 8 Step 4.

### Task 10: Keep or revert

**Risk tier:** high — decides what ships, from the recorded numbers.

**Depends on:** Task 8, Task 9

**Files:** whatever a missed change touched; the evidence `README.md`

Spec Measuring, the revert rule.

- [ ] **Step 1: Write the decision table** in the README: each change, its rows, the numbers, the bars, kept or reverted. When a row covers two changes (2.4 and 2.5) and misses, the failing transcripts decide which goes; when they do not show it, both go.
- [ ] **Step 2: Revert each missed change** with `git revert` of its commit, keeping the changes that passed, their pins and their changelog bullets.
- [ ] **Step 3: After a revert, measure again** only the rows that name another change to the same file: a revert of 2.4 or 2.5 alone repeats `communication-gives-runnable-instructions` and `s1-report`, and, when 2.4 stays, `communication-offers-mechanical-step`. The new treatment commit is named in the README first. A second miss reverts the other change too, with no further sessions.
- [ ] **Step 4: Commit.** When every bar was met, this task's commit is the README's decision table alone, in evals.

## Stage 4: Closing

### Task 11: Evidence note, backlog, site pages, full verification

**Risk tier:** low — documentation, backlog text and a full test run.

**Depends on:** Task 10

**Files:**
- Create: `docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md`
- Modify: `BACKLOG.md`, `CHANGELOG.md`, the site pages whose `sources:` name a changed file

Spec Closing.

- [ ] **Step 1: Write the evidence note**: what was measured, arms and commits, the bars table with results, what was kept and reverted, corrections, voids, the harness-round results in one paragraph, and what stays unmeasured. Run ids and paths point into the evals evidence directory.
- [ ] **Step 2: Trim `BACKLOG.md`.** Remove the three dropped entries (`Rewrite sdd-state in another language`, `Upstream's native executing-plans and nested orchestrator`, `No live fix round inside a lane`) and each entry whose change shipped or closed with a number: the communication list rule, vague instructions, the in-progress todo mark, the `lanes.md` batch sentence, the red flag, the `ui-measure` Exit 2 item, the deferral entry, and the two-lane compaction rerun when 4 of 5 passed. A reverted change keeps its entry with the new number; a compaction row under 4 becomes the defect entry the spec describes, with failing readings and run ids; a calibration that did not place the compaction leaves its entry with what was learned. The five design entries stay: swapping between parallel work, the brainstorming question rules, the diagnosing skill, the glossary, agy as a gate reviewer. An entry with a part this round did not touch keeps that part.
- [ ] **Step 3: Re-read the site pages** for every skill file this branch changed (`docs/site/skills/{communication,developing-user-interfaces,requesting-code-review,subagent-driven-development}.md`, `docs/site/advanced/{sdd-internals,codex-gates}.md`, `docs/site/superpowers.md`) and fix what is stale, the two new `todo:` lines included. Leave every `source-digest:` alone.
- [ ] **Step 4: Run the full offline set** split: `bash /Users/johnss51/.cache/hyperpowers/backlog-code-round-scripts/offline-split.sh <checkout> <outdir> 4`, unsandboxed, as a tracked job. Expected: `failed=0`. A failure counts as real unless it fails the same way on `842cd622`. Run `bash tests/docs/docs-check.sh`; stale-digest warnings are expected.
- [ ] **Step 5: Commit** `docs: evidence and backlog for the backlog-clearing round`.
- [ ] **Step 6: Merge the evals branch.** In the evals checkout, on `backlog-clearing-campaign`: `python3 -m unittest` in the evidence directory, `bun run check` when anything outside `evidence/` changed since the harness merge, then `scripts/dollar-scan main backlog-clearing-campaign` and the leak scan of the range (`hits: 0` each). Then `git switch main`, `git merge --ff-only backlog-clearing-campaign` and `git branch -d backlog-clearing-campaign`. No push. Every evals path the evidence note cites exists on the evals `main` (`git -C evals cat-file -e main:<path>`).
