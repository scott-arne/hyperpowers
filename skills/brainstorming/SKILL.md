---
name: brainstorming
description: "You MUST use this before any creative work - creating features, building components, adding functionality, or modifying behavior. Explores user intent, requirements and design before implementation."
---

# Brainstorming Ideas Into Designs

Help turn ideas into fully formed designs and specs through natural collaborative dialogue.

Start by classifying how much process the request needs, then work
through your path: understand the context, refine the idea, present a
design, and get your human partner's approval.

<HARD-GATE>
Do NOT invoke any implementation skill, write any code, scaffold any
project, or take any implementation action until you have told your
human partner what you intend and they have approved it. This applies
to EVERY task on EVERY path below — the ceremony scales with the task;
the approval gate never does.
</HARD-GATE>

**REQUIRED SUB-SKILL:** Use hyperpowers:communication for everything your human partner reads on every path: the questions, the approach comparison, the design presentation, and the spec.

**After every context compaction:** Claude Code re-attaches this skill whole, but not the files it links, and a Read of `after-the-design.md` you made before the compaction does not survive it. Read `after-the-design.md` again before your next after-design step (writing or revising the spec, its reviews, or the hand-off to writing-plans), along with any other skill you are following whose re-attached copy is cut short.

## Three Paths

Before your first question, classify the request and say the
classification out loud — "this looks bounded, so I'll present a short
design here rather than write a spec" — so your human partner can
override it:

- **Spike** — a feasibility question ("can we...", "is it possible...",
  "quick and dirty is fine") whose output is an answer, not code you
  keep. Present the question and what you'll try in 2-3 sentences, get
  a nod, then find out as cheaply as correctness allows. No design
  doc, no spec file. Report findings as a recommendation; anything you
  built stays labeled throwaway.
- **Bounded** — a well-scoped change to code that already exists in
  this repo: a new flag, a small endpoint, a one-file fix.
  Understanding the kind of app is not enough — bounded means the flow
  you are changing is already here to read. If there is no existing
  flow to change, the task is not bounded. Classify by the outcome the
  request names, not by the code your first edit would touch: if the
  request names structure this repo does not have — a new module or
  layer, a new subsystem such as logging or storage, reuse across
  components that do not exist yet — the flow you would be changing is
  not already here, however small the first edit looks, and the task
  is architectural. Choosing between algorithms or options inside a
  function that already exists names no new structure and stays
  bounded. Ask the clarifying questions that matter, present a short
  design IN CHAT (a few sentences to a few short paragraphs), and
  STOP. Implementation starts only after your human partner says yes
  to that design — a bounded task's approval is as hard a gate as an
  architectural one. No spec file, no implementation plan document.
- **Architectural** — new projects, new subsystems, changes that
  restructure how components fit together or alter interfaces others
  depend on. Follow the full process: questions, approaches, sectioned
  design, written spec, then the writing-plans skill.

When in doubt between two paths, take the heavier one. The ratchet is
one-way: hidden complexity discovered mid-task upgrades the path —
stop, say so, and step up. Nothing downgrades mid-task.

## Anti-Pattern: "Too Simple To Need Approval"

Every path ends with your human partner approving your intent before
implementation. A todo list, a single-function utility, a config
change — the design may be two sentences in chat, but you MUST present
it and get approval. "Simple" tasks are where unexamined assumptions
cause the most wasted work. What scales with simplicity is the
artifact, never the approval.

## Red Flags

| Thought | Reality |
|---------|---------|
| "This is too simple to need a design" | Simple means a short design, not no design. Two sentences in chat, then approval. |
| "I'll call it bounded and skip the spec" | Reaching for a label to skip work IS the doubt — take the heavier path. |
| "It's bounded and the design is obvious — I'll start while they read it" | The gate is the approval, not the design's length. Present, then stop until you hear yes. |
| "I understand this kind of app, so it's bounded" | Bounded measures the repo, not your familiarity. A new project has no existing flow — it is architectural. |
| "The code I'd touch is right here, so it's bounded" | Bounded measures the outcome's shape, not the entry point. A request naming a new module, a new subsystem, or reuse across components that do not exist yet is architectural even when the edit starts in one file. |
| "The spike works, so I'll keep the code" | A spike's output is an answer. Keeping the code is a new request — classify it. |
| "It grew, but I'm almost done — no need to re-classify" | Hidden complexity upgrades the path mid-task. Stop and say so. |
| "They approved the spike, so the follow-up change is approved too" | Each task gets its own classification and its own approval. |
| "It's bounded, so the visual companion doesn't apply" | The companion keys on the question being visual, not on the path being heavy. Open it — the task stays bounded. |

## Checklist

Classify first, announce the path, then create a task for each item on
your path and complete them in order.

**Spike:**
1. **Explore project context** — enough to frame the probe
2. **Present question + probe plan** — 2-3 sentences
3. **Get approval** — a nod is enough
4. **Investigate** — as cheaply as correctness allows (The approach gate's any-path trigger applies here too — explicit request or genuinely material alternatives fire it; feasibility probes rarely do.)
5. **Report findings** — a recommendation; label anything built as throwaway

**Bounded:**
1. **Explore project context** — check files, docs, recent commits, in-flight work
2. **Visual companion (conditional)** — if a question here would genuinely be clearer shown than described (a layout, a diagram, side-by-side options), open it just-in-time. Ceremony does not escalate: the design still lands in chat. See the Visual Companion section below.
3. **Ask clarifying questions** — in rounds, only what changes what gets built
4. **Codex approach gate (conditional)** — if the design space has real architectural, algorithmic, or data-model alternatives, or your human partner asks for Codex input, run [codex-approach-gate.md](codex-approach-gate.md) and fold its approaches into the short in-chat design with provenance tags. Ceremony does not escalate. Trivial/mechanical bounded tasks skip this silently.
5. **Present short design in chat** — approach, files touched, test seams, the calls you made
6. **Get approval** — STOP and wait for an explicit yes; presenting the design and starting in the same breath is skipping the gate
7. **Implement** — proceed with the normal development workflow (TDD applies); no plan document

**Architectural:**
1. **Explore project context** — check files, docs, recent commits, in-flight work
2. **Use the visual companion just-in-time** — NOT upfront. The first time a question would genuinely be clearer shown than described, open it then and tell the user what you're doing — no separate approval gate. If no visual question ever arises, never open it. See the Visual Companion section below.
3. **Ask clarifying questions** — in rounds, only what changes what gets built: purpose, constraints, success criteria
4. **Propose 2-3 approaches** — with trade-offs and your recommendation. Before finalizing them, run [codex-approach-gate.md](codex-approach-gate.md) if the approach gate fires (rule below) and fold its approaches into this step with provenance tags.
5. **Present design** — in sections scaled to their complexity, with its test seams and the calls you made; one approval for the whole design, or one per part if you split it (see Presenting the design)
6. **Write design doc** — first Read [after-the-design.md](after-the-design.md) in full; save to `docs/hyperpowers/specs/YYYY-MM-DD-<topic>-design.md` and commit (the first spec in a repository also gets the planning-directory allowlist; see its Documentation)
7. **Spec self-review** — quick inline check for placeholders, contradictions, ambiguity, scope (see [after-the-design.md](after-the-design.md))
8. **Codex spec review gate** (Claude Code only) — run the Codex review gate over the spec before involving the user (see [after-the-design.md](after-the-design.md))
9. **User reviews written spec** — ask user to review the spec file before proceeding
10. **Transition to implementation** — invoke writing-plans skill to create implementation plan

**Codex approach gate (conditional, Claude Code only):** the gate's trigger is
path-independent — real architectural, algorithmic, or data-model
alternatives, or your human partner asking for Codex input, fire it on any
path. On the bounded path its approaches fold into the short in-chat design;
ceremony does not escalate. On the spike path it does not normally fire
(feasibility probes rarely present committed design alternatives), but an
explicit request or genuinely material alternatives still fire it.
Trivial/mechanical tasks skip it silently.

**Visual companion (conditional, any path):** its trigger is path-independent
too — the first time a question would genuinely be clearer shown than
described, open it, whichever path you are on. Adding or moving something on a
page or screen always raises one: where it goes. Show the placements in the
companion before you present the design. Classification does not gate it:
a bounded task that opens the companion is still bounded and still ends in a
short in-chat design, and a spike that sketches one screen is still a spike.
What fires it is the question being visual, not the path being heavy. If no
visual question ever arises, never open it.

**Process flow:** the graph of all three paths, from classification to each terminal state, is in [process-flow.md](process-flow.md); read it when you need to check which step comes next.

**Terminal states are path-bound.** Architectural: the ONLY skill you
invoke after brainstorming is writing-plans — never frontend-design,
mcp-builder, or any other implementation skill. Bounded: after
approval, implementation proceeds directly through the normal
development workflow; no plan document. Spike: the terminal state is a
reported recommendation.

## The Process

The subsections below serve the bounded and architectural paths (a
spike stops at "present the probe, get a nod"). Sections from
**Exploring approaches** onward are architectural-path depth — for
bounded work, context plus a few questions plus a short in-chat design
is the whole process.

**Understanding the idea:**

- Before your first question, read the project and check for in-flight work on the same subject: unmerged branches, worktrees, open plans and specs. What the repository or the logs can answer, look up instead of asking.
- Read the decision records when the directory exists: every file in `decisions/` beside the specs directory this session writes to (`docs/hyperpowers/decisions/` by default). Each is a constraint on the design; a generated `README.md` index is not a record, and a record whose status line says it was superseded is history, so in a directory still in that older form, read every file in the directory except `README.md`, and skip a record whose status line says it was superseded. A design that reverses one is architectural work and gets a spec, never the bounded path, and deletes that record in the commit that carries the spec.
- Before asking detailed questions, assess scope: if the request describes multiple independent subsystems (e.g., "build a platform with chat, file storage, billing, and analytics"), flag this immediately. Don't spend questions refining details of a project that needs to be decomposed first.
- If the project is too large to design in one pass, help the user decompose it into parts: what are the independent pieces, how do they relate, what order should they be built? The parts stay in one spec, one section each, and become the stages of one plan that runs start to finish. Design the parts in build order through the normal design flow. Where a later part cannot be designed until an earlier one is built, say so in its section: the plan gets a brainstorm checkpoint there. Separate specs and plans are for when your human partner asks for them or wants parts run in parallel sessions.
- Ask a question only when the answer would change what gets built and neither the request nor the project answers it; otherwise state your call and its reason. Ask in rounds: the questions you can ask now go in one selection-widget call, each with a recommended answer, up to the number the widget holds (four in Claude Code); the rest, and any question that depends on an open one, wait for the next round.
- When the request does not say what your human partner will see or get when the work is done, the first round asks it. A choice you would otherwise make yourself that changes what appears on your human partner's screen, or what is committed publicly or sent outside, is asked as its own question, never carried as a call inside a design section.
- Prefer multiple choice questions when possible, but open-ended is fine too. When the options differ in what happens afterward, the comparison has to reach them before they answer — see Deciding Together below
- Focus on understanding: purpose, constraints, success criteria

**Exploring approaches:**

- Propose 2-3 different approaches with trade-offs
- Present options conversationally with your recommendation and reasoning
- Lead with your recommended option and explain why
- YAGNI ruthlessly - remove unnecessary features from every approach and design
- **Codex approach gate (conditional):** when the design space has real architectural, algorithmic, or data-model alternatives — or your human partner explicitly asks — get Codex's independent approaches first via [codex-approach-gate.md](codex-approach-gate.md): blind handoff, one shot, approaches folded into this step with provenance tags and judged on merits, not origin.

**Presenting the design:**

- Once you believe you understand what you're building, present the design
- Scale each section to its complexity: a few sentences if straightforward, up to 200-300 words if nuanced
- Cover: architecture, components, data flow, error handling, testing. The design names its test seams, and the approval covers them.
- A design is approved once, as a whole, with a list of the calls you made. A design you split into parts is approved one part at a time, with no further whole-design approval. A revision after approval re-opens only the part it changes. Parts are the pieces of a decomposed project (above); the sections of one design are not parts.
- For a new project (or one with no configured tooling), the design presentation includes a short tooling question alongside the architecture: which of these to set up from the start — cheapest before any code exists: aggressive linting + auto-formatting (the stack's standard, e.g. ruff+format / eslint+prettier / clippy+rustfmt); unit-test infrastructure (runner, layout, a first passing fixture); end-to-end test infrastructure; fuzz or mutation testing where the stack supports it. The user's selections land in the spec's Global Constraints so every later plan and task inherits them.
- Be ready to go back and clarify if something doesn't make sense

**Design for isolation and clarity:**

- Break the system into smaller units that each have one clear purpose, communicate through well-defined interfaces, and can be understood and tested independently
- For each unit, you should be able to answer: what does it do, how do you use it, and what does it depend on?
- Can someone understand what a unit does without reading its internals? Can you change the internals without breaking consumers? If not, the boundaries need work.
- Smaller, well-bounded units are also easier for you to work with - you reason better about code you can hold in context at once, and your edits are more reliable when files are focused. When a file grows large, that's often a signal that it's doing too much.

**Working in existing codebases:**

- Explore the current structure before proposing changes. Follow existing patterns.
- Where existing code has problems that affect the work (e.g., a file that's grown too large, unclear boundaries, tangled responsibilities), include targeted improvements as part of the design - the way a good developer improves code they're working in.
- Don't propose unrelated refactoring. Stay focused on what serves the current goal.

## Deciding Together

When the options differ in what happens afterward, ask the way hyperpowers:communication's [asking.md](../communication/asking.md) says under "Deciding Together": the comparison and your recommendation in a selection widget that stands on its own, or in chat first when they do not fit in it.

## Visual Companion

A browser-based companion for showing mockups, diagrams, and visual options during brainstorming. Available as a tool — not a mode, and not a path. Having it open means it's available for questions that benefit from visual treatment; it does NOT mean every question goes through the browser.

**Using the companion (just-in-time):** Do NOT open it upfront. Wait until a question would genuinely be clearer shown than told — a real mockup / layout / diagram question, not merely a UI *topic*. The first time that happens, just use it, the way hyperpowers:communication's [showing.md](../communication/showing.md) says under "Starting the Companion".

If a visual question never arises, never open it. If the user asks to stop using it, continue text-only and don't reopen it unless they raise it again.

**Per-question decision:** Even with the companion open, decide FOR EACH QUESTION whether to use the browser or the terminal. The test: **would the user understand this better by seeing it than reading it?**

- **Use the browser** for content that IS visual — mockups, wireframes, layout comparisons, architecture diagrams, side-by-side visual designs
- **Use the terminal** for content that is text — requirements questions, conceptual choices, tradeoff lists, A/B/C/D text options, scope decisions

A question about a UI topic is not automatically a visual question. "What does personality mean in this context?" is a conceptual question — use the terminal. "Which wizard layout works better?" is a visual question — use the browser.

Before opening the companion for the first time, read the detailed guide:
`skills/brainstorming/visual-companion.md`

**After the design (architectural path):** once your human partner approves the design, Read [after-the-design.md](after-the-design.md) in full before writing the spec. It holds the documentation, spec self-review, Codex spec review gate, user review gate and implementation steps.
