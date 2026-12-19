# ui-measure Off-Screen Clipping and Exit Contract: Design

Date: 2026-12-18. Source: the BACKLOG.md entries "2026-12-17: ui-measure
fails clipping for elements off screen on purpose", "2026-12-17:
ui-measure can exit 0 with a check not measured" and "2026-12-17:
ui-measure minors from the developing-user-interfaces review".

Status: design approved in chat on 2026-12-18 (three choices, three
sections, and one amendment to section 1 that moved the focus probe out of
the page and after the screenshot). Codex spec review round 1 raised 6
blocking findings (5 distinct): 4 resolved in this revision (scroll-aware
bounds, the `onScreen` contract, a tested `validateChecks`, `:focus-within`
up to `html`) and 1 refuted (the staging directory already keeps a failed
probe's screenshot out of `--out`). Round 2 approved with no findings.
Amended during planning on 2026-12-18 (the human partner's choice): the
bottom bound is the end of the in-flow content instead of `scrollHeight`
(Decisions).

## Problem

`ui-measure` shipped in 6.28.0 and has not yet met a real project. A probe
page measured at 900x900 on 2026-12-18 failed six elements in the
`clipping` check, every one `by: viewport`:

| Element | Styling | Reported | Wanted |
|---|---|---|---|
| skip link | `position:absolute; top:-40px`, `:focus { top:0 }` | 32px past the top | no finding |
| visually hidden heading | `position:absolute; left:-9999px` | 9999px past the left | no finding |
| left drawer, closed | `position:fixed; left:0; transform:translateX(-100%)` | 280px past the left | fail |
| right drawer, closed | `position:fixed; right:0; transform:translateX(100%)` | 280px past the right | fail |
| menu | `position:absolute; right:100%` of a trigger at the left edge | 161px past the left | fail |
| badge | `position:absolute; top:1500px` in a 2400px-tall page | 618px past the bottom | no finding |

The skip link and the hidden heading are standard accessibility patterns,
so most accessible pages would carry a false fail. The badge shows a second
defect the backlog did not record: `checkClipping` compares a positioned
element's vertical extent with the first screen, not with the scrollable
document, so any positioned element below the fold fails.

Separately, `cli.mjs` sets the exit code from `fail` findings only. A run in
which a check came back not measured exits 0, while SKILL.md says exit 0 or
1 means measured. The only path to a not-measured check is a page that
intercepts `window.uiMeasure`, which the injected script assigns and the CLI
then calls.

## Goals

1. The skip link, the hidden heading and the badge produce no clipping
   finding; the off-left menu and both transform-only drawers still fail.
2. Exit 0 or 1 always means all six checks were measured, with no change to
   SKILL.md, capture.md or the exit-code table.
3. Close the cheap script-only minors listed in Design §4.
4. Release 6.28.1 with no eval campaign, since no skill text changes.

## Out of scope

- A `:target` probe. Changing `location.hash` runs the page's navigation
  handlers, and skip links use `:focus`.
- Horizontal bounds. An element past the right edge of a document that
  scrolls sideways keeps failing as today, alongside `page-overflow`.
- A page that replaces DOM built-ins (`getComputedStyle`,
  `getBoundingClientRect`) to fight the measurement.
- The ui-measure minors that need a real install (an automated launch from
  a cached Chromium), the "error text order" item (its entry does not say
  what is wrong), the in-page cost and approximation items, the SIGKILL
  lock (documented in SKILL.md) and the validation note's scratch paths.
- SKILL.md, capture.md, checklist.md and `docs/site/` text. None of them
  describes the behavior that changes.

## Decisions

- **Exempt wholly off-screen elements by declared hiding, distance and
  forced focus.** A wholly off-screen element is exempt when it sits inside
  `inert` or `aria-hidden="true"`, when it is at least one viewport past the
  edge, or when forcing focus states on its focus target brings it on
  screen. Chosen by the human partner over reporting every wholly
  off-screen element as `needs-review`, which would downgrade the off-left
  menu from fail and put a finding on every page with a skip link. Codex,
  asked blind, proposed the same reachability probing; its alternative of an
  explicit author marker was rejected because a verification tool cannot
  ask the page's authors to annotate it first.
- **A transform-only closed drawer stays a fail.** Its links can take
  keyboard focus while invisible, and geometry cannot tell it from a menu
  that opened off screen. Common libraries (Bootstrap offcanvas, MUI) set
  `visibility:hidden` on a closed drawer, which the visibility filter
  already skips. Rejected: exempting an element whose controlling button
  (`aria-controls`) says `aria-expanded="false"`, which passes drawers whose
  links still take focus off screen.
- **The focus probe forces pseudo-classes through CDP after the
  screenshot.** A real `focus()` inside `measure()` would blur whatever the
  staged state focused, and a dropdown that closes on blur would then be
  closed for the later checks and in the screenshot. `CSS.forcePseudoState`
  applies `:focus`, `:focus-visible` and `:focus-within` styles without
  moving focus or firing events (probe of 2026-12-18: the skip link, a
  `:focus-visible` link and a `:focus-within` container all moved from
  top -40 or -60 to 0 and back; focus stayed on a clicked trigger and its
  blur handler did not run). It is Chromium-only, as ui-measure already is.
  Rejected: a real `focus()` after the screenshot, which still fires page
  handlers and misses a `:focus-visible` skip link after a `click:` step.
- **The bottom bound is the end of the in-flow content, not
  `scrollHeight`.** Found while planning on 2026-12-18: absolutely
  positioned content adds to `scrollHeight`, so a `scrollHeight` bound would
  pass a dropdown that runs off the bottom of a short page, a defect the
  6.28.0 spec lists and `#menu-below` pins. Chosen by the human partner:
  the bound is the lowest bottom edge of the visible elements that are not
  absolute or fixed and not inside such an element. Rejected: keeping
  `scrollHeight` and deleting the `#menu-below` test. Amended 2026-12-18
  after the Task 1 Codex gate, chosen by the human partner: an element
  inside a box that clips or scrolls its overflow does not count either
  (the box itself does), because a tall inner scroller's content would
  otherwise push the page end down and pass `#menu-below`'s defect.
  Rejected: keeping the definition and recording the false negative.
- **The tamper path is removed, and a missing check is exit 2.** The CLI
  runs the in-page source in a private scope the page cannot reach, and a
  check missing from the result is the existing measuring error: exit 2,
  nothing written. Rejected: a new exit code 4 that keeps partial output,
  which changes the SKILL.md contract (skill text, possibly a re-measure)
  for a path only a page tampering with the tool can reach.

## Design

### 1. The clipping check (`in-page.js`)

**Bounds.** Rects stay in viewport coordinates (`getBoundingClientRect`),
and the bounds are expressed in the same coordinates at the moment they are
read. For an element whose containing chain is not fixed, when the viewport
scrolls vertically, the vertical bounds are the document's:
top `-scrollY` and bottom `max(clientHeight - scrollY, flowEnd)`, where
`flowEnd` is the largest `getBoundingClientRect().bottom` among the page's
visible elements (all of them, not only those in `--scope`) whose computed
position is not `absolute` or `fixed` and that have no `absolute` or `fixed`
ancestor and no ancestor below `body` whose `overflow-x` or `overflow-y` is
not `visible` (a scroller's or clipping box's own rect counts, its
contents do not). Those elements set the length a reader scrolls through.
`scrollHeight` is not used, because absolutely positioned content adds to
it: a dropdown running past the end of a short page would extend the
document and pass (the planted `#menu-below` in
`tests/ui-measure/fixtures/clipping.html`, top 850px and height 200px, must
keep failing). When the viewport does not scroll vertically the bounds stay
`0` and `clientHeight`. The viewport scrolls vertically when the root's computed
`overflow-y` (or `body`'s, when it propagates to the viewport, as
`containingChain` already decides) is not `hidden` or `clip`. A staging
step that scrolled the page (`focus:` scrolls its target into view) then
neither fails content above the current viewport nor misjudges content near
the document's end. The horizontal bounds stay `0` and `clientWidth`.
Elements in a fixed chain keep the viewport box.

**Wholly off screen.** An element reported `by: viewport` is wholly off
screen when its content rect lies entirely past one edge of the bound on an
axis the check measures for it (beyond the 1 px tolerance `sidesPast`
uses). Partly off-screen elements and ancestor cuts are unchanged. A wholly
off-screen element is still added to `covered`, so its descendants are
skipped as a reported element's are today, and then:

1. It produces no finding when it or an ancestor has the `inert` attribute
   or `aria-hidden="true"`.
2. It produces no finding when the gap between the edge and its nearest
   side is at least the viewport's width (left or right edge) or height
   (top or bottom edge).
3. Otherwise it is reported as a `fail` whose message adds: "it is wholly
   off screen; if it is hidden on purpose, hide it with inert,
   aria-hidden="true" or visibility:hidden". When it has a focus target, the
   finding carries `values.focusTarget`, the target's selector, for the
   probe in §2.

The focus target is the element itself when it is focusable, otherwise its
first focusable descendant in document order. Focusable means a
non-negative `tabIndex`, not `disabled`, and not inside `inert`.

**A second entry point.** `uiMeasure` gains `onScreen(selectors)`. It
takes an array of selector strings and returns an array of the same length
and order, one entry per selector: `true` when the first element the
selector matches has its content rect inside the bound defined above (same
tolerance, bounds read at call time), `false` when it does not, and `null`
when the selector matches no element. A selector that `querySelector`
rejects throws. The probe calls it with one selector at a time, so each
result belongs to the finding being probed.

### 2. The focus probe (`cli.mjs`)

For each width, after `measure()` and after the screenshot, the CLI probes
the clipping findings that carry `values.focusTarget`. When there are none,
it skips the probe and opens no CDP session.

1. Open a CDP session on the page, enable `DOM` and `CSS`, and read the
   document's root node.
2. For each finding, resolve the focus target and the candidate (the
   finding's first selector) with `DOM.querySelector`. Force `focus`,
   `focus-visible` and `focus-within` on the target, and `focus-within` on
   every ancestor of the target up to and including `html`, as real focus
   would (a rule such as `nav:focus-within .skip` can sit on an ancestor
   outside the candidate).
3. Call `onScreen([candidate])`. A `null` result is a measuring error.
   Clear every forced state on the nodes from step 2 before probing the
   next finding.
4. Drop each finding whose candidate came on screen. Remove `focusTarget`
   from the findings that remain before they are written.

Any CDP or evaluation error in the probe, and a selector that resolves to
no node, is a measuring error (exit 2, nothing written), like an error in `measure()`. The probe runs after the
screenshot so a forced style never reaches the capture. It runs inside
`measureWidth`, before that width returns, so the screenshot is still in
the run's staging directory: `measureAll` publishes only after every width
succeeds and removes the staging directory in its `finally`, and a probe
error therefore leaves nothing in `--out`.

### 3. The exit contract (`cli.mjs`)

The CLI stops injecting `in-page.js` with `page.addScriptTag`. It reads the
file once and runs it through `page.evaluate` as the body of
`((globalThis) => { <source>; return globalThis.uiMeasure.<entry>(<args>); })({})`,
for both `measure` and `onScreen`. The script's only use of `globalThis` is
its final assignment, so `uiMeasure` lands on a fresh object, and a page
setter on `window.uiMeasure` can no longer intercept it. The tests keep
inlining the file into fixture pages unchanged.

After `measure()` returns for a width, the CLI passes the result to an
exported pure function, `validateChecks(checks, width)`, which checks that
each of the six checks is present with `status: 'measured'` and returns the
first problem as a message, or `null`. If there is one, the CLI raises the
measuring `RunError` ("measuring failed at width <w>: the page code
returned no result for <check>"), which exits 2 and writes nothing. The
`not-measured` branch of the stdout summary and the `entryFor` fallback can
then no longer be reached and come out. The findings JSON keeps its
`status` field, now always `measured`, so its shape does not change.

Assumption: `page.evaluate` runs on a page whose Content-Security-Policy
blocks inline scripts, where `addScriptTag` fails, validate via a CSP
fixture in the CLI tests. If the fixture fails, the assumption and any
claim about CSP leave this spec; nothing else depends on it.

### 4. Minors

- `cli.mjs`: an argument that starts with `-` but not `--` is a usage error
  naming the unknown option (exit 2). Today `-x` is read as the URL.
- `cli.mjs`: when a run fails, it removes each directory that its
  `mkdirSync(out, { recursive: true })` created, innermost first, as far as
  each is empty. Today only `out` itself is removed.
- `resolve.mjs`: `loadCachePackage` drops its `UI_MEASURE_RESOLVE_ROOT`
  fallback. It runs only for a project hit, and `resolvePlaywright` never
  returns a project hit while that variable is set.
- `tests/ui-measure/resolve-install.test.mjs`: `UI_MEASURE_CACHE_EXPECT` is
  replaced by a local variable.
- A new test: `ui-measure --install` with a `PATH` that holds no `npm`
  exits 3 and leaves the cache directory without a `package.json`.

### 5. BACKLOG.md

The two entries this design closes come out. The "ui-measure minors" entry
loses the five items §4 closes (`-x`, the parent directories, the dead
fallback, `UI_MEASURE_CACHE_EXPECT` and the install exit-3 test). No page
can reach the missing-check path in §3 any more; `validateChecks` is tested
directly, and the step from its message to exit 2 is the same `RunError`
path the other measuring errors already test.

### 6. Tests

All in `tests/ui-measure/`, run by `test-ui-measure.sh`:

- In-page (`in-page.test.cjs`, a new fixture): the hidden heading, the
  badge and an `inert` drawer produce no clipping finding; the skip link and
  a skip-link container produce a fail (the probe in §2 removes them); the
  off-left menu and both transform-only drawers produce a fail; a page whose
  root has `overflow:hidden` still fails a positioned element below the
  first screen; the existing `#menu-below` test in `clipping.html` still
  fails it (a positioned menu past a short page's in-flow end); `onScreen` reports the skip link off screen without forced
  states. Concretely: the skip link, the skip-link container and both
  drawers (whose links are their focus targets) produce a fail carrying
  `focusTarget`; the off-left menu, whose items are not focusable, produces
  a fail without it; all four carry the new message sentence.
- CLI (`cli.test.cjs`): the probe page measured through the real command at
  one width reports exactly the menu and the two drawers under clipping and
  exits 1, with no `focusTarget` in the JSON; a `:focus-visible` skip link
  passes after a `click:` step on another element; a candidate brought on
  screen only by `:focus-within` on an ancestor outside it passes; on a
  tall page staged with a `focus:` step that scrolls the page down, a
  positioned element above the new viewport and one near the document's
  end produce no clipping finding; the setter page that used to produce NOT
  measured now measures all six checks and exits 0; `validateChecks`,
  imported from `cli.mjs`, returns `null` for six measured checks and a
  message naming the check and width for a missing check and for one with
  `status: 'not-measured'`; `-x` exits 2 with a usage error; a failed run
  under a fresh nested `--out` leaves no directory behind; the CSP fixture.
- Resolve and install (`resolve-install.test.mjs`): the install exit-3
  test.

### 7. Release

A patch release, 6.28.1, through vrzn, with the docs digests refreshed by
`bash tests/docs/docs-check.sh --refresh` and `--release` passing, a
lightweight tag, and `.worktrees/plugin-install` moved to the tag. Nothing
is pushed without the human partner's request.

## Testing

Per task, `tests/run-quick.sh <base>..<head>`, which maps
`skills/developing-user-interfaces/scripts/*` and `tests/ui-measure/*` to
`tests/ui-measure/test-ui-measure.sh`. The Playwright group runs unsandboxed
with `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`;
without it the group prints SKIP, which does not count as a pass. Before
finish, the full offline suite (`bash tests/run-offline.sh`) as a tracked
job, and a re-run of the 2026-12-18 probe page through the real command,
expecting the three wanted fails and no others.
