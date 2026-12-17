# UI/UX fix requests in agent session logs (2026-12-16)

Research input for a possible UI development skill. Nothing is implemented here.

## Findings

The most frequent UI problem is a process failure. In 9 projects on 19 different days, an agent reported a UI fix as done when the human could see nothing had changed. The next most common process problems were fixes that broke something already fixed (40 cases on 21 project-days, 11 projects) and fixes that reached only some of the places they were meant to (16 cases, 8 projects). On 14 occasions the human asked the agent to render the result and look at it itself. 101 of the human's messages in the UI sessions carried a screenshot, which is how most of the problems got found.

Among visual defects, the recurring ones are:

1. Inputs and buttons on the same row out of alignment, and items not vertically centered in their containers (icons, avatars, images in table cells).
2. Dropdowns and menus clipped by their container or by the window edge, labels truncated when there is room for them, and content spilling out of its card.
3. Selection, hover and disabled states that are invisible or wrong.
4. Colors with the wrong meaning or too little contrast, and a theme or accent color applied to only part of the app.
5. Components that should match and don't: an Edit modal versus its Add modal, a page versus its sibling app or template, an export versus the screen, one figure panel versus the next.
6. Controls that render but do nothing: nav links, Edit modals that don't fill in saved values, filters, pagination.

Spacing, typography, borders and outlines came up less often than expected (17, 12 and 8 first mentions). Outline color in particular was raised only a handful of times.

## Sources and method

| Source | What it holds | Used |
|---|---|---|
| `~/.claude/projects/*/*.jsonl` | Claude Code transcripts; only 208 top-level sessions survive pruning | human messages only (not tool results, meta, or subagent prompts) |
| `~/.claude/history.jsonl` | every prompt typed into Claude Code, 2025-09-29 to now (5,998 entries) | prompt text and pasted text |
| `~/.codex/sessions/**` | 6,082 Codex sessions, of which about 140 were typed by the human; the rest were started by Claude Code for review | human-originated sessions only |
| `~/.codex/history.jsonl` | 111 Codex prompts | prompt text |
| Antigravity, Zed, Cursor stores | no usable conversation records | not used |

Eval scenario sessions (`-T-scenario-*`) were excluded. After deduplication there were 6,795 human messages. A keyword filter (alignment, padding, overflow, color, hover, tooltip, layout, screenshot and about 90 others) selected 810 UI-related messages. Sessions with at least two such messages were then kept whole, so follow-ups like "still not fixed" stay in. That gave 125 sessions in 31 projects, from 2025-10-01 to 2026-12-16.

Six model readers each read one sixth of those sessions in full. They tagged every UI fix request or complaint with a category, a short description, the verbatim quote, the surface, whether it was a fix or an up-front spec, and whether it repeated an earlier request. A script checked each quote against the source. The readers produced 925 tagged issues. By surface: web 346, notebook widgets 182, figures 138, Qt 135, terminal 58, documents and slides 32, other 34.

Rankings below use first mentions, meaning issues not marked as a repeat, because one notebook widget bug was restated 17 times in a day. "Project-days" counts distinct (project, date) pairs and approximates how many separate sittings hit the problem.

## Ranking by category

| Category | First mentions | Repeats | Project-days | Projects |
|---|---:|---:|---:|---:|
| Control does nothing or does the wrong thing | 98 | 43 | 52 | 17 |
| Layout structure (what goes where) | 98 | 7 | 57 | 17 |
| Molecular depiction (3D and 2D structure rendering) | 59 | 17 | 31 | 15 |
| Labels and UI copy | 57 | 4 | 39 | 16 |
| Consistency across components | 53 | 7 | 44 | 18 |
| Color, contrast and theme | 52 | 8 | 39 | 20 |
| Alignment and positioning | 41 | 16 | 34 | 17 |
| Plots and figures | 37 | 5 | 18 | 12 |
| Sizing, resizing and responsive behavior | 35 | 13 | 24 | 9 |
| Loading, empty and error states | 25 | 2 | 15 | 11 |
| Overflow, truncation and clipping | 23 | 16 | 21 | 9 |
| Agent process (claimed fixed, regression, partial fix) | 21 | 69 | 41 | 17 |
| Icons and affordances | 18 | 5 | 15 | 7 |
| Spacing and density | 17 | 1 | 12 | 7 |
| Interaction states (hover, selected, disabled) | 15 | 11 | 15 | 6 |
| Typography | 12 | 1 | 10 | 8 |
| Borders, outlines, shadows, focus | 8 | 4 | 9 | 7 |
| Flicker and jank | 8 | 1 | 8 | 7 |
| Scrolling, keyboard, data formatting | 6 | 0 | 6 | 5 |

Agent process has few first mentions and the most repeats (69), as expected: almost every entry there is a follow-up to an earlier request. Alignment, overflow and interaction states also have a high repeat ratio, which means agents get these wrong more than once in a row. Layout structure and labels are mostly first requests (47 of the layout entries are up-front specs), so they reflect design decisions more than defects.

Three projects contribute 48% of the issues: a property-management web app from October 2025, a notebook molecule-grid widget, and a Qt sequence viewer. The top-tier ranking holds without them, but differences of a few counts between neighboring rows mean nothing.

## Recurring issues in detail

### The agent does not look at its own result

These counts come from keyword matches over the tagged issues, so treat them as approximate.

| Pattern | Cases | Project-days | Projects |
|---|---:|---:|---:|
| Reported fixed, but nothing visible changed | 41 | 19 | 9 |
| Fix broke something that worked (regression or side effect) | 40 | 21 | 11 |
| Human had to point at a reference to get it right (a sibling app, template, manuscript figure, 3dmol.js, Maestro) | 34 | 25 | 13 |
| Change not visible because the app was not rebuilt, restarted or hard-refreshed | 16 | 10 | 4 |
| Fix applied to only some instances (one panel, one axis, part of the theme) | 16 | 15 | 8 |
| Human asked the agent to verify visually itself | 14 | 14 | 7 |

Representative quotes:

- "I restarted the server and even did a hard refresh of the browser. It still looks exactly the same. Could you thoroughly go through the .css to diagnose the issue?" (web, 2025-10-06)
- "We are back to the structures being significantly out of scale. ... Is there a way that you can render, check, and iterate on this yourself?" (notebook, 2026-04-14)
- "The menus in "Align" look the same when running the app, was it rebuilt?" (Qt, 2026-06-24)
- "Still green on the side panel" (web, after an accent color change was reported done, 2026-11-06)
- "We seem to be stuck in a cyclic problem here." (figure, 2026-12-15)

The worst loops share one shape: a layout with several constraints, where each fix satisfies one and breaks another. A row of three form fields had to stay aligned, stay inside its card, keep its labels whole, and stack responsively. That took about 20 messages; it ended when the human wrote out the three-tier layout. Selection visibility in the Qt sequence viewer took about 10 rounds over two days, and the fix for truncated Align dropdowns removed hover feedback from every dropdown in the app. A figure took 9 consecutive messages over about two hours to place one label. In several sessions the human asked the agent to keep a log of attempts so it would stop retrying failed ones.

### Alignment and centering (41 first mentions, 16 repeats, 17 projects)

- Inputs and buttons on the same row do not line up. Raised in two projects on the same day, with the question whether it is an agent habit: "When agents develop with this, there's often a lot of alignment issues (e.g., inputs not aligned with buttons on the same line)." and "Nearly every page has misaligned items." (web, 2026-12-05)
- Items not vertically centered in their containers: an icon in a value box, an avatar in its circle (twice, two months apart, the second time after a theme migration), dropdown option text, selection handles.
- Images left-aligned in table cells instead of centered: asked five times in one session and never fixed.
- Matching elements in different sections not lined up: search bars across two sections, pagination buttons with page numbers, progress bars with labels of different widths, table rows under their columns.
- Figure labels placed far from what they annotate, or on top of data points; the most-repeated figure fix, in at least four figure sessions.

### Overflow, truncation and clipping (23 first mentions, 16 repeats)

- Dropdowns and menus clipped by their frame or the window: 17 cases in 4 projects, across web, notebook and Qt. Fixes often flipped the opening direction and clipped the other end.
- Labels truncated while there is room ("information is still on two separate lines, even if there is plenty of room").
- Content pushed outside its card or box by a fix for truncation.
- The sidebar cutting off header text when it collapses, seen in two projects.
- Dialog buttons and modal text cut off ("check all dialogs").

### Interaction states (15 first mentions, 11 repeats)

- Selection that is hard to see, raised about 8 times in the Qt sequence viewer and again in the Qt 3D viewer; a highlight hidden beneath a surface; a selected nav item whose highlight hid its own text.
- Missing hover feedback on dropdown items and missing affordance on clickable table rows.
- Disabled styling on a button that should be enabled (raised four times, including once after a cleanup broke the earlier fix).
- An unchecked checkbox that is invisible against its background; a tooltip that stays open and blocks the control beneath it.

### Color, contrast and theme (52 first mentions, 20 projects)

- Color that means the wrong thing: green that reads as validation, red directory listings that read as broken symlinks, a highlight color that collides with what that color means in sibling figures, a zero value colored as a gain or loss.
- Low contrast: black text on a blue button, white values on light heatmap cells, washed-out selected nav text, menus with transparent backgrounds, black dropdown text on a dark background.
- A brand or accent color applied partway (a side panel left in the old color, one chart still blue), and in another project applied too heavily ("every link in table purple").
- Dark theme reappearing where light was chosen; requests to remove dark mode or make a custom theme the default.

### Consistency across components (53 first mentions, 18 projects)

- Edit modals that differ from the matching Add modal in size, fields or behavior ("make it look and behave exactly like the Add Property modal").
- A page, navbar or documentation page that does not match the rest of the app, its sibling app, or its template.
- Exported images that do not match what is on screen; dialogs that do not inherit the app's styles.
- Figures: text sizes, panel sizes, camera angles, stick widths and label weights that differ between panels or between figures of one manuscript.
- A feature present on one tab or menu and missing from its sibling.

### Controls that do nothing (98 first mentions, 43 repeats)

These are functional wiring bugs that the human found while reviewing the UI:

- Nav links that do nothing or redirect to the landing page (three projects).
- Edit modals that do not fill in saved values (asked four or more times in one project).
- Selection in a widget not reaching the program's state, filters and limits not applied, a new search keeping the old page number.
- A click on a row's action button also toggling the row; a dropdown option that cannot be selected; drag offset from the cursor.
- Leaked internals in place of content: an object's repr string, `[object Object]`, a file hash instead of its name, an icon ligature name in a label.

### Sizing and responsive behavior (35 first mentions, 13 repeats)

- Responsive breakpoints that fire after labels truncate, or that change the wide layout when fixed for narrow screens.
- A notebook widget that does not report its height, so the user scrolls inside the cell to reach pagination (two sessions).
- Images that scale up to fill a cell, lose their aspect ratio, or shrink unevenly; paired controls or modals of different sizes.
- Figures sized for the wrong journal column width.

### Loading and status (25 first mentions, 11 projects)

- Long operations with no progress indicator or a status that looks hung, mostly in terminal tools.
- Status text that stays after the work finished, and progress bars that spin forever.
- Raw or misleading error text where a plain message or an actionable alternative was wanted.

### Labels and copy (57 first mentions)

Mostly specific renames. The recurring rules: no leaked identifiers, no jargon for the audience (chemists, not programmers), no emojis in docs, American spelling, no redundant titles or labels, and button text that says what the button does.

### Molecular depiction (59 first mentions, 15 projects)

Side chains drawn detached from the cartoon, hydrogen bonds drawn from the heavy atom instead of the polar hydrogen, bond orders off, polar hydrogens hidden, contacting residues drawn as thick as the ligand, and depictions that do not match a reference renderer. The human has already written these rules into the pymol-hyperpowers skill. They are domain-specific, and by this repo's rules ("What Stays Out of Core Skills") they belong in that plugin, not in a core UI skill.

## What this suggests for the skill

A checklist of visual properties covers the second half of the problem. The first half is that agents do not look at what they built, and a checklist read by an agent that never renders the page catches nothing. The evidence points to a skill with three parts:

1. A rule to render and inspect before claiming a UI change is done. For web, a browser screenshot after rebuilding or restarting; for Qt, a window grab; for notebooks, executing the notebook and viewing the output; for figures, the saved image. Inspect every instance the change was meant to reach (every page, dialog, panel, chart, axis), not only the one in the screenshot.
2. A regression check: before reporting, re-check the defects already fixed in the session, and for a layout with several constraints write them all down and check each one after every change.
3. A checklist of the recurring defects: same-row alignment and vertical centering; clipping of menus, dialogs and labels; truncation with room to spare; visible hover, selected and disabled states; contrast and color meaning; theme or accent reaching every component without overuse; Add and Edit forms and sibling pages matching; export matching screen; controls wired up; no leaked identifiers; progress and error states.

The design that followed is `specs/2026-12-16-developing-user-interfaces-design.md`. It settles the open points this section first raised:

- frontend-design keeps aesthetic direction, and the new skill does defects and verification;
- figures are left to a later extension, with their findings in `2026-12-16-figure-fix-request-notes.md`;
- a harness without screenshots falls back through ordered capture paths and reports what stayed unchecked;
- evaluation goes through `hyperpowers:writing-skills` and the eval harness.

## What the external packages offer

Seven packages were read at these commits: impeccable `ff6a9cd`, Foreman `6ec02f6`, ai-web-design `70e6bc5`, vercel-labs/agent-skills `18e8440`, ui-ux-pro-max-skill `a998fdd`, bencium-marketplace `00261c1`, and frontend-design 1.1.1. Only impeccable and bencium's design-qe make the agent inspect a rendered UI. None covers rebuilding before looking, re-checking earlier fixes, export matching the screen, or any surface besides web and mobile.

| Package | What it is | Taken into the design | Left out |
|---|---|---|---|
| impeccable | One skill with 24 sub-commands, 49 reference files, a Rust detector engine run by hooks, and a finish-reviewer subagent | The fix description is not evidence, only a fresh capture is; captures are validated before being judged; alignment measured in rows and columns; overlays escape clipping ancestors; every component has its full set of states; functional before cosmetic; an empty scan is reported as its scope | The anti-generic taste rules (banned fonts and palettes, eyebrows), landing-page generation, scores out of 20 or 40, the downloaded binary, unsandboxed hooks and telemetry |
| Foreman | A 58 KB playbook for building new marketing sites, with a punch-list tool | State which access you had and list what could not be checked; read the built output, not only the source; click every control and remove what is not built; after two failures on the same thing, change the approach | Interview gates, voice rules, required entrance motion, hex blacklists, self-promotion at the close |
| ai-web-design | A 7.5 KB vendor-neutral skill | The fullest state matrix; do not hide defects with fixed heights or hidden overflow; fix the shared rule, then check every template family; check at three widths including an intermediate one | Premise-sentence criteria that cannot be verified; restyle rules from one project's incidents |
| vercel-labs/agent-skills | web-design-guidelines (104 pinned rules), plus React performance, composition, view-transition and React Native skills | Interactive states more prominent than rest; short, typical, very long and empty content; enumerate every instance into a table and verify each row; Add and Edit as one composed component; never render raw values | Library and vendor steering; web syntax presented as general rules; rules fetched at run time from an unpinned remote |
| ui-ux-pro-max | An 18.6 KB router over a BM25 search of CSV catalogues (styles, palettes, fonts, 141 UX rules, 23 stacks) | Contrast and target sizes with numbers; state parity across themes, with dark mode tested on its own; wrap before truncating; semantic tokens, not raw hex; clipping explained by overflow and stacking contexts | The style, palette and font catalogues; the search engine; three contradictory checklists |
| bencium-marketplace | design-qe (measured browser QA), design-audit, typography and three UX-designer skills | A check that could not run is NOT measured, never a pass; done is not files existing, code compiling or one ideal screenshot; findings name the exact old and new value; layout detectors for truncation and clipping | Aesthetic manifestos, "always ask before any design decision", stack lock-in (shadcn, Tailwind v3, Phosphor) |
| frontend-design | A 9 KB aesthetic-direction skill | Style rules that cancel each other cause edits that change nothing; copy names things by what users understand | The studio persona and the distinctiveness mandate, which are wrong for fixes in an existing app. In hyperpowers the skill is never model-invoked, because brainstorming forbids implementation skills after the design |

## Proposed follow-on coverage

The general skill holds the rules that apply to every interactive surface. Each item below would add narrower rules for one platform or concern. Most would be a `references/<platform>.md` file inside the skill, read only when the work touches that platform, so none adds an entry to the skill listing. They are ordered by expected benefit: the share of the logged issues each one addresses, whether the general skill already covers the cause, and whether proven material exists to start from.

1. **Web layout and CSS** (`references/web.md`).
   - **Covers:**
     - overlays escaping clipping and stacking contexts (portal, popover API, top layer, `position: fixed`, collision flipping);
     - flex and grid shrinking (`min-width: 0`);
     - a z-index scale;
     - one control height shared by a row;
     - container queries and breakpoints;
     - `color-scheme` and native `<select>` theming;
     - specificity collisions;
     - cache-busting and dev-server reload pitfalls.
   - **Benefit:** web is 37% of the logged issues, and most alignment, clipping and truncation defects have CSS causes the general rules name but do not explain. A symptom-to-cause table (clipped menu, then the overflow ancestor or stacking context, then the fix) turns repeated guessing into one diagnosis.
   - **Sources:** impeccable's `operate.md` and `harden.md`, ui-ux-pro-max UX rows 15-18 and 111-116, Vercel's `command.md`, design-qe's layout detectors.
   - **Effort:** low to moderate.
2. **Notebook widgets** (`references/notebook-widgets.md`).
   - **Covers:**
     - widgets reporting their height to the output cell;
     - rendering and checking in each host (JupyterLab, Marimo, VS Code);
     - following the host's light or dark theme;
     - state after saving and reopening a notebook;
     - selection and other widget state reaching Python (traitlets or model sync);
     - menus clipped by the output frame;
     - pagination inside a cell.
   - **Benefit:** 20% of the logged issues, with some of the longest fix loops (a selection bug restated 17 times in a day; image centering never fixed after five requests). None of the seven packages covers notebooks, so this material would be new.
   - **Effort:** moderate, because the rules have to be worked out from the logs and the hosts' documentation.
3. **Qt desktop** (`references/qt.md`).
   - **Covers:**
     - style sheets that dialogs and menus inherit;
     - menus with transparent backgrounds;
     - hover and selected states in item views;
     - size policies and minimum window sizes;
     - `QScrollArea` against clipping;
     - high-DPI rendering;
     - offscreen capture;
     - rebuilding compiled code before checking;
     - export through the same paint path as the screen;
     - no widget access from worker threads.
   - **Benefit:** 15% of the logged issues, including the ten-round selection-visibility loop and the dropdown fix that kept missing one panel.
   - **Sources:** the defect-oriented rows of ui-ux-pro-max's `pyside6-qss.csv`, without its third-party fluent-widgets rows.
   - **Effort:** moderate.
4. **Angular, then React** (`references/angular.md`, `references/react.md`).
   - **Angular** (the human's web apps use it): CDK overlays for menus and dialogs, Material and component-library theming, change detection, and using the project's component library instead of hand-rolling components.
   - **React:** Add and Edit as one composed form with two providers, falsy values rendered as `0`, components defined inside components (which remount and lose state), theme flicker before hydration, and controlled inputs.
   - **Benefit:** the framework-level causes of the consistency and wiring defects, which are 53 and 98 first mentions.
   - **Sources:** Vercel's composition-patterns and react-best-practices for React. Angular material would be new.
   - **Effort:** low for React, moderate for Angular.
5. **Terminal UIs** (`references/terminal.md`).
   - **Covers:**
     - progress for every long phase;
     - status that does not outlive its work;
     - restoring the cursor and terminal state after an interrupt;
     - table columns that expand to their content before truncating;
     - color meaning (red reads as an error), never color alone;
     - honoring `NO_COLOR` and non-TTY output.
   - **Benefit:** 6% of the logged issues, but cheap and recurring across several command-line projects.
   - **Effort:** low.
6. **Accessibility depth** (`references/accessibility.md`).
   - **Covers:** a WCAG 2.2 AA pass beyond the general minimum (screen-reader names, focus order, reflow at 400% zoom, motion), and optionally axe-core checks inside `ui-measure`.
   - **Benefit:** rarely requested in the logs (2 issues), but valuable for any shared tool.
   - **Sources:** design-qe vendors axe-core; impeccable's `audit.md` gives precise criteria.
   - **Effort:** moderate.
7. **Saved visual baselines.**
   - **Covers:** approved screenshots stored per page and width, with a pixel diff on later changes, as in design-qe.
   - **Benefit:** the general skill catches regressions within a session. Baselines would catch them across sessions, such as the avatar centering that came back two months later after a theme migration.
   - **Effort:** moderate. It needs a storage convention and the human's approval of each baseline.
8. **Hook enforcement.**
   - **Covers:** a stop hook refusing a UI completion claim that has no fresh capture or NOT-checked record (Codex's third approach in the design).
   - **Benefit:** only worth building if the evaluation shows the skill text alone does not change behavior.
   - **Effort:** high. It is Claude Code only, and detecting UI work by file path both misfires and misses.
9. **Native mobile** (iOS, Android).
   - **Covers:** safe areas, Dynamic Type and font scale, target sizes, and simulator capture.
   - **Benefit:** none observed. No mobile project appears in the logs.
   - **Sources:** impeccable's `ios.md` and `android.md`, ui-ux-pro-max's `pro-rules.md`.

Figures would be a tenth item, planned separately from `2026-12-16-figure-fix-request-notes.md`.

## Limits

- Claude Code transcripts have been pruned to 208 sessions. Prompt history reaches further back but holds only the typed text, so earlier sessions are seen without context.
- The keyword filter can miss UI messages phrased without any UI word ("move it left a bit"). Keeping whole sessions recovers follow-ups inside UI sessions, not standalone ones.
- Categories were assigned by six model readers, and the boundaries are soft. Molecule rendering was filed under three categories and merged afterwards by keyword. Counts are approximate.
- Three projects supply about half the issues, so their particular problems weigh heavily.
- The logs show what the human chose to correct. Defects the human tolerated or fixed by hand do not appear.

The scratch data (extracted messages, session chunks, the six readers' tagged findings and the merge script) is in `~/.cache/hyperpowers/ui-research/`, which is not durable.
