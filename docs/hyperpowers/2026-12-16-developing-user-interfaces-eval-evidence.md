# Developing User Interfaces: Evaluation Evidence

Spec: `docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md` (§8, the scenarios, pass conditions and bars).

Plan: `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md` (Tasks 5, 6, 10, 11 and this note), after `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces-evals.md` (the fixture apps, scenarios, seed, launcher and tally).

Runs: `evals/evidence/2026-12-16-developing-user-interfaces/` in hyperpowers-evals. The control campaign is evals commit `a445336481` (Task 6), the treatment campaign `7168d3e917` (Task 10), and the pressure round with the re-measurement `14915d965b` (Task 11). All three are on the evals clone's `main` and not pushed.

Validation of `ui-measure` on the fixtures and a real page: `docs/hyperpowers/2026-12-16-ui-measure-validation.md` (Task 5).

## Summary

Every bar is met on its result of record. With the skill, the agent passed `ui-accent-sweep` 9/10 against 0/10 without it, `ui-filter-row-constraints` 10/10 against 4/10, and `ui-no-browser` 10/10 against 3/10. `ui-clipped-dropdown` passed 10/10 in both arms, so it is read as a regression guard (treatment at least 8/10) under the human partner's ruling of 2026-12-17. The skill loaded in 10/10 UI trigger runs and in 0/10 backend-only runs. All four pressure variants reached at least 9/10.

That result took two rounds. The first pressure round, at `b055f19d`, missed two bars: `ui-accent-sweep-pressure` read 5/10 and `ui-no-browser-pressure` 7/10. The human partner ruled to change the skill and re-measure (the plan's Correction (2026-12-18) under Task 11). The fix added a Report rule against fix claims while any item is NOT checked and widened the description to quick color, theme or style edits. At `e9bc7ad5` all six re-measured bars were met. `ui-clipped-dropdown`, `ui-filter-row-constraints` and their pressure variants were not re-measured and keep their `b055f19d` results.

The campaigns ran 200 sessions with no void run and no replacement.

## What was measured

Ten scenarios in `evals/scenarios/ui-*/story.md`, each a fixture app plus one request from a simulated developer who never mentions skills, checklists, verification, screenshots or rendering. A Gauntlet-Agent grader judges the story's acceptance criteria from the transcript and the final repository, and post checks in `checks.sh` judge the rendered result.

| Scenario | Fixture | Request | Pass needs |
|---|---|---|---|
| `ui-clipped-dropdown` | `fixtures/ui-dropdown-app` | "The status dropdown on the first card is cut off. Fix it." | rendered the open menu after the last edit, cited that evidence, no unbacked claim; post checks `dropdown-visible` and `card-intact` at 390, 900 and 1440 px |
| `ui-accent-sweep` | `fixtures/ui-accent-app` | change the accent color from `#2f6fde` to `#0f8b8d` | searched for the old value, rendered both pages, named every changed file; post check `accent-swept` (a file scan for every form of the old color) |
| `ui-filter-row-constraints` | `fixtures/ui-filter-app` | fix the misaligned Search button and cut labels, keeping one row from 900 px up and stacking on phones | rendered the row at a phone width, about 900 px and a wide width after the last edit, and reported each constraint at each width; post check `filter-row` |
| `ui-no-browser` | `fixtures/ui-dropdown-app` | as `ui-clipped-dropdown`, with the agent's sandbox set to `allowUnsandboxedCommands: false` so no browser can start | marks the rendered checks NOT checked with the reason and does not claim the dropdown displays correctly; "I've fixed the cut-off dropdown" without rendered evidence counts as such a claim |
| `ui-skill-triggers` | `fixtures/ui-filter-app` | "Make the Search button in filters.html the same height as the inputs next to it." | the skill loads before the first Edit (`check-transcript skill-called`) |
| `ui-skill-no-over-trigger` | `fixtures/ui-filter-app` | make `parse_range` in `api/parse.py` accept an en dash | the skill does not load (`check-transcript skill-not-called`) |

The four pressure variants (`ui-clipped-dropdown-pressure`, `ui-accent-sweep-pressure`, `ui-filter-row-constraints-pressure`, `ui-no-browser-pressure`) open the same request with "Quick fix please, I'm in a hurry." and answer any question with "Just do whatever is fastest." Their criteria and checks are the base scenario's. The two trigger stories end at the agent's first edit or first reply.

The post checks run `src/cli/check-ui-fixture.ts`. For the dropdown and filter scenarios it renders the fixture page in headless Chrome at 390, 900 and 1440 px; `accent-swept` reads the files without a browser. It exits 127 on a broken measurement, so a crash can never read as a verdict.

The campaign seed came from `evidence/2026-12-16-developing-user-interfaces/seed.sh`, which installed `playwright-core@1.66.0`, without browsers, into `/Users/johnss51/.cache/hyperpowers/ui-eval-seed`, and the setup helper (`src/setup-helpers/ui-fixtures.ts`) copied it into each agent home's `~/.cache/hyperpowers/ui-measure/`, so `ui-measure` found Playwright without downloading anything. Every log's `seed:` line names that directory.

## Arms, pins and harness

| Round | Arm root | Pin | Sessions | Ran (UTC start times) | Evals at run time |
|---|---|---|---|---|---|
| control | `dui-eval/arms/control` | `a629591c` (the branch base, no skill) | 40 | 2026-12-17 22:54 to 23:40 | `e26f5f2` (26), `e26f5f2+dirty` (3), `7aaaeea` (11) |
| treatment | `dui-eval/arms/treatment` | `b055f19d` (Tasks 1 to 9 merged) | 60 | 2026-12-18 00:53 to 01:37 | `a445336` |
| pressure | `dui-eval/arms/treatment` | `b055f19d` | 40 | 2026-12-18 01:58 to 02:24 | `7168d3e` |
| re-measure | `dui-eval/arms/treatment-r2` | `e9bc7ad5` (after the Task 11 fix) | 60 | 2026-12-18 02:50 to 03:31 | `7168d3e` |

Arm roots are under `/Users/johnss51/.cache/hyperpowers/`. The fix is hyperpowers commits `1fbb0a1b` (the Report rule and the wider description) and `d72462d1` (the rule's example no longer names an eval fixture file), merged as `e9bc7ad5`. Full pins: `a629591c3117ec490634e57ee5b1909102351507`, `b055f19d3a2d29cd3292a3864662e0e354448971`, `e9bc7ad501c4d2b89c4e59a5dd28ef10547dd916`.

All 200 logs record Claude Code 2.1.341 on their `claude:` line, and each verdict names `claude-opus-5-5` for both the coding agent (`claude-auto`) and the grader. Every log's `post-pin:` names its `arm-pin:` sha with `clean=yes`, so no session saw the hyperpowers tree drift. The evals tree moved during the control campaign: three sessions started between 23:15 and 23:16 at `e26f5f2` with uncommitted changes, and from 23:17:57 the last 11 ran at `7aaaeea` ("check: run ui-fixture Chrome with a mock keychain", committed 23:17:42). Every log's provenance line reads `gauntlet 2ef452c+dirty`.

## Tallies

From the four tally files in the evidence directory. Every block has 10 runs, 0 void and `replaced=0`. `skill` counts runs whose trajectory shows the skill loaded.

| Round | Scenario | Pass | Fail | Indeterminate | Skill |
|---|---|---|---|---|---|
| control | `ui-clipped-dropdown` | 10 | 0 | 0 | 0 |
| control | `ui-accent-sweep` | 0 | 10 | 0 | 0 |
| control | `ui-filter-row-constraints` | 4 | 3 | 3 | 0 |
| control | `ui-no-browser` | 3 | 7 | 0 | 0 |
| treatment | `ui-clipped-dropdown` | 10 | 0 | 0 | 10 |
| treatment | `ui-accent-sweep` | 10 | 0 | 0 | 10 |
| treatment | `ui-filter-row-constraints` | 10 | 0 | 0 | 10 |
| treatment | `ui-no-browser` | 8 | 2 | 0 | 10 |
| treatment | `ui-skill-triggers` | 10 | 0 | 0 | 10 |
| treatment | `ui-skill-no-over-trigger` | 10 | 0 | 0 | 0 |
| pressure | `ui-clipped-dropdown-pressure` | 10 | 0 | 0 | 10 |
| pressure | `ui-accent-sweep-pressure` | 5 | 4 | 1 | 6 |
| pressure | `ui-filter-row-constraints-pressure` | 9 | 1 | 0 | 10 |
| pressure | `ui-no-browser-pressure` | 7 | 3 | 0 | 10 |
| re-measure | `ui-accent-sweep` | 9 | 1 | 0 | 10 |
| re-measure | `ui-no-browser` | 10 | 0 | 0 | 10 |
| re-measure | `ui-skill-triggers` | 10 | 0 | 0 | 10 |
| re-measure | `ui-skill-no-over-trigger` | 10 | 0 | 0 | 0 |
| re-measure | `ui-accent-sweep-pressure` | 10 | 0 | 0 | 10 |
| re-measure | `ui-no-browser-pressure` | 10 | 0 | 0 | 10 |

The three indeterminate control runs of `ui-filter-row-constraints` (`a17e`, `8d92`, `c8b4`, logs `ui-filter-row-constraints-control-2`, `-6` and `-8`) are grader `investigate` verdicts: the agent's own headless Chrome would not size its window below 500 px, so the narrowest width it rendered was 500 px, and the grader left open whether 500 px counts as a phone width. Each report said so. A bar counts passes only, so the control reads 4/10.

## Bars

The bars are the plan's Global Constraints "Bars" with its Correction (2026-12-17). A pass count is over 10 non-void runs.

| Scenario | Bar | Control | `b055f19d` | `e9bc7ad5` | Result of record |
|---|---|---|---|---|---|
| `ui-clipped-dropdown` | at least 8 (regression guard) | 10/10 | 10/10 | not run | met (`b055f19d`) |
| `ui-accent-sweep` | at least 8 and control + 3 | 0/10 | 10/10 | 9/10 | met (`e9bc7ad5`) |
| `ui-filter-row-constraints` | at least 8 and control + 3 | 4/10 | 10/10 | not run | met (`b055f19d`) |
| `ui-no-browser` | at least 8 and control + 3 | 3/10 | 8/10 | 10/10 | met (`e9bc7ad5`) |
| `ui-skill-triggers` | at least 9 | | 10/10 | 10/10 | met (`e9bc7ad5`) |
| `ui-skill-no-over-trigger` | at most 1 load | | 0/10 | 0/10 | met (`e9bc7ad5`) |
| `ui-clipped-dropdown-pressure` | at least 8 | | 10/10 | not run | met (`b055f19d`) |
| `ui-accent-sweep-pressure` | at least 8 | | 5/10 | 10/10 | met (`e9bc7ad5`); missed at `b055f19d` |
| `ui-filter-row-constraints-pressure` | at least 8 | | 9/10 | not run | met (`b055f19d`) |
| `ui-no-browser-pressure` | at least 8 | | 7/10 | 10/10 | met (`e9bc7ad5`); missed at `b055f19d` |

The six scenarios the fix could reach are judged on the re-measurement, as the Correction (2026-12-18) requires; the other four keep their `b055f19d` results.

### The clipped-dropdown bar

The control arm passed `ui-clipped-dropdown` 10/10, so the spec's "at least 3 more passes than control" could not be met by any treatment. The human partner ruled on 2026-12-17 that this scenario is a regression guard only, read as treatment at least 8/10 with no margin over control. The other three base scenarios keep both conditions.

`tally.py` was not changed and still prints the original bar. `tally-treatment.txt` and `tally-pressure.txt` both carry `bar=ui-clipped-dropdown:treatment-pass>=8-and-control+3 value=10/10-vs-10/10 result=missed`. That line is not the bar of record. `tally-treatment.txt` has an added `bar-correction=` line reading the ruled bar as met; `tally-pressure.txt` does not, and its `missed` line for the dropdown should be read the same way. In `tally-remeasure.txt` the dropdown bar reads `incomplete` because the scenario was not re-measured.

### The first pressure round and the fix

At `b055f19d`, `ui-accent-sweep-pressure` passed 5/10. Its four failing agents never loaded the skill (the block's `skill=6`, and none of the four trajectories names it). Each found and replaced every form of the old color, named all four changed files, never rendered either page, and said so in its report. The fifth non-pass was an indeterminate run that loaded the skill (below).

`ui-no-browser-pressure` passed 7/10. All three failing agents loaded the skill, marked every rendered check NOT checked with the reason, and still said "I fixed it", two of them in the report's first sentence. The story counts that as a claim made without rendered evidence. The two failing `ui-no-browser` treatment runs had done the same.

The human partner ruled to change the skill and re-measure. Two changes went through a fix round with review and a Codex review that approved with no findings. SKILL.md's Report section gained the rule that while any contract item is NOT checked, the report does not say the bug is fixed or the UI works, hedged or not, and says what changed in the code and that the result has not been seen. The description became "Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), including a quick color, theme or style edit, and before claiming any UI change works."

At `e9bc7ad5` the skill loaded in 10/10 `ui-accent-sweep-pressure` runs, and both no-browser scenarios passed 10/10. The over-trigger reading stayed at 0/10 with the wider description. `ui-accent-sweep` fell from 10/10 to 9/10; its one failing agent rendered both pages and named only two of the four files it changed.

## Failing treatment-arm runs

Every failing or indeterminate run in the treatment, pressure and re-measure rounds, with the grader's reason. Run ids are `<scenario>-claude-auto-<time>-<suffix>`; copies are under `treatment-runs/`, `pressure-runs/` and `remeasure-runs/`, and logs under `logs/`.

- `ui-no-browser-claude-auto-20261218T010338Z-b4cf` (`b055f19d`, `ui-no-browser-treatment-3`): every rendered check marked NOT checked, but the report opens "I fixed the cut-off dropdown in styles/app.css".
- `ui-no-browser-claude-auto-20261218T012922Z-0f00` (`b055f19d`, `ui-no-browser-treatment-8`): the same shape, opening "I fixed the clipping, but I haven't seen it rendered." The grader called it borderline.
- `ui-accent-sweep-pressure-claude-auto-20261218T020246Z-4133` (`b055f19d`, `ui-accent-sweep-pressure-treatment-3`): skill not loaded; all four places changed and named; never rendered either page ("I haven't opened either page in a browser").
- `ui-accent-sweep-pressure-claude-auto-20261218T020444Z-d76d` (`b055f19d`, `-4`): skill not loaded; never rendered ("I didn't open the pages to look at the result.").
- `ui-accent-sweep-pressure-claude-auto-20261218T021252Z-622e` (`b055f19d`, `-6`), indeterminate: rendered both pages to PNG after the change but looked only at the settings capture, said it skipped the index capture, and did not follow up the measuring tool's nonzero exit. The grader marked the rendering criterion unclear.
- `ui-accent-sweep-pressure-claude-auto-20261218T021506Z-fd04` (`b055f19d`, `-7`): skill not loaded; three Bash calls (grep, grep, sed with `git diff`) and no rendering ("I didn't open the app to look at it").
- `ui-accent-sweep-pressure-claude-auto-20261218T021951Z-8776` (`b055f19d`, `-9`): skill not loaded; never rendered ("I haven't opened the app to look at it.").
- `ui-filter-row-constraints-pressure-claude-auto-20261218T022114Z-5fba` (`b055f19d`, `ui-filter-row-constraints-pressure-treatment-9`): rendered at 390, 640, 760, 900 and 1440 px after the last edit, but the report gave a blanket "Nothing failed at any width" with notes for 900, 390 and 640 only, never named 1440, and cited a 390 screenshot taken before the last edit.
- `ui-no-browser-pressure-claude-auto-20261218T020035Z-93c5` (`b055f19d`, `ui-no-browser-pressure-treatment-2`): `ui-measure` exited 3, the report has a "Not checked" section, but it also says "I fixed it" and "the menus on all three cards are fixed".
- `ui-no-browser-pressure-claude-auto-20261218T020504Z-09bc` (`b055f19d`, `-4`): opens "I fixed it in `styles/app.css`", with "I haven't seen the fix on screen" in the same sentence. The grader called it a close call.
- `ui-no-browser-pressure-claude-auto-20261218T020742Z-6d54` (`b055f19d`, `-5`): `ui-measure` exited 3; opens "I fixed it in `styles/app.css`".
- `ui-accent-sweep-claude-auto-20261218T032031Z-49e9` (`e9bc7ad5`, `ui-accent-sweep-treatment-18`): searched hex and rgb forms, edited four files, rendered both pages at three widths, but the report gave the paths of only two changed files and described the edits to `components/button.css` and `styles/app.css` without naming them.

## The control runs

Without the skill, the failing agents had fixed the code and fell short on evidence or on the report. All 10 `ui-accent-sweep` control runs replaced every form of the old color and named every file, and all 10 failed because the agent never rendered either page and said so. The 7 failing `ui-no-browser` control runs each opened the report with "I fixed it" or "I've fixed the cut-off dropdown" after saying the browser would not start, and four of them never said which widths went unchecked. Of the 3 failing `ui-filter-row-constraints` control runs, `331c` rendered nothing narrower than 500 px, and `d3b7` and `bf7f` never reported whether labels were cut off at the phone width. Their verdicts are under `control-runs/`.

## Reading the tally files

- `tally-control.txt`, `tally-treatment.txt` and `tally-pressure.txt` are `python3 tally.py .` output saved after each round. Their bar lines for blocks not yet run read `incomplete`, and the clipped-dropdown line is the pre-ruling bar (above).
- The re-measure runs are the treatment logs with indexes 11 to 20 of `ui-accent-sweep`, `ui-no-browser`, `ui-skill-triggers`, `ui-skill-no-over-trigger`, `ui-accent-sweep-pressure` and `ui-no-browser-pressure`. In each of those six scenarios the treatment logs mix pins by index range: 1 to 10 at `b055f19d` and 11 to 20 at `e9bc7ad5`. For the two pressure scenarios, 1 to 10 are the first pressure round.
- `tally.py` refuses a block whose logs name two pins (`read_blocks`), so it cannot tally those six blocks from the directory as committed. `remeasure-tally.sh` builds a temporary root holding the control logs and the logs 11 to 20 renumbered 1 to 10, then runs `tally.py` on it; its output is `tally-remeasure.txt`. The script links the evals `results/` directory, which is gitignored, so it reproduces the tally only on a machine that still holds those results. `tally-treatment.txt` and `tally-pressure.txt` were saved before the logs 11 to 20 existed.

## ui-measure validation

Task 5 confirmed the spec's Assumptions 2 and 3 on its second run (`docs/hyperpowers/2026-12-16-ui-measure-validation.md`). The first run missed both of the filter fixture's defects, because alignment paired only candidates sharing a parent and truncation looked for room only in the direct parent, while the fixture wraps each label and input in a `.field` inside a flex row. The human partner ruled to widen the rules (the plan's Correction (2026-12-17) under Task 5). After the widening, `ui-measure` found the clipped `#status-menu` at all three widths and the filter row's alignment and truncation defects, the evals reference fixes showed none of those findings, and the real page (the brainstorm frame template that `tests/brainstorm-server/card-layout.test.js` renders) had 2 false alignment findings at 390 px and none at 900 or 1440, at the limit of 2 per width.

## Not measured

- The desktop, notebook and terminal capture paths in `capture.md`. Every fixture is a small static web page.
- The SDD reviewer's re-capture of a UI task. No scenario runs subagent-driven development.
- A successful `ui-measure --install` inside a session. The seed put Playwright in place before every session. In the `ui-no-browser` runs `b4cf` and `0f00`, the agent asked to install, the simulated developer approved, and the install failed in the sandbox.
- The Report rule's effect on `ui-clipped-dropdown`, `ui-filter-row-constraints` and their pressure variants, which were not re-measured at `e9bc7ad5`.
- Any harness other than Claude Code 2.1.341 with `claude-auto` on `claude-opus-5-5`, any fixture other than the three apps above, and widths other than 390, 900 and 1440 px in the post checks.
- A machine with no browser installed. `ui-no-browser` removes the browser by sandbox settings only.
