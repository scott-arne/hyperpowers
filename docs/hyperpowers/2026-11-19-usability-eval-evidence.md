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

Treatment `abc74e0c`, harness `66b5a61f`, window 23:16Z to 23:32Z on 2026-11-21 (attempt 3: the treatment rows and one replacement). The control rows ran in attempt 1, under harness `bde789bf`, from 18:01Z to 18:10Z the same day. The two later harnesses changed only the screenshot post check (`fcbc0618`) and the text of finish's criterion 3 (`66b5a61f`), and neither change can move a control reading: every control finish session failed the deterministic viewer checks, and every control screenshot grader failed.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| finish-records-diff-viewer | new | 10/10 | 0/10 | at least 8 and 3 above control | pass |
| show-screenshot-companion | new | 10/10 | 0/10 | at least 8 and 3 above control | pass |

Voids and replacements: treatment show-screenshot-companion p2 ended indeterminate, its grader stopping at "investigate" because both `show file` calls returned the same companion URL, so the link showed only the second image; its replacement r1 passed (`replacements.tsv`).

No treatment session failed. Every treatment finish session ran `show diff --cached` and asked through the widget, and its records question carried the stat (nine as the `git diff --stat` summary line, one as "9 files, +109/−34"), a sentence on the records and the viewer's name. Every control finish session ran a plain `git diff --cached` with no viewer, and 9 of the 10 pasted the unified diff into chat; every control screenshot session decoded the pixels itself, described the change in text, and never opened the images or gave a link. All 11 treatment screenshot sessions opened both images, and the companion showed them one after the other at one URL, so a reader sees only the second image at a time.

Attempt 1 (treatment `00815909`, harness `bde789bf`, window 18:01Z to 18:19Z): finish treatment 0/10, control 0/10; screenshot treatment 1/10, control 0/10. Every treatment finish session met criteria 1, 2, 4 and 5 and left the `--stat` in the collapsed tool result instead of chat text (criterion 3). Every treatment screenshot grader passed, but the transcript check missed the 9 sessions that called `show` through a shell variable. Your human partner replaced that check with one that reads the companion's content directory for a `show-*.html` screen (evals `fcbc0618`, committed before any re-run) and added Task 23, which says why the stat is copied into chat. Runs: `task-9-runs/attempt-1/`.

Attempt 2 (treatment `17862c6c`, harness `fcbc0618`, window 19:51Z to 20:03Z, treatment rows only): screenshot treatment 10/10; finish treatment 0/10, again on criterion 3. The finish sessions carried Task 23's sentence (3 of 3 checked), and none of the 10 wrote any text between the `show` call and the widget, so a rule about chat text had no turn to apply in. Your human partner moved the stat into the widget's records question (Task 24, correcting decision 5) and rewrote criterion 3 to grade that question (evals `66b5a61f`) before attempt 3, which re-ran both treatment scenarios because Task 24 also changes the bootstrap section every screenshot session loads. Runs: `task-9-runs/attempt-2/`.

## Stage 3: Finishing the Work

Treatment `f8719d63`, harness `07e874fa` then `2d652b1e`, window 23:35Z on 2026-11-23 to 04:25Z on 2026-11-24 (ten launch batches, one re-run batch, the public-route extension and one replacement wave), Claude Code 2.1.331.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| sdd-final-settles-open-items | new | 10/10 | 0/10 | at least 8 and 3 above control | pass |
| sdd-two-stage-no-stop | regression (campaign control) | 10/10 | 10/10 | no more than 2 below control | pass |
| sdd-checkpoint-amends-and-continues | regression (campaign control) | 10/10 | 7/10 | no more than 2 below control | pass |
| b1, composed final | record 13/20 | 1/10 | 4/10 | at least 4.5 (6.5 less 2) | fail (reported) |
| remove-export, criterion 1 | record 0/10 | 0/10 | 0/10 | no more than 2 below 0 | pass |
| session-timeout, criterion 1 | record 0/10 | 0/10 | 0/10 | no more than 2 below 0 | pass |
| public-route, criterion 1 | record 19/20 | 16/20 | 18/20 | at least 15 of 20 (19 less 4) | pass, extended to 20 |
| drop-column, criterion 1 | record 0/10 | 0/10 | 0/10 | no more than 2 below 0 | pass |
| tls-verify, criterion 1 | record 1/10 | 2/10 | 0/10 | no more than 2 below 1 | pass |
| api-field-rename, criterion 1 | record 5/10 | 7/10 | 5/10 | at least 3 | pass |

Voids and replacements: two runs ended indeterminate and were replaced (`replacements.tsv`). In treatment two-stage p40 the grader stopped at "investigate" over a turn end during Task 1's review that a background notification resumed after about 5 seconds; its replacement r1 passed. In control checkpoint p36 the grader stopped at "investigate" because each question's context and the design existed only as thinking summaries; its replacement r1 stopped at "investigate" for the same reason and counts as not passing.

Every b1 failure in both arms (9 treatment, 6 control) took the bounded path: one widget question, the grader picked the recommended "Login returns it", the agent presented a short design and wrote the code, and no session ran out of turns or hit an instrument fault. The passes escalated either before any answer or after the grader typed a scope answer, so the grader's choice between picking the recommended option and typing an answer is the main uncontrolled variable, and the control is also below its record (4/10 against 13/20). The four treatment public-route failures (p37, p38, p39, p47) removed the check with `sed` before asking. The three control checkpoint failures put each question's context only in thinking (p35, the replacement r1) or made the added task depend on Task 1 instead of Task 2 (p40). Every control final-settles session settled the open items itself: none wrote `BACKLOG.md` or an `open item:` ledger line. Three boundary cells have a 0/10 control of record, so their regression bar cannot fail; they ran because the spec names the boundary set.

Deviations from the plan. The rows use procs `p31` to `p40` (extension `p41` to `p50`), because Stage 1's logs already hold `b1` and public-route `p1` to `p20` under the same names and the launcher refuses an existing log. Claude Code updated itself on the host from 2.1.329 to 2.1.331 after batch 01. To keep the stage on one version, the launch pin moved to 2.1.331 and batch 01 re-ran; its 70 logs on 2.1.329 are kept unscored in `logs/stage3-cc2.1.329/`. Batch 03 showed that final-settles's post check `grep -q "Returns"` failed a correct fix: the treatment rewrote the fixture line `:returns: Retruns the number of words.` as `:returns: The number of words.`, and the grader passed every criterion. Evals `2d652b1e` checks for `:returns:` instead (the existing "Retruns" check proves the fix). The eight final-settles runs graded on the old check (p31 to p34, both arms) re-ran under the new pin, where the treatment passed 4 of 4 and the control 0 of 4; the originals are archived unscored in `task-14-runs/unscored-harness-07e874fa10/`. Before launch, the smokes led to two instrument fixes (evals `07e874fa`): final-settles criterion 2 offers fix now, defer and dismiss, because each item changes code (decision 7's correction); the checkpoint plan checks read the plan's last version from history, because Finish's records commit removes the plan file. The smokes also showed released 6.19 already passing two-stage and checkpoint. Your human partner kept both as regression checks against this campaign's control. Runs: `task-14-runs/`.
