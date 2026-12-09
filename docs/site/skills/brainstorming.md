---
sources: skills/brainstorming skills/communication/asking.md skills/communication/showing.md skills/requesting-code-review/codex-review-gate.md skills/using-hyperpowers/SKILL.md docs/hyperpowers/specs/2026-07-10-codex-design-collaboration-design.md
source-digest: 81eeba8aafeb
---
# brainstorming

Before the agent writes any code, `brainstorming` classifies your request, works out what you want through questions, and gets your approval of a design.

:::{card} At a glance
**Category:** Process · **Triggers on:** any request to create a feature, build a component, add functionality, or change behavior · **Hands off to:** {doc}`writing-plans` (architectural path only) · **Harness notes:** the Codex approach consultation and spec review run on Claude Code only; the visual companion needs a browser
:::

## When it triggers

The skill's description says the agent must use it before any creative work: creating features, building components, adding functionality, or modifying behavior. In plain words, any request that would change what the code does starts here, however small.

Example requests:

- "Let's make a React todo list."
- "Add a `--dry-run` flag to the export command."
- "Can we cache the search results? Quick and dirty is fine."

## What it does

The agent starts by classifying the request and saying the classification aloud, so you can override it. There are three paths:

- **Spike.** A feasibility question ("can we...", "is it possible..."). The agent states the question and what it will try in two or three sentences, waits for your nod, investigates as cheaply as correctness allows, and reports a recommendation. Anything it built stays labeled throwaway. No spec file.
- **Bounded.** A well-scoped change to code that already exists in the repository, such as a new flag or a one-file fix. The agent asks the clarifying questions that matter, presents a short design in chat, and stops. It implements only after you say yes. No spec file and no plan document.
- **Architectural.** A new project, a new subsystem, or a change that restructures how components fit or alters interfaces others depend on. A request that names structure the repository does not have (a new module, a logging subsystem, reuse across components that do not exist yet) is architectural even when the first edit is small.

When the agent is unsure between two paths it takes the heavier one. If hidden complexity turns up mid-task, it stops, says so, and steps up a path. It never steps down.

Every path ends with your approval before implementation. The skill states this as a hard gate: no implementation skill, no code, no scaffolding until you have been told what the agent intends and have approved it. The ceremony scales with the task, and the approval does not.

On the bounded and architectural paths the agent first reads the project, including the decision records when the directory exists, and checks for in-flight work on the same subject: unmerged branches, worktrees, open plans and specs. What the repository or the logs can answer it looks up rather than asks. It asks a question only when the answer would change what gets built and neither your request nor the project answers it; otherwise it states its call and the reason. Questions come in rounds: those it can ask now go in one selection widget, each with a recommended answer, up to four on Claude Code, and the rest, including any that depend on an open answer, wait for the next round. If your request does not say what you will see or get when the work is done, the first round asks that. A choice that changes what appears on your screen, or what is committed publicly or sent outside, gets a question of its own rather than being made inside the design. When the options differ in what happens afterward (an interface, a stored format, a default, a dependency, work that would be redone), the comparison has to reach you before you answer: the fork, what each option buys, costs and rules out later, and a recommendation with its reason. The rules for this, called "Deciding Together", now live in the `asking.md` file of {doc}`communication`: the comparison goes in a selection widget that stands on its own, the question naming the fork and each option's description carrying its part, or in a chat message first when it does not fit there.

When a request is too large to design in one pass, the agent helps you split it into parts, and the parts stay in one spec, one section each, designed in build order. They become the stages of one plan that runs start to finish. Where a later part cannot be designed until an earlier one is built, its section says so, and the plan gets a brainstorm checkpoint there (see {doc}`writing-plans`). Separate specs and plans are for when you ask for them or want parts run in parallel sessions.

Two optional steps can fire on any path:

- **Visual companion.** When a question would be clearer shown than described (a layout, a diagram, side-by-side options), the agent starts a local server with `--open` and opens a browser tab, telling you in the same message, the way `showing.md` in {doc}`communication` describes under "Starting the Companion". It decides per question: text questions stay in the terminal. The agent warns that the companion is token-intensive and drops it if you ask.
- **Codex approach consultation.** On Claude Code, when the design space has real architectural, algorithmic, or data-model alternatives, or when you ask for Codex input, the agent gives Codex your idea, your answers, and codebase facts, but not its own candidate approaches. Codex proposes two or three approaches once, and the agent merges them into its own with provenance tags such as `(Codex)` and `(both converged)`. If the Codex plugin is absent, the agent says so once and continues.

On the architectural path the agent then proposes two or three approaches with a recommendation, presents the design in sections, naming its test seams and listing the calls it made, and asks you to approve it once, as a whole (a design split into parts is approved one part at a time instead, and a later revision re-opens only the part it changes). It then writes a spec to `docs/hyperpowers/specs/YYYY-MM-DD-<topic>-design.md`. The spec has a `## Decisions` section with one list item per decision. The agent commits the spec, checks it for placeholders, contradictions, scope, and ambiguity (a large design is split into parts of this spec, one plan stage each, not into separate specs), runs the Codex spec review on Claude Code, and then asks you to review the written spec, listing any blocking findings the review left open after its second round. After you approve, it invokes {doc}`writing-plans`. That is the only skill it invokes next.

The skill's `SKILL.md` is under the 20,000 characters Claude Code re-attaches after a context compaction, so it comes back whole. The spec-writing steps are in `after-the-design.md`, which the agent reads once you approve the design. A compaction drops that read, so the skill tells the agent to read the file again before its next after-design step: writing or revising the spec, its reviews, or the hand-off to writing-plans.

## Why it exists

A coding agent given a request tends to start writing code, and the cost of unexamined assumptions lands in rework. The skill makes the agent ask what you are trying to do first, and it scales the effort to the request so a one-line fix does not get a design document. The spec carries its own `## Decisions` list. A decision that is hard to reverse, surprising without context and the result of a real trade-off also gets a one-paragraph record in `docs/hyperpowers/decisions/`, written with the spec; {doc}`../advanced/decision-records` describes the records. The approach consultation comes from {source}`docs/hyperpowers/specs/2026-07-10-codex-design-collaboration-design.md`, which has Codex propose approaches blind so that its ideas are not anchored on the agent's.

## Pros

- You approve what will be built before any code exists, on every path.
- The agent says how much process it is applying, so you can ask for more or less.
- Questions come in rounds and only when the answer changes what gets built, with a written comparison before any choice that is costly to reverse.
- Architectural work leaves a committed spec that records what was decided and why.
- The Codex consultation and spec review give a second model's view, and the skill continues without them when Codex is absent.

## Cons and costs

- Every request, even a small one, adds a round trip before work starts: a classification, a design, and your yes.
- The architectural path is long: questions, approaches, sectioned design, spec, self-review, Codex review, your review, then planning. Expect many turns before code.
- The visual companion is token-intensive, and it opens a browser tab on your machine.
- The Codex steps need the Codex plugin and run on Claude Code only. Other harnesses skip them.
- The classification is a judgment call. The agent can pick a path that feels wrong to you, and you have to say so.

## Skipping or overriding

Tell the agent the path you want: "treat this as a spike", "skip the spec, a short design in chat is enough", or "stay text-only, no visual companion". The agent announces its classification so that you can do this. You cannot skip the approval itself while the skill is active, because the skill treats approval as mandatory on every path. On a small change, the way to keep it cheap is a two-sentence design in chat and a quick yes.

## Works with

- {doc}`using-hyperpowers` loads this skill when your request looks like creative work.
- {doc}`writing-plans` is the next step on the architectural path.
- {doc}`communication` governs everything you read from the agent during brainstorming: the questions, the comparison, the design, and the spec. Its `asking.md` holds Deciding Together, and its `show` script runs this skill's server as a display-only companion under its own project directory.
- {doc}`requesting-code-review` holds the Codex review gate that checks the spec before you see it.

## Under the hood

- {source}`skills/brainstorming/SKILL.md` holds the three paths and the checklists.
- {source}`skills/brainstorming/after-the-design.md` holds the architectural path's steps after you approve the design: the spec and any decision record, the self-review, the Codex spec review, your review of the spec, and the hand-off to writing-plans.
- {source}`skills/brainstorming/process-flow.md` draws the three paths as one graph.
- {source}`skills/brainstorming/codex-approach-gate.md` defines the one-shot Codex consultation: when it fires, the blind handoff, and how approaches are merged.
- {source}`skills/brainstorming/visual-companion.md` is the guide the agent reads before opening the companion.
- {source}`skills/brainstorming/scripts/start-server.sh` and {source}`skills/brainstorming/scripts/stop-server.sh` start and stop the companion's local server; `server.cjs`, `helper.js`, and `frame-template.html` in the same directory serve the pages. `start-server.sh` takes `--detached-only` (refuse to start where detached processes are reaped) and `--no-owner-watch` (only the idle timeout stops the server), which communication's `show` uses. `server.cjs` serves `/files/` responses under a `sandbox` Content-Security-Policy, so a file opened in its own tab runs no script on the companion's origin, and it falls back to reading the screen directory on a timer when `fs.watch` fails, as it does in Claude Code's Bash sandbox on macOS.
- {source}`skills/requesting-code-review/codex-review-gate.md` is the shared Codex gate the spec review follows.
