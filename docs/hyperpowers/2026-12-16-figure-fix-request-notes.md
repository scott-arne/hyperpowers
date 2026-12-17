# Figure fix requests: notes for a later extension (2026-12-16)

These are the static-figure findings from the UI fix-request study (`2026-12-16-ui-fix-request-research.md`). They are kept apart from the interactive-UI skill (`specs/2026-12-16-developing-user-interfaces-design.md`) so that a later extension to figures can start from them. Nothing here is implemented.

## Scope and counts

130 of the 925 tagged issues concern figures: plots and charts in notebooks, publication panels and slides. They come from 10 projects on 27 project-days, and 20 are repeats of an earlier request. 25 of the 130 concern molecular content (label positions on structures, rendering of structures in panels). Those 25 are left out below, as are molecular-depiction issues generally, which belong to pymol-hyperpowers. Claude Code's bundled dataviz skill covers how to build a chart. These notes cover what the human had to correct afterwards.

| Category | Issues |
|---|---:|
| Plot elements (legend, markers, annotations, axes, colorbars) | 37 |
| Consistency across panels and figures | 20 |
| Label and annotation placement | 15 |
| Labels and wording | 14 |
| Color | 12 |
| Agent process (instruction applied halfway, regressions) | 11 |
| Panel layout and order | 6 |
| Sizing for print and slides | 6 |
| Outlines, highlights, typography, other | 9 |

## Recurring problems

### Label and annotation placement

This was the most-repeated figure fix, seen in at least four figure sessions, and it was usually corrected over several small rounds. One figure took 9 consecutive messages over about two hours to place one label. The recurring defects:

- a label far from what it labels;
- an annotation placed somewhere other than the requested spot, such as the bottom instead of the upper left;
- labels in front of data points, or hidden behind a plotted line;
- a label running off the plot edge after a font-size increase;
- an annotation in one panel overlapping the axis label of the next panel.

Possible checks: every label sits within a set distance of its target, inside the plot area, and covers no data mark or neighboring panel. Place a label once against these rules, not by nudging one round at a time.

### Consistency across panels and figures

- Text sizes, panel sizes, camera angles or viewports, and label weight (bold or regular) differed between panels of one figure, or between figures of one manuscript.
- A recreated figure had to match the manuscript's colors and angle, and a new plot had to match the established style of sibling notebooks.
- A second heatmap's annotation had to match the first one's text and arrow, and colorbar scales had to match an earlier plot.

Possible checks: name the reference figure or notebook, list the style properties it fixes (font sizes, weights, marker sizes, palette, colorbar range, panel size), and compare each one.

### Sizing for print and slides

- Text and markers were too small for print, and stayed too small after the first increase.
- Figures did not fit the journal column width (full or half page), and a wide variant was used where a narrow one was required.
- A plot had to fit half a slide.

Possible checks: state the target medium and its width at the start, and render at that size. Check minimum font size and marker size at final print size, not on screen.

### Clutter and legend correctness

- Redundant titles, in-plot annotations (counts, R², method notes) and crowded tick labels had to come out.
- A legend showed an entry with no matching mark in the plot.
- Sample counts appeared in legend entries.
- A secondary readout belonged in a table, not the plot.

Possible checks: every legend entry has a mark, every annotation earns its place, and tick labels do not collide.

### Color

- Series colors were too close to tell apart. A highlight color collided with the meaning that color carried in other figures.
- Text inside heatmap cells was unreadable on light cells, and the fix for that once garbled the plot.
- A brand accent reached some charts and not others.

Possible checks: series colors stay distinguishable (including for color-vision deficiency), a color means the same thing across a figure set, and in-cell text switches color by cell lightness.

### Following the instruction completely

- A "both axes" threshold went onto one axis only.
- Log axes in the reference figure were left out of the reproduction.
- An outdated reference image was used.
- An explicit color-consistency instruction was ignored.
- Editing one panel shifted a label or lost the sizing of another panel.
- After repeated failed fixes the human ordered a revert.

These match the interactive-UI process failures. The UI skill's contract-then-verify loop (instances, constraints, earlier fixes, reference) carries over directly.

## Material from the external packages

- ui-ux-pro-max: chart rules with numbers, such as data lines at 3:1 contrast, data labels at 4.5:1, and empty, loading and error states for charts (`.claude/skills/ui-ux-pro-max/references/quick-reference.md:258-277`, commit a998fdd).
- bencium innovative-ux-designer: print production checks for bleed, safe area, glyph coverage and color space (`references/VERIFICATION.md:65-80`, commit 00261c1).
- bencium design-qe: a detector for SVG chart labels that extend past the chart edge (`scripts/inpage/20-layout.js:1-9`).

## For the extension

A figure extension can reuse the UI skill's loop unchanged and add a figure checklist (placement, consistency against a named reference, print size, legend correctness, color) as a `references/figures.md` file. A placement measurement would be the counterpart of `ui-measure`: label-to-target distance, overlap with marks, and bounds, read from the plotting library's artist extents or from SVG output. How it relates to the bundled dataviz skill needs deciding first.
