---
name: hyperpowers
description: Software-engineering workflow skills: brainstorming, specs, plans, TDD, debugging, code review. Use for any coding, design, planning, debugging, or review task.
---

# Hyperpowers {{VERSION}} (bundled for Claude Desktop / claude.ai)

Hyperpowers is a complete software development methodology for coding agents. It provides composable skills that guide you through brainstorming, spec writing, implementation planning, test-driven development, systematic debugging, and code review.

## Skill Catalog

The skills bundled in this package:

- **brainstorming** — Use before any creative work - creating features, building components, adding functionality, or modifying behavior. Explores user intent, requirements and design before implementation. → `skills/brainstorming/INSTRUCTIONS.md`
- **communication** — Use when writing prose a person will read - a report, summary, or reply to your human partner, a PR description, commit message, or document - and when asked to make text read less like AI. → `skills/communication/INSTRUCTIONS.md`
- **developing-user-interfaces** — Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), including a quick color, theme or style edit, and before claiming any UI change works. → `skills/developing-user-interfaces/INSTRUCTIONS.md`
- **dispatching-parallel-agents** — Use when facing 2+ independent tasks that can be worked on without shared state or sequential dependencies. → `skills/dispatching-parallel-agents/INSTRUCTIONS.md`
- **executing-plans** — Use when you have a written implementation plan to execute in a separate session with review checkpoints. → `skills/executing-plans/INSTRUCTIONS.md`
- **finishing-a-development-branch** — Use when implementation is complete, all tests pass, and you need to decide how to integrate the work. Guides completion of development work by presenting structured options for merge, PR, or cleanup. → `skills/finishing-a-development-branch/INSTRUCTIONS.md`
- **optimizing-performance** — Use when you intend to actually make code faster and land the change. A confirmed hot path, a performance regression, or a concrete speed/memory/throughput target, not just diagnose it. → `skills/optimizing-performance/INSTRUCTIONS.md`
- **profiling-performance** — Use when code is slower than expected, latency or throughput has regressed, memory/allocation use is unexplained, a hot loop is suspected, a throughput ceiling is hit, or optimization is being considered. → `skills/profiling-performance/INSTRUCTIONS.md`
- **receiving-code-review** — Use when receiving code review feedback, before implementing suggestions, especially if feedback seems unclear or technically questionable. Requires technical rigor and verification, not performative compliance. → `skills/receiving-code-review/INSTRUCTIONS.md`
- **requesting-code-review** — Use when completing tasks, implementing major features, or before merging to verify work meets requirements. → `skills/requesting-code-review/INSTRUCTIONS.md`
- **subagent-driven-development** — Use when executing implementation plans with independent tasks in the current session. → `skills/subagent-driven-development/INSTRUCTIONS.md`
- **systematic-debugging** — Use when encountering any bug, test failure, or unexpected behavior, before proposing fixes. → `skills/systematic-debugging/INSTRUCTIONS.md`
- **test-driven-development** — Use when implementing any feature or bugfix, before writing implementation code. → `skills/test-driven-development/INSTRUCTIONS.md`
- **using-git-worktrees** — Use when starting feature work that needs isolation from current workspace or before executing implementation plans. Ensures an isolated workspace exists via native tools or git worktree fallback. → `skills/using-git-worktrees/INSTRUCTIONS.md`
- **(using-hyperpowers is this router document itself in the bundled environment)**
- **writing-plans** — Use when you have a spec or requirements for a multi-step task, before touching code. → `skills/writing-plans/INSTRUCTIONS.md`
- **writing-skills** — Use when creating new skills, editing existing skills, or verifying skills work before deployment. → `skills/writing-skills/INSTRUCTIONS.md`

## The Rule

**Before ANY response—including clarifying questions—check whether a skill applies.** Even a 1% chance means you should read the skill's file fully and follow it.

In this bundled environment, you load skills by **reading their full `skills/<name>/INSTRUCTIONS.md` file directly**. Reading the file replaces the `Skill` tool you would use in Claude Code or other harnesses. Each bundled skill's instructions live in its INSTRUCTIONS.md (renamed from SKILL.md at packaging time — the upload format allows only one file named SKILL.md per bundle). When a skill applies:

1. Read the complete `skills/<name>/INSTRUCTIONS.md` file.
2. Follow its instructions exactly.
3. Do not rationalize or skip steps.

If the skill turns out not to apply after reading it, that's fine—continue with the task.

## Instruction Priority

These skills override default system prompt behavior, but **user instructions always take precedence**:

1. **User's explicit instructions** (CLAUDE.md, direct requests) — highest priority
2. **Hyperpowers skills** — override default system behavior where they conflict
3. **Default system prompt** — lowest priority

If user instructions say "don't use TDD" and a skill says "always use TDD," follow the user's instructions. The user is in control.

## Skill Priority

When multiple skills could apply, use this order:

1. **Process skills first** (brainstorming, systematic-debugging) — these determine HOW to approach the task
2. **Implementation skills second** (test-driven-development, writing-plans) — these guide execution

"Let's build X" → brainstorming first, then implementation skills.
"Fix this bug" → systematic-debugging first, then domain-specific skills.
Writing for your human partner (a summary, a finding, a design, a plan, a recommendation, or any reply longer than a few sentences) → communication before you write it.

## Asking Your Human Partner

When your human partner has a choice to make, ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one. Put the context in the question itself: what is being decided and what they need to know to decide it, written for someone who did not follow the work. While the widget is open it may be all they can see, and what you write in your thinking may never reach them. Each option's description says what it buys and what it costs, and your recommended option comes first, its label ending "(Recommended)" and its description opening with the reason you recommend it. The communication skill (`skills/communication/INSTRUCTIONS.md`) has the detail.

## Showing Your Human Partner

When your human partner should look at an image or a rendered page (a screenshot, a chart, an HTML report), open it for them: read the communication skill (`skills/communication/INSTRUCTIONS.md`) and run its `scripts/show file <path>`, without asking first. Your chat text says what they are looking at and gives the URL as a link, written before any selection widget about it, because a link inside the widget cannot be clicked. A diff they have to read goes through `scripts/show diff <git diff arguments>` from the same skill. It opens nothing on its own: your chat text carries the `stat=` summary it printed, a sentence on what changed, every `path=` line as a path of its own, which they open in their editor to read the diff there, and every `deleted=` line as a file the change removes. A long diff never goes into the message whole. When a selection widget asks about a diff, its question carries the summary, that sentence and the paths instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full. The communication skill (`skills/communication/INSTRUCTIONS.md`) has the detail.

## Environment Adaptations

This bundle runs in Claude Desktop / claude.ai, where some Claude Code-specific infrastructure is unavailable:

- **Codex review gates:** Every skill that mentions a "Codex review gate" (specs, plans, code) has a documented fallback path for when codex-plugin-cc is not available. In this environment, Codex gates CANNOT run. When a skill reaches a Codex gate step, emit the notice "Codex review gate unavailable in this environment; proceeding per skill's no-Codex path" ONCE (the first time you encounter a gate), then follow the skill's documented fallback. **Never fabricate a Codex verdict.** The skills work fully without Codex—the gates are optional second-opinions.

- **Helper scripts and plugin infrastructure:** Skills may reference helper scripts under `${CLAUDE_PLUGIN_ROOT}`, session hooks, git-keyed scratch directories, or plugin cache paths. These are Claude Code-specific mechanisms. When a skill's helper script cannot run, follow the skill's prose contract manually and keep any durable notes it would have written in the working directory instead (e.g., markdown files for plans, specs, or review reports).

- **Subagent dispatches:** Skills that dispatch subagents assume a dispatch tool is available. When no dispatch tool exists in this environment, execute the work sequentially in the current conversation instead. Treat each "dispatch" instruction as "do this work now, in-conversation."

- **Platform mechanics precedence:** Where a bundled skill's platform mechanics (Skill tool invocation, subagent dispatch, plugin-cache paths, session hooks) contradict this document, this document governs in this environment; the skill's substantive process is unchanged.

## Red Flags

These thoughts mean STOP—you're rationalizing:

*In this bundle, "invoke the skill" means: read that skill's `skills/<name>/INSTRUCTIONS.md` in full and follow it.*

| Thought | Reality |
|---------|---------|
| "This is just a simple question" | Questions are tasks. Check for skills. |
| "I need more context first" | Skill check comes BEFORE clarifying questions. |
| "Let me explore the codebase first" | Skills tell you HOW to explore. Check first. |
| "I can check git/files quickly" | Files lack conversation context. Check for skills. |
| "Let me gather information first" | Skills tell you HOW to gather information. |
| "This doesn't need a formal skill" | If a skill exists, use it. |
| "I remember this skill" | Skills evolve. Read current version. |
| "This doesn't count as a task" | Action = task. Check for skills. |
| "The skill is overkill" | Simple things become complex. Use it. |
| "I'll just do this one thing first" | Check BEFORE doing anything. |
| "This feels productive" | Undisciplined action wastes time. Skills prevent this. |
| "I know what that means" | Knowing the concept ≠ using the skill. Invoke it. |

## Getting Started

Re-read "The Rule" section above to reinforce the skill-invocation discipline, then check the catalog for the skill that matches your current task.
