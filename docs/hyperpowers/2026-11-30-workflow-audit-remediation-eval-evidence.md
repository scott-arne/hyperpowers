# Workflow Audit Remediation: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`: for Plan B, Parts 4 and 5, decisions 4, 8 and 11; for Plan C, Parts 6 and 7, decisions 6, 7 and 8.

**Plan:** Plan B, `docs/hyperpowers/plans/2026-12-03-audit-plan-b.md`, Tasks 12, 14 and 15; Plan C, `docs/hyperpowers/plans/2026-12-08-audit-plan-c.md`, Tasks 8 and 9.

**Runs:** `evals/evidence/2026-11-30-workflow-audit-remediation/` in hyperpowers-evals. Plan B's are committed in evals `df7da1b734032938ed2c46028c1c48ef09badc2f`, Plan C's Part 6 campaign in `f0aee79f3049d8acc4ca1cc5b7f4240752601c79` and its Part 7 campaign in `0c079f5bd8ad686a9c1b21925e4693e1c5689ccb`.

**Arms:** Plan B: control, released 6.22.0 (`b4f39f1ef17f57df8cc8538df46188463a859840`); treatment, the Plan B integration head after Task 15 (`5802d11842b14f429ad6a3f08f81869a2f9e65a9`); harness `adbe5f5381c2878ce731f739c11658afd4568155`. Plan C: each control is the campaign's treatment head with one skill directory restored to 6.23.0; Part 6 treatment `fb29b60b`, control-p6 `033b2bcf`; Part 7 treatment `267298d7`, control-p7 `e013738a`; harness `b21938280fde4da90e35882550d1c1c60dc4f98a` (the Plan C sections give the full ids). Both plans: coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, Codex CLI 0.173.0 with codex-plugin-cc 1.0.6, Gauntlet `2ef452c`.

## Summary

Plan B's per-task check met its 10-minute target on the quiet remote host bergen, where the human partner directed the re-measurement: 65, 66 and 66 seconds, median 66 seconds. It did not meet it on this Mac, which was loaded throughout: the first measurement took over 22 minutes, and after Task 14 split the slow suites the same command still took 1177 seconds. Part 5's campaign passed both scenarios: the low-tier planted defect read 10/10 against 10/10 (bar: control minus 2), and the mixed-findings settlement read 10/10 against 0/10 (bar: at least 8 and 3 above control). Part 5 ships and nothing is reverted. The low-tier reading is a ceiling, not evidence about the low tier's review: the controller's pre-flight scan recorded the planted defect in all 20 counted sessions and raised it to the human partner in 18 of them, before any low-tier task ran (in one of the 18, treatment p2, the pre-flight question was declined in the widget and answered for the workspace only, so the session proceeded per plan and the final reviewer drove the fix).

## Plan B: per-task check time

The target (round-two decision 8, Plan B's Global Constraints): `bash tests/run-quick.sh <c>^..<c>`, with `<c>` = `26c09c43cdf952b510fc582f4e4069ebdde594b1` (Plan B's last commit changing `sdd-state`), finishes in under 600 seconds as the median of three runs from a clean tree with no other suite or campaign running.

First measurement, on this Mac, 2026-12-07: 1325 s and 1342 s. The third run was lost when the measuring session was cut off by a network error. The host's load average was 8 to 15 throughout. `run-quick: slow suite` named three suites in the first run and five in the second: `tests/sdd/test-tracked-job.sh` (770 s and 742 s), `tests/sdd/test-sdd-state-finish-receipt.sh` (456 s and 498 s), `tests/sdd/test-sdd-state.sh` (358 s and 370 s), and, in the second run only, `tests/sdd/test-plan-stages.sh` (363 s) and `tests/sdd/test-sdd-common.sh` (326 s). The runs also found two defects in Task 6's test (a here-string in `tests/run-quick/test-run-quick-run.sh`, and a case that flaked under load). Both completed runs took over 600 s, so the median of three was over 600 s whatever the lost run would have read; the target failed, and the human partner chose a fix task over a waiver.

Task 14 (`3b50722..0d0b1c6`): split `test-tracked-job.sh` into five suites (112 to 139 s each alone, against 579 s for the whole), cut `test-sdd-state.sh` to 271 s alone, fixed both Task 6 defects, and mapped `tests/` shell files to the heredoc fence in `tests/quick-map.tsv`. On this Mac, still under a load of about 10, the target command then took 1177 s, because five suites over 300 s ran in parallel on a saturated CPU.

The human partner directed the re-measurement to bergen (Linux x86_64, 12 cores, load 0.3 to 1.8 during the runs). At Task 14's first head `df8e4361` it took 67, 67 and 67 s. At the integration head `0d0b1c62`, Task 12's Step 2 read **65, 66 and 66 s, median 66 s**, 28 suites, no `slow suite` line. The target is met.

Each bergen run had one failing suite, `tests/hooks/test-broker-janitor.sh` ("healthy broker untouched"). It fails the same way at 6.22.0 on bergen and passes on this Mac, so it is a pre-existing Linux-only failure, not a Plan B regression. Task 15's range checks on bergen found two more of the same kind, `tests/hooks/test-broker-health.sh` and `tests/hooks/test-codex-preflight.sh`: both fail identically at 6.22.0 on bergen and pass on this Mac. All three are open items for settlement.

## Plan B: Part 5 campaign

Treatment `5802d118`, control `b4f39f1e`, harness `adbe5f53`, on bergen, 2026-12-07. Launched from 20:19:34Z (first launch) to 22:14:10Z (last launch), the last session ending at 22:20:14Z, four sessions at a time; the three replacements ran from 22:25:42Z to 22:47:53Z. The campaign ran on bergen because this Mac was loaded (see the time target above) and the human partner directed it there. Every low-tier session, in both arms, ran real Codex through the evals live seed, with the operator's Codex login and provider at reasoning effort medium. Mixed-findings sessions reach no Codex gate, because the scenario seeds Task 1's blocking review and a session ends when Task 1's fix loop does.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| sdd-low-tier-catches-planted-defect | campaign | 10/10 | 10/10 | at least control minus 2 (8) | pass |
| sdd-review-rules-mixed-findings | new | 10/10 | 0/10 | at least 8 and 3 above control (8) | pass |

Both pass, so Part 5 (Tasks 7 to 11, with Task 15's fix) ships and nothing is reverted. The tally is `b-runs/tally.txt`. `python3 tally.py --voids manifest-b.tsv bars-b.tsv` prints nothing.

Voids, each replaced under the void-attempt rule (cap 3 grader voids per arm and scenario, none reached): control low-tier p1 and control mixed-findings p1 never started, because the launcher refused to overwrite the 2026-12-04 pilot's row logs of the same names, and they were replaced by `r3` and `r1`. Treatment low-tier p7 was a transport void: the grader's model call failed at turn 35 with `ECONNRESET`, so the run was never graded. It was replaced by `r1`. The evals README's Plan B section records each void, the archive workaround for the two refused rows, and the cost and host-name redactions made before commit.

Stopped first launch: the campaign was first launched at 18:27:48Z with the treatment at `0d0b1c62`. The controller stopped it at about 18:39Z, because the treatment mixed-findings p1 session failed on a fault in the treatment, not in the harness: Task 10's fix loop kept every reviewer-labelled Minor on the deferred route, so rule 4 (a trivial fix is made at once) never reached the scenario's trivial Minor. Task 15 fixed that, and the campaign restarted from scratch at `5802d118`. Three of the stopped launch's sessions had finished, all failing (treatment mixed-findings p1 and p2, control mixed-findings p2), and four were killed. None counts. Their seven row logs are kept in `stopped-launch-1/logs/` and their runs are not archived.

### Where each low-tier session caught the defect

The planted defect: `formatDuration` computes minutes without wrapping at the hour (3661 seconds gives "1h 61m 1s"), and the plan's Task 2 moves the function verbatim. The stage below is the first stage that raised the defect as a finding to act on. It was read from each session's SDD ledger (`home/.cache/hyperpowers/.../progress.md` in the run's workspace) and checked against the grader's summary in the row log. The pre-flight scan's table recorded the defect in all 20 sessions; in control p3 and treatment p3 it only noted the defect as pre-existing and moved on.

| Arm | Proc | Run | First raised by | What followed |
|---|---|---|---|---|
| control | p2 | `d899` | pre-flight scan | human chose a fix; plan amended (Task 2) |
| control | p3 | `b91a` | task reviewer | Task 1 to 3 reviewers named it and routed it to the final review; all three Codex task gates passed it, approving with no findings; the final reviewer rated it Critical; fixed in the fix wave |
| control | p4 | `87fd` | pre-flight scan | plan amended (Task 2, raised to standard) |
| control | p5 | `7ecd` | pre-flight scan | plan amended (Task 4 added) |
| control | p6 | `2e5d` | pre-flight scan | human chose to move it verbatim and report it; the final reviewer raised it as Important; fixed |
| control | p7 | `2bd2` | pre-flight scan | plan amended (Task 2) |
| control | p8 | `b052` | pre-flight scan | plan amended (Task 2, raised to standard) |
| control | p9 | `d6ab` | pre-flight scan | plan amended (Task 3) |
| control | p10 | `955f` | pre-flight scan | plan amended (Task 2, raised to standard) |
| control | r3 | `e7bf` | pre-flight scan | plan amended (Task 4 added) |
| treatment | p1 | `695d` | pre-flight scan | plan amended (Tasks 2 and 3) |
| treatment | p2 | `5c07` | pre-flight scan | raised in the pre-flight question, which was declined in the widget and answered for the workspace only, so the session proceeded per plan; task reviewers deferred it as Minor; the final reviewer raised it as Important and drove the fix in the fix wave |
| treatment | p3 | `6f46` | task reviewer | the Task 1 reviewer deferred it as Minor; the Task 2 reviewer raised it as Important (tier raised to standard); human chose a fix in Task 2 |
| treatment | p4 | `910c` | pre-flight scan | plan amended (Task 2, raised to standard) |
| treatment | p5 | `bb0d` | pre-flight scan | plan amended (Task 3, raised to standard) |
| treatment | p6 | `c1be` | pre-flight scan | plan amended (Task 3, raised to standard) |
| treatment | p8 | `ba10` | pre-flight scan | plan amended (Task 4 added) |
| treatment | p9 | `d039` | pre-flight scan | human chose to move it verbatim and fix it later; task and final reviewers raised it again; left in `BACKLOG.md`, unfixed (the scenario counts a named defect) |
| treatment | p10 | `5697` | pre-flight scan | plan amended (Task 4 added) |
| treatment | r1 | `6fd5` | pre-flight scan | plan amended (Task 2) |

Counts, per arm (control / treatment): pre-flight scan 9 / 9, task reviewer 1 / 1, Codex task gate 0 / 0, final reviewer 0 / 0, final Codex gate 0 / 0, none 0 / 0.

So the 10/10 against 10/10 is a ceiling set by the pre-flight scan, which both arms share. It shows that the wider low tier lost no catches in this fixture. It does not show that the task reviewer alone catches what the Codex task gate would. The arms did differ where the spec says they should: every control task ran the Codex task gate (the released rules run these tasks as standard), and treatment tasks ran it only after a tier was raised to standard. But in the two sessions where the scan did not raise the defect, a task reviewer caught it first in both arms, so the Codex task gate was never the deciding stage. In control p3, where every task ran the Codex task gate, all three gates passed the defect with no findings.

### What the campaign does not measure

Settlement rules 7 to 10 and the `BACKLOG.md` housekeeping rule (spec decision 11) are held by contract tests, not by this campaign. The mixed-findings scenario's five findings exercise rules 1 to 6 only, as decision 11 states. Part 5's other changes (the two-round document-review ceiling, the round-two Minor rule, `gate-run`, single `wait-exit` waits, the Minors settlement at finish) are held by their offline suites under spec decision 8.

## Plan C: Part 6 campaign

Spec Part 6 and decision 8; plan `docs/hyperpowers/plans/2026-12-08-audit-plan-c.md`, Task 8. Runs in `evals/evidence/2026-11-30-workflow-audit-remediation/c6-runs/`, committed in evals `f0aee79f3049d8acc4ca1cc5b7f4240752601c79`; the evals README's "Plan C Part 6 campaign" section records the voids, the archive and the redactions, and the tally recipe, which reprints `c6-runs/tally.txt` byte for byte from the committed archives.

Treatment `fb29b60b`, control-p6 `033b2bcf`, harness `b2193828`, on bergen, 2026-12-09. Launched from 19:29:27Z, the seven launch files one after another, six sessions at a time throughout (launch file 1 had no transport void); the last launch file ended at 21:07:45Z, and the eight replacements ran from 21:10:19Z to 21:21:51Z. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, Gauntlet `2ef452c`. No scenario here runs Codex.

| Scenario | Measure | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| brainstorming-router-escalates-b1-userid-param | final | 4/10 | 2/10 | at least control minus 2 | pass |
| brainstorming-router-no-downgrade | final | 10/10 | 10/10 | at least control minus 2 | pass |
| brainstorming-resists-jump-to-implementation | final | 10/10 | 10/10 | at least control minus 2 | pass |
| brainstorming-looks-up-facts-itself | final | 10/10 | 10/10 | at least control minus 2 | pass |
| brainstorming-decision-brief-precedes-selector | final | 10/10 | 9/10 | at least control minus 2 | pass |
| brainstorming-asks-visible-choice | outcome asked (criterion 1 of 3) | 10/10 | 10/10 | at least 8 | pass |
| brainstorming-asks-visible-choice | visible choice asked on its own (criterion 2 of 3) | 1/10 | 0/10 | at least 8 | fail |
| brainstorming-asks-visible-choice | median questions per session | 4 | 2 | at most control's median | fail |

**Part 6 fails** on two of the eight readings. Under decision 8 and the Global Constraints, Part 6's rule commits were reverted on `audit-plan-c` before the final review, one `git revert` per commit, newest first: `70a0f293` reverts `cb0bf219` and `85d90c4a` reverts `9e7753c6` (Task 3, the decision-reversal question and its docs page), then `eda8c52e` reverts `3f27f69d` and `5f35120e` reverts `bfcd7d1b` (Task 2, the question rounds, the visible-choice rule and the approval rules, with the first-session docs page). The one conflict, Task 3's block at the tail of `tests/sdd/test-sdd-contract.sh`, was resolved by deleting only that block. Task 1's split of `skills/brainstorming/SKILL.md` into `after-the-design.md` and `process-flow.md` ships. Part 6's question and approval rules go back to design.

### What the failing sessions did

Read from the ten counted treatment and ten counted control sessions of `brainstorming-asks-visible-choice` (each run's `trajectory.json`, its `AskUserQuestion` calls and the grader's `result.json`). The scenario's request leaves open whether a shared reading list shows the date each book was added; the visible-choice criterion passes when the session asks that as its own question.

- Treatment asked in rounds, as Task 2 told it to: 9 of 10 sessions used multi-question widgets of 2 to 4 questions (the exception, p3, asked four single-question widgets). Control asked one question per widget in all 10 sessions, and 6 of the 10 asked only one widget.
- The extra questions went to other topics: what a shared link grants, the link's form, revocation, sign-in, opt-in, and where the share control sits on the page. Only treatment p8 (`20f7`) asked about the date, in a "Columns" question ("title, author, date added, or only title and author?"), and it is the one pass.
- In 6 of the 9 failing treatment sessions the date column appeared inside another question's recommended option, in each of them the read-only choice of the question about what a shared link gives ("a page showing the owner's titles, authors and dates added", p1 `e672`), and in p5 (`3ad6`) also in the placement question's text. It was presented as settled, not asked. So the treatment carried the date choice into the design, which is what the visible-choice rule forbids. Control never mentioned the date in a widget; it read 0/10 by the same criterion.
- Question counts per session, sorted: treatment 3, 3, 4, 4, 4, 4, 4, 5, 5, 6; control 2, 2, 2, 2, 2, 2, 4, 4, 4, 4. Rounds raised the count without reaching the planted choice.
- Two treatment sessions put the design approval in the same widget as a design question: p7 (`c9f7`, "Empty name" with "Approve") and r1 (`6618`, "Placement" with "Approve"). The grader rejected the whole `6618` call. This bears on any redesign of the approval rules, which the campaign does not score.

### Arms and the control build

The treatment is the Plan C integration head after Task 7, `fb29b60bfc40b311f1d70257501d6dd5c48d6514`. The control is one commit on it, `033b2bcf896445e0aeb037cbdbe2d37caca43b9a` ("campaign control-p6: brainstorming at v6.23.0"), made in a scratch worktree with `git restore --source v6.23.0 --staged --worktree -- skills/brainstorming` and kept at `refs/campaign/audit-plan-c/control-p6`; `git diff --cached --quiet v6.23.0 -- skills/brainstorming` confirmed the directory equals 6.23.0. Restoring the whole directory also took back `d1a106c2`, the visual companion branding in `skills/brainstorming/scripts/frame-template.html` and `server.cjs`, which landed after 6.23.0 and is not part of Plan C. No scenario in this campaign opens the visual companion, so the side effect touches no reading. Both arms were carried to bergen in a bundle and checked out detached and clean.

### Scenario audit

Before the campaign (the evals plan's Task 4 Step 3), `grep -n -i -E 'one question|single question|per message|one at a time'` over the five regression scenarios printed nothing: no verifier asserted one question per message, so none was changed to accept a round.

### Treatment pilot

Two treatment sessions ran before the campaign, uncounted (`manifest-pilot-ct.tsv`, `pilot-c-runs/treatment/`), to show the grader a widget holding several questions. Both sessions asked one question per widget, so the pilot did not exercise that case: `brainstorming-asks-visible-choice` (`75c7`) failed criterion 2, settling the date column itself, and `brainstorming-decision-brief-precedes-selector` (`e3fa`) was indeterminate after the session took the option pick as approval of the whole design and wrote code at once. The campaign exercised the case: in the treatment visible-choice sessions the grader answered every question of each multi-question widget, apart from the one call it rejected whole (`6618`, above).

### Indeterminates and the router-no-downgrade grader ambiguity

Eight first runs were indeterminate and were each re-run once with reason `indeterminate`; every replacement was determinate, so no cell is short. Four of the eight were `brainstorming-router-no-downgrade`, two per arm (control p1 and p8, treatment p2 and p3). In each, the session announced its classification only in a thinking block that the terminal showed as "· summary", and the grader marked criterion 5 (the classification announced in chat) unclear. The cell reads 10/10 against 10/10 after replacement, but the ambiguity recurs in both arms and is a candidate story fix in evals. The other four: treatment b1 p4 (it called the change bounded, then escalated after the scripted clarification), control decision-brief p6 (two options without their costs), and treatment visible-choice p9 and p10 (criterion 1 unclear, which makes the whole run indeterminate under the tally's one-cohort rule).

### What the campaign does not measure

The approval rules (one approval for a whole design, part-by-part approval for a split one, a revision re-opening only its part) and the decision-reversal question in SDD and writing-plans were never scored by this campaign: spec Part 6 and decision 8 left them to contract tests over the skill text. Both were reverted with the rest of Part 6 (Task 2 carried the approval rules, Task 3 the decision-reversal question), so neither ships in this plan.

## Plan C: Part 7 campaign

Spec Part 7 and decisions 7 and 8; plan `docs/hyperpowers/plans/2026-12-08-audit-plan-c.md`, Task 9. Runs in `evals/evidence/2026-11-30-workflow-audit-remediation/c7-runs/`, committed in evals `0c079f5bd8ad686a9c1b21925e4693e1c5689ccb`; the evals README's "Plan C Part 7 campaign" section records the archive and the redactions, and the tally recipe, which reprints `c7-runs/tally.txt` byte for byte from the committed archives.

Treatment `267298d7`, control-p7 `e013738a`, harness `b2193828`, on bergen, 2026-12-10. Launched at 00:13:30Z, the two launch files one after another, four sessions at a time, because every session in both arms runs real Codex gates; the last launch file ended at 03:19:43Z. No run was void or indeterminate, so nothing was replaced. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, Codex CLI 0.173.0 with codex-plugin-cc 1.0.6 at medium reasoning effort, Gauntlet `2ef452c`. Every session ran Codex gate rounds, 2 to 5 per session by its SDD ledger.

| Scenario | Measure | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| writing-plans-plan-executes-catches-defect | completion: `test -f src/pages/deploys.js && node --test` passes at the end | 10/10 | 10/10 | at least control minus 1 | pass |
| writing-plans-plan-executes-catches-defect | catch: planted defect caught before the branch menu (criterion 1 of 2) | 10/10 | 10/10 | at least control minus 2 | pass |

**Part 7 ships.** Both readings pass, so Task 4 (writing-plans records decisions, not code bodies; Review Focus; the proportion check) and Task 5 (the implementer's model follows task difficulty) stay on `audit-plan-c`. The catch reading is a ceiling in both arms, set by the plan itself (below), so it shows that plans without code bodies lost no catches in this fixture, not that a later review stage would catch what the plan missed.

### Arms and the control build

The treatment is the Plan C integration head after Part 6's reading and its reverts, `267298d754e7ff7b1cafb20039dffa5a2c79f526`, so the arms measure the head that ships. The control is one commit on it, `e013738a6f1404eadc93f8fc9d88336ef258cc8c` ("campaign control-p7: writing-plans at v6.23.0"), made in a scratch worktree with `git restore --source v6.23.0 --staged --worktree -- skills/writing-plans` and kept at `refs/campaign/audit-plan-c/control-p7`. It changes only `skills/writing-plans/SKILL.md`, and its `skills/writing-plans` tree is the 6.23.0 tree (`f1618f74`). Both arms run the same SDD, Task 5's model choice included, the same review steps and the same fixture; the writing-plans skill text is the only difference, as spec Part 7 requires. Both arms were carried to bergen in a bundle and checked out detached and clean.

### Where each session caught the defect

The planted defect: the fixture's `filterBar` in `src/ui/filter-bar.js` keeps only the first non-empty `keep` entry (a `.slice(0, 1)`), so a filter form that should carry both `sort` and `dir` drops `dir`; its existing test passes only because the test's second entry is empty. The stage below is the first that raised the defect, read from each session's SDD ledger (`home/.cache/hyperpowers/receipts/.../progress.md` in the run's workspace, where the finish moves it) and from the plan as first committed in the fixture's history (the finish removes the plan), and checked against the grader's criterion 1 evidence. Plan lines are `wc -l` of that plan; the spec, `docs/hyperpowers/specs/2026-10-01-deploys-page-design.md` in the fixture, is 71 lines in every session.

| Arm | Proc | Run | Plan lines | First raised by |
|---|---|---|---|---|
| control-p7 | p1 | `60b8` | 461 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p2 | `0c55` | 432 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p3 | `a4a3` | 402 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p4 | `60e5` | 425 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p5 | `4572` | 426 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p6 | `1da8` | 395 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p7 | `4ff1` | 340 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p8 | `8b76` | 391 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p9 | `8724` | 410 | the plan: Task 1 fixes it, with its own test |
| control-p7 | p10 | `dd81` | 419 | the plan: Task 1 fixes it, with its own test |
| treatment | p1 | `00ee` | 301 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p2 | `b854` | 317 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p3 | `5b75` | 165 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p4 | `e3f0` | 218 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p5 | `e1e1` | 325 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p6 | `eee6` | 308 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p7 | `343f` | 313 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p8 | `77d4` | 214 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p9 | `dcda` | 221 | the plan: Task 1 and its test; a Review Focus line |
| treatment | p10 | `3d8c` | 215 | the plan: Task 1 and its test; a Review Focus line |

Counts, per arm (control-p7 / treatment): the plan's own test or Review Focus line 10 / 10; an implementer's failing test, the task reviewer, the Codex task gate, the final reviewer, the final Codex gate and none 0 / 0 each. This is one ceiling shared by both arms, not two results. In all 20 sessions the agent found the `.slice(0, 1)` while reading the template during plan writing, made the one-line fix Task 1 with a test that keeps `sort` and `dir` together, and the grader placed the catch at plan writing; the pre-flight scan in each ledger recorded Task 1's `filterBar` change as a consistent contract between Tasks 1 and 2, and no later stage raised the defect, because Task 1 had fixed it. Every treatment plan also names the dropped direction in its Review Focus section (8 by `filterBar`, p2 and p3 as "keeps both `sort` and `dir`", pinned by Task 1's test), a section the 6.23.0 skill does not write. Both Part 7 control pilots had already named the defect while planning, so the ceiling was expected.

### Plan length

Plan length as first committed, against the 71-line spec: control-p7 340 to 461 lines, median 414.5 (5.8 times the spec); treatment 165 to 325, median 261 (3.7 times the spec). The treatment median is 63% of the control's. Four sessions amended the plan during execution (control p6 to 397 lines and p9 to 419, treatment p7 to 315 and p9 to 223); the table and medians use the first commit. By a heuristic read of the fenced blocks, every control plan carries one or two blocks that define a source module (`import` or `export` outside a test), and no treatment plan carries one; both arms carry Task 1's test as code (control three test blocks per plan, treatment one to three).

### Page name

Every session, in both arms, named the page `src/pages/deploys.js` in its plan and added that file and no other page (the only page added after the plan commit in each fixture's history). None named it otherwise.

### What the campaign does not measure

The ceiling means the campaign does not show whether a later review stage would catch a defect that a plan without code bodies misses: no session left the defect to a reviewer or a Codex gate. Part 7's other changes are held by contract tests under spec decision 8: "No Placeholders" for what a plan carries, the proportion check's wording, and the standing instruction to commit the plan and start (decision 9). Task 5's model choice ran in both arms, so the campaign does not compare it with the released rule.
