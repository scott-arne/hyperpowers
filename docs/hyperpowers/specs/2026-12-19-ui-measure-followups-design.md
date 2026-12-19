# ui-measure Follow-ups: Design

Date: 2026-12-19. Source: the BACKLOG.md entries "2026-12-18: ui-measure
off-screen and exit follow-ups" and "2026-12-17: ui-measure minors from the
developing-user-interfaces review".

Status: design approved in chat on 2026-12-19 (two choices and three
sections). Codex spec review round 1 raised 7 blocking findings (6
distinct), all resolved in this revision: the stale-lock race and empty
lock window (§3), animation state and scope in the settle step (§1), the
`inPage` bridge (§1), and the launch test's SKIP before release (Testing). Round 2 (the gate's last) raised 2 new blocking findings, both fixed
after it without a Codex re-review: the break lock is now held until the
new lock exists (§3), and `flowEnd` is computed per selector while its
animations are settled (§1).

## Problem

`ui-measure` 6.28.1 still has defects that can fail or flag a page that is
fine, or pass one that is not, and a few gaps in its tests:

- The focus probe turns transitions off with an inspector stylesheet,
  `*, *::before, *::after { transition: none !important; }`. An inline
  `transition ... !important`, a more specific `!important` rule, and an
  `!important` transition a shadow tree declares on its host all win over
  it, and a `@keyframes` reveal is not a transition at all. In each case
  `onScreen` reads the reveal's first frame, and a working skip link stays a
  clipping fail. A throwaway probe on 2026-12-19
  (`/Users/johnss51/.cache/hyperpowers/ui-focus-anim-probe/`) measured all
  three: read straight after forcing focus, an inline-`!important` link, a
  keyframes link and a `:host` transition stayed at top -40, -60 and -45;
  with every finite animation paused at its end, all three read top 0.
- The same probe showed that forcing `:focus` on a link makes its ancestor
  match `:focus-within` with no forcing on the ancestor. The probe's
  ancestor forcing therefore does nothing in this Chromium, and no test can
  show it working.
- `flowEnd` never treats `body` as a clipping box. When `html`'s overflow
  stops `body`'s from propagating and `body` scrolls, the content inside
  `body` lengthens the page end, so a positioned element past the end of a
  100vh page passes.
- No test pins that a scroller's own rect counts toward the page end.
- Text placed directly in `<body>` is never checked for contrast or leaked
  values, because the element list starts below `body`.
- The contrast check puts text under review for every `::before` or
  `::after` that paints a color or image near it, with the host's whole box
  standing in for the pseudo-element. A button that draws an icon with a
  static `::before` puts its own label under review.
- The contrast check's handling of opacity, filters and semi-transparent
  backgrounds has no test.
- A run killed with SIGKILL leaves its `.lock-<state>` file, and the next
  run for that state exits 2 until someone removes it by hand.
- No automated test launches Chromium from the cache's `browsers/`
  directory (the final review of 6.28.0 checked it by hand).
- `docs/hyperpowers/2026-12-16-ui-measure-validation.md` cites outputs
  under an SDD workspace (`2026-12-16-developing-user-interfaces-00f7a3be`)
  that no longer exists.

## Goals

1. A skip link whose reveal is animated by any CSS transition or a finite
   `@keyframes` animation passes the clipping check when focus brings it on
   screen.
2. The focus probe does only what has an observable effect, and the forced
   `:focus-within` on ancestors that Chromium provides is pinned by a test.
3. The page end ignores content inside a scrolling `body`, and a scroller's
   own rect counting is pinned by a test.
4. Contrast and leaked values cover text directly in `<body>`.
5. Static pseudo-elements outside a grid container no longer put text under
   contrast review.
6. A lock that holds the pid of a run that no longer exists no longer
   blocks the next run, and a run never leaves an empty lock on a
   filesystem with hard links. An empty lock (from 6.28.0 or 6.28.1, or
   from the no-hard-link fallback in §3) still needs the manual step.
7. Release 6.28.2 with no skill text change and no eval campaign.

## Out of scope

- SKILL.md, capture.md, checklist.md and `docs/site/` text. The SKILL.md
  exit 2 bullet that omits measuring errors stays in BACKLOG (the human
  partner's choice on 2026-12-19: skill text needs an eval, and the error
  line already names the failure).
- A wholly off-screen custom element whose only focusable content is inside
  its shadow root. `focusTargetOf` and CDP's `DOM.querySelector` do not
  enter shadow roots, so it gets no focus target and stays a fail. It goes
  to BACKLOG.
- Infinite animations. They have no end to seek to and are read as they
  are.
- From the 2026-12-17 entry: the `hasLineText` and `imagePaint` cost items
  (nothing measured them slow), the limits documented in comments
  (pointer-events overlays, listeners added after `measure()`, the
  `pseudoBox` approximation), the error text order (the entry does not say
  what is wrong) and the wrapped-grid alignment pairs.
- A page that replaces DOM built-ins, including `getAnimations`, to skew
  its own measurement (as in the 2026-12-18 spec).

## Decisions

- **The probe seeks animations to their end inside the page and restores
  them in the same call.** Chosen by the human partner. Codex, asked blind,
  proposed the same approach. It is deterministic, needs no waiting, and
  handles every case the stylesheet missed, because it acts on the
  animations rather than on the cascade. It settles only running
  animations on the element and its ancestors, so the page's other
  animations and every animation's state are left alone (Codex spec review
  round 1). Rejected: CDP's Animation domain,
  whose start events arrive asynchronously and would need a wait that can
  flake under load; awaiting each animation's `finished` promise (Codex),
  which depends on the page's durations, stalls on long animations and lets
  animation events reach page handlers, which the 2026-12-18 design ruled
  out; rebuilding the final focused style from CSS rules through CDP
  (Codex), which has to re-derive the cascade, custom properties and
  animation composition.
- **The ancestor `:focus-within` forcing comes out.** Chromium applies
  `:focus-within` to the ancestors of an element forced to `:focus`
  (2026-12-19 probe), so the forcing is dead code that no test can tell
  from its absence. A CLI test whose only reveal is `nav:focus-within
  .skip` pins the behavior, and fails if a future Chromium stops providing
  it. Rejected: keeping the forcing with a comment, which keeps the parent
  map and about ten lines nothing exercises.
- **The SKILL.md exit 2 bullet stays out.** Chosen by the human partner, to
  keep the round free of skill text and eval campaigns.
- **A static pseudo-element counts as a contrast layer only inside a grid
  container.** A static `::before` or `::after` is laid out in flow beside
  the host's content, so it reaches the text only through negative margins
  or a transform (the existing comment documents that limit). A grid
  container is the exception, because its items, pseudo-elements included,
  can share a cell, and `.hero::before { grid-area: 1/1 }` is a common way
  to put a scrim under text. Rejected: dropping every non-absolute
  pseudo-element, which would also drop relative and sticky ones that
  offsets can move under text, and leaving the layers as they are.
- **A lock is stale only when it names a pid that no longer exists, and
  it is broken only under a second lock.** An empty or unreadable lock
  (what 6.28.0 and 6.28.1 leave), a live pid and an `EPERM` reply all keep
  today's error, so the takeover never removes the lock of a run that may
  still be running. A reused pid reads as live and falls back to the
  manual step SKILL.md already describes. Breaking requires holding
  `<lock>.break` and re-reading the dead pid under it, because a plain
  rename-and-delete lets a slower run delete the lock a faster run has
  just taken over (Codex spec review round 1). Rejected: that rename, and
  locking with `flock`, which Node does not expose.

## Design

### 1. The focus probe (`cli.mjs`, `in-page.js`)

`onScreen(selectors, options)` gains `options.settle`. When it is true,
`onScreen` does this for each selector, after finding its element and
before reading that element's rect:

1. It takes `document.getAnimations()` and keeps each animation that is
   relevant and settleable. Relevant: its effect's `target` is the element
   or one of its ancestors (`parentElement` chain up to `html`); an
   animation on a pseudo-element counts by its host, and a shadow tree's
   `:host` animation targets the host itself. Settleable: its `playState`
   is `running`, its `currentTime` is not `null`, and the target time
   below is finite.
2. For each kept animation it records `currentTime`, pauses it, and sets
   `currentTime` to the target time: the effect's
   `getComputedTiming().endTime` when `playbackRate` is positive or zero,
   and `0` when it is negative.

It then computes everything the reading uses while those animations are
settled: `flowEnd` over the page's visible elements, the element's
containing chain, the bounds, and the element's content rect. (Today
`onScreen` computes `flowEnd` once before the loop; with `settle` it is
computed per selector, so an animated ancestor that moves the element and
lengthens the page is judged in one consistent state. Without `settle` the
single computation stays.) Before moving to the next
selector or returning, in a `finally`, it sets every kept animation's
`currentTime` back to the recorded value and calls `play()` on it.
Animations that are `finished`, `paused` or `idle`, that have a `null`
time or an infinite end, or that target other elements are never touched,
so their state is never changed. The seek, the reading and the restore run
in one `page.evaluate` call, so the page never renders a seeked frame and
no `transitionend` or `animationend` event is dispatched for the seek.
Seeking to the end reproduces the resting state for either fill mode: with
`forwards` the end keyframe holds, and with `none` the focus rule's own
value applies.

Only the element's own and its ancestors' animations are settled, because
those are what can move its box; an unrelated finite animation elsewhere
(content growing below it, which would lengthen the page end) stays at its
current frame, as it is for `measure()`. An animation on an ancestor that
is not part of the focus reveal (a page-load slide on `main`) is settled
too, and the element is then judged where that animation leaves it.

`document.getAnimations()` returns animations whose targets are in shadow
trees (2026-12-19 probe: a `:host` transition was returned and seeked).

`inPage(page, entry, ...args)` takes any number of arguments and passes
each one through `JSON.stringify`, comma-separated, to the entry. The
existing one-argument calls (`measure`, `onScreen` without options) build
the same expression as today.

`probeFocus` calls `onScreen([selector], { settle: true })`. It no longer
calls `Page.getFrameTree`, `CSS.createStyleSheet` or `CSS.setStyleSheetText`,
no longer builds the parent map from `DOM.getDocument`, and forces
`focus`, `focus-visible` and `focus-within` on the focus target only. It
still reads the document root once (`DOM.getDocument` with the default
depth) for `DOM.querySelector`, and it clears the target's forced states
after each reading. Everything else in the 2026-12-18 design stands: the
probe runs after the screenshot, only for findings with a focus target, and
any CDP or evaluation error is a measuring error (exit 2, nothing written).
The comments in `probeFocus` and above `onScreen` change to match.

`measure()` and a call to `onScreen` without `settle` are unchanged.

### 2. The in-page checks (`in-page.js`)

**Page end.** `flowEnd` computes `bodyClips`: `body`'s overflow does not
propagate (`!bodyOverflowPropagates()`) and `body`'s computed `overflow-x`
or `overflow-y` is not `visible`. When `bodyClips` is true, the ancestor
walk treats `body` like any other box that clips or scrolls (an element
inside it does not count), and `body`'s own `getBoundingClientRect().bottom`
counts toward the end. When it is false, nothing changes. The comment above
`flowEnd` changes to match.

**Text directly in `<body>`.** `measure()` passes the contrast and
leaked-values checks `body` in front of the scoped list when `body` is in
scope (`inScope(document.body, scope)`), is visible (`isVisible`), and has
its own text (`hasOwnText`). The alignment, truncation, clipping and
page-overflow checks get the list they get today. `selectorFor(body)` is
already `body`.

**Static pseudo-elements.** In `imagePaint`, a `::before` or `::after`
whose computed `position` is `static` is not a layer unless its host's
computed `display` is `grid` or `inline-grid`. Pseudo-elements with any
other position are layers as today. The comments above `imagePaint` and
`pseudoBox` change to match (the `pseudoBox` comment's button-icon example
no longer applies to a static icon).

### 3. The stale lock (`cli.mjs`)

`measureAll` reserves the state through an exported helper,
`reserveState(lock, { pid, alive, onBroken })`, where `alive(pid)` returns whether a
process exists (`process.kill(pid, 0)`: `ESRCH` is false, success and
`EPERM` are true). A file is created holding content through
`createHolding(path, content)`: write the content to
`<path>.<own pid>.tmp`, `linkSync` it to `path` (which fails with `EEXIST`
when `path` exists), and remove the temporary file. When `linkSync` fails
with any other code (a filesystem without hard links), it falls back to
`writeFileSync(path, content, { flag: 'wx' })`, whose file is briefly
empty. The helper:

1. Creates the lock holding `<pid>\n`. On success the state is reserved.
2. On `EEXIST`, reads the lock. If its content is a positive integer `old`
   with `alive(old)` false, it tries to break the lock: it creates
   `<lock>.break` holding `<pid>\n`. Holding that, it reads the lock again;
   if the lock still holds exactly `old`, it removes the lock, calls the
   optional `onBroken()` hook (tests only), and creates the lock holding
   `<pid>\n` with `createHolding`. It removes `<lock>.break` in a `finally`
   either way. When that creation succeeds the state is reserved; when it
   meets `EEXIST` (a run that reached step 1 in between holds the lock now),
   that run's lock is left alone and the helper goes to step 3.
3. Otherwise (the content is empty, unreadable or not a pid, the pid is
   alive, the lock changed before it was re-read, `<lock>.break` already
   exists, or the creation in step 2 met `EEXIST`), it raises the existing
   `RunError`: "state <state> is being measured by another run in <out>; if
   none is, remove <lock>". When `<lock>.break` exists, the message names it
   too.

Why this cannot remove a live lock: a run removes the lock only while it
holds `<lock>.break`, only when the lock still holds the dead pid it read,
and it creates its own pid-bearing lock before releasing `<lock>.break`. A
slower run that re-reads the lock under the break lock sees the new pid and
leaves it. A run that creates the lock through step 1 in the moment
between removal and creation wins it, and the breaking run fails without
touching it. A lock created by `createHolding` is never empty on a
filesystem with hard links. A run killed while it holds `<lock>.break`
leaves that file (and, if killed between removal and creation, no primary
lock, so the next run takes the state through step 1); a later run that
meets a dead-pid lock beside the orphaned `<lock>.break` reports the error
naming both files. Errors other than those named keep today's handling
(`cannot reserve state ...`). `measureAll`'s `finally` removes the lock as
today.

### 4. The cached-Chromium launch test (`tests/ui-measure/resolve-install.test.mjs`)

A test that builds a temporary cache directory with
`node_modules/playwright-core` linked to the dev install's package and
`browsers` linked to the Playwright browser directory that holds the dev
install's Chromium (`PLAYWRIGHT_BROWSERS_PATH` when set, otherwise the
platform default, `~/Library/Caches/ms-playwright` on macOS). It calls
`launchBrowser` twice with `UI_MEASURE_CACHE` pointing at that directory
and a resolved object whose `chromium.launch` rejects: once as a `cache`
hit and once as a `project` hit (which goes through `loadCachePackage`).
Each call must return a browser, which the test closes. It prints SKIP when
the dev install is absent or no Chromium is found in the browser directory,
as the other launch tests do.

### 5. The validation note

`docs/hyperpowers/2026-12-16-ui-measure-validation.md` gains one sentence
near its top: the `scratch-t5` paths it cites were in an SDD workspace that
has since been deleted, so the commands are kept but their outputs cannot
be re-checked.

### 6. BACKLOG.md

The 2026-12-18 entry loses the focus-probe items (`!important`, shadow
trees, `@keyframes`, the `focus-within` test) and the page-end items. It
keeps the SKILL.md exit 2 bullet and built-in patching, and gains the
shadow-root focus target from "Out of scope". The 2026-12-17 minors entry
loses the cached-Chromium launch test, the body text, the
compositing/filter/opacity tests, the static pseudo-element over-report,
the SIGKILL lock and the validation note's scratch paths. It keeps the
error text order, the cost items, the documented limits, absolute own
pseudo-elements still reported through the host's box, and the wrapped-grid
pairs.

### 7. Tests

All in `tests/ui-measure/`, run by `test-ui-measure.sh`:

- In-page (`in-page.test.cjs`, new fixtures):
  - `html { overflow: auto }` with a 100vh scrolling `body` holding 3000px
    of content: an absolutely positioned element at `top: 1200px` fails
    clipping.
  - A 1500px in-flow scroller with `overflow: auto`: an absolutely
    positioned element at `top: 1200px` has no clipping finding.
  - Low-contrast text directly in `body` fails contrast with the selector
    `body`; `undefined` directly in `body` is a leaked value; with
    `--scope` set to an element, neither is reported.
  - A button with a static `::before` icon gets no contrast needs-review on
    its label; a grid-stacked `::before` scrim and an absolute `inset: 0`
    scrim still put their text under review.
  - Text under `opacity: 0.5` and under `filter: blur(1px)` gets contrast
    needs-review with its reason; text on an `rgba` background over a
    colored parent gets the ratio of the composited color.
  - `onScreen` with `settle` leaves animations as it found them: the
    test's runner (which today can call `onScreen` with a probe list) gains
    a settle mode. On the probed element it reports, just before and just
    after the call in the same task (the timeline does not advance within
    a task, so both must be equal), the `playState` and `currentTime` of a
    running 10 s transition, a running 10 s keyframes animation, a paused
    animation and a finished one; and, two animation frames later, the
    counts of a `transitionend` and an `animationend` listener (both 0).
  - `onScreen` with `settle` ignores an unrelated animation: an absolutely
    positioned candidate just past the page end, with an in-flow sibling
    whose running 10 s keyframes animation would grow it past the
    candidate, reads `false`.
  - `onScreen` with `settle` reads a settled ancestor consistently: an
    absolutely positioned candidate inside an in-flow wrapper whose running
    10 s keyframes animation grows the wrapper's height past the
    candidate's position reads `true` (the settled wrapper lengthens the
    page end), and reads `false` without `settle`.
- CLI (`cli.test.cjs`), each through the real command at one width:
  - A skip link revealed by an inline `transition: top .4s !important`
    passes; so does one revealed by a more specific `!important` rule, a
    custom element whose `:host` declares an `!important` transition and
    whose light-DOM child is its focus target, and a `@keyframes` reveal
    with `forwards` and one without it (where the `:focus` rule sets the
    end position).
  - A skip link revealed only by `nav:focus-within .skip` passes.
  - The existing skip-link and drawer cases keep their 6.28.1 results.
  - A lock holding a pid that no longer exists is taken over: the run exits
    0 or 1, writes its files and leaves no `.lock-<state>`, `.break` or
    `.tmp` file; a lock holding the test process's own pid, an empty lock
    and a lock holding `garbage` each exit 2 with the existing message
    naming the lock and leave it in place; a dead-pid lock beside an
    existing `<lock>.break` exits 2 naming both and leaves both.
  - `reserveState`, imported from `cli.mjs`, with an injected `alive`:
    when the lock holds a dead pid and `alive`, on being asked about it,
    first rewrites the lock to hold a live pid (a faster run taking it
    over), `reserveState` raises the error and the lock still holds the
    live pid; with no interference it takes the lock and leaves it holding
    its own pid; when `onBroken` creates a lock holding another live pid
    (a run winning step 1 between removal and creation), `reserveState`
    raises the error, the lock still holds that pid, and no `.break` file
    is left.
- Resolve and install (`resolve-install.test.mjs`): the launch test in §4.

### 8. Release

A patch release, 6.28.2, through vrzn, with the docs digests refreshed by
`bash tests/docs/docs-check.sh --refresh` and `--release` passing, a
lightweight tag, and `.worktrees/plugin-install` moved to the tag. Nothing
is pushed without the human partner's request.

## Testing

Per task, `tests/run-quick.sh <base>..<head>`, which maps
`skills/developing-user-interfaces/scripts/*` and `tests/ui-measure/*` to
`tests/ui-measure/test-ui-measure.sh`. The Playwright group runs unsandboxed
with `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`;
without it the group prints SKIP, which does not count as a pass. Before
release, the cached-Chromium launch test in §4 must print PASS for both
the `cache` and the `project` hit on this host; a SKIP there means the
round is not validated. Before finish, the full offline suite (`bash tests/run-offline.sh`) as a tracked
job, and a re-run of the 2026-12-18 probe page
(`/Users/johnss51/.cache/hyperpowers/ui-offscreen-probe/page.html`) through
the real command at 900x900, expecting exactly `#drawer`, `#drawer-r` and
`#menu` under clipping.
