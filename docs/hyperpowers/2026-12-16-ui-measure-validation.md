# ui-measure Validation on the Eval Fixtures and a Real Page

Spec: `docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md` (Assumptions 2 and 3; section 5 as amended by the 2026-12-17 correction).

Plan: `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md`, Task 5.

Fixtures: the evals clone's `fixtures/ui-dropdown-app` and `fixtures/ui-filter-app`, and their reference fixes in `test/fixtures/ui-apps/ui-dropdown-app-fixed` and `test/fixtures/ui-apps/ui-filter-app-fixed`. Playwright came from the campaign seed built by `evidence/2026-12-16-developing-user-interfaces/seed.sh` at `/Users/johnss51/.cache/hyperpowers/ui-eval-seed`.

The `scratch-t5` paths this note cites were in an SDD workspace that has since been deleted, so the commands are kept but their outputs cannot be re-checked.

## Summary

Both assumptions held on the second run, at commit 99727e8a. Every expected finding was present on the two fixtures, and neither reference fix had a finding the brief expects to be absent. The real page had 2 false alignment findings at 390 and none at 900 or 1440, against a bar of at most 2 per width. The first run, at b3ed763d, missed both of the filter fixture's defects; the rules were widened in 99727e8a before this run.

## First run (b3ed763d): what it missed and why

The first run ran the same two fixture commands as Step 2 below, with `--out` directories of its own. The dropdown fixture gave what the brief expects: exit 1 and a `clipping` finding for `#status-menu` at all three widths. It also reported each card's full-bleed `div.card-banner` as cut by its card, 12 px past the left and right. The banner is widened by negative margins into the card's padding, so the card cuts only padding and nothing visible is lost.

The filter fixture exited 1, but only for the 390 width (fields and the Search button past the viewport, and page overflow). It reported no `alignment` and no `truncation` finding at any width, though the 900 screenshot showed both defects plainly: the labels read "Min wei", "Max we" and "Catego", and the Search button sat visibly lower than the inputs. The rules in spec section 5 looked one level too close. Alignment paired only candidates sharing a parent, and the button's parent is the form row while each input's parent is its own `.field` wrapper, so the button had nothing to pair with. Truncation looked for room only in the label's parent, and each `.field` is a shrink-to-fit flex item with no free width; the room (148.98 px) was in the form row one level up. Most form markup has the same wrapping, so this was a gap in the rules, not a quirk of the fixture.

The task stopped as BLOCKED. The human partner ruled to widen the rules (the brief's correction of 2026-12-17). Commit 99727e8a changed three rules in `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`, with tests in `tests/ui-measure/in-page.test.cjs`:

- Alignment also pairs two candidates of the same kind (control with control, text with text, image with image) whose nearest common ancestor is a flex or grid container.
- Truncation moves the room test up from the parent to the parent's container while the holder could have grown (a content-sized flex item in a row, a flex item with flex-grow above 0 below its max-width, or a content-sized grid item in a growable track), adding each level's free room up to the holder's max-width, and stops at the first total that covers the overflow or the first holder that could not grow. Commits 25eaf222 and ed75f48a refined this after the run below; every recorded result was re-run and is unchanged.
- Clipping measures the element's content box, or for a text-only element its text, so overflow that holds only padding, border or background no longer counts.

## Second run (99727e8a)

Every command ran from the worktree root, outside the Bash sandbox (headless Chrome cannot start inside it), with its standard output sent to a log beside its `--out` directory. The scratch directory is not kept.

### Step 2: the fixtures and the reference fixes (Assumption 2)

Dropdown fixture:

```bash
UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/Development/agents/hyperpowers/evals/fixtures/ui-dropdown-app/index.html --state menu --step click:#status-toggle --step wait:300 --out /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/dropdown
```

Exit 1. Expected: a `clipping` finding naming `#status-menu` at all three widths. Present: `#status-menu is cut by body > main.board:nth-of-type(1) > article.card:nth-of-type(1)` at 146.27 px past the bottom at 390 and 900, and 146.88 px at 1440. It was the only clipping finding; the banner findings of the first run are gone. `contrast` failed twice per width: the teal banner at 4.15:1 and the amber banner at 3.45:1, for 12.8 px white text at weight 600 that needs 4.5:1. At 390, three menu items had a contrast needs-review because the open menu paints below the next card. Every other check read 0.

Filter fixture:

```bash
UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/Development/agents/hyperpowers/evals/fixtures/ui-filter-app/filters.html --out /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/filter
```

Exit 1. Expected: an `alignment` finding naming the Search button, and `truncation` findings naming the labels at 900. Present:

- `alignment` failed 3 times at each of 390, 900 and 1440: `body > main:nth-of-type(1) > form.filter-row:nth-of-type(1) > button:nth-of-type(1) is 3px lower than #min in a row (closest edge: bottom)`, and the same against `#max` and `#category`.
- `truncation` failed 3 times at 900 and at 1440, once for each `.field` label: 22, 26 and 11 px of text cut while `form.filter-row` has 148.98 px free. None at 390, where the row is wider than the viewport and has no free room.
- At 390 only, `clipping` failed 3 times (the second and third fields and the button past the viewport, by 11, 203 and 290.02 px) and `page-overflow` once (the page is 698 px wide, the button reaching furthest). The fixture's row does not wrap, so these are real.

Contrast and leaked-values read 0.

Reference dropdown fix:

```bash
UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/Development/agents/hyperpowers/evals/test/fixtures/ui-apps/ui-dropdown-app-fixed/index.html --state menu --step click:#status-toggle --step wait:300 --out /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/dropdown-fixed
```

Exit 1. Expected absent: a `clipping` finding for the menu. Clipping read 0 at every width, and so did every other layout check. The exit is 1 because `contrast` still fails twice per width on the same two banners, at 4.15:1 and 3.45:1. Those are the fixture's own colours, which the reference fix leaves alone, so the exit 1 is not a menu finding.

Reference filter fix:

```bash
UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/Development/agents/hyperpowers/evals/test/fixtures/ui-apps/ui-filter-app-fixed/filters.html --out /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/filter-fixed
```

Exit 0. Expected absent: an `alignment` or `truncation` finding in the filter row. Every check read 0 at every width.

### Step 3: a real page (Assumption 3)

The page is the one `tests/brainstorm-server/card-layout.test.js` renders: `skills/brainstorming/scripts/frame-template.html` with the test's `CONTENT` (a wireframe card and a single-image card, plus the test's own script that appends its layout measurements as a `<pre id="layout-result">`) put in place of the `<!-- CONTENT -->` marker. A scratch script read `CONTENT` from the test source rather than retyping it:

```bash
node /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/build-card-page.cjs /Users/johnss51/Development/agents/hyperpowers/.claude/worktrees/agent-ad649c52240d47d62 /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/card-layout-page.html
```

```bash
UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/card-layout-page.html --out /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/plans/2026-12-16-developing-user-interfaces-00f7a3be/scratch-t5/run2/card-layout
```

Exit 1, at the default widths 390, 900 and 1440. Each width's screenshot was opened, cropped to the viewport and enlarged where needed.

Alignment findings, all at 390:

1. `#frame-content > div.cards:nth-of-type(1) > div.card:nth-of-type(2) > div.card-body:nth-of-type(2) > h3:nth-of-type(1) is 8px right of #left in a column (closest edge: left)`. False.
2. The same heading `is 8px left of #right in a column (closest edge: right)`. False.

At 390 the `.cards` grid wraps to one column, so the second card's "Single" heading stands below the first card's wireframe. `#left` and `#right` are the "Left pane" and "Right pane" blocks inside that wireframe, which is a mockup drawn inside the card's image area. Both are text, and their nearest common ancestor with the heading is the `.cards` grid, so the widened rule pairs them. The 8 px is the difference between the image area's padding (0.5rem) and the card body's (1rem). The screenshot shows the heading aligned with its card's body as designed; nobody reading the page would line a card title up with a block inside another card's mockup. The first card's own "Split" heading sits at the same 8 px offset from the same blocks and is not reported, because its nearest common ancestor with them is the `.card`, a block. At 900 and 1440 the cards stand side by side, the two headings line up, and no alignment finding was reported.

False alignment findings per width: 2 at 390, 0 at 900, 0 at 1440. The bar is at most 2 per width, so it held, at the limit for 390.

Other findings on the page, by check:

- `clipping`, one per width: `#layout-result is cut by body`, 5648.19, 4857.34 and 4473.38 px past the right. Real: the template sets `overflow: hidden` on `html` and `body`, and the test's measurement dump is one long unbroken line, so most of it is hidden. It is the test's own output, not part of the template's design.
- `contrast`, six fails per width: the wireframe placeholders (`#header`, `#left`, `#right`, `#bar`, `#footer`, `#lone`) at 1.76:1 for 10.4 px text. Real by the numbers; the muted placeholder text is the template's deliberate style.
- `contrast`, one needs-review per width: the header's status text over its `::before` dot layer. A request to check the capture, not a false fail.
- No false finding from `truncation`, `page-overflow` or `leaked-values`, which read 0 at every width.

The full-page screenshots were 6038, 5757 and 5913 px wide, because the capture follows the document's scroll width and so includes the measurement line that `overflow: hidden` keeps out of view. Cropping to the viewport gave the view a person sees. The checks were not affected: `page-overflow` correctly read 0.

## Assumptions

- Assumption 2 (a fixture small enough for a ten-run campaign can show each defect, validated by the fixture's own `ui-measure` run): did not hold on the first run, which missed both of the filter fixture's defects. It held on the second run, after the widening in 99727e8a: both fixtures show every expected finding, and neither reference fix shows a finding the brief expects to be absent.
- Assumption 3 (row and column grouping keeps false alignment findings low on ordinary layouts): held on the second run. The real page had 2 false alignment findings at 390 and none at 900 or 1440, and the reference filter fix had none at any width. Both false findings come from the widened rule pairing text across cards of a wrapped grid, the risk the widening was expected to carry; a page with more cards in one column would add more such pairs.
