---
sources: skills/developing-user-interfaces skills/communication/SKILL.md skills/systematic-debugging/SKILL.md
source-digest: ab6c4139a31f
---
# developing-user-interfaces

`developing-user-interfaces` makes the agent write down what a UI change must do before it edits, then check each item on the rendered UI and report any item it did not check as not checked.

:::{card} At a glance
**Category:** Interfaces · **Triggers on:** building, changing or fixing an interactive UI, including a quick color, theme or style edit, and before claiming a UI change works · **Hands off to:** {doc}`systematic-debugging` (after two failed attempts at one defect) and {doc}`communication` (the completion report) · **Harness notes:** `ui-measure` needs Node 20 and Playwright, and every path works without it
:::

## When it triggers

The skill's description says to use it when building, changing or fixing an interactive UI, including a quick color, theme or style edit, and before claiming any UI change works. It names a web page or app, a desktop window, a notebook widget and a terminal UI. It also applies to a plan task that carries a UI contract, whether the agent implements the task or reviews it.

Example requests:

- "The status filter menu is cut off on narrow screens. Fix it."
- "Add a delete button to each row of the orders table."
- "Is the new settings dialog done?"

## What it does

A UI edit that reads right in the code can still render wrong. A rule cancels it, the build is stale, a parent clips it, or it reaches one instance of five. The skill's rule is that a change is done when the rendered UI shows it, in every place it was meant to reach, with everything that worked before still working.

1. **The contract.** Before the first edit, the agent writes a UI contract, or takes the one in the plan task. It lists every instance the change should reach, the states, the sizes, the constraints that must hold together, the earlier fixes that must keep working, the reference to match, the setup that brings up each state, and the checks.
2. **The checklist.** The checks come from a checklist with eleven groups, from wiring and alignment to feedback states, text content and a keyboard minimum. Each group the change touches becomes contract items. Each group it does not touch gets one line saying why. Every check names how it is verified: a capture, a measurement, operating the control, or comparing an exported artifact with the screen.
3. **Fix the shared cause.** The agent changes the token, the shared component or the shared rule. The skill forbids hiding a defect with a fixed height, hidden overflow, smaller type or clipped text.
4. **Put the change on screen.** The agent rebuilds or reloads and confirms the running UI has the new code. When an edit changes nothing visible, it checks for a stale build or cancelling rules first.
5. **Capture each item.** The agent stages each state, captures it at each size, and checks that the capture shows the right page, size and state. A separate file lists the capture paths for the web, desktop windows, notebook widgets and terminal UIs. The agent uses the first path available and says which one it used. Your own screenshots outrank its captures.
6. **Re-check and report.** After every change the agent re-checks the whole contract. Each item is reported as passed with its evidence, failed with what it showed, or NOT checked with the reason. An item it did not check is never a pass. While any item is NOT checked, the report does not say the bug is fixed or the UI works. It says what changed in the code and that the result has not been seen.

### ui-measure

For a web UI, the script `ui-measure` captures one state per run and measures it at widths 390, 900 and 1440. It checks alignment, truncation, clipping, page overflow, text contrast and leaked values. Exit 0 or 1 means it measured, and 1 means at least one check failed. The agent looks at the capture for each failure before it changes code. Exit 3 means the checks were not measured, because Node is older than 20 or Playwright or a browser is missing. The agent then asks you whether to run `ui-measure --install`, which puts Playwright in `~/.cache/hyperpowers/ui-measure/`, and uses the next capture path while it waits. Until a run measures them, those checks are reported as NOT checked.

## Why it exists

The skill's red-flags table lists the thoughts that skip the look: "the code is right, so it renders right", "I fixed the one in the screenshot", "the server restarted, so it's current". Its stated reason is that your human partner sees the rendered UI, so the agent checks that.

After two failed attempts at one defect, the skill tells the agent to stop varying the fix, list what it tried and what each capture showed, and hand over to {doc}`systematic-debugging`.

## Pros

- Every instance, state and size is listed before the edit, so a fix that reaches one of five instances shows up as a gap.
- The agent fixes the shared cause and does not patch the symptom.
- Each item in the report carries evidence or an honest not-checked reason.
- `ui-measure` gives repeatable numbers for layout problems that are easy to miss by eye.
- A reviewer of a UI task renders the contract items itself and does not rely on the report.

## Cons and costs

- Writing the contract and the setup comes before the first edit, and even a one-line CSS fix needs a rendered check.
- The checks need a way to bring the UI up and into each state. Without credentials, data or a capture path, items are reported as NOT checked.
- `ui-measure` covers web UIs only, and it needs Node 20 and a one-time Playwright install.
- A failure from `ui-measure` can come from a layout the check does not model, so the agent has to read the capture before it acts.

## Skipping or overriding

The skill has no skip option, and its Red Flags table treats "there's no browser here, so I'll skip looking" as a reason to use the next capture path. You can still name the sizes and constraints you want in the contract, and your screenshots outrank its captures. You decide whether it installs Playwright.

## Works with

- {doc}`systematic-debugging` takes over after two failed attempts at one defect.
- {doc}`communication` is a required sub-skill for the completion report.
- The skill leaves aesthetic direction and brand to frontend-design, static figures and charts to dataviz, and domain rendering rules to their own plugins.

## Under the hood

{source}`skills/developing-user-interfaces/SKILL.md` holds the loop, the red flags and the report format. Two reference files and one script sit beside it:

- {source}`skills/developing-user-interfaces/checklist.md`
- {source}`skills/developing-user-interfaces/capture.md`
- {source}`skills/developing-user-interfaces/scripts/ui-measure`
