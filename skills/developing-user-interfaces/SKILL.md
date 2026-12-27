---
name: developing-user-interfaces
description: Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), including a quick color, theme or style edit, and before claiming any UI change works.
---

# Developing User Interfaces

## Overview

A UI edit that reads right in the code can still render wrong: a rule cancels it, the build is stale, a parent clips it, or it reaches one instance of five. Your human partner sees the rendered UI, so that is what you check.

**Core principle:** a UI change is done when the rendered UI shows it, in every place it was meant to reach, with everything that worked before still working.

**Done means rendered evidence.** Each contract item is reported passed with its evidence (a capture path or a measurement), failed, or NOT checked with the reason. An item you did not check is never a pass, and your description of the fix is not evidence.

## When to Use

- Building, changing or fixing anything a person sees and operates: a web page or app, a desktop window (Qt, Electron), a notebook widget, a terminal UI.
- Before saying a UI change works, a one-line CSS fix included.
- A plan task that carries a UI contract, as its implementer or its reviewer.

This skill checks that what was built renders and works. It leaves aesthetic direction, brand and visual identity to frontend-design, static figures and charts to dataviz, and domain rendering rules (molecular depiction, for example) to their own plugins.

**Platform rules:** when `references/<platform>.md` exists for the platform at hand in this skill's directory, read it before writing the contract.

## The Loop

1. **Write the UI contract before the first edit**, in the session, or take the one in the plan task. Read [checklist.md](checklist.md) while writing it.
   - **Instances:** every page, dialog, panel and component the change should reach, found by searching the code, not only the one in the screenshot.
   - **States:** default, hover, focus, selected, disabled, open, empty, loading and error, as they apply.
   - **Sizes:** narrow, intermediate and wide widths, or the window and terminal sizes the UI supports.
   - **Constraints:** every condition that must hold at once, written out ("stays on one row above 900 px, stays inside the card, no label truncated").
   - **Keep working:** fixes made earlier in the session or task.
   - **Reference:** what to match: a sibling page, the Add view, a template, or your human partner's screenshot.
   - **Setup:** how to bring the UI up and into each state, so another agent can repeat it: the start command, prerequisites (seed data, environment variables, a signed-in account), the steps that stage each state, and cleanup (servers to stop, data to remove).
   - **Checks:** each checklist group the change touches becomes contract items, one per check that applies, each naming how it is verified. Each group it does not touch gets one line saying why ("Feedback states: no operation added or changed").
2. **Fix the shared cause.** Change the token, the shared component or the shared rule, and let each instance pick it up. Never hide a defect with a fixed height, hidden overflow, smaller type or clipped text.
3. **Put the change on screen.** Rebuild, restart or hard-reload, then confirm the running UI has the new code ([capture.md](capture.md), "Making the change visible"). When an edit changes nothing visible, check for a stale build or cancelling rules before trying another fix.
4. **Look at every contract item in its state.** Stage the state, capture it at each size, and check the capture is valid: the right page, the right size, not blank, the state actually shown. [capture.md](capture.md) lists the capture paths for each surface; use the first one available and say which you used. Run `scripts/ui-measure` on a web UI. Compare against the reference. Your human partner's screenshots outrank your captures.
5. **Re-check the whole contract after every change,** the Keep working items included. A change that satisfies one constraint and breaks another is not a fix.
6. **Report** each contract item as the Report section says.

**Two failed attempts at one defect:** stop varying the fix. List what you tried and what each capture showed, then use hyperpowers:systematic-debugging to find the root cause before a third attempt. Suspect a stale build and style rules that cancel each other first.

## Using ui-measure

For a web UI, `scripts/ui-measure` in this skill's directory captures and measures one state per run:

```
scripts/ui-measure <url> [--widths 390,900,1440] [--state <name>] [--out <dir>] [--step <action>]... [--scope <selector>] [--project <dir>]
```

Steps stage the state, in order: `hover:<selector>`, `click:<selector>`, `focus:<selector>`, `wait:<ms>` (at most 5000), `key:<key>`. A run writes `<state>-<width>.png` and `findings-<state>.json` to `--out`, and runs for other states can share that directory. The checks are `alignment`, `truncation`, `clipping`, `page-overflow`, `contrast` and `leaked-values`; [capture.md](capture.md) has an example.

- **Exit 0 or 1:** measured; 1 means at least one `fail`. Look at the capture for each `fail` before changing code: a layout the check does not model, such as a card grid wrapped to one column, can produce one. A `fail` the capture contradicts goes in the report with the capture path and the reason.
- **`needs-review`** (text over an image, a pseudo-element layer): settle it by looking at the capture, or report it NOT checked.
- **Exit 2:** a usage, navigation, step, scope or measuring error (such as `focus probe failed`), or an output file that already exists. Fix the call, and give a new state a new `--state` rather than deleting earlier captures. A run killed partway can leave a `.lock-<state>` file, and the error names it. Remove it only after confirming no ui-measure run for that state and output directory is still running; otherwise wait, or use another `--state` or `--out`.
- **Exit 3:** NOT measured (Node below 20, or Playwright or a browser unavailable). Ask your human partner whether to run `scripts/ui-measure --install`, which installs Playwright into `~/.cache/hyperpowers/ui-measure/`, and wait for the answer. Meanwhile use the next capture path in capture.md, and report the measured checks NOT checked until a run measures them.

## Red Flags

| Thought | Reality |
|---|---|
| "The code is right, so it renders right." | Rules cancel, builds go stale, and parents clip. Look at the rendered result. |
| "I fixed the one in the screenshot." | The screenshot shows one instance. The contract lists all of them. |
| "This change can't affect that other fix." | Re-check the contract. A fix that breaks an earlier fix is common. |
| "There's no browser here, so I'll skip looking." | Use the next capture path in capture.md, and report anything still unchecked as NOT checked. |
| "The server restarted, so it's current." | Confirm the running UI shows the new code. |
| "One more tweak will do it." | After two failed attempts, find the root cause. |

## Report

Every contract item gets one line:

- **passed**, with its evidence: the capture path (`menu-open-390.png`) or the measurement (`clipping width=390 fail=0`);
- **failed**, with what the capture or measurement shows;
- **NOT checked**, with the reason (no capture path available, the state needs credentials you do not have, ui-measure NOT measured).

Name the capture path you used. Items only your human partner's screenshot shows count as checked by them, and items it does not show are NOT checked. "Should be fixed now" is not a report.

**While any item is NOT checked,** the report does not say the bug is fixed or the UI works, hedged or not. It says what changed in the code and that the result has not been seen. Wrong: "I fixed the header alignment." Right: "I changed the header's flex rule in layout.css; I have not seen the result rendered."

**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the completion report.

## Reviewing a UI Task

A reviewer of a task with a UI contract follows its Setup and renders the contract items itself, with [capture.md](capture.md), instead of trusting the report.

- An item reported passed with no evidence, or one you reproduced and cannot see: Critical.
- An item left NOT checked without a reason, or items reported passed in a contract with no Setup: Important.
- An item you cannot reproduce from the Setup (a missing service, credentials, data you cannot stage): report it NOT checked yourself, with the reason. It is not a finding against the implementer.
