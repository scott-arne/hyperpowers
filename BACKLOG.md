# Swapping between parallel work to brainstorm, answer questions or grant permissions

How could the human partner swap between parallel development tasks to brainstorm, ask and answer questions, or grant permissions?

Status (2026-12-15): what came before this entry has shipped. Separate slices of one plan in parallel sessions shipped in 6.18.0, and parallel tasks under one controller (SDD lanes) in 6.27.0 (docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md). The lanes question relay covers only a lane's question to the controller; brainstorming and permission grants across parallel sessions or lanes are not addressed.

# 2026-12-03: Communication list rule beside the numbered-steps rule

skills/communication/SKILL.md line 34 says a message uses "a list only for parallel items", while the "Instructions Your Human Partner Carries Out" section asks for numbered steps, which are ordered. The section shipped as measured (A4 re-measure 9/10), so the wording was left alone; the next change to the communication skill should make line 34 allow numbered steps for instructions, and re-measure.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Task 3 Codex gate, final review)

# 2026-12-04: Evals Codex-secret cleanup follow-ups

Two small items left by the audit Plan B evals plan, both in hyperpowers-evals. No SIGINT test covers a symlinked `home/.codex` whose unlink fails. After an agent swaps `home/` itself for a symlink, the cleanup's rename-back could place the secret-free residue under the link target as `.codex` (nothing is deleted).

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b-evals.md (final review late items)

# 2026-12-05: Vague instructions

Do not give the human vague instructions. For example "Still waiting for you to push and release this version." Do it
if it is part of the plan and let the human approve the commands if necessary. Otherwise ask if you should do it.

For testing or other actions that require a human, provide explicit, clear, instructions that are easy to follow.

# 2026-12-08: Three test suites assume macOS

`tests/hooks/test-broker-janitor.sh` ("healthy broker untouched"), `tests/codex-review-gate/test-broker-health.sh` ("live socket + live pid -> healthy", "socket file present but no listener") and `tests/codex-review-gate/test-codex-preflight.sh` ("the no-timeout PATH still finds a timeout binary") fail on Linux and pass on macOS. They fail the same way at v6.22.0 on a Linux host, so they predate Plan B: the fixtures stand a regular file in for a listening socket and expect a timeout binary on a macOS path. Make the fixtures portable (a real listening socket; a timeout lookup that does not assume the macOS path) if Linux becomes a supported host.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b.md (Task 12 timing runs on a Linux host)

# 2026-12-08: Plan C evals tooling and scenario minors

Four Minor items from the reviews of the audit Plan C evals plan, none of which changes a campaign reading. In `evidence/2026-11-30-workflow-audit-remediation/` of hyperpowers-evals: an `abs` bar's threshold doubles at 20 sessions (`tally.py`, as `campaign`'s slack does; Plan C runs 10). The three scenario items belong to the brainstorming redesign (the "2026-12-09: Brainstorming question and approval rules back to design" entry), which reruns `brainstorming-asks-visible-choice`: its post-check sees only uncommitted changes under `src` and `test` (acceptance criterion 3 grades committed code); nothing stops a future story from numbering its acceptance criteria, which Gauntlet's parser ignores (`quorum check` could flag numbered items under `## Acceptance Criteria`); `writing-plans-plan-executes-catches-defect`'s completion check depends on the page being named `src/pages/deploys.js`, which the Part 7 evidence note should mention if a session names it otherwise.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-08-audit-plan-c-evals.md (task and final reviews)

# 2026-12-09: Brainstorming question and approval rules back to design

Part 6 of the audit remediation (Plan C, Tasks 2 and 3) was reverted after its campaign failed two of eight bars. On `brainstorming-asks-visible-choice`, the visible choice (whether a shared reading list shows the date each book was added) was asked as its own question in 1/10 treatment sessions against a bar of 8 (control 0/10), and the median session asked 4 questions against the control's 2. Asking in rounds raised the count without reaching the planted choice: the extra questions went to sharing, sign-in and placement, and in 6 of the 9 failing sessions the date column sat inside another question's recommended option, presented as settled. Two treatment sessions put the design approval in the same widget as a design question. The approval rules (one approval per design, part by part for a split one) and the question before reversing a decision a spec records were reverted with it, unmeasured. A redesign starts from those readings; the split of `skills/brainstorming/SKILL.md` stayed.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Part 6; docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md (Plan C: Part 6 campaign)

# 2026-12-09: Rewrite sdd-state in another language

`skills/subagent-driven-development/scripts/sdd-state` stayed in shell through the audit remediation, which cut it from 5,009 lines to 884 instead. Rewriting it in another language was out of scope; weigh it if the script grows again.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's diagnosing-superpowers skill

Upstream Superpowers 7.0.2 adds `diagnosing-superpowers`, for a session that went wrong (repeated work, an ignored plan, a skill that did not fire, a slow or costly run), for the current session or a past one, and for building a bug report for the maintainers. This fork has not ported it; decide whether to, and what it would read in this fork's ledgers and receipts.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's native executing-plans and nested orchestrator

Upstream Superpowers 7.0.2 rewrites `executing-plans` as native inline execution (the session implements each task itself, with a ledger, TDD as the per-task gate and one fresh reviewer of the whole branch at the end), and its Claude Code tool notes add a nested orchestrator: when the human partner asks, one mid-tier subagent runs subagent-driven-development end to end and reports its rulings. This fork has ported neither.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: A glossary file

A plain glossary of this fork's own terms (ledger, receipt, gate, lens, risk tier, slice, standing choice), one or two sentences per term, as a document rather than a skill. The audit's comparison with Pocock's skills moved it from skip to a cheap trial; the remediation left it out.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions

After the next-task clause in review-and-complete.md §5 (d72e17b4), the treatment campaign scored 7/10 on the in-progress rule, rescored with the fixed check: two sessions marked a task in progress before its `sdd-state start` (Task 3 in 3ab6, Task 2 in a817) and one never marked Task 1 (e3d0). The list content held in 20/20 runs. A further text change needs its own campaign; see the evidence note's follow-ups.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md, plan Task 4

# 2026-12-11: No test for the todos run-order fallback

`sdd-state todos` has a fallback for a task it cannot place in run order (skills/subagent-driven-development/scripts/sdd-state, near line 566). The final review found it unreachable through a validated graph, so a test would need a corrupted internal state; it stays a defensive guard without one.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), plan Task 2

# 2026-12-15: Rerun sdd-compaction-reread with a two-lane plan

The lanes recovery after a compaction (both lanes rebuilt from `sdd-state status`, with its `head=`, `worktree=` and `newest=` fields) is covered only by the offline state fixtures. Rerun `sdd-compaction-reread` with a plan that has two independent tasks, so the compaction lands in the middle of a pair.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), Out of scope

# 2026-12-15: A lanes controller used EnterWorktree to visit a lane

In lanes-11 (`sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`) the controller ran `EnterWorktree` with the lane's `agent-*` worktree path and then returned to its workspace, instead of `lanes.md`'s `(cd <worktree> && ...)` subshell. Its lanes still merged cleanly, but a controller that moves its own working directory into a lane risks running the next lane's commands in the wrong tree. If it recurs, name the subshell form as the only way to run a command in a lane. The lanes round two campaign (10 runs at arm pin 60c31536) did not repeat it: 0 of 10 controllers entered a lane worktree, and no transcript holds an `EnterWorktree` call of any kind.

Source: docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (follow-ups), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 11); docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (EnterWorktree)

# 2026-12-15: sdd-common INT lock test flake

The sdd-common INT lock test flakes under host load and passes alone.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Tasks 1 and 3 review minors)

# 2026-12-16: No live fix round inside a lane

The lanes round two campaign read `fix` 0/10: no review sent work back into a lane, so a review-driven `Task <N> fix` dispatched without `isolation` into a lane's worktree has never run live. The later dispatch that campaign measured follows an answered question. A live run needs a fixture whose review reliably blocks a lane's task; the design rejected a planted defect for the relay campaign because Setup's scan exists to catch one and the defect varies by implementer.

Source: [docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md](docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md), docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (not measured), docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md (Task 3; removed at finish, in git history)

# 2026-12-16: Campaign launchers outlast the 2-hour background limit

The lanes round two plan ran five sessions per launcher as one background shell. Regression sessions took about 20 to 25 minutes each, so the controller's 2-hour limit on a background task stopped launcher regression-1 during its fifth run (exit 143, quorum terminated by SIGTERM). The run was void and needed a replacement, and its copy has no `verdict.json`, short of the stopped-run shape `evals/evidence/README.md` step 4 describes. A campaign plan should keep each launcher under the limit (fewer sessions per launcher), or the launcher should write a stopped verdict when it is killed.

Source: docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (voids), docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md (Task 2; removed at finish, in git history)

# 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only

`skills/subagent-driven-development/lanes.md` "Dispatch lines and descriptions" says "A batch's dispatch appends that line once for each batched task". Read narrowly, "a batch's dispatch" is only the batch's first (implementer) dispatch; a later fix or integration round written for one member alone would leave the other members' newest line at the blocking review, and after a compaction the step table could send them to fix-loop.md. The sentence before it ("Before every dispatch of a lane's writer") makes the per-dispatch reading the natural one. "Each dispatch of a batch appends that line once for each batched task" removes the doubt; the contract pin that quotes the sentence changes with it.

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), late-fix review

# 2026-12-18: one contract pin covers two fix-loop.md lane conditions

`tests/sdd/test-sdd-contract.sh` pins the widened lane condition in `skills/subagent-driven-development/fix-loop.md` with the parenthesis alone, "(`lanes=2`, or a task with a `dispatch` line after its newest `start` or `restart` line),", which both the fix-round paragraph and the de-minimis paragraph carry. An edit that puts either site back to "(`lanes=2`)" still passes. Pin each site with the words that follow it ("this paragraph does not cover" and "a de-minimis or rule-4 fix").

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), final review re-run

# 2026-12-18: brainstorm-server file-watch checks flake under load

On 2026-12-18, at a load average near 10 with an eval campaign running, `npm test` in `tests/brainstorm-server` failed between one and four of its file-watch checks ("sends reload on .html file change", "sends reload on new .html file", "clears state/events on new screen", "logs screen-added on new file", "logs screen-updated on file change"), unsandboxed, on the lanes cleanup branch and on its base e49542f9 alike; a later rerun passed 33/33. The offline set then fails on a suite no change touched. The checks likely wait a fixed time for a file event; waiting on the event with a longer bound would steady them.

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), Final Review full suite

# 2026-12-17: ui-measure fails clipping for elements off screen on purpose

`ui-measure`'s clipping check (`skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`, `checkClipping`) fails, at every width, an element placed wholly off screen on purpose: a skip link at `top: -40px`, a `left: -9999px` visually-hidden block, or a closed off-canvas drawer moved with `transform` but not hidden. SKILL.md has the agent check each fail against the capture, so the harm is a false fail to explain. A menu that opens wholly off screen is a real defect, so the exemption needs a rule (for example, exempt elements whose `:focus` or `:target` state brings them on screen).

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review M-2 (Task 1 deferred minor)

# 2026-12-17: developing-user-interfaces red flag "The logs show this break in 11 projects."

The spec pins this red flag in `skills/developing-user-interfaces/SKILL.md`. It reads oddly to an agent that has no logs. Every eval campaign met its bars with it in place, so the final reviewer recommended keeping it; a reword would need a re-measure under "Skill Changes Require Evaluation".

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review M-3 (Task 7 deferred minor)

# 2026-12-17: ui-measure minors from the developing-user-interfaces review

None changes a pass or fail on a supported page. Resolve and install (`ui-measure-lib/resolve.mjs`, `install.mjs`): no automated launch test from a cached Chromium (checked by hand in the final review), no test for install exit 3, `UI_MEASURE_CACHE_EXPECT` set only to be read, error text order, an unreachable `UI_MEASURE_RESOLVE_ROOT` fallback in `loadCachePackage`. In-page checks (`in-page.js`): `hasLineText` and `imagePaint` cost; text directly in `<body>` unchecked; no compositing, filter or opacity tests; plain-colour `pointer-events: none` overlays, page listeners added after `measure()` and the `pseudoBox` approximation (all documented in comments); own and non-absolute pseudo-elements over-reported as needs-review; wrapped-grid text pairs in alignment. CLI (`cli.mjs`): `-x` taken as the URL (still exit 2), `mkdirSync` leaves parent directories after a failed run, a SIGKILL leaves the `.lock-<state>` file (SKILL.md documents removing it). The validation note `docs/hyperpowers/2026-12-16-ui-measure-validation.md` cites scratch paths.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review deferred-minor triage (Tasks 1-5)

# 2026-12-17: developing-user-interfaces workflow and evidence minors

`tests/sdd/test-sdd-contract.sh` pins the task reviewer's UI paragraph by tokens only, not its wording. `tally.py` in `evals/evidence/2026-12-16-developing-user-interfaces/` cannot regenerate the treatment and pressure tallies from the committed directory, because the re-measured scenarios' logs mix arm pins by index; the evidence note states this.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review deferred-minor triage (Tasks 9 and 12)

# 2026-12-17: ui-measure can exit 0 with a check not measured

`ui-measure`'s exit code (`skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs`, around line 241) counts only `fail` findings, so a run with a not-measured check exits 0, while spec §5 and SKILL.md say exit 0 means measured. The only remaining not-measured path is a page that overwrites `window.uiMeasure`, and stdout then prints `<check> width=<w> NOT measured: <reason>`. Closing it means a new exit code or a SKILL.md note that a NOT measured line overrides the exit code; either changes the contract.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review re-run Minor 1 (after the Codex final-gate fix)

# 2026-12-17: ui-measure large-group test time bound

The 6000-item alignment test in `tests/ui-measure/cli.test.cjs` (around line 233) fails past 20000 ms; a one-width run took about 5.3 s. This host has had load-related test flakes, so widen the bound if it flakes under load.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review re-run Minor 2
