# Backlog Sweep: Design

Date: 2026-12-20. Source: every entry in `BACKLOG.md` (hyperpowers) and
`evals/BACKLOG.md` (hyperpowers-evals) as of 2026-12-20, including the
human partner's uncommitted entry "Custom Codex and Antigravity review
models".

Status: design approved in chat on 2026-12-20 (scope, review-model scope,
the contrast fix approach, frozen campaign scripts, and Parts 1 to 4).
Codex spec review round 1 raised 7 blocking findings (6 distinct), all
resolved in this revision: the Inventory, two plans instead of one, the
`Review settings:` line for every combination (Part 2), the cost item's
protocol and outcome (Part 1.8), the shadow-root target path (Part 1.6)
and the pseudo-element border box (Part 1.4). Round 2 (the gate's last)
raised 2 new blocking findings, both fixed after it without a Codex
re-review: the cost item now closes only when both functions are under
the bar (Part 1.8), and an axis with both insets set keeps the
containing-block box (Part 1.4).

## Problem

The two backlogs hold 49 entries: 23 in `BACKLOG.md` and 26 in
`evals/BACKLOG.md`. Several are compound. The Inventory at the end maps
every entry, and every sub-item of a compound one, to a fix, a closure or
an entry that stays. In short, most are code or test defects with no
skill-text change, some are limits already accepted or history that cannot
change, six need a skill-text change and an eval campaign, two need live
runs, and six are design projects (seven with the new agy entry). One is a false pass that shipped in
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
- **Two plans, one per repository.** The Codex spec review found that one
  SDD run cannot cover two repositories' commit ranges and final reviews.
  The evals plan runs first and the hyperpowers plan second, as in earlier
  rounds that paired a hyperpowers plan with an evals plan (audit Plan B,
  lanes cleanup). Rejected: one plan whose stages switch repositories,
  which leaves the final review with no single range.

No decision here meets all three bars for a decision record (hard to
reverse, surprising without context, a real trade-off), so none is written.

## Design

The work is four parts in two plans, one plan per repository, because an
SDD run, its ledger and its final whole-branch review cover one
repository's commit range. The evals plan (Part 4, then its own backlog
stage) runs first, on a branch in hyperpowers-evals, and ends merged into
the evals main. The hyperpowers plan (Parts 1 to 3, one stage each, then
the closing stage) runs second, on a feature branch in a worktree. Its
closing stage removes the hyperpowers entries whose fixes landed in evals,
and it reads the evals main to confirm they merged. Neither plan depends on
the other's code, so a partial finish leaves each repository consistent:
an unmerged evals branch only keeps those hyperpowers entries open.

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
   `absolute` or `fixed` pseudo-element, `pseudoBox` computes its border
   box when every value it needs is a pixel length:
   - Size: with `box-sizing: border-box` the computed `width` and `height`
     are the border-box size. With `content-box` the border-box width is
     `width + padding-left + padding-right + border-left-width +
     border-right-width`, and likewise for the height. Assumption:
     Chromium's computed `width` and `height` on a positioned pseudo-element
     follow `box-sizing` this way; validate via the `content-box` and
     `border-box` fixtures below, each with padding and a border.
   - Origin: the containing block's padding box (its border box minus its
     border widths; the viewport for `fixed` with no containing-block
     ancestor). With only `left` set, `x = padding-left-edge + left +
     margin-left`; with only `right` set, `x = padding-right-edge - right -
     margin-right - border-box width`. The vertical axis uses `top` and
     `bottom` the same way.
   - Eligibility reads the authored rules, because Chromium's computed
     style resolves a percentage `width` to pixels: every stylesheet rule
     whose selector, with its trailing `::before` or `::after` removed,
     matches the host, and that targets this pseudo-element, must declare
     `width`, `height` and the insets it sets as `px` lengths (or not
     declare them). A rule with any other unit, `calc()`, `var()`, or a
     stylesheet whose rules cannot be read makes the pseudo-element
     ineligible.
   - When any needed value is `auto` or not a pixel length, when an axis
     has neither inset or both insets set (both set with a fixed size is
     over-constrained, and which inset wins depends on `direction` and
     writing mode), or when `paintCanEscape` holds, it keeps
     today's containing-block box, so the change can only shrink a box it
     computed exactly.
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
6. **Shadow-root focus targets.** `focusTargetOf` searches in flat-tree
   preorder: at each element, its open shadow root's tree is searched
   (recursively, the same way) before its light-DOM children, and the
   first focusable element found is the target. When the target is inside
   one or more shadow roots, the page side returns a target path in place
   of the single selector: an array whose first item is the outermost
   host's selector in the document and each later item a selector unique
   within the next shadow root, ending with the target's. A target in the
   light DOM keeps the plain selector. `cli.mjs` walks a path with
   `DOM.getDocument({ depth: -1, pierce: true })`: `DOM.querySelector` for
   the first item from the document node, then, for each later item, from
   the previous element's `shadowRoots[0]` node. A missing step is a
   measuring error with today's wording (exit 2, `focus probe failed at
   width <w>: the focus target <items joined by ' >>> '> matches no
   element`), tested through the path walker with a fake CDP sender.
   Closed shadow roots stay unreachable and keep today's clipping fail.
   Fixtures: a target in a nested open shadow root, and two sibling hosts
   whose shadow roots both hold a `button`, where the first in flat-tree
   order must be chosen.
7. **Error text order in resolve.** Today, with an unusable project
   package and an empty cache, the error starts `playwright-core not found
   in ...` and gives the unusable project path after it (the Task 3
   deferred minor in the developing-user-interfaces receipt). After the
   change the error leads with the
   unusable project package and its reason, then says the cache has no
   package, then the install step. The test in `resolve-install.test.mjs`
   pins the order.
8. **Cost of `hasLineText` and `imagePaint`.** This item is a measurement,
   and its outcome is a backlog disposition, not a code change. A
   throwaway script under `~/.cache/hyperpowers/ui-measure-cost/` builds a
   page of 2,000 elements (200 cards of 10, each card's `::before`
   painting a color) and, in one Chromium page at 1280x800, runs
   `measure()` 3 times to warm up and then 15 times, timing `measure()`,
   `imagePaint` and the total spent in `hasLineText` with
   `performance.now()` around each (the script wraps the functions on a
   copy of `in-page.js`; the shipped file is not instrumented). It records
   the medians on the base commit and after Part 1. When both functions'
   medians are at most a quarter of `measure()`'s median after Part 1, the
   entry closes with the numbers. When either is more, the entry stays in
   BACKLOG as an
   optimization item carrying the numbers and the script path, for a
   round with a speed target of its own.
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
- When either variable is set, the round's verdicts file carries one line
  under its heading: `Review settings: model=<M> effort=<E>`. `<M>` is the
  model passed, or `default` when the model variable is unset. `<E>` is
  the effort passed, `default` when the effort variable is unset, or
  `ignored` when it is set on a code gate. So an effort-only code gate
  writes `model=default effort=ignored`. With neither set, the file has no
  such line, as today. The one-line `gate-run: round=...` output does not
  change. Assumption: no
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
   `scenarios/sdd-todo-list-mirrors-plan/checks.sh` against a temporary
   HOME: exit 0 with all three seeds, exit 1 with any one missing. The
   backlog entry also named the two dispatch-guard scenarios, but their
   `pre()` blocks carry no seed check (verified 2026-12-20), so only the
   one scenario is tested.
4. **lane-sequence brief fallback** (`src/check/lane-sequence.ts`): a
   dispatch off the `Task <N> <role>` description contract that names a
   `task-<N>-brief.md` path is an implementer only when its prompt opens
   with the implementer prompt's opening (`You are implementing Task <N>`)
   for the same task; otherwise `dispatchTask` returns no dispatch. The
   `paired` bar counts only implementer dispatches, so an unclassified
   dispatch can no longer make it pass.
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
7. **codex-secret cleanup.** The cleanup no longer moves the sanitized
   `.codex` directory back into `home/`: it stays in its quarantine under
   the run record directory, which is kept as evidence like the workspace.
   A check of `home/` before the rename would leave a window in which a
   still-running agent swaps `home/` for a symlink, so the rename-back is
   dropped instead of guarded (Codex plan review, 2026-12-20). A SIGINT
   test covers a symlinked `home/.codex` whose unlink fails.

Closed with their reasons: the two RED runs never recorded
(`ui-apps-dropdown`, `commandHolding`), and the frozen-campaign entries (the
developing-user-interfaces tally's missing-trajectory, `replaced=`,
duplicate-id and launcher-test entries, the lanes-cleanup launcher signal
tests and `red_counts`, the Plan C `abs` threshold, the sdd-todo-list
`REASON` regex, and the hyperpowers entry on the developing-user-interfaces
`tally.py` regeneration).

### Closing stages: backlogs and release

Each plan ends with a stage for its own repository's BACKLOG, following
the Inventory. The evals plan's stage edits `evals/BACKLOG.md` and merges
the evals branch into the evals main. The hyperpowers plan's stage edits
`BACKLOG.md` and releases hyperpowers.

- Each BACKLOG drops every fixed or closed entry. A closure's reason goes
  in the commit message that removes the entry, because a backlog lists
  open work only. A hyperpowers entry whose fix lives in evals (the
  codex-secret cleanup) is removed only once the evals main holds the fix.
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
  plugin-install moved to the tag). Nothing is pushed in either
  repository.

## Testing

- Part 1: the ui-measure Playwright group, unsandboxed with
  `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`,
  must print no SKIP for the new tests. New fixtures: dark in-flow
  `::before` block under an absolute caption (review), the existing button
  icon (no review), a relatively positioned card wrapping both a host and
  in-flow text (no review), negative-`playbackRate` scroll-driven animation
  (exit 0), empty-content pseudo with inherited `text-shadow` (no review),
  the two shadow-root focus fixtures (pass, first target in flat-tree
  order), positioned buttons with a sized absolute `::before` icon placed
  by `left`/`top` and by `right`/`bottom`, each with padding and a border
  under `content-box` and under `border-box` (no review for the label,
  and review when the icon's computed box does reach the label), an
  icon with both `left` and `right` set under `direction: rtl` (falls back
  to the containing-block box, so its label is under review), a
  stacked card grid
  (no alignment finding) beside a form row of wrapped fields (findings
  kept), and the resolve error order.
- Part 2: `tests/codex-review-gate/test-gate-run.sh` with a fake companion
  that records its argv: unset (no flags), model on both call shapes, effort
  on `task` only with the warning on a code gate, refusal of bad values with
  no launch, and the `Review settings:` line for model only, effort only on
  a document gate, effort only on a code gate, both, and neither (no
  line).
- Part 3: the three suites on macOS and on bergen.
- Part 4: `bun run check` and `bun run quorum check` in evals.
- Per task: `tests/run-quick.sh <base>..<head>` in hyperpowers. Before
  finish: the full offline suite, unsandboxed, as a tracked job.

## Inventory

Every entry as of 2026-12-20, by its heading. "Fix" names the part and
item; "close" gives the reason that goes in the removing commit; "stay"
means the entry is rewritten in place and stays open.

### `BACKLOG.md` (23)

| Entry | Disposition |
|---|---|
| Swapping between parallel work to brainstorm, answer questions or grant permissions | stay: design project |
| 2026-12-03: Communication list rule beside the numbered-steps rule | stay: skill text, needs a campaign |
| 2026-12-04: Evals Codex-secret cleanup follow-ups | fix: Part 4.7 (both items) |
| 2026-12-05: Vague instructions | numbered-instructions half: close (shipped in the communication skill); do-it-yourself half: checked in the closing stage, stays as skill text if no skill covers it |
| 2026-12-08: Three test suites assume macOS | fix: Part 3 |
| 2026-12-08: Plan C evals tooling and scenario minors | `abs` threshold: close (frozen campaign script); three scenario items: stay, moved into the brainstorming redesign entry |
| 2026-12-09: Brainstorming question and approval rules back to design | stay: skill text and redesign, needs a campaign |
| 2026-12-09: Rewrite sdd-state in another language | stay: design project; rewritten to record that the script grew from 884 to 1,179 lines |
| 2026-12-09: Upstream's diagnosing-superpowers skill | stay: design project |
| 2026-12-09: Upstream's native executing-plans and nested orchestrator | stay: design project |
| 2026-12-09: A glossary file | stay: design project |
| 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions | stay: skill text, needs a campaign |
| 2026-12-11: No test for the todos run-order fallback | close: unreachable through a validated graph |
| 2026-12-15: Rerun sdd-compaction-reread with a two-lane plan | stay: live run |
| 2026-12-15: A lanes controller used EnterWorktree to visit a lane | close: 0 of 20 later controllers repeated it; it asked for action only on a recurrence |
| 2026-12-16: No live fix round inside a lane | stay: live run, needs a fixture design |
| 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only | stay: skill text, needs a campaign |
| 2026-12-17: developing-user-interfaces red flag "The logs show this break in 11 projects." | stay: skill text, needs a campaign |
| 2026-12-17: ui-measure minors from the developing-user-interfaces review | error text order: fix Part 1.7; `hasLineText` and `imagePaint` cost: Part 1.8; three documented limits: close (documented in comments, accepted); absolute pseudo-element on the text's own host: fix Part 1.4; wrapped-grid pairs: fix Part 1.5 |
| 2026-12-17: developing-user-interfaces workflow and evidence minors | contract test pin: fix Part 3; `tally.py` regeneration: close (frozen campaign script, stated in its evidence note) |
| 2026-12-18: ui-measure off-screen and exit follow-ups | SKILL.md exit 2 bullet: stay (skill text, needs a campaign); built-in patching: close (out of scope in the 2026-12-18 spec); shadow-root focus target: fix Part 1.6 |
| 2026-12-19: ui-measure follow-ups round minors | false pass: fix Part 1.1; scroll-driven exit 2: fix Part 1.2; inherited `text-shadow`: fix Part 1.3; launch test SKIP and guard: fix Part 1.9; three test gaps: fix Part 1.10 |
| Custom Codex and Antigravity review models | Codex half: fix Part 2; agy half: stay, rewritten as "agy as a gate reviewer" (design project) |

### `evals/BACKLOG.md` (26)

| Entry | Disposition |
|---|---|
| 2026-12-11: todo-sequence lexer reads << inside (( )) as a heredoc | fix: Part 4.1 |
| 2026-12-11: replay's fixture-head record can be overwritten by an agent process that outlives the run | stay: design project |
| 2026-12-11: todo-sequence lexer lets a case in malformed $(( swallow the command | fix: Part 4.1 |
| 2026-12-11: todo-sequence lexer ends $(...) at a case pattern inside a function body | fix: Part 4.1 |
| 2026-12-11: todo-sequence lexer differs from bash on extglob patterns with parentheses | fix: Part 4.1 |
| 2026-12-13: command-succeeds drops the stderr of a passing check | warnings channel and failure-detail order: fix Part 4.2; sdd-todo-list `REASON` regex: close (frozen campaign script) |
| 2026-12-13: no automated test runs the scenario seed pre-check | fix: Part 4.3 |
| 2026-12-14: lane check's brief-path fallback can classify a reviewer as an implementer | fix: Part 4.4 |
| 2026-12-17: UI fixture check 127 paths have no always-run test | fix: Part 4.6 |
| 2026-12-17: UI fixture clip model ignores contain: paint and clip-path | fix: Part 4.6 |
| 2026-12-17: card-intact passes a fully clipped banner | fix: Part 4.6 |
| 2026-12-17: check-ui-fixture argument parser swallows a missing flag value | fix: Part 4.6 |
| 2026-12-17: accent sweep follows a symlink out of the root untested | fix: Part 4.6 |
| 2026-12-17: no recorded RED run for the dropdown fixture tests | close: history cannot be recorded now |
| 2026-12-17: filter-app reference fix duplicates unchanged files | fix: Part 4.6 |
| 2026-12-17: UI scenario checks.sh files carry no header comment | fix: Part 4.6 |
| 2026-12-17: UI tally counts a missing trajectory as skill not loaded | close: frozen campaign script |
| 2026-12-17: UI launcher refusal and drift paths have no automated test | close: frozen campaign script |
| 2026-12-17: UI tally replaced= counts voids the walk never reaches | close: frozen campaign script |
| 2026-12-17: UI tally misreports duplicate run ids | close: frozen campaign script |
| 2026-12-17: later check: report shapes that stay fail-open | fix: Part 4.5 |
| 2026-12-17: later check: pre-existing misaligned and lost-pass shapes | fix: Part 4.5 |
| 2026-12-17: relay test: no RED seen for commandHolding's unquoted-argument refusal | close: history cannot be recorded now |
| 2026-12-17: campaign launcher signal tests are partial | close: frozen campaign script |
| 2026-12-17: tally red counts miss some command forms | close: frozen campaign script |
| 2026-12-17: later check: report shapes left after the final review | fix: Part 4.5 |
