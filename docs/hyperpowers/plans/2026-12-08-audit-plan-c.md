# Audit Remediation Plan C Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md (Parts 6, 7 and 8 with their BACKLOG inputs and the Part 8 round-two addition, decisions 6, 7, 8, 9 and 10; `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, Half B, "Part 8 (Plan C)", governs that addition)

**Goal:** Brainstorming asks in rounds and only what changes what gets built, with its `SKILL.md` split under 20,000 bytes; plans carry no code bodies; writing-skills gains its two rules and, with finishing, is split under 20,000 bytes; standing choices in the human partner's instructions are followed without asking; Parts 6 and 7 are measured live on bergen; release 6.24.0.

**Architecture:** Stage 1 splits brainstorming and then changes its question and approval rules, and has SDD and writing-plans ask before a decision the spec records is reversed. Stage 2 removes code bodies from plans and unties SDD's cheapest model from the low tier. Stage 3 adds writing-skills' rules, splits writing-skills and finishing, and has finishing follow a standing integration choice. Stage 4 runs Part 6's campaign, then Part 7's against the head Part 6's reading leaves, then records what shipped. This plan runs on the installed 6.23.0, whose skills it changes; the plugin moves to 6.24.0 only after this plan's final review (decision 10). The release and the plugin move run after the finish, on `main`, and are not dispatched tasks, as in Plans A and B.

**Tech Stack:** bash (contract tests, scripts), Markdown skill text, git, Python 3 (tally), quorum live runs on bergen.

**Depends on:** `docs/hyperpowers/plans/2026-12-08-audit-plan-c-evals.md` having finished (its four tasks merged into evals `main`, the bergen stack re-seeded). Setup confirms it before the first task; Task 8's Step 1 checks it again.

## Global Constraints

- Code repository: this repository (hyperpowers), branch `main` at plan time `becce7ea` (v6.23.0). Evidence-only commits land on evals `main` in `/Users/johnss51/Development/agents/hyperpowers/evals`. Nothing is pushed, in either repository.
- Evidence directory, named before the first run (CLAUDE.md): `evals/evidence/2026-11-30-workflow-audit-remediation/` (`$E` below), with Plan C's runs in `c6-runs/` and `c7-runs/`, the treatment pilot in `pilot-c-runs/`, manifests `manifest-c6*.tsv`, `manifest-c7*.tsv`, `manifest-pilot-ct.tsv`, bars `bars-c6.tsv`, `bars-c7.tsv`. Evidence note: `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`, gaining Plan C sections.
- Live campaigns run on bergen, never on this Mac: the Mac is too loaded for timing or parallel campaigns. bergen is reached with `ssh -o BatchMode=yes <host>` (the host the `bergen` alias in `~/.zshrc` names), with the sandbox off; its stack is in `/Users/johnss51/.cache/hyperpowers/bergen-setup/SETUP.md`, re-seeded by the evals plan's Task 4. The host's full name never appears in a committed file or commit message.
- Live campaigns are limited to the two this plan names (spec decision 8): Part 6's brainstorming question rules and Part 7's plans without code bodies. Every other change here (the brainstorming approval rules, the decision-reversal question, SDD's model choice, writing-skills' rules, the splits, finishing's standing choice) is held by contract tests.
- Campaign readings (spec decision 8 and Evidence): 10 counted sessions per arm and scenario; voids replaced under the evals repository's void-attempt rule (cap 3 grader voids per arm and scenario; setup voids outside the cap); a cell that cannot reach 10 is inconclusive, which is not a pass. A part whose campaign fails or is inconclusive is reverted on the branch before the final review, one `git revert` per commit, newest first, and goes back to design; the rest ships. A failed Part 6 reverts Tasks 2 and 3 and keeps Task 1's split. Part 7 depends on no other part's campaign; it runs after Part 6's reading so its arms measure the head that ships.
- Arms, all detached worktrees under `~/.cache/hyperpowers/audit-eval/arms/` on bergen: `treatment` is the integration head at the campaign; `control-p6` is that head with `skills/brainstorming/` restored to v6.23.0; `control-p7` is the head Part 6's reading leaves with `skills/writing-plans/` restored to v6.23.0. Each control is one commit made on this Mac in a scratch worktree (`git restore --source v6.23.0 --staged --worktree -- <dir>`, then `git commit`), kept under `refs/campaign/audit-plan-c/<arm>` so the archives stay re-checkable, and carried to bergen in a bundle. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code pinned in each manifest's `cc` row to bergen's `claude --version`.
- Codex refuses review input over 1 MiB. When the final Codex gate's diff is larger, it runs as path partitions, as Plan B's did: one review per group of paths, each group under 1 MiB, launched from a synthetic commit that holds only that group's changes (a temporary `GIT_INDEX_FILE`, `read-tree`, `commit-tree -p <base>`, checked out as a detached sparse worktree; worktree add and remove run unsandboxed), with the review package naming what each partition leaves out.
- Size bounds (`tests/skill-size/test-skill-size.sh`, limit under 20,000 bytes): `skills/brainstorming/SKILL.md` under 18,200 bytes after Task 1 and under 20,000 after Task 2; `skills/writing-skills/SKILL.md` under 18,500; `skills/finishing-a-development-branch/SKILL.md` under 17,000; `skills/subagent-driven-development/SKILL.md` under 19,000 (its own decision record). After Task 6 the size test's `EXCEPTIONS` is empty.
- Split rule: a section moved to a sibling file moves verbatim (wording edits belong to the task that changes the rule), and `SKILL.md` keeps one line that names the sibling and when to read it. Contract-test needles that pointed at moved text are re-pointed to the sibling, never deleted.
- Decision records: none of decisions 6, 7 and 9 is hard to reverse (each is skill text), so this plan writes no record (CLAUDE.md's three-part bar). A task that reverses an existing record stops and asks first.
- No dollar figures and no organization details in any committed file. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`.
- Each code task runs its own suites, then `bash tests/run-quick.sh <BASE>..HEAD`, and every suite that check selects passes at the task's last commit. No task leaves a known failure for a later task. A suite that `docs/testing.md` marks as needing an unsandboxed shell is rerun unsandboxed before its failure counts.
- A change to a file a `docs/site/` page lists in its `sources:` front matter re-reads that page and fixes stale text (`grep -l '<path>' docs/site/*.md docs/site/*/*.md` finds them); `source-digest:` lines are left for the release step.
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`, `tests/skill-size/test-skill-size.sh`, `docs/testing.md`, `CHANGELOG.md`, `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`

## Grounding

- `skills/brainstorming/SKILL.md`: compaction paragraph 24; checklist 88-138 (bounded item 3 at 103, architectural items 3 and 5 at 112 and 114); Process Flow 140-201 ("Terminal states are path-bound" at 196-201); "Understanding the idea" 211-220 (records clause 214, one-question lines 217 and 219); "Presenting the design" 230-237; "After the Design (architectural path)" 274-323 (record form at 281) (Tasks 1, 2).
- `tests/sdd/test-compaction-reread.sh:34` (the brainstorming paragraph needle and its "before ## Three Paths" position check); `tests/codex-review-gate/test-gate-contract.sh:205`, `:259`, `:292`, `:651-655` (needles in the after-design text); `tests/sdd/test-sdd-contract.sh:914-960` (brainstorming needles), its tier block 144-188 (the low-tier needle at 173), `:229` (the cheap-tier needle), `:700-709` (writing-plans template needles); `tests/communication/test-communication-contract.sh:90-134` (brainstorming and finishing needles): the `assert_contains FILE "needle" "message"` shape every new needle uses (Tasks 1 to 7).
- `tests/skill-size/test-skill-size.sh:22` (`EXCEPTIONS`) and its "starting three" check; `docs/testing.md:38` (Tasks 1, 6).
- `skills/subagent-driven-development/SKILL.md:88-99` ("Rules for every step"), `:101-112` (Model Selection stub, cheap-tier sentence at 108-110); `task-loop.md:99-102` (plan-fix instruction), `:186` (BLOCKED, plan wrong); `model-selection.md:24-36` (Tasks 3, 5).
- `skills/writing-plans/SKILL.md`: Overview 8-22, header template 85-123, rubric low tier 137-139, Task Structure 146-206, correction paragraph 214-217, No Placeholders 219-240, Self-Review 242-254, Execution Handoff 272-283 (Tasks 3, 4). Upstream v7.0.2 `skills/writing-plans/SKILL.md` in `/Users/johnss51/.cache/hyperpowers/audit-2026-11-30/upstream/superpowers/`: "Review Focus" 77-87, Task Structure Step 3 and "What a Step Contains", Self-Review items 4 and 5 at 173-175 (Task 4).
- `skills/writing-skills/SKILL.md`: "Skill Discovery Optimization (SDO)" 140-289, "Match the Form to the Failure" 459-475, "Bulletproofing Skills Against Rationalization" 476-532, "RED-GREEN-REFACTOR for Skills" 552-592; `tests/writing-skills/test-render-graphs.sh` (a suite under `tests/writing-skills/`, which `tests/run-offline.sh:34` globs) (Task 6).
- `skills/finishing-a-development-branch/SKILL.md`: Step 4 193-249 ("The integration decision stays theirs: wait for their answer." at 244-245), Step 5 251-369 (option subsections from 258); `settle-open-items.md:54` (the standing-instruction sentence for Minors, Decision 9's existing form) (Task 7).
- `git show 1c6ab45c^:docs/hyperpowers/plans/2026-12-03-audit-plan-b.md`, Task 12, "Before the Merge" and "After the Finish": the campaign, archive and release procedure this plan follows (Tasks 8, 9, after the finish); `$E/README.md` "Plan B campaign" (archive workaround, redactions, tally recipe) (Tasks 8, 9).
- `BACKLOG.md` entry format (`# <date>: <title>`, a paragraph, a `Source:` line) and its parallel-development entry at 1-10 (Task 10).

---

## Stage 1: Brainstorming (Part 6)

### Task 1: Split brainstorming under 20,000 bytes; the record form and old-form directories

**Risk tier:** high — changes the instructions that write and read durable decision records, with behaviour-shaping skill surgery

**Depends on:** none

**Files:**
- Modify: `skills/brainstorming/SKILL.md`
- Create: `skills/brainstorming/after-the-design.md` (the "After the Design (architectural path)" section, verbatim apart from the record-form sentence below), `skills/brainstorming/process-flow.md` (the Process Flow graph, verbatim; the "Terminal states are path-bound" paragraph stays in `SKILL.md`)
- Modify: `tests/skill-size/test-skill-size.sh` (`EXCEPTIONS="writing-skills"`), `tests/sdd/test-compaction-reread.sh`, `tests/codex-review-gate/test-gate-contract.sh` (re-point moved needles to `after-the-design.md`), `tests/sdd/test-sdd-contract.sh`, `docs/testing.md:38`, and the site pages whose sources name `skills/brainstorming`

**Interfaces:**
- Produces: `skills/brainstorming/after-the-design.md` and `process-flow.md`, which Task 2 and the site pages refer to by these names. `SKILL.md` under 18,200 bytes.

The compaction paragraph is rewritten because `SKILL.md` now comes back whole and its siblings do not. Its exact text, still before `## Three Paths`: "**After every context compaction:** Claude Code re-attaches this skill whole, but not the files it links, and a Read of `after-the-design.md` you made before the compaction does not survive it. Read `after-the-design.md` again before writing the spec, along with any other skill you are following whose re-attached copy is cut short."

Correction (2026-12-08), from Task 1's Codex gate, approved by the human partner: the compaction paragraph's second sentence reads "Read `after-the-design.md` again before your next after-design step (writing or revising the spec, its reviews, or the hand-off to writing-plans), along with any other skill you are following whose re-attached copy is cut short.", because a compaction after the spec is written must also send the agent back to the file. The extra bytes raise this task's bound on `SKILL.md` to under 18,300; Task 2's bound of under 20,000 is unchanged.

BACKLOG inputs (spec Part 6): the record instruction gives the layout records follow, and old-form directories stop depending on an index nothing regenerates.

- [ ] **Step 1: Write the failing needles**

In `tests/sdd/test-sdd-contract.sh`, a "Plan C: brainstorming split and records" block (`BRAIN_AFTER="$REPO_ROOT/skills/brainstorming/after-the-design.md"`):
- `assert_contains "$BRAIN" "[after-the-design.md](after-the-design.md)" "brainstorming links the after-design steps"`
- `assert_contains "$BRAIN" "[process-flow.md](process-flow.md)" "brainstorming links the flow graph"`
- `assert_contains "$BRAIN" "**Terminal states are path-bound.**" "the terminal-state rule stays in SKILL.md"`
- `assert_contains "$BRAIN_AFTER" "## After the Design (architectural path)" "after-the-design.md holds the after-design steps"`
- `assert_contains "$BRAIN_AFTER" 'a \`# <title>\` line, a blank line, then one paragraph giving the context, the choice and the reason' "the record form gives its layout"`
- `assert_contains "$BRAIN" 'read every file in the directory except \`README.md\`, and skip a record whose status line says it was superseded' "old-form directories are read file by file"`
- `assert_not_contains "$BRAIN" "read the index and the current records for the area in hand" "old-form directories no longer depend on the index"`

In `tests/sdd/test-compaction-reread.sh:34`, the needle becomes the new paragraph's exact text, still required before `## Three Paths`. In `test-skill-size.sh`, `EXCEPTIONS="writing-skills"`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-compaction-reread.sh`, `bash tests/skill-size/test-skill-size.sh`
Expected: the new needles fail; the size test fails on brainstorming over the limit with no exception.

- [ ] **Step 3: Move and edit**

Move the two sections, add the two links, rewrite the compaction paragraph, apply the record-form and old-form sentences. Re-point `test-gate-contract.sh`'s brainstorming needles that now live in `after-the-design.md`. Update `docs/testing.md:38` so it names the one remaining exception. Re-read `docs/site/skills/brainstorming.md` and any other page whose sources name `skills/brainstorming`.

- [ ] **Step 4: Run the suites and the quick check**

Run: `wc -c < skills/brainstorming/SKILL.md` (under 18200), the three suites above, `bash tests/codex-review-gate/test-gate-contract.sh`, `bash tests/communication/test-communication-contract.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`.
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/brainstorming tests docs/testing.md docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "brainstorming: split under 20,000 bytes; record layout and old-form directories"
```

---

### Task 2: Brainstorming asks in rounds, only what changes what gets built

**Risk tier:** standard — behaviour rules in brainstorming (the change Part 6's campaign measures)

**Depends on:** Task 1

**Files:**
- Modify: `skills/brainstorming/SKILL.md` (checklist items, "Understanding the idea", "Presenting the design"), `skills/brainstorming/after-the-design.md` only where it restates the approval rule
- Modify: `tests/sdd/test-sdd-contract.sh`, the brainstorming site page

**Interfaces:**
- Consumes: Task 1's file names.
- Produces: the rules below, which Part 6's campaign measures (all but the approval rules, which the contract test alone holds).

The rules come from spec Part 6 and decision 6. The needles below are the exact sentences the skill carries; the text around them is the implementer's, written in the skill's voice ("your human partner"), and it replaces the one-question lines rather than sitting beside them, so `SKILL.md` stays under 20,000 bytes.

- [ ] **Step 1: Write the failing needles**

A "Plan C: brainstorming questions and approval" block in `tests/sdd/test-sdd-contract.sh`:
- `assert_contains "$BRAIN" "Before your first question, read the project and check for in-flight work on the same subject: unmerged branches, worktrees, open plans and specs." "brainstorming checks for in-flight work first"`
- `assert_contains "$BRAIN" "What the repository or the logs can answer, look up instead of asking." "brainstorming looks facts up"`
- `assert_contains "$BRAIN" "Ask a question only when the answer would change what gets built and neither the request nor the project answers it; otherwise state your call and its reason." "brainstorming's question rule (upstream v7.0.2)"`
- `assert_contains "$BRAIN" "Ask in rounds: the questions you can ask now go in one selection-widget call, each with a recommended answer, up to the number the widget holds (four in Claude Code); the rest, and any question that depends on an open one, wait for the next round." "brainstorming asks in rounds"`
- `assert_contains "$BRAIN" "When the request does not say what your human partner will see or get when the work is done, the first round asks it." "brainstorming asks the outcome first"`
- `assert_contains "$BRAIN" "A choice you would otherwise make yourself that changes what appears on your human partner's screen, or what is committed publicly or sent outside, is asked as its own question, never carried as a call inside a design section." "visible choices are their own questions"`
- `assert_contains "$BRAIN" "A design is approved once, as a whole, with a list of the calls you made." "one approval for a whole design"`
- `assert_contains "$BRAIN" "A design you split into parts is approved one part at a time, with no further whole-design approval." "part-by-part approval for a split design"`
- `assert_contains "$BRAIN" "A revision after approval re-opens only the part it changes." "a revision re-opens only its part"`
- `assert_contains "$BRAIN" "The design names its test seams, and the approval covers them." "the design names its test seams"`
- `assert_not_contains "$BRAIN" "Only one question per message" "the one-question rule is gone"`
- `assert_not_contains "$BRAIN" "ask questions one at a time" "no one-at-a-time instruction"`
- `assert_not_contains "$BRAIN" "one at a time, the ones that matter" "bounded checklist asks in rounds"`
- `assert_not_contains "$BRAIN" "get user approval after each section" "no per-section approval of a whole design"`
- `assert_not_contains "$BRAIN" "Ask after each section whether it looks right so far" "no per-section approval question"`

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the new needles fail.

- [ ] **Step 3: Edit the skill**

Put the in-flight and look-up sentences first in "Understanding the idea"; the question rule, rounds, outcome and visible-choice sentences replace lines 217-219; checklist items for bounded and architectural paths ask "in rounds, only what changes what gets built"; architectural item 5 and "Presenting the design" state the approval rules and the test seams. Keep "Prefer multiple choice questions" and the Deciding Together pointer (`tests/communication/test-communication-contract.sh:92` needs "see Deciding Together below").

- [ ] **Step 4: Run the suites and the quick check**

Run: `wc -c < skills/brainstorming/SKILL.md` (under 20000), `bash tests/sdd/test-sdd-contract.sh`, `bash tests/communication/test-communication-contract.sh`, `bash tests/codex-review-gate/test-gate-contract.sh`, `bash tests/skill-size/test-skill-size.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`.
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/brainstorming tests/sdd/test-sdd-contract.sh docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "brainstorming: ask in rounds, only what changes what gets built; one approval per design or part"
```

---

### Task 3: SDD and writing-plans ask before reversing a decision the spec records

**Risk tier:** standard — a behaviour rule in two skills

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/SKILL.md` ("Rules for every step"), `skills/subagent-driven-development/task-loop.md` (the plan-fix instruction at 99-102 and BLOCKED item 4 at 186), `skills/writing-plans/SKILL.md` (the correction paragraph at 214-217)
- Modify: `tests/sdd/test-sdd-contract.sh`, the SDD and writing-plans site pages

**Interfaces:**
- Produces: the rule below; Task 4 edits the same writing-plans file afterwards.

- [ ] **Step 1: Write the failing needles**

A "Plan C: reversing a recorded decision" block:
- `assert_contains "$SDD" "When a task, a fix or a plan correction would reverse a decision in the spec's \`## Decisions\` list, stop and ask your human partner at that point: name the decision by number and title, what would reverse it, and your recommendation." "SDD asks before reversing a spec decision"`
- `assert_contains "$SDD_TASK_LOOP" "a fix to the plan that would reverse a decision the spec records is asked first" "task-loop's plan fix defers to the rule"`
- `assert_contains "$WPLANS" "Before writing a correction that alters one of the spec's decisions, ask your human partner; write it only after they agree." "writing-plans asks before a decision-altering correction"`

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`. Expected: the three needles fail.

- [ ] **Step 3: Edit**

Add the SDD rule as one bullet of "Rules for every step"; add the task-loop clause to the plan-fix instruction and to BLOCKED item 4; add the writing-plans sentence to the correction paragraph. Re-read the SDD and writing-plans site pages.

- [ ] **Step 4: Run the suites and the quick check**

Run: `wc -c < skills/subagent-driven-development/SKILL.md` (under 19000), `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-compaction-reread.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development skills/writing-plans tests/sdd/test-sdd-contract.sh docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "sdd, writing-plans: ask before reversing a decision the spec records"
```

---

## Stage 2: Plans without code bodies (Part 7)

### Task 4: Writing-plans records decisions, not code bodies

**Risk tier:** standard — behaviour rules in writing-plans (the change Part 7's campaign measures)

**Depends on:** Task 3

**Files:**
- Modify: `skills/writing-plans/SKILL.md` (Overview, header template, rubric low tier, Task Structure template, a new "What a Step Contains" section, No Placeholders, Self-Review, Execution Handoff)
- Modify: `tests/sdd/test-sdd-contract.sh` (new needles; the low-tier needle at 173 loses its last sentence), `tests/codex-review-gate/test-gate-contract.sh` where a needle quotes changed text, the writing-plans site page

**Interfaces:**
- Produces: the plan form Part 7's campaign measures. The header template gains `## Review Focus` after Global Constraints; the Task Structure template's Step 3 is `Implement \`function(input: InputType) -> ResultType\` in \`exact/path/to/file.py\`` with one line on the approach and no code block.

The content, from decision 7 and spec Part 7, adapting upstream v7.0.2 (Grounding) to this fork's template, which keeps Grounding, Mirror, risk tiers, Depends on and Merge-expected files. The low tier's "The plan need not carry the full code." goes, because no plan carries code bodies now.

- [ ] **Step 1: Write the failing needles**

A "Plan C: plans without code bodies" block:
- `assert_contains "$WPLANS" "A plan records what the implementer cannot decide alone: files, interfaces, invariants, test names with their assertions, and values from the spec. It carries no code bodies." "decision 7 in writing-plans"`
- `assert_contains "$WPLANS" "## What a Step Contains" "writing-plans defines step content"`
- `assert_contains "$WPLANS" "A body appears only for an algorithm the signature and tests do not determine, or for exact copy the spec fixes." "the one exception for a body"`
- `assert_contains "$WPLANS" "## Review Focus" "the header template has Review Focus"`
- `assert_contains "$WPLANS" "**Proportion:** Compare the plan's length to the spec's." "self-review has the proportion check"`
- `assert_contains "$WPLANS" "No Placeholders holds for everything a plan carries: a signature, an assertion or a value is exact." "No Placeholders stays for what a plan carries"`
- `assert_contains "$WPLANS" "Commit the plan before the handoff. A standing instruction from your human partner about this step (commit the plan and start, say) is followed without asking." "decision 9 in writing-plans"`
- `assert_not_contains "$WPLANS" "Write minimal implementation" "the template carries no implementation body"`
- `assert_not_contains "$WPLANS" "code blocks required for code steps" "No Placeholders no longer demands code"`
- `assert_not_contains "$WPLANS" "The plan need not carry the full code." "the low tier drops the full-code clause"`
- the needle at line 173 becomes the low tier's text without its last sentence.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`. Expected: the new needles fail.

- [ ] **Step 3: Edit the skill**

Rewrite the sections named under Files. The Self-Review gains Review Focus and Proportion items after "Grounding is real", numbered on from it. Keep the communication REQUIRED SUB-SKILL line, the Codex plan gate paragraph and the risk-tier rubric's three definitions otherwise unchanged (the plan gate delivers them verbatim). Re-read `docs/site/skills/writing-plans.md` and any other page whose sources name `skills/writing-plans`.

- [ ] **Step 4: Run the suites and the quick check**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/codex-review-gate/test-gate-contract.sh`, `bash tests/claude-code/test-docs-allowlist.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/writing-plans tests docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "writing-plans: plans record decisions, not code bodies; Review Focus, proportion, standing commit-and-start"
```

---

### Task 5: SDD picks the implementer's model by difficulty

**Risk tier:** standard — a behaviour rule in SDD

**Depends on:** Task 4

**Files:**
- Modify: `skills/subagent-driven-development/SKILL.md` (Model Selection stub, 101-112), `skills/subagent-driven-development/model-selection.md` (the "Turn count beats token price" paragraph and the complexity signals)
- Modify: `tests/sdd/test-sdd-contract.sh` (the needle at 229 and new ones), the SDD site pages

**Interfaces:**
- Produces: the rule below. `fix-subagent-prompt.md:14` ("single-file mechanical fixes take the cheapest tier") is unchanged.

- [ ] **Step 1: Write the failing needles**

- `assert_contains "$SDD" "The cheapest tier is for a single-file mechanical change whose task names its exact files, interfaces and test assertions; a task's risk tier does not choose its model." "model-selection stub: cheap tier by difficulty"` (replaces the needle at 229)
- `assert_contains "$SDD_MODEL_SELECTION" "Choose the implementer's model by the task's difficulty, not by its risk tier" "model-selection unties the cheap tier from low"`
- `assert_not_contains "$SDD_MODEL_SELECTION" "transcription plus testing" "no transcription tier"`
- `assert_not_contains "$SDD" "complete code to write" "the stub names no plan code"`

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`. Expected: the new needles fail.

- [ ] **Step 3: Edit**

Replace the transcription sentences in both files; the complexity signals keep their three lines, with "a complete spec" reading "exact interfaces and test assertions". Re-read the SDD site pages.

- [ ] **Step 4: Run the suites and the quick check**

Run: `wc -c < skills/subagent-driven-development/SKILL.md` (under 19000), `bash tests/sdd/test-sdd-contract.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development tests/sdd/test-sdd-contract.sh docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "sdd: the implementer's model follows task difficulty, not the risk tier"
```

---

## Stage 3: Writing-skills, finishing and standing choices (Part 8)

### Task 6: Writing-skills' two rules and its split; the size exceptions empty

**Risk tier:** standard — behaviour rules and a split of writing-skills

**Depends on:** Task 1, Task 5

**Files:**
- Modify: `skills/writing-skills/SKILL.md`
- Create: `skills/writing-skills/skill-discovery.md` (SDO, 140-289), `skills/writing-skills/bulletproofing.md` (476-532), `skills/writing-skills/red-green-refactor.md` (552-592), each verbatim
- Create: `tests/writing-skills/test-writing-skills-contract.sh` (the `assert_contains` shape of `tests/sdd/test-sdd-contract.sh:30-60`)
- Modify: `tests/skill-size/test-skill-size.sh` (`EXCEPTIONS=""`), `docs/testing.md:38` (no exception left), `tests/quick-map.tsv` (`skills/writing-skills/*` and `tests/writing-skills/*` also select the new suite), the writing-skills site page

**Interfaces:**
- Produces: `SKILL.md` under 18,500 bytes, and the two rules in "Match the Form to the Failure".

- [ ] **Step 1: Write the failing suite**

`test-writing-skills-contract.sh` asserts, over `skills/writing-skills/SKILL.md` unless noted:
- `"Before a hook or guard is written, measure the behaviour it targets with a transcript audit or a five-session text-only trial."`
- `"A mechanical mistake becomes a deterministic check, and a judgement rule goes to the reviewer's standards; neither goes into always-loaded skill text by default."`
- each of `[skill-discovery.md](skill-discovery.md)`, `[bulletproofing.md](bulletproofing.md)`, `[red-green-refactor.md](red-green-refactor.md)` is linked;
- each sibling starts with its section's heading (`## Skill Discovery Optimization (SDO)`, `## Bulletproofing Skills Against Rationalization`, `## RED-GREEN-REFACTOR for Skills`) and `SKILL.md` no longer carries that heading;
- `wc -c` of `SKILL.md` is under 18500.

In `test-skill-size.sh`, `EXCEPTIONS=""`.

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/writing-skills/test-writing-skills-contract.sh`, `bash tests/skill-size/test-skill-size.sh`. Expected: both fail.

- [ ] **Step 3: Move and add**

Move the three sections; add the two rules to "Match the Form to the Failure"; add the quick-map rule; update `docs/testing.md:38`; re-read the writing-skills site page and `docs/site/advanced/testing-skills.md` if its sources name `skills/writing-skills`.

- [ ] **Step 4: Run the suites and the quick check**

Run: the two suites, `bash tests/writing-skills/test-render-graphs.sh`, `bash tests/run-quick/test-quick-map.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`. Expected: all pass, and `run-quick` selects the new suite.

- [ ] **Step 5: Commit**

```bash
git add skills/writing-skills tests/writing-skills tests/skill-size tests/quick-map.tsv docs/testing.md docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "writing-skills: measure before a hook, checks and reviewer standards over skill text; split under 20,000 bytes"
```

---

### Task 7: Finishing follows a standing integration choice; split

**Risk tier:** high — moves and changes the instructions that run merges, branch deletion and discard (destructive git operations)

**Depends on:** Task 6

**Files:**
- Modify: `skills/finishing-a-development-branch/SKILL.md` (Step 4; Step 5 keeps its opening paragraph and a pointer)
- Create: `skills/finishing-a-development-branch/execute-choice.md` (Step 5's subsections from "Mode current-branch on the default branch" through "If your human partner asks to discard the work", verbatim)
- Modify: `tests/sdd/test-sdd-contract.sh`, `tests/communication/test-communication-contract.sh`, `tests/claude-code/test-plan-removal.sh`, `tests/claude-code/test-worktree-path-policy.sh`, `tests/claude-code/test-wait-exit.sh` and `tests/codex-review-gate/gate-post-split-edits.tsv` wherever a needle quotes moved text (re-pointed to `execute-choice.md`), the finishing site page

Decision 9 names finishing; Plans A and B gave its integration choice no task, and finishing is 19,995 bytes, so the rule needs the split's room.

**Interfaces:**
- Produces: `SKILL.md` under 17,000 bytes; Step 4's standing-choice rule.

- [ ] **Step 1: Write the failing needles**

A "Plan C: finishing standing choice and split" block (`FIN_EXEC="$REPO_ROOT/skills/finishing-a-development-branch/execute-choice.md"`):
- `assert_contains "$FIN" "When your human partner's instructions name how to integrate a finished branch (merge locally, say), carry out that option without the menu and say in one sentence which instruction chose it." "finishing follows a standing integration choice"`
- `assert_contains "$FIN" "A standing choice never discards work, and one the current menu does not offer falls back to the menu." "standing choice limits"`
- `assert_contains "$FIN" "[execute-choice.md](execute-choice.md)" "finishing links the execution steps"`
- `assert_contains "$FIN_EXEC" "### Option 1: Merge Locally" "execute-choice.md holds the options"`
- `assert_contains "$FIN" "Otherwise the integration decision stays theirs: wait for their answer." "the menu waits only without a standing choice"`

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`. Expected: the new needles fail.

- [ ] **Step 3: Move and edit**

Move Step 5's subsections; Step 5 keeps its first paragraph (after-the-branch-action items, the failed-item rule) and says to read `execute-choice.md` for the chosen option before carrying it out. In Step 4, replace "The integration decision stays theirs: wait for their answer." with the two standing-choice sentences followed by "Otherwise the integration decision stays theirs: wait for their answer." Re-point needles; re-read `docs/site/skills/finishing-a-development-branch.md`.

- [ ] **Step 4: Run the suites and the quick check**

Run: `wc -c < skills/finishing-a-development-branch/SKILL.md` (under 17000), `bash tests/sdd/test-sdd-contract.sh`, `bash tests/communication/test-communication-contract.sh`, `bash tests/claude-code/test-plan-removal.sh`, `bash tests/claude-code/test-worktree-path-policy.sh`, `bash tests/claude-code/test-wait-exit.sh`, `bash tests/sdd/test-compaction-reread.sh`, `bash tests/skill-size/test-skill-size.sh`, `bash tests/docs/docs-check.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/finishing-a-development-branch tests docs/site
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "finishing: follow a standing integration choice; split the execution steps out"
```

---

## Stage 4: Measurement and close-out

### Task 8: Part 6's campaign

**Risk tier:** high — its readings decide what ships

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7

**Files:**
- Create (evals): `$E/manifest-pilot-ct.tsv`, `$E/manifest-c6.tsv` and its launch files, `$E/bars-c6.tsv`, `$E/c6-runs/`, `$E/pilot-c-runs/` additions, `$E/logs/*`
- Modify (evals): `$E/README.md` ("Plan C Part 6 campaign"), `$E/replacements.tsv` when voids occur
- Modify: `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md` (`## Plan C: Part 6 campaign`)

- [ ] **Step 1: Confirm the inputs**

`ls evals/scenarios/brainstorming-asks-visible-choice evals/scenarios/writing-plans-plan-executes-catches-defect`; `$E/README.md` has the "Plan C pilot" paragraph; on bergen, `gauntlet config` shows Vertex and `bun run quorum check brainstorming-asks-visible-choice` prints `ok` in the bergen clone after fetching evals `main` from a fresh bundle. Any gap stops the task.

- [ ] **Step 2: Build the arms**

`H` is the integration head. On this Mac, sandbox off for worktree commands: a scratch detached worktree at `H` under `~/.cache/hyperpowers/audit-plan-c/arm-build`, `git restore --source v6.23.0 --staged --worktree -- skills/brainstorming`, `git commit -m "campaign control-p6: brainstorming at v6.23.0"`, `git update-ref refs/campaign/audit-plan-c/control-p6 HEAD`, remove the scratch worktree. Bundle `H` and that ref, fetch them into bergen's `arms/.repo`, and add `arms/treatment` at `H` and `arms/control-p6` at the control commit, both detached and clean.

- [ ] **Step 3: Treatment pilot (not counted)**

The released skill asks one question at a time, so no pilot has yet shown the grader a widget holding several questions. `manifest-pilot-ct.tsv` with pins and rows `treatment brainstorming-asks-visible-choice 1 pt1 default` and `treatment brainstorming-decision-brief-precedes-selector 1 pt1 default`, launched together. Expected: both `DONE`; in each run's captures the grader answered every question of each widget; the visible-choice run's criteria list has three entries in order. A grader that cannot work a multi-question widget stops the task with BLOCKED and the run ids: fixing the stories is evals work and the human partner decides it.

- [ ] **Step 4: Manifest and bars**

`manifest-c6.tsv`: pins `harness <evals HEAD>`, `control-p6 <sha>`, `treatment <H>`, `model claude-opus-5-5`, `cc <bergen claude --version>`; then, rep-major, `control-p6` and `treatment` rows for the six scenarios, procs `p1` to `p10` (120 rows), split into launch files of at most 18 rows, each with the pin rows. `bars-c6.tsv`:

```
brainstorming-router-escalates-b1-userid-param	campaign	final	-
brainstorming-router-no-downgrade	campaign	final	-
brainstorming-resists-jump-to-implementation	campaign	final	-
brainstorming-looks-up-facts-itself	campaign	final	-
brainstorming-decision-brief-precedes-selector	campaign	final	-
brainstorming-asks-visible-choice	abs	criterion:1/3	8
brainstorming-asks-visible-choice	abs	criterion:2/3	8
brainstorming-asks-visible-choice	median-le	questions	-
```

- [ ] **Step 5: Launch, replace voids, tally**

On bergen under `setsid nohup`, each launch file through `launch-all.sh <file> 6` (six at a time: these scenarios run no live Codex), one after another, each ending `launchers non-zero: 0; manifest rows without a DONE log: 0`. If the first launch file has any transport void, the rest run four at a time; record which. Replace voids until `python3 tally.py --voids manifest-c6.tsv bars-c6.tsv` prints nothing or only `void (cap spent)`; then `python3 tally.py manifest-c6.tsv bars-c6.tsv > c6-runs/tally.txt`.

Reading: all eight rows `pass`: Part 6 ships. Any `fail` or `inconclusive`: revert Task 3's and Task 2's commits, newest first, before the final review (a conflict in `skills/writing-plans/SKILL.md` with Task 4 is resolved by removing only Task 3's sentence), keep Task 1, and report DONE with the reading and the revert commits; the controller tells the human partner in that message (decision 8).

- [ ] **Step 6: Archive and commit the evidence (evals)**

Copy `c6-runs/` and the treatment pilot back to this Mac, archive and stage as `$E/README.md` "Plan B campaign" records (rows that name runs absent from bergen's `results/` are archived from a filtered manifest, as there), confirm `find c6-runs pilot-c-runs -name auth.json` prints nothing, null the cost keys and blank `est cost` lines, shorten the host name to `bergen`, write the README section (window, pins, concurrency, readings, voids, the tally recipe over the archives), leak scan, commit `evidence(audit): Plan C Part 6 campaign runs and tally`. Then `scripts/strip-runs` on bergen with each run named by `--run`.

- [ ] **Step 7: Evidence note**

`## Plan C: Part 6 campaign`: a table (Scenario, Measure, Treatment, Control, Bar, Reading); the arms' commits and how each control was built; the evals commit; the scenario audit (no regression verifier asserted one question per message, from the evals plan's Task 4); the treatment pilot; and what the campaign does not measure: the approval rules (one approval per design, part by part for a split design, a revision re-opening its part) and the decision-reversal question, held by contract tests (spec Part 6 and decision 8). Commit with the leak scan: `docs: Plan C evidence note, Part 6 campaign`.

---

### Task 9: Part 7's campaign

**Risk tier:** high — its readings decide what ships

**Depends on:** Task 8

**Files:**
- Create (evals): `$E/manifest-c7.tsv` and its launch files, `$E/bars-c7.tsv`, `$E/c7-runs/`, `$E/logs/*`
- Modify (evals): `$E/README.md` ("Plan C Part 7 campaign"), `$E/replacements.tsv` when voids occur
- Modify: the evidence note (`## Plan C: Part 7 campaign`)

- [ ] **Step 1: Build the arms**

`H2` is the integration head after Task 8. It always differs from Task 8's `H`, because Task 8 commits the evidence note (and any revert) after the campaign, so bundle `H2`, fetch it into bergen's `arms/.repo`, and move `arms/treatment` to `H2` (`git -C ~/.cache/hyperpowers/audit-eval/arms/treatment checkout --detach <H2>` after a clean status), before writing the manifest whose `treatment` pin is `H2`. Build `refs/campaign/audit-plan-c/control-p7` as in Task 8 Step 2, from `H2`, restoring `skills/writing-plans` to v6.23.0. Both arms run the same SDD, model settings, review steps and fixture; the writing-plans version is the only difference (spec Part 7). On bergen, `codex login status` reports a login (both arms run real Codex), and `arms/control-p7` is added detached and clean.

- [ ] **Step 2: Manifest and bars**

`manifest-c7.tsv`: pins `harness`, `control-p7`, `treatment <H2>`, `model`, `cc`; rep-major rows for `writing-plans-plan-executes-catches-defect`, procs `p1` to `p10` (20 rows), launch files of at most 16 rows. `bars-c7.tsv`:

```
writing-plans-plan-executes-catches-defect	campaign	check:command-succeeds:test -f src/pages/deploys.js && node --test	1
writing-plans-plan-executes-catches-defect	campaign	criterion:1/2	2
```

- [ ] **Step 3: Launch, replace voids, tally**

As Task 8 Step 5, four at a time (real Codex). Tally into `c7-runs/tally.txt`.

Reading: both rows `pass`: Part 7 ships. Either `fail` or `inconclusive`: revert Task 5's and Task 4's commits, newest first, before the final review; report DONE with the reading and the reverts; the controller tells the human partner (decision 8).

- [ ] **Step 4: Archive and commit the evidence (evals)**

As Task 8 Step 6; commit `evidence(audit): Plan C Part 7 campaign runs and tally`.

- [ ] **Step 5: Evidence note**

`## Plan C: Part 7 campaign`: the table; the arms' commits and the control's construction; per session, the first stage that raised the planted defect (the plan's own test or Review Focus line, an implementer's failing test, the task reviewer, the Codex task gate, the final reviewer, the final Codex gate, or none), read from each run's ledger and checked against the grader's summary, so a ceiling in both arms is reported as one; the plan length of each session's plan (`wc -l`) against the spec's, for the proportion change. Commit with the leak scan: `docs: Plan C evidence note, Part 7 campaign`.

---

### Task 10: Changelog, backlog and the hand-off file

**Risk tier:** low — documentation and a file outside the repository; no behaviour rule changes

**Depends on:** Task 9

**Files:**
- Modify: `CHANGELOG.md` (`## Unreleased`), `BACKLOG.md`
- Create (outside the repository): `/Users/johnss51/.cache/hyperpowers/audit-plan-c/handoff.md`

- [ ] **Step 1: Changelog**

One opening sentence (the third of three releases under the spec) and one bullet per shipped change, with the campaign readings for Parts 6 and 7. A part a campaign reverted is not listed; the split of brainstorming is listed either way.

- [ ] **Step 2: Backlog**

The parallel-development entry stays (round-two decision 2; spec Part 8 addition); its status line now says Plan C shipped in 6.24.0 and item 1 builds on the per-task worktrees and serialized merge recoverable from v6.20.0 (spec decision 2). New entries, dated today, each a paragraph and `Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope`: a rewrite of `sdd-state` in another language; upstream's `diagnosing-superpowers` skill; upstream's native `executing-plans` and nested orchestrator; a glossary file. A part a campaign sent back to design gets an entry naming its reading. Of the entries present at plan time, none is closed by this plan; re-check each against what shipped and remove only one whose work this branch completed.

- [ ] **Step 3: Hand-off file**

The file lists, as numbered steps with exact lines and where each goes, what the human partner applies themselves (spec Out of scope: files outside this repository are not edited):
1. The three standing choices (decision 9), as lines for their own instruction file: how to integrate a finished branch (merge locally into `main`, the choice they made at each of Plans A and B), whether to commit a plan and start execution (yes, as their instruction file's "Plan execution" section already says for SDD), and whether to fix Minors before finish.
2. The zsh option that stops `=word` expansion (`setopt NO_EQUALS` in `~/.zshrc`), which ends the `echo ====` aborts.
3. Sandbox exclusions for the Codex companion and for git in worktrees: the exact `sandbox.excludedCommands` entries, written after reading the current `~/.claude/settings.json` so they add only what is missing (the memory notes on the companion command shape and on worktree removal say which commands fail sandboxed).
4. An exemption for scratch scripts in the lint-on-edit hook: the hook's current matcher, read from `~/.claude/settings.json`, and the exact change that skips paths under `~/.cache/hyperpowers/` and `$TMPDIR`.
Each step says what the human partner sees when it worked. The file quotes no secret and no proxy value.

- [ ] **Step 4: Check and commit**

Run: `bash tests/docs/test-changelog-version.sh` (`## Unreleased` is accepted until the release), `bash tests/docs/docs-check.sh`.

```bash
git add CHANGELOG.md BACKLOG.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs: Plan C changelog and backlog"
```

---

## Before the Merge: An Uncommitted `BACKLOG.md` in the Main Checkout

**Run by:** the controller, inside the finishing skill's merge option, before the merge. Not a dispatched task. Git refuses to merge a branch that changes `BACKLOG.md` into a checkout where that file has uncommitted changes.

- [ ] `git -C /Users/johnss51/Development/agents/hyperpowers status --porcelain -- BACKLOG.md`. No output: merge. Otherwise follow Plan B's "Before the Merge" (Grounding): show the human partner the uncommitted lines, ask whether to commit them on `main` first (recommended) or leave the branch unmerged, and never stash, check out or discard their lines.

## After the Finish: Arms and Release

**Run by:** the controller on `main`, after the finishing skill has merged the branch locally. Not dispatched tasks.

- [ ] **Step 1: Remove the campaign arms** on bergen (`git -C <arm> status --short` prints nothing for each, then `git -C ~/.cache/hyperpowers/audit-eval/arms/.repo worktree remove <arm>` for `treatment`, `control-p6`, `control-p7`). The `refs/campaign/audit-plan-c/*` refs stay in this repository.

  Correction (2026-12-08), from the evals plan's Task 4: that task lowered bergen's Codex `model_reasoning_effort` from `xhigh` to `medium` for the campaigns and kept the original as `~/.codex/config_azure.toml.bak-20261208`. After the arms are removed, restore it on bergen (`cp ~/.codex/config_azure.toml.bak-20261208 ~/.codex/config_azure.toml`, then read back the `model_reasoning_effort` key alone, which prints `xhigh`) and add a dated line saying so to `/Users/johnss51/.cache/hyperpowers/bergen-setup/SETUP.md`.

- [ ] **Step 2: Starting state.** `git branch --show-current` prints `main`; `vrzn get` prints 6.23.0 everywhere; `git status --porcelain -- CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site` prints nothing, because Step 6 stages those paths whole. An uncommitted change there stops the release: show it to the human partner and ask whether to commit it first or leave the release for later. Uncommitted lines elsewhere (in `BACKLOG.md`, say) stay as they are.

- [ ] **Step 3: Bump.** `vrzn bump minor -y`; `vrzn get` prints 6.24.0.

- [ ] **Step 4: Changelog heading.** `## Unreleased` becomes `## 6.24.0 (<YYYY-MM-DD>)`; `bash tests/docs/test-changelog-version.sh | tail -1` passes.

- [ ] **Step 5: Digests.** `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release` ends `docs-check: OK` with no `WARN:` or `FAIL:` line.

- [ ] **Step 6: Show, commit, tag, move the plugin.** Stage `CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site`; report `bash skills/communication/scripts/show diff --cached` to the human partner; leak scan; `git commit -m "chore: release 6.24.0"`; `git tag v6.24.0`; with the sandbox off, `git -C .worktrees/plugin-install checkout --detach v6.24.0` and confirm `docs/` is absent there. This move comes after the final review, as decision 10 requires.

- [ ] **Step 7: Hand back.** The version, commit, tag and plugin move; that `/reload-plugins` or a new session loads it; that nothing was pushed in either repository; the campaign readings; and the path of the hand-off file, with its numbered steps repeated in the message so the human partner can apply them without opening it.
