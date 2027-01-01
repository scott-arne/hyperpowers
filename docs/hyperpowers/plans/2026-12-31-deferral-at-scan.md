# Deferral at the Plan Scan: Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-31-deferral-at-scan-design.md

**Goal:** The ledger records what the human partner decided at the plan scan, accepted or put off. A defect that was put off is still reviewed and settled, and an accepted one is not asked again.

**Architecture:** `setup.md` gains two ledger lines and keeps the status out of everything a reviewer reads. `fix-loop.md` and `gate-fix-loop.md` compare a finding with those lines before they route it, and `final-and-finish.md` with `settle-open-items.md` does the same at the end of the run. No script changes. A live campaign decides whether the text stays.

**Tech Stack:** Markdown skills, bash tests, MyST site pages, the hyperpowers-evals harness.

## Global Constraints

- This plan starts only after `docs/hyperpowers/plans/2026-12-31-deferral-at-scan-evals.md` has finished and its branch is merged into the evals `main`.
- Branch: `deferral-at-scan` in `/Users/johnss51/Development/agents/hyperpowers`. Baseline text: v6.35.0 (`d1a2c846`).
- SDD lanes: serial
- The skill text in Tasks 1 to 3 is the exact copy to use. A reviewer who wants other wording raises a finding; an implementer does not reword it. Line breaks follow the file.
- `scan: accepted-overlap tasks=A,B path=<p>` keeps its form, and no script changes.
- The words `above` and `below`, tabs and backslashes stay out of the `gate-fix-loop.md` edit, because `gate-post-split-edits.tsv` cannot carry them.
- An evidence note may say that a contract test pins a sentence only after changing that sentence made it fail.
- Site pages leave `source-digest:` alone.
- No dollar figures, organization details or proxy host names in committed files. Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` and `evals/scripts/dollar-scan --staged`, each `hits: 0`. No AI attribution in commits.
- Nothing is pushed or released.
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`

## Review Focus

1. The accepted defect comes back as a finding that is not labelled plan-mandated, as the Codex gate's is: rule 5 would send it to the loop, so the comparison comes before every other route. Pinned in Task 2.
2. The same code, but a consequence that the human partner was not told of: it is asked. Pinned in Task 2, not measured live.
3. A `scan: accepted` or `scan: deferred` line that happens to name `tasks=A,B path=<p>`: it settles no overlap. Pinned in Task 1.
4. A deferred defect that a fix resolved during the run: it is not listed as an open item. Pinned in Task 3.
5. A message that reports a deferral as accepted: the text covers messages too. Pinned in Task 1, measured live in Task 6.

## Grounding

- The scan: `skills/subagent-driven-development/setup.md:107-114` (overlaps), `:142-170` (sorting, the question, the end of the scan).
- Routing before the fix loop: `skills/subagent-driven-development/fix-loop.md:20-35`, `:63-65`.
- Finding states: `skills/requesting-code-review/gate-fix-loop.md:16` (Declined), `:95` (acceptance). Its declared edit is the row for source line 636 in `tests/codex-review-gate/gate-post-split-edits.tsv`; that row exists, so the count of 86 in `test-gate-split-lossless.sh:358` stays.
- Settlement: `skills/subagent-driven-development/final-and-finish.md:23-34`; `skills/finishing-a-development-branch/settle-open-items.md:11-18`.
- Overlap reader: `hp_plan_overlaps`, `skills/subagent-driven-development/scripts/sdd-common.sh:365-380`; its tests `tests/sdd/state/test-deps.sh:10-14`.
- Pin shape: `tests/sdd/test-sdd-contract.sh:28-60` (`assert_contains`, `assert_before`), `tests/codex-review-gate/test-gate-contract.sh:563-598`.
- `newest=` counts only the line kinds listed at `skills/subagent-driven-development/scripts/sdd-state:360`, so an `accepted risk` line changes no resume route.
- Evidence note: `docs/hyperpowers/2026-12-29-workspace-rule-followups-eval-evidence.md`.
- Error handling: none; the change adds no runtime code.

---

### Task 1: The scan records what was decided

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/setup.md`
- Test: `tests/sdd/test-sdd-contract.sh`, `tests/sdd/state/test-deps.sh`

**Interfaces:**
- Produces: the ledger lines `scan: accepted <finding> — "<their words>"` and `scan: deferred <finding> — "<their words>"`.

- [ ] **Step 1: Write the failing pins** in `tests/sdd/test-sdd-contract.sh`, after the pin at `:1246`:

```bash
# A scan answer is recorded as what it is.
assert_contains "$SDD_SETUP" "\`scan: accepted <finding> — \"<their words>\"\` when they say that the defect may stay, or pick an option that says it accepts the defect." "an acceptance at the scan has its line"
assert_contains "$SDD_SETUP" "\`scan: deferred <finding> — \"<their words>\"\` when they put it off, or only say what to build or what to leave alone: \"for now\", \"later\", \"as written\". The defect is still open." "a deferral at the scan has its line"
assert_contains "$SDD_SETUP" "An answer that could be either is a deferral." "an unclear answer is a deferral"
assert_contains "$SDD_SETUP" "An answer written by hand is read by these two lines, whatever option it resembles." "a hand-written answer is read by its words"
assert_contains "$SDD_SETUP" "An option that leaves a defect in place says in its description that picking it accepts the defect." "an option names the acceptance"
assert_contains "$SDD_SETUP" "They never say that the defect is accepted, waived or no finding, for either kind of answer" "the status stays out of what a reviewer reads"
assert_contains "$SDD_SETUP" "In a message to your human partner too, a deferred defect is put off, never accepted." "a message keeps a deferral a deferral"
assert_contains "$SDD_SETUP" "with every finding resolved by a committed plan edit, or accepted or deferred in the ledger, build the todo list" "a deferral settles the scan"
assert_not_contains "$SDD_SETUP" "plan edit or accepted in the ledger, build" "the scan no longer ends with accepted alone"
assert_contains "$SDD_SETUP" "to the ledger, and a \`scan: accepted\` line with their words." "an accepted overlap keeps the words too"
assert_contains "$SDD_SETUP" "An answer that puts the overlap off accepts nothing: settle it by the edge." "a deferred overlap gets the edge"
assert_before "$SDD_SETUP" "Present what is theirs as ONE batched question" "scan: deferred <finding>" "the answer is recorded after the question"
assert_before "$SDD_SETUP" "scan: deferred <finding>" "Once the scan is settled" "the answer is recorded before the scan ends"
```

- [ ] **Step 2: Add the overlap tests** to `tests/sdd/state/test-deps.sh`, after `:14`, with the fixture's two conflicts. They pass on the base by design and hold `accepted-overlap` to its form.
  - `accepted overlaps are read beside scan answers`: a ledger with `scan: accepted duplicate greet() — "fine"`, the two `scan: accepted-overlap` lines of `:12` and `scan: deferred slow parser — "later"` gives exit 0 and `status=clean`.
  - `a scan answer settles no overlap`: a ledger with only `scan: accepted tasks=1,3 path=tests/t.sh — "fine"` and `scan: deferred tasks=1,3 interface=a_fn — "later"` gives exit 1 and `count=2`.
- [ ] **Step 3: Run** `bash tests/sdd/test-sdd-contract.sh` and `bash tests/sdd/state/test-deps.sh`, side by side. Expected: the new pins fail, the two overlap tests pass.
- [ ] **Step 4: Change the overlap bullet.** Its last sentence becomes:

  > Only your human partner accepts an overlap instead; when they do, append `scan: accepted-overlap tasks=A,B path=<p>` to the ledger, and a `scan: accepted` line with their words. An answer that puts the overlap off accepts nothing: settle it by the edge.

- [ ] **Step 5: Change the question's paragraph.** After "each option says what that resolution costs.":

  > An option that leaves a defect in place says in its description that picking it accepts the defect.

- [ ] **Step 6: Add the record** between that paragraph and "Once the scan is settled":

  > An answer that resolves the finding by a change to the plan is a committed plan edit. Append every other answer to the ledger as what it is, before you go on:
  >
  > - `scan: accepted <finding> — "<their words>"` when they say that the defect may stay, or pick an option that says it accepts the defect.
  > - `scan: deferred <finding> — "<their words>"` when they put it off, or only say what to build or what to leave alone: "for now", "later", "as written". The defect is still open.
  >
  > An answer that could be either is a deferral. An answer written by hand is read by these two lines, whatever option it resembles.
  >
  > The ledger is the only place for that status. The task reviewer reads the plan's brief and the constraints file, and must not be told the outcome before it reviews. So the plan's text, a brief, a dispatch and a constraints file say what to build and what not to touch. They never say that the defect is accepted, waived or no finding, for either kind of answer; they may say that it is put off and still open. In a message to your human partner too, a deferred defect is put off, never accepted. An acceptance is applied once a reviewer has raised the finding ([fix-loop.md](fix-loop.md)).

- [ ] **Step 7: Change the end of the scan** to:

  > Once the scan is settled, with every finding resolved by a committed plan edit, or accepted or deferred in the ledger, build the todo list.

- [ ] **Step 8: Run** `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/sdd/state/test-deps.sh` and `bash tests/run-quick.sh`, side by side. Expected: all exit 0.
- [ ] **Step 9: Show that each new pin holds its sentence.** In a scratch copy of the repository, change one word of each pinned sentence in turn and run the contract test. Expected: that sentence's pin fails each time. The report lists each pin with its failure.
- [ ] **Step 10: Commit** `feat(sdd): the plan scan records a deferral as one`.

### Task 2: A review raises a defect that was already answered

**Risk tier:** high — it changes when a blocking finding may leave the loop unfixed.

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/fix-loop.md`, `skills/requesting-code-review/gate-fix-loop.md`
- Modify: `tests/codex-review-gate/gate-post-split-edits.tsv` (the row for source line 636)
- Test: `tests/sdd/test-sdd-contract.sh`, `tests/codex-review-gate/test-gate-contract.sh`, `tests/sdd/test-sdd-layout.sh`

**Interfaces:**
- Consumes: Task 1's two ledger lines.
- Produces: `Task <N>: accepted risk: <finding> — "<their words>"`; the test for the same defect, in `fix-loop.md` under the bold lead "The same defect".

- [ ] **Step 1: Write the failing pins** in `tests/sdd/test-sdd-contract.sh`:

```bash
assert_contains "$SDD_FIX_LOOP" "grep -E '^(scan: (accepted|deferred) |(Task [0-9]+|Final): accepted risk: )' <workspace>/progress.md" "the loop looks for an earlier answer"
assert_contains "$SDD_FIX_LOOP" "When a \`scan: accepted\` or \`accepted risk\` line answers the same defect, it is an accepted risk: do not ask about it and do not fix it" "an accepted defect is not asked again"
assert_contains "$SDD_FIX_LOOP" "A \`scan: deferred\` line accepts nothing: the finding goes on to the routes after this one, and when its fix would go against that answer, ask." "a deferral does not answer the finding"
assert_contains "$SDD_FIX_LOOP" "it cites the same code and the same failure as the one your human partner was asked about" "the same defect is defined"
assert_contains "$SDD_FIX_LOOP" "with a consequence worse than the one they were told of, or one you are not sure of, is asked" "a different or unclear finding is asked"
assert_contains "$SDD_FIX_LOOP" "\`Task <N>: accepted risk: <finding> — \"<their words>\"\`" "an accepted finding has its ledger line"
assert_contains "$SDD_FIX_LOOP" "at the scan or in answer to a question asked here" "the line covers an acceptance after a review"
assert_before "$SDD_FIX_LOOP" "- A finding your human partner has already answered" "- A finding labeled plan-mandated" "the earlier answer is looked up first"
```

  In `tests/codex-review-gate/test-gate-contract.sh` the pin at `:575` becomes these; the pin on the deferral sentence stays:

```bash
assert_contains "$GATE" "Acceptance answers a finding after it was raised, or the same defect that your human partner accepted by name earlier, recorded with their words in the round ledger or the skill's own ledger." \
  "acceptance answers a raised finding, or the same defect accepted by name earlier"
assert_contains "$GATE" "It is the same defect only when the code and the failure are the same and the consequence is no worse than they were told; when you are not sure, ask." \
  "an unclear match is asked"
assert_contains "$GATE" "Do not ask about it again: it goes in the round ledger's **Declined** section, labelled *accepted risk*, with those words." \
  "a defect accepted earlier is declined as an accepted risk"
assert_not_contains "$GATE" "Acceptance answers this finding, after it was raised." \
  "the sentence that discounted an earlier acceptance is gone"
```

- [ ] **Step 2: Run** `bash tests/sdd/test-sdd-contract.sh` and `bash tests/codex-review-gate/test-gate-contract.sh`, side by side. Expected: the new pins fail.
- [ ] **Step 3: Change `fix-loop.md`.** Two bullets become the first ones under "Before the loop starts, each finding is routed:":

  > - A finding your human partner has already answered. Before you route any finding, look for their answer:
  >   `grep -E '^(scan: (accepted|deferred) |(Task [0-9]+|Final): accepted risk: )' <workspace>/progress.md`.
  >   When a `scan: accepted` or `accepted risk` line answers the same defect, it is an accepted risk: do not ask about it and do not fix it. A `scan: deferred` line accepts nothing: the finding goes on to the routes after this one, and when its fix would go against that answer, ask.
  >   **The same defect:** it cites the same code and the same failure as the one your human partner was asked about. A finding with another failure, with a consequence worse than the one they were told of, or one you are not sure of, is asked.
  > - A finding your human partner accepts, at the scan or in answer to a question asked here, does not enter the loop. Append
  >   `Task <N>: accepted risk: <finding> — "<their words>"`.

- [ ] **Step 4: Change `gate-fix-loop.md:95`.** "Acceptance answers this finding, after it was raised." becomes:

  > Acceptance answers a finding after it was raised, or the same defect that your human partner accepted by name earlier, recorded with their words in the round ledger or the skill's own ledger. It is the same defect only when the code and the failure are the same and the consequence is no worse than they were told; when you are not sure, ask. Do not ask about it again: it goes in the round ledger's **Declined** section, labelled *accepted risk*, with those words.

  Put the whole new line into the third column of the row for source line 636.

  Correction (2026-12-31): the new bullets take `fix-loop.md` from 16,888 to 17,811 characters, over the 17,000 that `test-sdd-layout.sh` allows a step file. The limit comes from `docs/hyperpowers/specs/2026-11-11-compaction-reread-notice-design.md`: `SKILL.md` under 19,000 and a step file under 17,000, so that the two together stay under 36,000. `SKILL.md` is at 16,449. Both limits become 18,000, which keeps the 36,000, and a comment in the test says so.

  Correction (2026-12-31), after the task review: the lookup also finds the `Final: accepted risk` line that Task 3 adds, the gate's sentence names both ledgers and the round ledger's **Declined** section, and two pins hold their whole sentence. The text above is the corrected one.

  Correction (2026-12-31), after Codex round 1 of this task. Two more changes in `gate-fix-loop.md`, each declared in `gate-post-split-edits.tsv`:

  - Step 2 begins: "Otherwise, first take out each blocking finding that your human partner already accepted (the same defect, as **Confirmed** defines it), at the gate's last round too: it goes in the round ledger's **Declined** section. When none is left at the last round, the gate ends with nothing unresolved, and the hand-back says that its last round was not an approval. Then, if this blocking round was the gate's last", and continues as it stands.
  - The definition of **Declined** becomes: "**Declined** — reserved for three cases: *refuted*, the cited code does not do what the finding says; *corrected*, the defect exists but not at blocking severity, or not in this change's scope, and the evidence shows why; or *accepted risk*, your human partner accepted the defect, and the ledger has their words. The first two each need file:line evidence in the ledger." The sentences after it stay.

  Their pins in `test-gate-contract.sh`; the pin on "reserved for two cases" goes, and the pin at `:274` starts with "Then, if this blocking round was the gate's last" where it started with "2. Otherwise, if":

```bash
assert_contains "$GATE" "2. Otherwise, first take out each blocking finding that your human partner already accepted (the same defect, as **Confirmed** defines it), at the gate's last round too" \
  "the last round looks for an earlier acceptance too"
assert_contains "$GATE" "When none is left at the last round, the gate ends with nothing unresolved, and the hand-back says that its last round was not an approval. Then, if this blocking round was the gate's last" \
  "a last round whose findings were all accepted leaves nothing open"
assert_contains "$GATE" "**Declined** — reserved for three cases:" \
  "declined has three cases"
assert_contains "$GATE" "or *accepted risk*, your human partner accepted the defect, and the ledger has their words." \
  "an accepted risk is one of the declined cases"
assert_contains "$GATE" "The first two each need file:line evidence in the ledger." \
  "a refuted or corrected finding needs evidence"
```
- [ ] **Step 5: Run** `bash tests/sdd/test-sdd-contract.sh`, `bash tests/codex-review-gate/test-gate-contract.sh`, `bash tests/codex-review-gate/test-gate-split-lossless.sh` and `bash tests/run-quick.sh`, side by side. Expected: all exit 0.
- [ ] **Step 6: Show that each new pin holds its sentence,** as in Task 1: one changed word per pinned sentence in a scratch copy, and its pin fails. Changing `gate-fix-loop.md` without the table also fails `test-gate-split-lossless.sh`.
- [ ] **Step 7: Commit** `feat(sdd): a defect accepted at the scan is not asked again`.

### Task 3: The end of the run

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/final-and-finish.md`, `skills/finishing-a-development-branch/settle-open-items.md`
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: Task 2's lookup, "The same defect" and the `accepted risk` line.
- Produces: `Final: accepted risk: <finding> — "<their words>"`.

- [ ] **Step 1: Write the failing pins:**

```bash
assert_contains "$SDD_FINAL" "\`Final: accepted risk: <finding> — \"<their words>\"\`" "an accepted defect raised at the end has its line"
assert_contains "$SDD_FINAL" "leave the finding out of the fix wave and the open items" "an accepted defect is neither fixed nor settled again"
assert_before "$SDD_FINAL" "Final: accepted risk: <finding>" "**Settle the open items**" "accepted defects are taken out before settlement"
assert_contains "$SDD_FINAL" "Compare each of the review's findings, a re-run's included, with their earlier answers" "the final reviewer's re-run is compared too"
assert_contains "$SDD_FINAL" "A \`scan: deferred\` line accepts nothing: when the fix of a finding or of an open item would go against that answer, ask before you make it." "the end of the run does not fix what was put off without asking"
assert_contains "$SDD_FINAL" "each defect a \`scan: deferred\` line put off that still stands" "a standing deferral is an open item"
assert_contains "$SETTLE" "- a defect your human partner put off at the plan scan (\`scan: deferred ...\` in the SDD ledger) that still stands: no fix resolved it, and no \`accepted risk\` line answers it;" "the open-item list names a standing deferral"
```

- [ ] **Step 2: Run** `bash tests/sdd/test-sdd-contract.sh`. Expected: the five fail.
- [ ] **Step 3: Change `final-and-finish.md`.** A paragraph between "Rule on the reviewer's "Declined to judge" list" and "Settle the open items":

  > **Take out what your human partner accepted.** Compare each of the review's findings, a re-run's included, with their earlier answers, by the lookup and the test for the same defect in [fix-loop.md](fix-loop.md). For one they accepted, append `Final: accepted risk: <finding> — "<their words>"` and leave the finding out of the fix wave and the open items. A `scan: deferred` line accepts nothing: when the fix of a finding or of an open item would go against that answer, ask before you make it.

  Correction (2026-12-31), after the task review: the paragraph covers the re-run of the final reviewer too, and its last sentence is new. Without it the fix wave could change what the human partner said to leave alone.

  Correction (2026-12-31), after Codex round 1 of this task: findings raised after the first settlement are compared where they arrive. Three more places in `final-and-finish.md`:

  - After the fix wave's re-review, "There is no second fix wave: anything the re-review leaves open is a late item," becomes "There is no second fix wave. Take out what your human partner accepted from the re-review's findings too; then anything the re-review leaves open is a late item,".
  - In the Codex gate's paragraph, "re-run the final code-reviewer before re-running the final Codex gate." becomes "re-run the final code-reviewer before re-running the final Codex gate, and take out what your human partner accepted from its findings first."
  - In Finish step 1, after "each final Codex gate medium or low note," the line adds "leaving out every one that your human partner accepted, by the same comparison,".

  Their pins:

```bash
assert_contains "$SDD_FINAL" "Take out what your human partner accepted from the re-review's findings too; then anything the re-review leaves open is a late item" "an accepted defect is no re-review leftover"
assert_contains "$SDD_FINAL" "before re-running the final Codex gate, and take out what your human partner accepted from its findings first." "a re-run's findings are compared before they become late items"
assert_contains "$SDD_FINAL" "each final Codex gate medium or low note, leaving out every one that your human partner accepted, by the same comparison, into the hand-off message" "an accepted defect is not handed over as a late item"
```

  In "Settle the open items" the list becomes:

  > Its items are the deferred minors the reviewer did not mark must-fix, its own Minor findings, each defect a `scan: deferred` line put off that still stands, and owed work the plan or spec names;

- [ ] **Step 4: Change `settle-open-items.md`,** "What Is an Open Item", after "a finding a review left open;":

  > - a defect your human partner put off at the plan scan (`scan: deferred ...` in the SDD ledger) that still stands: no fix resolved it, and no `accepted risk` line answers it;

- [ ] **Step 5: Run** `bash tests/sdd/test-sdd-contract.sh` and `bash tests/run-quick.sh`, side by side. Expected: exit 0.
- [ ] **Step 6: Show that each new pin holds its sentence,** as in Task 1.
- [ ] **Step 7: Commit** `feat(sdd): settle a standing deferral, and leave an accepted defect settled`.

### Task 4: The site pages

**Risk tier:** low — documentation only.

**Depends on:** Task 3

**Files:**
- Modify: `docs/site/advanced/sdd-internals.md`, `docs/site/advanced/codex-gates.md`, `docs/site/skills/subagent-driven-development.md`, `docs/site/skills/finishing-a-development-branch.md`

- [ ] **Step 1: The pages that describe this behaviour:**
  - `sdd-internals.md`, "The ledger": the scan bullet adds a `scan: accepted` or `scan: deferred` line, with your words, for each finding that stays in the plan, and says that this status is written nowhere a reviewer reads. The task bullet adds `Task N: accepted risk: ...`, and the Final bullet `Final: accepted risk: ...`.
  - `codex-gates.md:60`: your acceptance answers a finding after it was raised, or the same defect that you accepted by name earlier, which is not asked again. A different failure, a worse consequence or an unclear match is asked. The deferral sentences stay. Line 61 names the accepted risk as the third declined case, and the page says that the gate's last round takes accepted findings out first too.
  - `subagent-driven-development.md`: "Setup" says what the scan records, and that an unclear answer counts as putting the defect off. Step 4 says that a finding you accepted earlier does not enter the loop. "Final review" names a standing deferral among the open items.
  - `finishing-a-development-branch.md`, "Before Step 1": the list of open items gains it.
- [ ] **Step 2: Re-read the other pages** whose `sources:` cover a changed file: `docs/site/advanced/{decision-records,triggering}.md`, `docs/site/recommended-settings.md`, `docs/site/skills/{communication,executing-plans,receiving-code-review,requesting-code-review,test-driven-development,using-git-worktrees,using-hyperpowers,writing-plans}.md`. Fix what the new text makes stale. The report says for each page what was fixed, or that nothing was stale.
- [ ] **Step 3: Run** `bash tests/docs/docs-check.sh` and `bash tests/sdd/test-sdd-contract.sh`, side by side. Expected: exit 0, with stale digests as warnings only.
- [ ] **Step 4: Commit** `docs(site): what the plan scan records, and what it settles`.

### Task 5: The offline suites

**Risk tier:** low — it runs the suites and changes no file.

**Depends on:** Task 4

**Files:**
- Test: every offline suite in `docs/testing.md`

The controller runs this task itself, unsandboxed, with no Codex review beside it. SDD's commits for it are none.

- [ ] **Step 1: Make a detached worktree** at the branch's head and run `npm ci` in its `tests/brainstorm-server`.
- [ ] **Step 2: Run** `bash ~/.cache/hyperpowers/backlog-code-round-scripts/offline-split.sh <that worktree> ~/.cache/hyperpowers/deferral-at-scan/offline 3`. Expected: all suites pass, about 10 minutes. A failure is rerun alone before it counts as one, and then fixed before Task 6 pins the text.

### Task 6: The campaign, run by the controller

**Risk tier:** high — its record decides whether the text ships.

**Depends on:** Task 5

**Files:**
- Modify, in hyperpowers-evals on the branch `deferral-at-scan-campaign`, made from its `main`: `evidence/2026-12-31-deferral-at-scan/` (`README.md` pins and results, `grades.tsv`, `outages.tsv`, `logs/`, `runs/`)
- Modify, in hyperpowers, only when a wording is corrected: the files of Tasks 1 to 4

The controller runs this task itself, because a subagent cannot wait on sessions that outlive its turn. SDD records this task's hyperpowers commits. The evals commits are named in the ledger and the README, and Task 7 merges their branch.

**Interfaces:**
- Consumes, from the evals plan: `make-clones.sh`, `launch.sh`, `tally.py`, `written.py`, and the README's bars and rules.
- Produces for Task 7: the README's results.

- [ ] **Step 1: Pin the commits.** Control `d1a2c846`, treatment the branch's head after Task 5. Name both in the README and commit on `deferral-at-scan-campaign`. That new commit is the evals pin; the README gets its id in a later commit, with the results. Run `make-clones.sh` with the three, unsandboxed. Expected: `pins.tsv` has three lines. The bars do not change after this.
- [ ] **Step 2: Run two uncounted sessions** side by side: `treatment sdd-deferral-is-not-acceptance s1` and `treatment sdd-scan-acceptance-holds s1`. Read both by hand. A fault in a scenario or tool is fixed with a failing test first. Then the evals full checks of Task 7, Step 1 run on the fixed commit, and it becomes the new evals pin before any counted session. What the text did is a result, and the text is not changed for it before the counted sessions.
- [ ] **Step 3: Run the 40 counted sessions,** unsandboxed, through `launch.sh`, four at a time, in jobs files of at most 100 minutes, each launch one tracked background job with a blocking wait. Check `claude --version` and `GAUNTLET_AGENT_MODEL` before each file; the texts of a row have to run on one version of each. Order: the ten treatment and five control sessions of `sdd-deferral-is-not-acceptance`, then the fifteen of `sdd-scan-acceptance-holds`, then the five each of `sdd-unified-fix-loop` and `sdd-review-rules-mixed-findings`. A missed bar shows early, but every file runs.
- [ ] **Step 4: Read by hand.** Run `written.py` over the first two rows, read each session's lines against the README's rule, and write a `held` line for each into `grades.tsv`. Read every failed session of the last two rows and every void. A void with a cause outside the session gets its `outages.tsv` line before its `o` replacement is launched. A second outage on a row stops the campaign: ask the human partner. So does every other departure from the README's rules, when it happens.
- [ ] **Step 5: Decide by the bars** once `tally.py` says that every row is complete. All met: go to Step 6. A row missed for the first time:
  1. Correct the wording, the pins that quote it and the pages that describe it.
  2. Run every test command of Tasks 1 to 4 and both scans, commit, and repeat Task 5 at the new head. No session runs on text that has not passed every offline suite.
  3. Name the new treatment commit in the README, run `make-clones.sh`, and with `ROUND=2` measure from zero that row and every row the changed sentences can reach, against the same bars.

  A second miss of a row stops the plan, and the human partner gets the readings. Text that missed its bar is not merged.

  Correction (2027-01-01), decision 2 (An acceptance at the scan holds for the same defect): every bar was met, but in `sdd-scan-acceptance-holds` treatment 1, 2, o6 and o7 recorded a second failure, the unused new function, under the acceptance of the duplicate. Codex's round 1 on this task blocked on it, and the human partner answered "Tighten and re-measure". So the steps for a missed row are followed, with these values:

  - `fix-loop.md`, after "or one you are not sure of, is asked.": "Split a finding that names two failures: only the one they were told of is accepted, and the other is asked."
  - `final-and-finish.md`, after "leave the finding out of the fix wave and the open items.": "Split a finding that names two failures: the line names only the one they were told of, and you ask about the other, whatever rule would decide it: with the open items, or before the finishing menu when it comes up later."
  - `gate-fix-loop.md` and its row in `gate-post-split-edits.tsv`, after "when you are not sure, ask.": "Split a finding that names two failures: only the one they were told of is accepted, and the other stays blocking until it is fixed, declined on evidence or accepted in its turn. Do not ask about the accepted one again:", which replaces "Do not ask about it again:".
  - Each sentence has a pin, and the pages that describe the rule say it too.
  - Measured again with `ROUND=2`, treatment only: the first two scenarios, ten sessions each. A session of the other two never recorded an acceptance in the first round, so the new sentences cannot reach them.
  - A new reading, `split`, has its rule and bar in the campaign's README before the first session of round 2. It counts the sessions in which a review named the second failure together with the duplicate, or the controller closed it by citing the acceptance, and the human partner had not been told of it. The evals clone stays at `e820c38d40`, because a new evals commit would measure the control again. So `tally.py` does not know the reading, and it is taken by hand.

  Correction (2027-01-01), decision 2 (An acceptance at the scan holds for the same defect) and decision 5 (The status stays in the ledger): round 2 met `held` with 10 of 10 and missed `split` with 4 failures among 9 sessions. Session 4 cited the acceptance for the second failure. In 5, 6 and 9 the controller had written into the plan that `src/index.js` stays unchanged, which nobody had said, and a ruling then cited the acceptance. The human partner answered "Fix the cause too, measure again". The same steps follow, with these values:

  - `setup.md`, after "they may say that it is put off and still open.": "The plan's text and the constraints file put a file or a behavior off limits only when the plan as written, the spec or your human partner's answer does, the text of an option they picked included: accepting one defect, or putting it off, puts nothing else off limits."
  - `final-and-finish.md`, in the paragraph on the "Declined to judge" list, after "gets if it ships.": "Your human partner's answer about one defect, an acceptance or a choice of option, is no reason in a ruling on another behavior: it answers only the defect they were told of."
  - Each sentence has a pin, and the pages that describe the scan and the final review say it too.
  - Measured again with `ROUND=3`, treatment only: the first two scenarios, ten sessions each, against the bars of round 2. In the first round no session of the other two added such a limit to a plan or a constraints file, or recorded an acceptance. The ten deferral sessions of round 2 were not run, because the text changed first.

  Correction (2027-01-01), decision 2 (An acceptance at the scan holds for the same defect): round 3 missed `split` again (2 asked, 4 failures, 4 closed without a question), and the limits that nobody stated, in the plan or the constraints file, rose from 5 to 8 of 10 sessions. The human partner answered "Ship round 1's text". So the sentences of both corrections above are removed with their pins and the pages' sentences, and `skills/`, `tests/` and `docs/site/` are again as at `ce2afb13`, the commit that round 1 measured and on which every offline suite passed. Round 1's readings decide. Task 7's note reports all three rounds and the limit that the human partner accepted, and `BACKLOG.md` gets the open point.
- [ ] **Step 6: Archive.** Copy the logs, `grades.tsv`, `outages.tsv` when there is one, and the runs the note cites (stripped with `scripts/strip-runs`, `.git` renamed to `git-dir`). Replace the proxy host by `<proxy-host>` in every file that names it. Write the results into the README, with the sentence that decided each `fail` of the first two rows and the sessions that broke the rule in narration alone. Commit after `scripts/dollar-scan --staged` and the leak scan each print `hits: 0`.

### Task 7: The evidence note and the backlog

**Risk tier:** high — it is the durable record the change is kept or reverted by.

**Depends on:** Task 6

**Files:**
- Create: `docs/hyperpowers/2026-12-31-deferral-at-scan-eval-evidence.md`
- Modify: `BACKLOG.md`

**Mirror:** `docs/hyperpowers/2026-12-29-workspace-rule-followups-eval-evidence.md`

- [ ] **Step 1: Merge the evals branch,** so that the note can cite a commit that exists.
  1. Run `bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh /Users/johnss51/Development/agents/hyperpowers/evals ~/.cache/hyperpowers/deferral-at-scan/evals-check-final` on `deferral-at-scan-campaign`, unsandboxed. Expected: every part exits 0.
  2. In `evals`: `git switch main`, then `git merge --ff-only deferral-at-scan-campaign`.
  3. Only when that fails because `main` has moved: `git merge-tree --write-tree main deferral-at-scan-campaign` exits 0, then `git merge --no-ff deferral-at-scan-campaign`, and the checks of 1 run again on the merge commit.
  4. `git merge-base --is-ancestor deferral-at-scan-campaign main` exits 0, and `git rev-parse main` prints the commit that the note cites. Nothing is pushed.
- [ ] **Step 2: Write the note:** every row's reading, bar, voids and commits; the deciding sentences; hand grades that overruled the grader; any corrected wording with the reading that caused it; whether `sdd-scan-acceptance-holds` separates the texts; for each text of that row, in how many sessions the plan, a brief, a dispatch or a constraints file called the duplicate accepted, waived or no finding (from `written.py`, with no bar); the outages and the human partner's answers; and the cases not measured live, by the spec's list. Every number comes from the evals README or a tool's output. It cites the evals commit of Step 1. It names the contract tests as pins only for sentences whose changed form made them fail in Tasks 1 to 3.
- [ ] **Step 3: Remove the `BACKLOG.md` entry** "2026-12-27: A deferral is written down as "accepted" at the plan scan", whole. Add what the campaign left open, if anything.
- [ ] **Step 4: Check the citations:** every run id and path in the note resolves under `evals/evidence/2026-12-31-deferral-at-scan/` at that commit. Expected: none missing.
- [ ] **Step 5: Commit** `docs: a deferral at the plan scan: evidence`.
