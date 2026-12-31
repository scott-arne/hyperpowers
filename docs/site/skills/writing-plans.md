---
sources: skills/writing-plans skills/brainstorming/SKILL.md skills/brainstorming/after-the-design.md skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/final-and-finish.md docs/hyperpowers/specs/2026-08-09-risk-tiering-prompt-hygiene-design.md
source-digest: b7b3b1998f25
---
# writing-plans

`writing-plans` turns an approved spec or set of requirements into a written implementation plan that an engineer with no context could follow task by task.

:::{card} At a glance
**Category:** Process · **Triggers on:** you have a spec or requirements for a multi-step task, before any code is touched · **Hands off to:** {doc}`subagent-driven-development` by default, or {doc}`executing-plans` when you ask for inline execution · **Harness notes:** the Codex plan review runs on Claude Code only
:::

## When it triggers

The skill's description says to use it when you have a spec or requirements for a multi-step task, before touching code. In plain words, it runs once the design is settled and the work is big enough to need more than one step. On the architectural path, {doc}`brainstorming` invokes it after you approve the spec.

Example requests:

- "The spec is approved. Write the implementation plan."
- "Here are the requirements for the billing migration. Plan the work before we start."
- "Break this feature into tasks."

## What it does

The agent announces that it is using the skill. Before it writes the plan file, it chooses the branch or worktree through {doc}`using-git-worktrees` without asking you, unless it already did for this spec in this session. It saves the plan to `docs/hyperpowers/plans/YYYY-MM-DD-<feature-name>.md`. The first time a plan or spec lands in a repository, it runs `scripts/docs-allowlist`, which writes `docs/hyperpowers/.gitignore` so that only `specs/`, `plans/`, and `decisions/` are ever committed from that directory.

It writes for an implementer who has not seen your codebase or the spec but writes idiomatic code once they know the exact interface and the exact test. The plan records what that implementer cannot decide alone: files, interfaces, invariants, test names with their assertions, and values from the spec. It carries no code bodies. Before defining tasks it maps which files will be created or modified and what each is responsible for. It also grounds the plan: for each convention the work touches, it finds one real example in the codebase and records its path and line range, or states that no similar code exists. An invented citation counts as a plan failure.

Every plan starts with a header: a pointer to the spec, the goal, the architecture, the tech stack, a Global Constraints section holding the spec's project-wide requirements with exact values, a Review Focus section, and a Grounding section. Review Focus lists the five inputs or failure modes the spec implies but no task's tests exercise that are most likely to bite a person using the software, and each line gets its test added to the task that owns the code. Tasks are sized so that each carries its own test cycle and is worth a fresh reviewer's attention. Steps inside a task are single actions of two to five minutes: write the failing test, run it, write the minimal code, run it again, commit. A step is done when the implementer can write exactly one reasonable thing from it: a test step gives the test's name and its assertions, as code, with the spec's values; a code step gives the exact signature and file, the invariants it keeps and the values the spec pins, and the implementer writes the body. A body appears only for an algorithm the signature and tests do not determine, or for exact copy the spec fixes.

Each task also declares a `**Depends on:**` line naming the tasks whose completion lines must exist before it may be started, `none` when there are none. The line says nothing about files, and the pre-flight scan checks declared independence against file and interface overlap separately. A plan with no such line on any task is read as serial. The Global Constraints section can name merge-expected files, such as a changelog every task touches, so two tasks that share only those are not counted as a conflict. A task without the line is a placeholder failure in the self-review.

A spec with several parts or subsystems becomes one plan in stages, not one plan per part: a `## Stage N: <name>` heading per part, in build order, with tasks numbered across the whole plan (Stage 2's first task follows Stage 1's last) and `**Depends on:**` lines that may cross stages. Each stage ends with working, testable software and its own verification task, and {doc}`subagent-driven-development` runs the stages start to finish without a stop between them. Separate plans are for when you ask for them or want stages run in parallel sessions.

A stage whose design waits on what an earlier stage teaches can open with a checkpoint task, a brainstorm in the middle of the plan. The agent writes one only where the spec calls for it, or where you ask for one while it writes the plan, never on its own. When the plan is written, the checkpoint is the stage's only task; the checkpoint step at execution adds the stage's other tasks, each depending on it. A checkpoint after the plan's first one also depends on the checkpoint before it, so no two run at once: each appends to the spec's `## Decisions` list, and when the plan lives in another repository than the code, each commits the spec in the plan's repository. The format:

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

Each task also declares a risk tier on the line under its heading:

- **high:** approval-authority code, concurrency or locking, security surfaces, destructive git operations, or durable-record writers.
- **standard:** the default. Multi-file integration, new scripts, skill text that changes a behavior rule.
- **low:** documentation, skill prose that changes no behavior rule, test-only changes, and mechanical edits (renames, moves, reference and typo fixes). A low tier needs a written rationale.

The tier decides only one thing at execution time: whether the per-task Codex review runs. The Claude task reviewer and the final whole-branch review never tier off.

The skill forbids placeholders in everything a plan carries, so a signature, an assertion or a value is exact: "TBD", "TODO", "add appropriate error handling", "write tests for the above" without the test names and assertions, "similar to Task N", and citations that do not resolve. The one allowed unknown names how it will be resolved and before which task. After writing, the agent runs a self-review against the spec: coverage, a scan of every step for lines that decide nothing and for bodies the signature and tests already determine, type consistency across tasks, whether the citations are real, whether the Review Focus inputs have tests, the plan's length against the spec's, since a plan several times longer than its spec is a transcript of the program, and whether every task that changes an interactive UI carries the {doc}`developing-user-interfaces` skill line and a UI contract with all eight fields (instances, states, sizes, constraints, what must keep working, the reference, the setup, and the checks).

On Claude Code it then runs the Codex plan review before showing you the plan. Codex checks feasibility, task sizing, missing steps, ordering, signature consistency, spec coverage, and each task's declared tier against the rubric. When the plan has material algorithmic or data-structure choices, the first round also assesses them. If Codex is absent or the review is skipped, the plan's low tiers still hold at execution. If the review ends its second round with blocking findings still open, the agent lists them and waits for you to say proceed or fix before it hands off.

The agent commits the plan before the handoff; a standing instruction from you about that step (commit the plan and start, say) is followed without asking. The skill then hands off without asking you to pick an execution method. The default is {doc}`subagent-driven-development`: "Plan complete and saved to `<path>`. Executing with Subagent-Driven Development (fresh subagent per task, review between tasks)." The message also names the branch that holds the plan, and the checkout's path when it is a worktree. If you explicitly asked for inline execution, it uses {doc}`executing-plans` instead.

## Why it exists

An implementer who lacks context fills the gaps with guesses. A plan with exact file paths, signatures, test assertions, values from the spec and verification commands removes those gaps without writing the code for the implementer, and the grounding requirement stops the plan from inventing conventions the codebase does not have. Risk tiers exist to scale per-task review cost to per-task risk without weakening the final gates; the design is in {source}`docs/hyperpowers/specs/2026-08-09-risk-tiering-prompt-hygiene-design.md`, and the decision records are kept in `docs/hyperpowers/decisions/` and described in {doc}`../advanced/decision-records`.

## Pros

- Each task is self-contained, so a fresh subagent can implement it from its own text.
- A large spec runs as one plan in stages, so the work does not stop between parts, and a checkpoint lets a later stage's design use what the earlier stages built.
- The dependency lines tell {doc}`subagent-driven-development` which tasks are ready to start, and a plan without them runs serially. When two ready tasks have no order between them, the skill may run both at once, and a plan opts out with the Global Constraints line `SDD lanes: serial`.
- Citations to real code keep implementers from imitating patterns that are not in the repository.
- Risk tiers let documentation, test-only and mechanical tasks skip the per-task Codex review while risky ones keep it.
- The no-placeholder rule and the self-review catch gaps before execution starts, when they are cheapest to fix.
- The plan names its spec, so the execution skill can treat the spec as the tiebreaker when the plan conflicts with itself.

## Cons and costs

- Writing a plan takes real time and tokens, even without code bodies: every signature, assertion and command has to be exact.
- Writing the plan is itself a stage before any code runs, and the Codex plan review adds rounds on Claude Code.
- A stage behind a checkpoint has no tasks until the checkpoint runs, so its size and cost are unknown when the plan is reviewed.
- A plan written in detail can go stale if the codebase moves before execution, and its citations then point at old line ranges.
- The tier is a judgment call, and a mis-tiered task either gets a review it did not need or skips one it did. The Codex plan review exists partly to catch this.
- For a change small enough to hold in your head, the plan is overhead.

## Skipping or overriding

Tell the agent where to save the plan if you do not want the default `docs/hyperpowers/plans/` location; the skill lets your preference override it. Ask for inline execution if you want {doc}`executing-plans` instead of subagents. Skipping the plan for a one-step change is reasonable, and {doc}`brainstorming` already skips the spec and plan on its bounded and spike paths.

## Works with

- {doc}`brainstorming` invokes this skill after you approve the spec.
- {doc}`using-git-worktrees` chooses the branch or worktree before the plan is written.
- {doc}`subagent-driven-development` is the default handoff.
- {doc}`executing-plans` is the handoff when you ask for inline execution.
- {doc}`requesting-code-review` holds the Codex review gate that checks the plan before you see it.
- {doc}`communication` governs the plan's prose and the handoff message.

## Under the hood

- {source}`skills/writing-plans/SKILL.md` holds the plan header, the stages and the checkpoint task format, the risk tier rubric, the task structure, what a step contains, the no-placeholder rules, the self-review, and the handoff.
- {source}`skills/writing-plans/scripts/docs-allowlist` writes the allowlist `.gitignore` for the planning directory and leaves an existing one alone.
