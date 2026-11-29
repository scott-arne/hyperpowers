---
name: using-hyperpowers
description: Use when starting any conversation - establishes how to find and use skills, requiring skill invocation before ANY response including clarifying questions
---

<SUBAGENT-STOP>
If you were dispatched as a subagent to execute a specific task, ignore this skill.
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
If you think there is even a 1% chance a skill might apply to what you are doing, you ABSOLUTELY MUST invoke the skill.

IF A SKILL APPLIES TO YOUR TASK, YOU DO NOT HAVE A CHOICE. YOU MUST USE IT.

This is not negotiable. You cannot rationalize your way out of this.
</EXTREMELY-IMPORTANT>

## The Rule

**Invoke relevant or requested skills BEFORE any response or action** — including clarifying questions, exploring the codebase, or checking files. If it turns out wrong for the situation, you don't have to use it.

**Before entering plan mode:** if you haven't already brainstormed, invoke the brainstorming skill first.

Then announce "Using [skill] to [purpose]" and follow the skill exactly. If it has a checklist, create a todo per item.

## Skill Priority

When multiple skills apply, process skills come first — they set the approach, then implementation skills (frontend-design, etc.) carry it out. Brainstorming and systematic-debugging are Superpowers' most common process skills, but the rule holds for any of them.

- "Let's build X" → hyperpowers:brainstorming first, then implementation skills.
- "Fix this bug" → hyperpowers:systematic-debugging first, then domain skills.
- Writing for your human partner (a summary, a finding, a design, a plan, a recommendation, or any reply longer than a few sentences) → hyperpowers:communication before you write it.

## Asking Your Human Partner

When your human partner has a choice to make, ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one. Put the context in the question itself: what is being decided and what they need to know to decide it, written for someone who did not follow the work. While the widget is open it may be all they can see, and what you write in your thinking may never reach them. Each option's description says what it buys and what it costs, and your recommended option comes first, its label ending "(Recommended)" and its description opening with the reason you recommend it. hyperpowers:communication has the detail.

## Showing Your Human Partner

When your human partner should look at an image or a rendered page (a screenshot, a chart, an HTML report), open it for them: load hyperpowers:communication and run its `scripts/show file <path>`, without asking first. Your chat text says what they are looking at and gives the URL as a link, written before any selection widget about it, because a link inside the widget cannot be clicked. A diff they have to read goes through `scripts/show diff <git diff arguments>` from the same skill. It opens nothing on its own: your chat text carries the `stat=` summary it printed, a sentence on what changed, every `path=` line as a path of its own, which they open in their editor to read the diff there, and every `deleted=` line as a file the change removes. A long diff never goes into the message whole. When a selection widget asks about a diff, its question carries the summary, that sentence and the paths instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full. hyperpowers:communication has the detail.

## Red Flags

These thoughts mean STOP—you're rationalizing:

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

## Platform Adaptation

If your harness appears here, read its reference file for special instructions:

- Codex: `references/codex-tools.md`
- Pi: `references/pi-tools.md`
- Antigravity: `references/antigravity-tools.md`

## User Instructions

User instructions (CLAUDE.md, AGENTS.md, GEMINI.md, etc, direct requests) take precedence over skills, which in turn override default behavior. Only skip skill workflows or instructions when your human partner has explicitly told you to.
