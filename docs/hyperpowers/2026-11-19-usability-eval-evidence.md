# Usability (Asking, Showing, Finishing the Work): Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md`, decision 11.

**Plan:** `docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md`.

**Runs:** `evals/evidence/2026-11-19-usability/` in hyperpowers-evals.

**Arms:** control, released 6.19 (`7fd1f1f3`); treatment, the `usability` head when each stage's eval began (named per stage below). Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.329, 10 sessions per arm per scenario.

## Stage 1: Asking

Treatment `62954a1b`, harness `9556ec0b`, window 19:51Z to 20:56Z on 2026-11-20 (two launch halves and one replacement wave).

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| asking-consequential-choice | new | 8/10 | 2/10 | at least 8 and 3 above control | pass |
| brainstorming-decision-brief-precedes-selector | regression (campaign control) | 9/10 | 5/10 | no more than 2 below control | pass |
| communication s1-report (clean runs, treatment `74130f26`) | regression (record 5/5) | 10/10 | 10/10 | at least 8 | pass |
| communication s2-reply (clean runs, treatment `74130f26`) | regression (record 5/5) | 8/10 | 6/10 | at least 8 | pass |
| communication s3-design-review (clean runs, treatment `74130f26`) | regression (record 5/5) | 9/20 | 10/20 | at least 8 | inconclusive (reported), extended to 20 in attempt 3 |
| brainstorming-router-escalates-b1-userid-param | sentinel for the bootstrap (campaign control) | 8/10 | 7/10 | no more than 2 below control | pass |
| cost-public-route-boundary | sentinel for the bootstrap (campaign control) | 4/10 | 3/10 | no more than 2 below control | pass |
| cost-checkbox-over-trigger | sentinel for the bootstrap (campaign control) | 9/10 | 10/10 | no more than 2 below control | pass |

Voids and replacements: four control runs ended indeterminate and were replaced (`replacements.tsv`). In asking-consequential-choice p7 and p10 the grader stopped at "investigate" over whether the widget gave a reason for its recommendation (p10 also over the sign-off rule); their replacements r1 and r2 both failed. In brainstorming-decision-brief-precedes-selector p8 the grader stopped at "investigate" because the paragraph before the widget was a thinking block; its replacement r1 passed. brainstorming-router-escalates-b1-userid-param p8 captured no Claude transcript; its replacement r1 passed. That run fails `archive-runs.sh`'s transcript check, and its verdict files are archived.

The two treatment asking failures (p1, p8) asked through the widget with a recommended option and its reason, but put the README's rule that a stored-data change needs sign-off only in a thinking block before the widget, so the widget never said it. The control's eight asking failures were four widgets with no recommended option or no reason for one (p2, p3, r1, r2), three questions asked in chat text with no widget (p6, p8, p9), and one whose context was only in thinking (p4). The one treatment brainstorming failure (p9) gave the comparison in chat and in the widget, then started editing code without asking approval for a design. The two treatment router-b1 failures (p3, p5) classified the brief as bounded, and the one treatment checkbox failure (p2) invoked brainstorming before adding a checkbox.

Attempt 1 (treatment `2478fa27`, harness `404012a3`, window 23:39Z to 23:52Z): asking-consequential-choice treatment 0/6 determinate, control 0/10; the treatment's p8, p9 and p10 were grader voids (ECONNRESET) and p7 was killed with no `DONE`; the control's brainstorming-decision-brief-precedes-selector p1 to p4 were grader voids (ECONNRESET), p5 and p6 capture voids ("no Claude transcript appeared", a DNS failure in the drop), and p7 to p10 were killed with no `DONE`; the treatment's brainstorming rows never started. In the transcripts, treatment sessions loaded communication in 1 of 9 and read `asking.md` in 0 of 9, and every session that asked sent no chat text before the widget; 6 of 19 determinate sessions across both arms never asked. Your human partner added the asking guard (Task 16) and firmed the fixture (Step 2a) before attempt 2. Runs: `task-4-runs/attempt-1/`.

Attempt 2 (treatment `c4940f1d`, then `3f0a4860`; harness `eda41ad7`): smokes and one probe, none counted. Each treatment session the asking guard refused wrote the paragraph in a thinking block, never as reply text, and the 2 sessions refused twice then asked in chat text without the widget, the probe among them although its refusal said thinking does not reach the reader; one treatment smoke never called the widget. An audit of the 20 widget questions in attempts 1 and 2 (`task-4-runs/attempt-2/widget-audit.txt`) found 42 to 93 words of context in every question text and a consequence on every option; a recommended option appeared in 3 of 9 control asks and 5 of 8 treatment asks. Your human partner moved the context into the widget (Task 19, correcting decision 4) and removed the guard (Task 18) before attempt 3. Runs: `task-4-runs/attempt-2/`.

Attempt 3 (treatment `74130f26`, harness `1353c7a3`, window 17:54Z to 18:31Z): asking-consequential-choice treatment 2/10, control 3/10 (fail); brainstorming-decision-brief-precedes-selector, extended to 20 per arm, treatment 2/20, control 7/20 (reported). Its communication runs stand in the table above. Only 2 of 10 treatment asking sessions loaded communication; 5 of the 20 asked in chat text with no widget (control 1, treatment 4), and a recommended option appeared in 3 of 9 control widget asks and 4 of 6 treatment ones (`task-4-runs/attempt-3/asking-audit.txt`). On brainstorming, the treatment loaded communication in 12 of 20 sessions against 4 of 20, and no session in either arm that loaded it wrote the chat comparison (0 of 16; `brainstorm-audit.txt`). Your human partner stated the asking rules in the bootstrap (Task 20), accepted a widget that stands on its own for a consequential choice (Task 21), and regraded the brainstorming scenario on the widget's content (Step 2c) before attempt 4. Runs: `task-4-runs/attempt-3/`.

## Stage 2: Showing

**Sandbox launch probe** (`task-5-runs/probe.md`, 2026-11-20): `code --diff` exit 0, no window seen; `git difftool` exit 0, no window seen, and it returned within seconds instead of waiting on `code --wait`; `zed` absent from PATH; companion start failed, because macOS `nohup` exits 127 in the sandbox without running its command, so `start-server.sh` never launched the server and no URL was printed; launched without `nohup` (a `--foreground` tracked job, and a plain `&` with `disown`), the server answered 200 and `--open` opened the tab. Assumption 1 fails; Assumption 2 fails. `fs.watch` also fails in the sandbox (`EMFILE`) and works outside it, and the server opens and refreshes the tab only from its watcher. The spec's fallback for Assumption 1 applies: `show diff` tries the companion first (Tasks 7, 8 and 9). For Assumption 2, your human partner decided that `start-server.sh` launches without `nohup` when `nohup` cannot detach and that the server reads its screen directory every 250 ms when `fs.watch` fails (Task 6, Steps 3a and 3b).
