# Backlog Sweep: Design

Date: 2026-12-20. Source: every entry in `BACKLOG.md` (hyperpowers) and
`evals/BACKLOG.md` (hyperpowers-evals) as of 2026-12-20, including the
human partner's uncommitted entry "Custom Codex and Antigravity review
models".

Status: design approved in chat on 2026-12-20 (scope, review-model scope,
the contrast fix approach, frozen campaign scripts, and Parts 1 to 4).

## Problem

The two backlogs hold 46 entries. About 30 are code or test defects with
no skill-text change, several are limits already accepted or history that
cannot change, six need a skill-text change and an eval campaign, two need
live runs, and six are design projects. One is a false pass that shipped in
6.28.2: absolutely positioned text over a dark in-flow `::before` or
`::after` block is measured against the page background and can pass dark
on dark, where 6.28.1 put it under review. The human partner also asked to
choose the model the Codex review gates use instead of always taking the
default.

## Goals

1. Fix every code and test entry in both repositories, each fix with a test
   that fails first where the defect is testable.
2. Close the false pass in the contrast check without bringing back the
   review that 6.28.2 removed for in-flow text.
3. Let the human partner set the Codex model, and the effort where the
   companion accepts it, for every review gate, with no change when unset.
4. Leave both backlogs holding only entries that need a campaign, a live
   run or a design of their own, each rewritten to say what it would take;
   every other entry is fixed or closed with its reason.

## Out of scope

- Skill-text changes, which each need an eval campaign: the communication
  list rule, the developing-user-interfaces exit 2 bullet, the "11 projects"
  red flag, SDD's in-progress todo mark, the lanes.md batch-dispatch
  sentence, and the brainstorming question and approval redesign (with the
  three Plan C scenario items that belong to it).
- Live runs: the two-lane `sdd-compaction-reread` rerun and a live fix
  round inside a lane.
- Design projects: switching between parallel sessions to brainstorm,
  answer questions or grant permissions; porting upstream's
  `diagnosing-superpowers`; porting upstream's native executing-plans and
  nested orchestrator; the glossary; OS-level write denial for replay's
  fixture-head record; rewriting `sdd-state` in another language; agy as a
  gate reviewer (new).
- Edits to scripts inside finished campaigns' evidence directories (see
  Decisions).
- Pushing either repository.

## Decisions

- **Scope is fixes plus triage.** Every code and test entry is fixed; the
  skill-text, live-run and design-project entries stay, rewritten. Chosen
  by the human partner. Rejected: adding the eight campaigns (days of live
  runs), and one plan holding the design projects as stages (each deserves
  its own spec).
- **A painting static pseudo-element is a layer again, consulted only for
  displaced text.** Text counts as displaced when it, or an ancestor below
  the nearest element that contains both the text and the pseudo-element's
  host, is positioned `absolute`, `fixed` or `sticky`, has a non-zero
  relative offset, a transform (`transform`, `translate`, `rotate`,
  `scale`, `offset-path`) or a negative margin. The overlap test stays the
  host-box test. In-flow text keeps 6.28.2's exemption, so the button label
  beside its own `::before` icon stays out of review. Codex and Claude
  proposed this independently; chosen by the human partner. Rejected:
  hit-testing candidate hosts at sample points (sampling can miss a partial
  overlap, leaving false passes), and reconstructing the pseudo-element's
  geometry from computed styles (fragile across flex, inline fragmentation
  and writing modes, and still needs a fallback).
- **The review model is two environment variables read by `gate-run`.**
  `HYPERPOWERS_CODEX_REVIEW_MODEL` and `HYPERPOWERS_CODEX_REVIEW_EFFORT`,
  set in Claude Code's settings `env` block or per project. Skill text does
  not change, because agents never pass the flags. Chosen by the human
  partner. Rejected for this round: agy as a gate reviewer (a design project
  of its own; the human partner asked to wait), and changing agy-hp's
  defaults (another repository; agy-hp's `/review` already takes `--model`).
- **Finished campaigns' scripts are frozen.** The entries naming scripts
  under `evals/evidence/<campaign>/` for finished campaigns are closed, each
  naming the fix a future campaign should carry if it copies the script.
  Committed evidence notes cite what those scripts printed, and no future
  campaign runs these copies. Chosen by the human partner. Rejected: fixing
  them in place with byte-identical reruns (about eight more tasks, and an
  edit to evidence after the fact).
- **The cache-browsers launch test tells the sandbox from a defect by a
  control launch.** It launches the package's own default Chromium first;
  if that also fails, the environment cannot start a browser and the test
  prints SKIP, and if it succeeds, a failed launch from the cache's browsers
  is a FAIL. Rejected: matching the sandbox's error text, which changes
  with Chromium and macOS versions.

- **Cross-wrapper alignment pairs need the same tag path.** Two
  candidates paired through a flex or grid container (not a shared parent)
  must have the same tag path from the container's child, which drops the
  stacked-card pairs the validation run found and keeps form rows, whose
  fields are wrapped alike. Rejected: skipping pairs whose wrappers are grid
  items in different rows, which would also drop a misaligned field in a
  wrapped form grid.

No decision here meets all three bars for a decision record (hard to
reverse, surprising without context, a real trade-off), so none is written.

## Design

The work is four parts, one plan stage each, run in order by SDD. Parts 1
to 3 change hyperpowers on a feature branch in a worktree; Part 4 changes
hyperpowers-evals on a branch of its own. A closing stage rewrites both
backlogs and releases hyperpowers.

### Part 1: ui-measure

Files: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`,
`resolve.mjs`, `install.mjs`, `cli.mjs`, and tests under `tests/ui-measure/`.

1. **Displaced text over a static pseudo-element.** `imagePaint` stops
   skipping painting static pseudo-elements outside grid hosts; it keeps
   them with `flow: true` on the layer. The grid-host and `paintCanEscape`
   cases stay ordinary layers. `imageUnderlay` checks a `flow` layer only
   when the text is displaced relative to the layer's host, as the Decisions
   entry defines it. The displacement walk runs from the text element up to,
   not including, the nearest common ancestor of the text and the host,
   computed per text element against the hosts of flow layers whose box
   overlaps the text's own rects, so the cost stays with the overlapping
   layers. The comments above `imagePaint`, `pseudoBox` and `imageUnderlay`
   change to match.
2. **Scroll-driven animations in the settle step.** `seekToEnd` skips any
   animation whose `timeline` is not a `DocumentTimeline` (a scroll or view
   timeline has a progress-based `currentTime`, and assigning a number to it
   throws). The caller in `onScreen` collects `moved` inside the `try`, so a
   throw from any later step still restores the animations already moved.
3. **Inherited `text-shadow`.** `paintCanEscape` counts `textShadow` only
   when the pseudo-element's `content` is a string with at least one
   character. An empty string draws no glyphs, so a shadow inherited from
   the host cannot paint.
4. **Absolutely positioned pseudo-element on the text's own host.** This
   is an over-review: a positioned button that draws an icon with an
   absolute `::before` is its own containing block, so `pseudoBox` returns
   the button's whole box and the label goes under review. For an
   `absolute` or `fixed` pseudo-element whose computed `width`, `height`
   and one inset on each axis (`left` or `right`, `top` or `bottom`) are
   all pixel lengths, `pseudoBox` places the box from the containing
   block's padding box and those values. When any is `auto` or not a pixel
   length, it keeps today's containing-block box. A `paintCanEscape`
   pseudo-element keeps the containing-block box too.
5. **Wrapped grid text in alignment.** The 2026-12-17 validation run found
   two false alignment findings at 390 px: same-kind text in different
   cards of a wrapped grid, paired as a column because the cards stack.
   A pair found through a flex or grid container (as opposed to a shared
   parent) now counts only when the two candidates have the same tag path
   from the container's child down to the candidate (`div>h3` with
   `div>h3`, not `div>h3` with `div>p`). Form rows, which the cross-wrapper
   rule exists for, wrap each field the same way, so their pairs keep the
   same path. The plan's task starts from a failing fixture: a grid of
   cards at a width where they stack, with a heading and a paragraph per
   card.
6. **Shadow-root focus targets.** `focusTargetOf` searches open shadow roots
   of the element and its descendants for the first focusable element, and
   the CDP lookup in `cli.mjs` resolves the target through
   `DOM.querySelector` on the shadow root's node (or by a backend node id)
   instead of the document. Closed shadow roots stay unreachable and keep
   today's clipping fail.
7. **Error text order in resolve.** With an unusable project package and an
   empty cache, the error starts `playwright-core not found in ...` and
   gives the unusable project path after it (the Task 3 deferred minor in
   the developing-user-interfaces receipt). The error leads with the
   unusable project package and its reason, then says the cache has no
   package, then the install step. The test in `resolve-install.test.mjs`
   pins the order.
8. **Cost of `hasLineText` and `imagePaint`.** Measure first: time
   `measure()` on a generated page of 2,000 elements with 200 painting
   pseudo-elements, before and after Part 1. A change follows only if
   `imagePaint` or `hasLineText` takes more than a quarter of `measure()`'s
   time there; otherwise the entry closes with the numbers.
9. **The cache-browsers launch test** in `resolve-install.test.mjs`: the
   control launch from the Decisions entry, and a guard that asks
   Playwright for the Chromium executable under the browsers path
   (`PLAYWRIGHT_BROWSERS_PATH=0` meaning the package's own
   `.local-browsers`) instead of looking for a `chromium*` directory entry.
10. **Three coverage tests:** a settle test where the only animation is
    paused (the paused filter alone keeps it in place); a flowend-body
    fixture whose body is taller than the viewport, so the body rect seed is
    what passes it; and a fixture that sets `offset-path` on a
    pseudo-element.

Closed with their reasons: the three limits documented in comments
(`pointer-events: none` plain-colour overlays, page listeners added after
`measure()`, the `pseudoBox` approximation) and built-in patching (out of
scope in the 2026-12-18 spec).

### Part 2: Codex review model setting

File: `skills/requesting-code-review/scripts/gate-run`; tests in
`tests/codex-review-gate/test-gate-run.sh`.

- `gate-run` reads `HYPERPOWERS_CODEX_REVIEW_MODEL` and
  `HYPERPOWERS_CODEX_REVIEW_EFFORT` once at start. Unset or set to the empty
  string means no flag, as today.
- A set value that starts with `-` or contains whitespace or a control
  character makes `gate-run` print `gate-run: invalid
  HYPERPOWERS_CODEX_REVIEW_<NAME>: <value>` to stderr and exit 2 before
  any launch.
- The model goes on every lens launch: `task --fresh --model <m>` for spec
  and plan gates and `adversarial-review --model <m>` for task, final and
  ad-hoc gates. The effort goes only on `task --fresh --effort <e>`; on a
  code gate with an effort set, `gate-run` prints once to stderr
  `gate-run: HYPERPOWERS_CODEX_REVIEW_EFFORT ignored: adversarial-review
  has no --effort`.
- The round's verdicts file carries a `Model: <m>` line, with `, effort <e>`
  when the effort was passed, under its heading when either was set. The
  one-line `gate-run: round=...` output does not change. Assumption: no
  reader parses the verdicts file's heading region; validate via a grep of
  every reader of `round-*-verdicts.md` in the plan's first Part 2 task, and
  put the line at the end of the file if one does.
- The README and `docs/site/skills/requesting-code-review.md` document both
  variables, the effort limit on code gates, and that the brainstorming
  approach consultation calls the companion directly and does not use them.

### Part 3: Other hyperpowers tests

- `tests/hooks/test-broker-janitor.sh` and
  `tests/codex-review-gate/test-broker-health.sh` stand up a real listening
  Unix socket (a `python3` one-liner held for the test's life, killed by a
  trap) where they now stand a regular file in for one.
  `tests/codex-review-gate/test-codex-preflight.sh` finds the `timeout`
  binary the test needs by `command -v` over a PATH it builds, not a macOS
  path. All three pass on macOS and on bergen (Linux, over ssh with the
  sandbox off).
- `tests/sdd/test-sdd-contract.sh` pins the task reviewer's UI paragraph by
  its full wording.

Closed with its reason: the `sdd-state todos` run-order fallback (unreachable
through a validated graph; a test would need corrupted internal state).

### Part 4: hyperpowers-evals tooling

1. **todo-sequence lexer** (`src/check/todo-sequence.ts`): `<<` inside
   top-level `(( ))` is arithmetic; a `case` inside an unclosed `$((`
   cannot open a case state; `function f { ... }` and `f() { ... }` bodies
   inside `$(...)` track their `case ... esac` so a pattern's `)` does not
   close the substitution; an extglob group (`@( ) ?( ) *( ) +( ) !( )`) in a
   case pattern is read as one unit. One failing test per shape.
2. **Warnings on passing checks.** A check record gains an optional
   `warnings` string (absent when empty). `command-succeeds` sets it to the
   command's stderr, cut to 500 bytes, on a pass. On a failure the detail is
   stderr then stdout, cut to 500 bytes. The record schema in
   `src/contracts/verdict.ts`, the record emitter (`src/check/record.ts`),
   the runner's record collection, the composer and the `quorum show`
   renderer carry it; a verdict without the field still parses. The
   frozen `evidence/2026-12-10-sdd-todo-list/rescore.sh` and its tally are
   not changed.
3. **Seed pre-check test.** A test runs `pre()` from
   `scenarios/sdd-todo-list-mirrors-plan/checks.sh` and the two
   dispatch-guard scenarios against a temporary HOME: exit 0 with all three
   seeds, exit 1 with any one missing.
4. **lane-sequence brief fallback** (`src/check/lane-sequence.ts`): a
   dispatch off the `Task <N> <role>` description contract that names a
   `task-<N>-brief.md` path is an implementer only when its prompt opens
   with the implementer prompt's first line; otherwise its role is unknown,
   and a lane check that depends on it reads UNKNOWN.
5. **lane-sequence report shapes.** Every shape listed in the three "later
   check" entries either parses to the right report index or makes the
   index unknown; none may yield a pass the transcript does not support.
   The reader exemption no longer applies to `tee`, to a redirected or
   piped compound closer, or to a line ending in `\`. The two lost-pass
   shapes (a heredoc after a line with an open quote, and a ledger append
   whose call also greps or echoes the report text) parse to a pass. One
   test per shape, and one test that mixes a literal report with a variable
   one.
6. **UI fixture checks** (`src/check/ui-fixture.ts`,
   `src/check/ui-fixture-page.js`, `src/cli/check-ui-fixture.ts`):
   - always-run exit-127 tests with a fake `CHROME_BIN` script, for a run
     that prints no `<pre>` result and a wrong-sized viewport;
   - the clip model counts `contain: paint` and any `clip-path` other than
     `none` on an ancestor;
   - `card-intact` fails a banner whose visible area is zero after
     clipping;
   - the parser rejects a flag whose next word is another flag, naming the
     flag that has no value;
   - a test pins that a `tokens.css` symlink pointing outside `--root` is
     not followed;
   - `test/fixtures/ui-apps/ui-filter-app-fixed` keeps only the files that
     differ from `fixtures/ui-filter-app`, and the test assembles the fixed
     app over a copy of the shipped one;
   - each `scenarios/ui-*/checks.sh` opens with a comment saying what the
     scenario measures.
7. **codex-secret cleanup.** The rename-back checks with `lstat` that
   `home/` is still a real directory; when it is not, it leaves the residue
   where it is and logs the path. A SIGINT test covers a symlinked
   `home/.codex` whose unlink fails.

Closed with their reasons: the two RED runs never recorded
(`ui-apps-dropdown`, `commandHolding`), and the frozen-campaign entries (the
developing-user-interfaces tally's missing-trajectory, `replaced=`,
duplicate-id and launcher-test entries, the lanes-cleanup launcher signal
tests and `red_counts`, the Plan C `abs` threshold, the sdd-todo-list
`REASON` regex, and the hyperpowers entry on the developing-user-interfaces
`tally.py` regeneration).

### Closing stage: backlogs and release

- Both BACKLOG files drop every fixed or closed entry. A closure's reason
  goes in the commit message that removes the entry, because a backlog
  lists open work only.
- Entries that stay are rewritten in place with what they need: the
  campaign and its bar for a skill-text item, the fixture or run for a
  live-run item, and the open question for a design project. The human
  partner's entry becomes "agy as a gate reviewer", since the Codex half
  ships here.
- The 2026-12-05 "Vague instructions" entry: the numbered-instructions half
  shipped in the communication skill. The "do it yourself" half is checked
  against the skills' current text in the closing stage; if no skill says
  to carry out a plan's mechanical steps instead of handing them over, the
  entry stays, rewritten as a skill-text item needing a campaign.
- The EnterWorktree entry closes: 0 of 20 later controllers repeated it,
  and it asked for action only on a recurrence.
- hyperpowers releases 6.29.0 (`vrzn bump minor`, CHANGELOG entry, docs
  digests refreshed, `docs-check --release` passing, lightweight tag,
  plugin-install moved to the tag). hyperpowers-evals merges its branch
  into its main. Nothing is pushed.

## Testing

- Part 1: the ui-measure Playwright group, unsandboxed with
  `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`,
  must print no SKIP for the new tests. New fixtures: dark in-flow
  `::before` block under an absolute caption (review), the existing button
  icon (no review), a relatively positioned card wrapping both a host and
  in-flow text (no review), negative-`playbackRate` scroll-driven animation
  (exit 0), empty-content pseudo with inherited `text-shadow` (no review),
  shadow-root focus target (pass), a positioned button with a sized
  absolute `::before` icon (no review for its label), a stacked card grid
  (no alignment finding) beside a form row of wrapped fields (findings
  kept), and the resolve error order.
- Part 2: `tests/codex-review-gate/test-gate-run.sh` with a fake companion
  that records its argv: unset (no flags), model on both call shapes, effort
  on `task` only with the warning on a code gate, refusal of bad values with
  no launch, and the verdicts file line.
- Part 3: the three suites on macOS and on bergen.
- Part 4: `bun run check` and `bun run quorum check` in evals.
- Per task: `tests/run-quick.sh <base>..<head>` in hyperpowers. Before
  finish: the full offline suite, unsandboxed, as a tracked job.
