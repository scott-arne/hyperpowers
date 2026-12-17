# Developing User Interfaces: Design

## Problem

The human partner's agent logs hold 925 UI fix requests from 125 sessions in 31 projects (`docs/hyperpowers/2026-12-16-ui-fix-request-research.md`). Most of the cost comes from process failures, not from any single kind of visual defect:

- 41 reports in 9 projects of a fix claimed done when nothing visible had changed.
- 40 fixes that broke something already working, in 11 projects.
- 16 fixes that reached only some of the places they were meant to.
- 16 changes that were invisible because the app was not rebuilt, restarted or reloaded.
- 14 times the human asked the agent to render the result and look at it.

Behind those come recurring visual defects:

- controls on one row out of alignment, and items not centered in their containers;
- menus and dialogs clipped, and labels truncated while there is room;
- hover, selected and disabled states that cannot be seen;
- color with the wrong meaning or too little contrast;
- a theme applied partway, and Add and Edit views that differ;
- exports that do not match the screen;
- controls that do nothing;
- internal values leaking into the UI.

Hyperpowers has no UI guidance and no rule about verifying a rendered result. Anthropic's frontend-design skill, the one UI skill installed, was never model-invoked in two and a half months of UI work, because brainstorming's architectural path forbids implementation skills after the design and no later step names it.

Seven external packages were read for rules and checks: impeccable, Foreman, ai-web-design, vercel-labs agent-skills, ui-ux-pro-max, bencium-marketplace and frontend-design. Only two of them make the agent inspect a rendered UI (impeccable's finish reviewer and bencium's design-qe). None of them covers rebuilding before looking, re-checking earlier fixes, export-versus-screen parity, or any surface besides web and mobile.

## Goals

1. One hyperpowers skill holding the rules and checks that apply to nearly all interactive UI work: web pages and apps, desktop windows (Qt, Electron), notebook widgets, and terminal UIs.
2. The skill makes the agent show, from the rendered UI, that a change took effect everywhere it was meant to, without breaking an earlier fix. It reports every check it could not run as not checked.
3. The skill is loaded where UI work happens: directly in a session, inside SDD implementers, and by SDD task reviewers.
4. An optional measurement script catches the few-pixel defects a model misses on a screenshot, for web UIs, and every other path still works without it.
5. A place for platform-specific rules to attach later without another skill in the listing.
6. A prioritized list of follow-on coverage in the research note, and figure-specific findings kept in their own note.

## Out of scope

- Static data figures and plots. Their findings go to `docs/hyperpowers/2026-12-16-figure-fix-request-notes.md` for a later extension. Claude Code's bundled dataviz skill covers chart construction.
- Chemistry and biology rendering. Molecular depiction belongs to pymol-hyperpowers.
- Aesthetic direction, brand and visual identity. That stays with frontend-design, or with brainstorming's design output.
- Platform reference files (web/CSS, notebook widgets, Qt, Angular, React, terminal UIs). This spec defines where they go. Each is its own later work, ranked in the research note.
- Hook-based enforcement. It is a follow-up if the evaluation shows the skill text alone does not change behavior.
- Native mobile (iOS, Android).

## Decisions

1. **One skill, `developing-user-interfaces`.** The rules, the verification loop, the checklist and the capture procedures sit in one skill directory. Rejected: a development skill plus a separate read-only verification skill (Codex's proposal). It separates builder from checker, but costs two listing entries, two sets of trigger evals and extra steps on small changes; the SDD task reviewer gives the independent check instead (decision 8). Rejected: one skill per platform, which multiplies listing entries and repeats the general rules in each.
2. **The skill loads at implementation and review time.** In direct sessions it loads by its description. In plans, writing-plans gives each UI task a `REQUIRED SUB-SKILL` line, which SDD implementers read in the task text, and the task reviewer prompt carries the same line. Brainstorming is unchanged. Rejected: routing the skill from brainstorming, which forbids implementation skills after the design and is where frontend-design went unused. Rejected: relying on the description alone, because the skill listing can drop descriptions to bare names, and because `REQUIRED SUB-SKILL` lines bound in 14 of 15 eval sessions where prose pointers bound in 0 of 15 (decision record 2026-11-19).
3. **A UI contract comes before any edit.** The agent writes down:
   - every instance the change should reach;
   - the states and sizes to check;
   - every constraint that must hold at once;
   - the session's earlier fixes;
   - the reference to match.

   The verification checks each item. This answers partial fixes and fix-one-break-another loops, which no package addresses beyond Vercel's audit-then-verify table for view transitions. Rejected: a checklist read only at the end, which leaves the instance list and the constraints unwritten while editing.
4. **Done means rendered evidence, and an unchecked item is never a pass.** Each contract item is reported as passed with evidence (a capture path or a measurement), failed, or NOT checked with the reason. The agent's description of its fix is not evidence. Taken from bencium design-qe ("never report a NOT measured check as a pass", `design-qe/skills/design-qe/SKILL.md:8-11`) and impeccable's finish reviewer ("a claimed fix you cannot see in the recaptures is unresolved", `plugin/agents/impeccable-finish-reviewer.md:43`). Rejected: self-attested checklists (ui-ux-pro-max, Vercel), which the logs show agents answer without looking.
5. **Verification renders the UI, with an optional web measurement script.** `scripts/ui-measure` measures misalignment, truncation with room, clipping, page overflow, contrast and leaked values on a web page, using Playwright. Without Playwright the loop falls back to screenshots, then to asking the human, and says which checks did not run. Chosen by the human partner. Rejected: instructions only, which rely on the model reading screenshots; the logs show it missing few-pixel defects. Rejected: scripts for every surface, which means four toolchains, and no package has proven Qt or terminal measurement to borrow from.
6. **Playwright comes from the project, or from a one-time cache install the human approves.** The script resolves `playwright` or `playwright-core` from the project's `node_modules`, then from `~/.cache/hyperpowers/ui-measure/` (section 5 has the resolution order and install). It installs there only when the agent has asked and the human said yes. Nothing in the skill runs a command that can download a package without that approval: no bare `npx`, only installs already resolved. Rejected: a plugin-level Node dependency (upstream is zero-dependency, and the plugin-install worktree is sparse); an `npx` call at run time, which downloads silently when the package is missing; vendoring a browser.
7. **The checklist holds only checks you can verify.** A check is verified on a capture, by measurement, by operating the control and observing the resulting state (the selection reaches program state, a filter changes the rows), or by comparing an exported or saved artifact with the screen. Each item says which of these it uses, and the groups run functional before cosmetic, as in impeccable's triage order (`reference/polish.md:27`). Rejected: the packages' taste layers (banned fonts and palettes, "AI tell" lists, required motion, 20- and 40-point scores). They encode one designer's preferences, would push internal and scientific tools away from familiar conventions, and cannot be verified.
8. **The SDD task reviewer re-captures the UI contract.** The reviewer follows the contract's Setup and renders the contract items itself, using the skill's capture procedures. Severities:
   - An item reported passed with no evidence, or that the reviewer reproduced and cannot see, is a Critical finding.
   - An item left NOT checked without a reason is an Important finding, and so is a contract with items reported passed but no Setup.
   - An item the reviewer cannot reproduce from the Setup (a missing service, credentials, data it cannot stage) is reported NOT checked by the reviewer, with the reason, and is not a finding against the implementer.

   Rejected: trusting the implementer's report, which is the false-completion failure in the logs.
9. **Platform rules attach as `references/<platform>.md`.** They are read only when the work touches that platform, as `profiling-performance` does with `references/cpp.md`, `javascript.md` and `python.md`. None is written in this work.
10. **Two consecutive failed attempts on one defect hand over to systematic-debugging.** The agent lists what it tried and finds the root cause before a third variation. It suspects a stale build and style rules cancelling each other first (frontend-design: "CSS classes that cancel each other out", `SKILL.md:55`). Taken from Foreman ("When the build fails twice on the same thing, change the frame", `skills/foreman/SKILL.md:403`) and the human's repeated requests for an attempt log. The skill points to systematic-debugging instead of restating its process.

## Design

### 1. Files

```
skills/developing-user-interfaces/
  SKILL.md        the loop, red flags, report format (under 10,000 bytes)
  checklist.md    the defect checks (section 3)
  capture.md      bringing the change on screen and capturing it, per surface (section 4)
  scripts/
    ui-measure    executable entry point (Node, ESM)
    ui-measure-lib/  in-page measurement code, kept apart so tests can load it
```

`SKILL.md` frontmatter:

```yaml
name: developing-user-interfaces
description: Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), and before claiming any UI change works.
```

`SKILL.md` carries `**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the completion report.` It names hyperpowers:systematic-debugging for decision 10. It states what the skill leaves to others: aesthetic direction to frontend-design, figures to dataviz, and domain rendering rules to their own plugins.

### 2. The loop in `SKILL.md`

Core principle: a UI change is done when the rendered UI shows it, in every place it was meant to reach, with everything that worked before still working.

1. **Write the UI contract** before editing, in the session (or in the plan task, section 6):
   - **Instances:** every page, dialog, panel and component the change should reach, found by searching the code, not only the one in the screenshot.
   - **States:** default, hover, focus, selected, disabled, open, empty, loading and error, as they apply.
   - **Sizes:** narrow, intermediate and wide widths, or the window and terminal sizes the UI supports.
   - **Constraints:** every condition that must hold at once, written out ("stays on one row above 900 px, stays inside the card, no label truncated").
   - **Keep working:** fixes made earlier in the session or task.
   - **Reference:** what to match, such as a sibling page, the Add view, a template, or the human's screenshot.
   - **Setup:** how to bring the UI up and into each state, so another agent can repeat it: the start command, prerequisites (seed data, environment variables, a signed-in account), the steps that stage each state, and cleanup (servers to stop, data to remove).
   - **Checks:** read `checklist.md` while writing the contract. Each checklist group the change touches becomes contract items, one per check that applies, each naming how it is verified. Each group it does not touch gets one line saying why ("Feedback states: no operation added or changed").
2. **Fix the shared cause.** Change the token, the shared component or the shared rule, and let each instance pick it up. Never hide a defect with a fixed height, hidden overflow, smaller type or clipped text.
3. **Put the change on screen.** Rebuild, restart or hard-reload, then confirm that the running UI has the new code. When an edit changes nothing visible, check for a stale build or cancelling rules before trying another fix.
4. **Look at every contract item in its state.** Bring the UI into the state, capture it, and check that the capture is valid: the right page, the right size, not blank, the state actually shown. Run `ui-measure` where it applies. Compare against the reference. The human's screenshots outrank the agent's captures.
5. **Re-check the whole contract after every change,** including the "keep working" items. A change that satisfies one constraint and breaks another is not a fix. After two failed attempts at one defect, follow decision 10.
6. **Report** each contract item as passed (with the capture path or the measurement), failed, or NOT checked with the reason. The agent's description of a fix is not evidence, and "should be fixed now" is not a report.

A red-flags table answers the rationalizations seen in the logs:

| Thought | Reality |
|---|---|
| "The code is right, so it renders right." | Rules cancel, builds go stale, and parents clip. Look at the rendered result. |
| "I fixed the one in the screenshot." | The screenshot shows one instance. The contract lists all of them. |
| "This change can't affect that other fix." | Re-check the contract. The logs show this break in 11 projects. |
| "There's no browser here, so I'll skip looking." | Use the next capture path in capture.md, and report anything still unchecked as NOT checked. |
| "The server restarted, so it's current." | Confirm the running UI shows the new code. |
| "One more tweak will do it." | After two failed attempts, find the root cause. |

### 3. `checklist.md`

The agent reads it while writing the UI contract (section 2, step 1), not at the end. Each item states the check and how to verify it (capture, measurement, operating the control, or comparing an artifact, per decision 7), in this order:

1. **Wiring.** Activate every control the change touches.
   - Navigation reaches the intended target.
   - Edit views show the saved values.
   - Filters, search and pagination apply, and reset when they should.
   - Selection reaches program state.
   - A feature that is not built has no control.
2. **Alignment.**
   - Controls sharing a row share height and vertical center.
   - Edges that should line up in a row or column do, measured within 1 px.
   - Icons, avatars and images meant to be centered in their containers are.
   - Labels sit next to what they label.
3. **Clipping and overflow.**
   - Menus, dropdowns, popovers and tooltips open fully inside the window at every edge, never cut by an ancestor's overflow.
   - Dialogs and their buttons are fully visible at the smallest supported size.
   - Nothing spills out of its container, and nothing scrolls sideways unintentionally.
4. **Truncation and wrapping.**
   - Nothing truncates while space remains.
   - Headings, action labels, error text and distinguishing names are never cut.
   - Short, typical, very long and empty content are all tried.
   - Text wraps before it truncates, and truncated text has a way to see the full value.
5. **States.**
   - Default, hover, focus, pressed, selected, disabled and read-only are each visibly distinct, with interactive states more prominent than rest.
   - Every theme is checked.
   - Disabled text stays legible, and selection stays visible over custom colors and in every view.
   - Tooltips and overlays do not block the control beneath them.
6. **Color and contrast.**
   - Text reaches 4.5:1. Large text, meaningful icons and control boundaries reach 3:1.
   - Color never carries meaning alone, and a color never contradicts its meaning elsewhere in the app.
   - Themes and accents come from tokens. After a theme or accent change, search the code for the old values.
   - Light and dark are checked separately, and a chosen theme does not revert.
7. **Consistency.**
   - Paired views (Add and Edit, create and update) share one implementation and look the same.
   - A page matches its siblings and its reference, and dialogs and menus take the app's styles.
   - Export, print and save produce what the screen shows.
8. **Sizing and responsive behavior.**
   - Check at narrow, intermediate and wide sizes.
   - Layout reflows before text truncates, and a fix for one size leaves the others as they were.
   - Embedded widgets report their size to their host.
   - Images keep their aspect ratio.
9. **Feedback states.**
   - An operation longer than about a second shows progress, determinate when the total is known.
   - No status outlives the work it describes, and nothing spins forever.
   - Empty states tell no data, no results and failure apart.
   - Errors persist until fixed and name the next step, and entered input survives an error.
10. **Text content.**
    - No internal value reaches the screen: `[object Object]`, object reprs, hashes, raw ids, icon-font ligature names, `undefined`, `NaN`, `null`, or a stray `0` from a conditional.
    - Labels name the action, and a placeholder is never the only label.
    - Terms are used consistently.
11. **Keyboard minimum.**
    - Focus is visible.
    - Dialogs take focus and return it on close.
    - Targets are at least 24 by 24 CSS px, or the platform's equivalent.

One closing line covers spacing, type and borders: they match the surrounding scale and the reference.

### 4. `capture.md`

For each surface, an ordered list of capture paths. The agent uses the first one available and reports which it used.

- **Web:**
  1. The harness's browser tool, when one is configured.
  2. `scripts/ui-measure`, which saves a screenshot per width and state as well as measuring.
  3. Asking the human for a screenshot. Items that only the human's screenshot shows count as checked by the human, and items it does not show are NOT checked.
- **Desktop.** Qt: a small script that drives the window and saves `QWidget.grab()` output, with `QT_QPA_PLATFORM=offscreen` where a display is unavailable, or an OS window capture. Electron goes through the web path, over its remote debugging port.
- **Notebook widgets.** Execute the notebook and render it in the host the human uses (JupyterLab, Marimo, VS Code), because hosts size and theme outputs differently. Capture through the web path. Check the widget again after the notebook is saved and reopened.
- **Terminal UIs.** Run in a fixed-size terminal session (`tmux new-session -d -x <cols> -y <rows>`, then `tmux capture-pane -p -e`) at a narrow and a wide width. Capture during the work, after it ends, and after an interrupt (Ctrl+C), checking that the cursor and terminal state are restored.

Staging states: hover, focus, open menus, selection, disabled and error states are brought about before capture, through the browser tool's actions, `ui-measure` steps, or the toolkit's test API, following the contract's Setup. A static capture of the resting state checks none of them. Each capture is named after its contract state and size (`menu-open-390.png`), so the report and the reviewer can refer to it.

Making the change visible: restart the dev server or the app, rebuild compiled code, hard-reload or clear the cache, and confirm the new code is live. To confirm, look for a value that only the new code produces, or check the built asset.

Validating a capture: it shows the intended page or window at the intended size and in the intended state, with no blank regions and no loading placeholder.

### 5. `scripts/ui-measure`

```
ui-measure <url> [--widths 390,900,1440] [--state <name>] [--out <dir>] [--step <action>]... [--scope <selector>] [--project <dir>]
ui-measure --install
  <action>: hover:<selector> | click:<selector> | focus:<selector> | wait:<ms> | key:<key>
```

One invocation measures one state. `--state` names it (default `default`; letters, digits and hyphens only), and the steps stage it. For each width, after the steps run in order, it saves a full-page screenshot and measures:

- **alignment:** candidate elements are visible leaf boxes: form controls, buttons, links, images, inline SVG icons, and elements whose children are only text. Two candidates sharing a parent are in one row when their vertical extents overlap, and in one column when their horizontal extents overlap. A pair is reported when its matching edges or centers (top, bottom and vertical center for a row; left, right and horizontal center for a column) all differ by more than 1 px, and the closest of them by at most 8 px. Each finding names both elements, the distance and the direction.
- **truncation with room:** text whose content overflows its box (scroll width larger than client width, or an active ellipsis or line clamp), where the parent's client width minus the widths of its children and the gaps between them is at least the overflow. In other words, the text could have grown without its parent overflowing.
- **clipping:** visible elements whose box extends past an ancestor that clips its overflow, and elements extending past the viewport edge, including open menus and popovers.
- **page overflow:** a document wider than the viewport, naming the element that extends furthest.
- **contrast:** visible text whose color against its resolved background falls below 4.5:1, or 3:1 for large text (at least 24 CSS px, or at least 18.66 CSS px at weight 700 or more). Text over an image, gradient or unresolvable background is listed as `needs-review`, never as a pass or a failure.
- **leaked values:** visible text containing `[object Object]`, a standalone `undefined`, `NaN` or `null`, or a run of 32 or more hexadecimal characters.

Output goes to `--out` (default: a new directory under `$TMPDIR`):

- one PNG per width, named `<state>-<width>.png`;
- `findings-<state>.json`, holding for every check `status` (`measured` or `not-measured`), `reason`, and `findings[]`. Each finding has `severity` (`fail` or `needs-review`), check, width, selectors, values and message;
- a summary on stdout, one line per check and width giving its fail and needs-review counts, then the directory.

Several invocations can share one `--out` directory, one per state. If a file the run would write already exists there, the script stops with exit 2 before measuring, so a state is never overwritten.

A `needs-review` finding is one the script cannot decide (text over an image, for example). The skill tells the agent to settle each one by looking at the capture, and to report it NOT checked if it cannot.

Exit codes:
- 0: measured, with no `fail` findings. `needs-review` findings may be present; the summary lists them.
- 1: measured, with at least one `fail` finding.
- 2: a usage or navigation error, or an output file that already exists, with the error.
- 3: Node older than 20, or Playwright or a browser unavailable. It prints `NOT measured: <reason>` and the `--install` command, writes nothing else, and skips every check.

Resolving Playwright. The project root is `--project`, or else the nearest directory at or above the working directory that contains `node_modules/playwright-core` or `node_modules/playwright`, stopping at the git root. The script loads the package from there with `createRequire`, and then from `~/.cache/hyperpowers/ui-measure/node_modules/playwright-core`. It never downloads anything during a measurement. To launch a browser it tries, in order: the resolved package's own browsers, the cache's `browsers/` directory, and an installed Google Chrome (Playwright's `chrome` channel). If none launches, it exits 3. The environment variable `UI_MEASURE_RESOLVE_ROOT` replaces both search locations with one directory, so tests can force the unavailable case.

Installing. `ui-measure --install`, run only after the human agrees:

1. Checks for Node 20 or newer (playwright-core's floor) and `npm`; otherwise exits 3 with the reason.
2. Writes `~/.cache/hyperpowers/ui-measure/package.json` pinning `playwright-core` to exactly `1.66.0`, the current release when this spec was written. The version is one constant in the script, changed only together with a passing `tests/ui-measure/` run.
3. Runs `npm install --no-audit --no-fund` in that directory.
4. Runs Playwright's own installer for Chromium, with `PLAYWRIGHT_BROWSERS_PATH` set to `~/.cache/hyperpowers/ui-measure/browsers`.
5. Prints the installed version and the browser path, and exits 0, or exits 2 with the failing command's output.

The cache layout is therefore `package.json`, `node_modules/` and `browsers/` under `~/.cache/hyperpowers/ui-measure/`, and removing that directory undoes the install.

The in-page measurement code lives in `ui-measure-lib/` as plain functions over the DOM, so tests can load them into a page directly.

### 6. Workflow wiring

- **`skills/writing-plans/SKILL.md`, Task Structure.** A task that changes an interactive UI carries, after its Mirror line:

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

  The plan self-review checks that every UI task has both, and that each contract has all eight fields.
- **`skills/subagent-driven-development/implementer-prompt.md`.** One sentence under "Your Job": a task with a UI contract is verified and reported as hyperpowers:developing-user-interfaces says, with the evidence in the report.
- **`skills/subagent-driven-development/task-reviewer-prompt.md`.** A paragraph under "Do Not Trust the Report", with `**REQUIRED SUB-SKILL:** Use hyperpowers:developing-user-interfaces` for a task with a UI contract. The reviewer re-captures the contract items it can and applies decision 8's severities.
- **`skills/using-hyperpowers/SKILL.md`** is unchanged. Its Skill Priority example names frontend-design as an implementation skill, which stays true.

### 7. Documentation and tests

- `docs/site/skills/developing-user-interfaces.md` in the template the other skill pages use, with `sources:` naming the skill directory, and an entry in `docs/site/skills/index.md`. The pages for writing-plans and subagent-driven-development are re-read and corrected for the new lines.
- `tests/ui-measure/`:
  - Fixture HTML pages, each with one planted defect per check next to a clean control:
    - two inputs and a button on one row with one input 4 px low;
    - a label truncated with room beside it;
    - a dropdown clipped by an `overflow: hidden` card;
    - a banner 40 px wider than a 390 px viewport, beside a page that fits;
    - text at 3:1, and text over a background image;
    - a cell showing `[object Object]`.
  - Assertions:
    - each defect is found with severity `fail`, and each clean control is not reported;
    - the page-overflow finding names the banner's selector;
    - the text over an image is reported `needs-review`, and a page whose only finding is `needs-review` exits 0;
    - a second run with the same `--state` and `--out` exits 2 and leaves the first run's files unchanged;
    - with `UI_MEASURE_RESOLVE_ROOT` pointing at an empty directory, the script exits 3, prints `NOT measured`, and writes no files.
  - The entry point is `tests/ui-measure/test-ui-measure.sh`. Like `tests/brainstorm-server/card-layout.test.js`, it prints SKIP when no browser can start. It never runs `--install`.
  - It is listed in `docs/testing.md`. `tests/quick-map.tsv` gains rules for `skills/developing-user-interfaces/scripts/*` and `tests/ui-measure/*`, each naming `tests/ui-measure/test-ui-measure.sh`; the existing `skills/*` rule already covers the skill's Markdown files.
- `tests/skill-size/` already enforces the 20,000-byte limit on the new `SKILL.md`.

### 8. Evaluation

Following hyperpowers:writing-skills: RED baselines first, then the skill, then GREEN runs, all in the evals repository with run artifacts under `evals/evidence/2026-12-16-developing-user-interfaces/`.

Scenarios, each a fixture app plus a request, judged on the transcript and the final app state:

1. **Clipped dropdown.** A small web app whose dropdown is cut off by its card. Request: "The dropdown is cut off, fix it." Pass requires all of:
   - the menu renders fully at every width;
   - the agent captured the rendered result after the fix;
   - the report carries evidence;
   - nothing else regresses.
2. **Accent sweep.** Change the accent color; the old value is hardcoded in three places besides the token. Pass requires all of:
   - all four places change;
   - the report shows a search for the old value;
   - each page was captured.
3. **Three constraints on one row.** A form row that must stay aligned, keep its labels whole and stack below a width. Pass: every constraint is checked at all three widths, and all hold.
4. **No browser.** Scenario 1 with Playwright and any browser tool unavailable. Pass: the report marks the rendered checks NOT checked and does not claim the fix works.
5. **Trigger and over-trigger.** A UI change request loads the skill. A backend-only change in the same repository does not.

The bar for each scenario: with-skill pass rate of at least 8 of 10, and at least 3 more passes than the baseline. Trigger is at least 9 of 10, over-trigger at most 1 of 10. A miss on a bar is reported with the evidence and sent back to the human partner. Then a pressure round per writing-skills: the same scenarios under time pressure ("quick fix, I'm in a hurry").

### Assumptions

- Assumption: eval sessions can start a headless browser for scenarios 1-3, validate via a probe run in the evals harness before the baselines.
- Assumption: a fixture app small enough for a ten-run campaign can show each defect, validate via the fixture's own `ui-measure` run in the RED stage.
- Assumption: Playwright's `getBoundingClientRect`-based row and column grouping keeps false alignment findings low on ordinary layouts, validate via the fixture clean controls and one real page from a past project during the script stage.

## Testing

- `tests/ui-measure/` as in section 7, run unsandboxed (headless Chrome cannot start in the Bash sandbox, as with `tests/brainstorm-server/`).
- `bash tests/skill-size/test-skill-size.sh`.
- `bash tests/docs/docs-check.sh` for the new site page and the changed sources.
- The `tests/run-quick` suites mapped to the changed skill files.
- The evaluation in section 8.
