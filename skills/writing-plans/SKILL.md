---
name: writing-plans
description: Use when you have a spec or requirements for a multi-step task, before touching code
---

# Writing Plans

## Overview

Write implementation plans for an engineer who has not seen this codebase or this spec. Assume they write idiomatic code in the project's language once they know the exact interface and the exact test, and that they will make a reasonable choice wherever the plan leaves one open. What they cannot know is what you decided. A plan records what the implementer cannot decide alone: files, interfaces, invariants, test names with their assertions, and values from the spec. It carries no code bodies. Give them the whole plan as bite-sized tasks. DRY. YAGNI. TDD. Frequent commits.

Assume they are a skilled developer, but know almost nothing about our toolset or problem domain. Assume they don't know good test design very well.

**Announce at start:** "I'm using the writing-plans skill to create the implementation plan."

**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the plan's prose and for the handoff message. Your human partner reads the plan before any implementer does.

**REQUIRED SUB-SKILL:** Before you write the plan file, use hyperpowers:using-git-worktrees, "Choosing the Workspace for a Spec or Plan", unless you already did for this spec in this session.

**Save plans to:** `docs/hyperpowers/plans/YYYY-MM-DD-<feature-name>.md`
- (User preferences for plan location override this default)
- The first time a plan or spec lands in a repository, run `scripts/docs-allowlist` from this skill's directory. It writes `docs/hyperpowers/.gitignore` so that only `specs/`, `plans/` and `decisions/` are ever committed from that directory (run captures, probes, review output and ledgers stay out), and leaves an existing file alone. Commit it alongside the plan. If it prints `ignored-by`, the repository's own ignore rule excludes the whole directory: tell your human partner and ask whether to remove that rule before committing.

## Scope Check

If the spec covers several parts or subsystems, write one plan in stages: a `## Stage N: <name>` heading per part, in build order, with tasks numbered across the whole plan (Stage 2's first task follows Stage 1's last) and the usual `**Depends on:**` lines, which may cross stages. Each stage ends with working, testable software and its own verification task. SDD runs the stages start to finish without a stop between them. Write separate plans only when your human partner asks for them or wants stages run in parallel sessions.

### Checkpoint Tasks

A checkpoint is a brainstorm in the middle of a plan, for a stage whose design waits on what an earlier stage teaches. Write one only where the spec calls for one, or where your human partner asks for one while you write the plan; never add one on your own. The checkpoint is the stage's only task when you write the plan: SDD's checkpoint step adds the stage's other tasks, each depending on it. A checkpoint after the plan's first one also depends on the checkpoint before it, so no two run at once: each appends to the spec's `## Decisions` list, and when the plan lives in another repository than the code, each commits the spec in the plan's repository.

````markdown
## Stage N: <name>

### Task N: Checkpoint: <the question the stage's design turns on>

**Kind:** checkpoint

**Risk tier:** low — no code: the controller runs the brainstorm with your human partner

**Depends on:** Task <the earlier task whose result the design needs>, Task <the previous checkpoint, when the plan has one>

**Asks:** <one question for your human partner>

**Asks:** <the next question, one line each>

**Spec section:** <the spec heading the stage's design is appended under>
````

## File Structure

Before defining tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- You reason best about code you can hold in context at once, and your edits are more reliable when files are focused. Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure - but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

This structure informs the task decomposition. Each task should produce self-contained changes that make sense independently.

Ground the plan before you write it. For each convention the work will
touch, find one real example in the codebase and record it in the
Grounding section with its path and line range. If no similar code
exists, say so explicitly there. Never invent a pattern: an invented
citation sends the implementer to imitate code that is not there.

## Task Right-Sizing

A task is the smallest unit that carries its own test cycle and is worth a
fresh reviewer's gate. When drawing task boundaries: fold setup,
configuration, scaffolding, and documentation steps into the task whose
deliverable needs them; split only where a reviewer could meaningfully
reject one task while approving its neighbor. Each task ends with an
independently testable deliverable.

## Bite-Sized Task Granularity

**Each step is one action (2-5 minutes):**
- "Write the failing test" - step
- "Run it to make sure it fails" - step
- "Implement the minimal code to make the test pass" - step
- "Run the tests and make sure they pass" - step
- "Commit" - step

## Plan Document Header

**Every plan MUST start with this header:**

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** [path to the spec/design doc this plan implements — SDD reads it as binding authority; write "none" only if no spec exists]

**Goal:** [One sentence describing what this builds]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

## Global Constraints

[The spec's project-wide requirements — version floors, dependency limits,
naming and copy rules, platform requirements — one line each, with exact
values copied verbatim from the spec. Every task's requirements implicitly
include this section.]

Name here, under **Merge-expected files:**, the files every task touches by
nature (a changelog, a test index), each in backticks: two independent tasks
that share only those files are not a conflict, because every task commits
on the one feature branch, each after the one before. Put the paths on the
label's own line, as ``- **Merge-expected files:** `CHANGELOG.md`, `docs/testing.md` ``;
the dependency check reads the backticked paths on that line only.

## Review Focus

[The five input classes or failure modes the spec implies but no task's
tests exercise that are most likely to bite a person using this software
— one line each, naming the input or condition and the behavior a
reasonable person would expect, most likely first. The spec says what the
software must do, not everything it will meet, and its silence on an input
is not permission for that input to break the program. Write the list
here, once, with the spec in front of you. Then, for each line, add the
test that pins it to the task that owns the code, in that task's own step
style.]

## Grounding

[One line per convention the work touches, at minimum naming, error
handling, and test shape: `path/to/file.py:40-72`, what it shows, or
`none: no existing pattern for <convention>`. Every citation resolves to
real code; an invented citation is a plan failure.]

---
```

## Risk Tier Rubric

Assign every task a risk tier on the line under its heading (rationale
mandatory for `low`):

- **high** — touches approval-authority code (verdict-normalize,
  gate-round, ungated-ledger, or any script whose output other machinery
  trusts), concurrency/locking, security surfaces, destructive git
  operations, or durable-record writers.
- **standard** — multi-file integration, new scripts, skill text that
  changes a behaviour rule, anything not clearly low or high. The default.
- **low** — documentation; skill prose that changes no behaviour rule;
  test-only changes; mechanical edits (renames, moves, reference and typo
  fixes).

The tier dials ONLY the per-task Codex gate at execution time (an
EFFECTIVE-low task — declared low, no escalation trigger fired at any point during execution
— skips it, recorded durably); the Claude task reviewer and the final
whole-branch train never tier off.

## Task Structure

````markdown
### Task N: [Component Name]

**Risk tier:** low|standard|high — <one-line rationale>

**Depends on:** none

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks — exact signatures]
- Produces: [what later tasks rely on — exact function names, parameter
  and return types. A task's implementer sees only their own task; this
  block is how they learn the names and types neighboring tasks use.]

**Mirror:** `path/to/existing.py:40-72`, what to imitate (error handling,
test shape, naming)

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest tests/path/test.py::test_name -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Implement `function(input: InputType) -> ResultType` in `exact/path/to/file.py`**

One line on the approach when the signature and the test leave a choice
(which library call, which data structure).

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add tests/path/test.py src/path/file.py
git commit -m "feat: add specific feature"
```
````

The `**Depends on:**` line names the tasks whose completion lines must exist
before this task may be started: `none`, or `Task 1, Task 3`. It says
nothing about files; the pre-flight scan checks declared independence
against file and interface overlap separately. Every task carries the line;
a plan with no such line on any task is read as serial, each task after
every earlier one.

The `**Mirror:**` line is optional: include it when a real analogue exists
and omit it when none does. An omitted Mirror is not a placeholder. A Mirror
cites the code as it stands when the plan is written; if earlier tasks have
moved that range by the time it is read, re-locate it by the construct it
names rather than imitating whatever now sits at those lines.

A task that changes an interactive UI carries, after its Mirror line or
where that line would sit, the skill line and a UI contract with all eight
fields filled in for that task:

```markdown
**REQUIRED SUB-SKILL:** Use hyperpowers:developing-user-interfaces.
**UI contract:**
- Instances: ...
- States: ...
- Sizes: ...
- Constraints: ...
- Keep working: ...
- Reference: ...
- Setup: ...
- Checks: ...
```

A correction paragraph added to a plan during execution that alters one of
the spec's decisions names it by number and bold title, `Correction (<date>), decision <N> (<title>):`; a
later reader of the spec finds the change by that name. Numbers hold because the list is append-only once execution starts (a checkpoint appends its decisions after the last item, never inserts one).

## What a Step Contains

A step is done when the implementer can write exactly one reasonable thing
from it. That is the whole requirement: unambiguous, not complete. Each kind
of step carries what makes it unambiguous and nothing more:

- **A test step:** the test's name and its assertions, as code, with the
  spec's exact values in them.
- **A code step:** the exact signature (name, parameters, return type), the
  file it lives in, the invariants it keeps, and the specific values the
  spec pins. The implementer writes the body. A body appears only for an
  algorithm the signature and tests do not determine, or for exact copy the
  spec fixes.
- **A verification step:** the command to run and the output that means it
  passed.
- **A reference to another task:** that task's Interfaces block says what
  to use; the plan does not repeat that task's code.

A plan longer than the code it describes has written the code instead.
Lines that decide nothing are the opposite failure: No Placeholders lists
them, and the self-review catches both.

## No Placeholders

No Placeholders holds for everything a plan carries: a signature, an assertion or a value is exact. A body the signature and tests determine is left out by design; it is not a placeholder. These are **plan failures** — never write them:
- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases"
- "Write tests for the above" (without the test names and their assertions)
- "Similar to Task N" (the implementer sees only their own task: name what this task uses from Task N's Interfaces block, and write this task's own tests and signatures)
- A step that leaves a decision open: a code step without its exact signature and file, a test step without its assertions and the spec's values
- References to types, functions, or methods not defined in any task
- A Grounding or Mirror citation that does not resolve to real code
- A task with no `**Depends on:**` line (write `none` when there is none)

The one sanctioned unknown names its own resolution and its deadline:
`Unknown: <what>, validate via <method>, before Task N` or
`Assumption: <what>, validate via <method>, before Task N`, where the
method is a specific check (a named test, a probe command, a question to
a named person) and Task N is the first task that depends on the answer.
The task that performs the validation is named in the plan; a dependent
task does not start until the unknown is resolved, and a validation that
fails is a plan conflict surfaced to your human partner, not a value to
guess. Bare TBD and TODO remain plan failures.


## Self-Review

After writing the complete plan, look at the spec with fresh eyes and check the plan against it. This is a checklist you run yourself — not a subagent dispatch.

**1. Spec coverage:** Skim each section/requirement in the spec. Can you point to a task that implements it? List any gaps.

**2. Step scan:** Every step must let the implementer write exactly one reasonable thing, and no step may carry more than that: a line that decides nothing is a gap, a function body the signature and tests already determine is a transcript. Search for the patterns from the "No Placeholders" section above, and for a task without a Depends on line (a plan written under the dependency design carries one on every task). Fix them.

**3. Type consistency:** Do the types, method signatures, and property names you used in later tasks match what you defined in earlier tasks? A function called `clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

**4. Grounding is real:** every Grounding and Mirror citation resolves, and every convention the tasks touch has an entry or an explicit `none`.

**5.** **Review Focus:** For each input class or failure mode the spec implies, is there a task whose tests exercise it? The five uncovered ones most likely to bite a person go in the Review Focus section, and each line there gets its test added to the owning task. An empty section means you checked and found none, not that you skipped the check.

**6.** **Proportion:** Compare the plan's length to the spec's. A plan several times longer than the spec it implements is a transcript of the program, not a plan. If code blocks are most of the document, replace bodies with signatures, test names and assertions, and check that each step is still unambiguous.

**7.** **UI tasks:** every UI task has both the skill line and the UI contract, and each contract has all eight fields.

If you find issues, fix them inline. No need to re-review — just fix and move on. If you find a spec requirement with no task, add the task.

## Codex Plan Review Gate (Claude Code only)

After the plan self-review and before presenting the plan to the user, run the
Codex review gate over the plan file as a **document** review using the plan
recipe. Follow
[../requesting-code-review/codex-review-gate.md](../requesting-code-review/codex-review-gate.md):
probe availability; if Codex is present, provide the source spec path and the plan
path, have it review the plan (feasibility, task sizing, missing steps, ordering,
type/signature consistency, and spec coverage), and resolve blocking findings in
the convergence fix loop (document-gate backstop of 2 rounds) before the execution
handoff; if Codex is absent, emit the no-Codex notice and proceed. The plan review also checks each task's declared risk tier against the rubric above — a mis-tiered task is a blocking-eligible finding. Deliver the rubric with the review: include the Risk Tier Rubric's three tier definitions verbatim in the review context (the dossier's adjudications input, or the prompt itself) — the reviewer is stateless and cannot load this skill, so a tier check without the rubric in-context is vacuous. On round 1 the
gate also runs the Round-1 Algorithm Assessment when the plan has material
algorithmic or data-structure choices (advisory; adjudicated before the loop's
exit rule and locked in the round ledger — see the gate doc's §3 and §5). A skipped or degraded gate never blocks the
handoff. After a backstop exit, fix in the plan each finding you confirmed whose fix changes nothing your human partner approved, and name those fixes in the handoff message as not re-reviewed by Codex. Any other finding still open does block it: list it for your human partner and wait for them to say proceed or fix before the execution handoff. When this gate is skipped or degraded (Codex absent, preflight failure), or its outcome is unknown, the plan's low tiers are still honoured at execution.

## Execution Handoff

After saving the plan, hand off to execution. Commit the plan before the handoff. A standing instruction from your human partner about this step (commit the plan and start, say) is followed without asking. If the plan gate's backstop exit left a finding for your human partner, hand off only after they have seen it and said to proceed or the fixes they asked for are made. **Subagent-Driven Development is the default** — do not ask your human partner to pick an execution method. Announce the handoff and proceed:

**"Plan complete and saved to `docs/hyperpowers/plans/<filename>.md`. Executing with Subagent-Driven Development (fresh subagent per task, review between tasks)."**

Name the branch that holds the plan (on a detached HEAD, the commit), and the checkout's path when it is a worktree.

- **REQUIRED SUB-SKILL:** Use hyperpowers:subagent-driven-development
- Fresh subagent per task, then one task reviewer returning a spec verdict and a quality verdict

**If your human partner explicitly requested inline execution** (execute in this session, no subagents):
- **REQUIRED SUB-SKILL:** Use hyperpowers:executing-plans
- Batch execution with checkpoints for review
