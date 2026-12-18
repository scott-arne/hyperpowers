# UI Checklist

Read this while writing the UI contract, not at the end. Each group the change touches becomes contract items, one per check that applies; each group it does not touch gets one line in the contract saying why.

Every check names how it is verified, and only these four count:

- **Capture:** a screenshot or terminal capture of the UI in the stated state and size, looked at.
- **Measurement:** a `scripts/ui-measure` finding (web only), or a value read from the running UI.
- **Operate:** use the control and observe the resulting state: the selection reaches program state, the filter changes the rows.
- **Compare:** set an exported, printed or saved artifact beside the screen it came from.

The groups run functional before cosmetic: a control that does nothing matters more than one that is 2 px low.

## Wiring

Activate every control the change touches.

- Navigation reaches the intended target. Operate, then capture where it landed.
- Edit views show the saved values. Operate: save, reopen, capture.
- Filters, search and pagination apply, and reset when they should. Operate: apply, change, clear, and check the rows each time.
- Selection reaches program state. Operate: select, then read the state the program acts on (the next view, the request sent, the saved record).
- A feature that is not built has no control. Capture.

## Alignment

- Controls sharing a row share height and vertical center. Measurement (`alignment`), or capture.
- Edges that should line up in a row or column do, within 1 px. Measurement (`alignment`).
- Icons, avatars and images meant to be centered in their containers are. Measurement, or capture.
- Labels sit next to what they label. Capture at every size.

## Clipping and overflow

- Menus, dropdowns, popovers and tooltips open fully inside the window at every edge, never cut by an ancestor's overflow. Open each one, then measurement (`clipping`) and capture.
- Dialogs and their buttons are fully visible at the smallest supported size. Capture at that size.
- Nothing spills out of its container, and nothing scrolls sideways unintentionally. Measurement (`clipping`, `page-overflow`), or capture.

## Truncation and wrapping

- Nothing truncates while space remains. Measurement (`truncation`), or capture.
- Headings, action labels, error text and distinguishing names are never cut. Capture at the narrowest size.
- Short, typical, very long and empty content are all tried. Stage each, then capture.
- Text wraps before it truncates, and truncated text has a way to see the full value. Capture, and operate the way to see it (tooltip, expand).

## States

- Default, hover, focus, pressed, selected, disabled and read-only are each visibly distinct, with interactive states more prominent than rest. Stage each, then capture.
- Every theme is checked. Capture each state in each theme.
- Disabled text stays legible, and selection stays visible over custom colors and in every view. Measurement (`contrast`) for the text; capture for the selection highlight.
- Tooltips and overlays do not block the control beneath them. Operate the control with the overlay showing.

## Color and contrast

- Text reaches 4.5:1. Large text, meaningful icons and control boundaries reach 3:1. Measurement (`contrast`) for text, normal and large; anything it marks `needs-review` is settled on the capture. `contrast` measures text only, so check meaningful icons and control boundaries on the capture against the color beside them, or report them NOT checked.
- Color never carries meaning alone, and a color never contradicts its meaning elsewhere in the app. Capture, compared with the app's other uses of that color.
- Themes and accents come from tokens. After a theme or accent change, search the code for the old values, and put the search and its result in the report.
- Light and dark are checked separately, and a chosen theme does not revert. Capture both; operate: choose a theme, reload, navigate, capture again.

## Consistency

- Paired views (Add and Edit, create and update) share one implementation and look the same. Capture both in the same state.
- A page matches its siblings and its reference, and dialogs and menus take the app's styles. Capture beside the reference.
- Export, print and save produce what the screen shows. Compare.

## Sizing and responsive behavior

- Check at narrow, intermediate and wide sizes. Capture at each.
- Layout reflows before text truncates, and a fix for one size leaves the others as they were. Capture every size after every change.
- Embedded widgets report their size to their host. Capture in the host: no inner scrollbar, no cut-off, no empty band.
- Images keep their aspect ratio. Measurement, or capture.

## Feedback states

- An operation longer than about a second shows progress, determinate when the total is known. Operate, and capture during the operation.
- No status outlives the work it describes, and nothing spins forever. Operate, and capture after the work ends and after it fails.
- Empty states tell no data, no results and failure apart. Stage each, then capture.
- Errors persist until fixed and name the next step, and entered input survives an error. Operate: submit bad input, capture, correct it.

## Text content

- No internal value reaches the screen: `[object Object]`, object reprs, hashes, raw ids, icon-font ligature names, `undefined`, `NaN`, `null`, or a stray `0` from a conditional. Measurement (`leaked-values`), and capture for what it does not cover.
- Labels name the action, and a placeholder is never the only label. Capture.
- Terms are used consistently. Capture, compared across the instances.

## Keyboard minimum

- Focus is visible. Operate: Tab through, capture with focus on each control the change touches.
- Dialogs take focus and return it on close. Operate: open, check focus, close, check focus.
- Targets are at least 24 by 24 CSS px, or the platform's equivalent. Measurement, or capture.

Spacing, type and borders match the surrounding scale and the reference. Capture beside the reference.
