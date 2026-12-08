# Workflow Audit Remediation: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`, Parts 4 and 5, decisions 4, 8 and 11.

**Plan:** `docs/hyperpowers/plans/2026-12-03-audit-plan-b.md`, Tasks 12, 14 and 15.

**Runs:** `evals/evidence/2026-11-30-workflow-audit-remediation/` in hyperpowers-evals, committed in evals `df7da1b734032938ed2c46028c1c48ef09badc2f`.

**Arms:** control, released 6.22.0 (`b4f39f1ef17f57df8cc8538df46188463a859840`); treatment, the Plan B integration head after Task 15 (`5802d11842b14f429ad6a3f08f81869a2f9e65a9`). Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, Codex CLI 0.173.0 with codex-plugin-cc 1.0.6, Gauntlet `2ef452c`, harness `adbe5f5381c2878ce731f739c11658afd4568155`.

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
