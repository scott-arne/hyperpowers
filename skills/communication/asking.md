# Asking Your Human Partner

Part of the communication skill: [SKILL.md](SKILL.md) holds the four rules for asking. This file holds the detail.

## The Widget per Harness

| Harness | Selection widget |
|---|---|
| Claude Code (CLI, desktop, web, IDE extensions) | AskUserQuestion |
| Kimi | AskUserQuestion |
| Antigravity | `ask_question` |
| Codex | none documented: numbered list |
| OpenCode | none documented: numbered list |
| Pi | none documented: numbered list |
| Cursor | none documented: numbered list |
| Factory Droid | none documented: numbered list |
| Copilot CLI | none documented: numbered list |

A harness not in the table uses the numbered list until its tool-mapping file names a widget. AskUserQuestion takes up to four questions per call and two to four options per question, and adds its own free-text choice, so never add an "Other" option yourself.

## Deciding Together

Five-word labels with a line of description each are plenty for "which of
these do you prefer" and nowhere near enough for a choice your human partner
has to live with. Whenever the options differ in what happens afterward — an
interface, a stored format, a default, a dependency, work that would have to
be redone — the comparison has to reach them before they answer.

It has three parts:

1. **The fork**: what actually differs between the options, not what they
   are named.
2. **For each option**: what it buys, what it costs, and what it rules out
   later. Say which choices are cheap to change afterward and which are
   not.
3. **Your recommendation**, and the reason you hold it.

When the comparison fits in the widget, put it there: the question names the
fork, each option's description carries that option's part, and your
recommended option comes first, its description opening with the reason.
When it does not fit, because there are more options or consequences than a
description can hold, send it as a chat message first, then ask with a widget
that still stands on its own as the asking rules in [SKILL.md](SKILL.md) say.
Either way, what you write in your thinking does not count: while the widget
is open it may be all they can see.

If the options differ only in what they are called — a name, an ordering, a
wording — ask directly. There is nothing to compare.

## Open Questions

A question with no fixed options (a name, a number, what they want a screen to show) is asked in plain text with no widget. Say in the same sentence what the answer will be used for.

## Notes on an Answer

The widget lets your human partner attach notes to the option they pick. The notes are the answer: when a note changes or limits the option, the note governs. When a note asks something or raises a doubt, answer it before you act on the option, and ask again if the note leaves the choice open.

## More Than Four Questions

The widget carries four questions per call. With more, ask first the questions whose answers the others depend on, then the rest in a second call, each call's questions standing on their own. Short independent questions can share a call; a question whose options depend on another's answer waits for that answer.
