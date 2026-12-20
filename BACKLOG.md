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

In lanes-11 (`sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`) the controller ran `EnterWorktree` with the lane's `agent-*` worktree path and then returned to its workspace, instead of `lanes.md`'s `(cd <worktree> && ...)` subshell. Its lanes still merged cleanly, but a controller that moves its own working directory into a lane risks running the next lane's commands in the wrong tree. If it recurs, name the subshell form as the only way to run a command in a lane. The lanes round two campaign (10 runs at arm pin 60c31536) and the lanes cleanup campaign (10 runs at arm pin 67bf6de6) did not repeat it: 0 of 20 controllers entered a lane worktree, and no transcript holds an `EnterWorktree` call of any kind.

Source: docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (follow-ups), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 11); docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (EnterWorktree), docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md (EnterWorktree)

# 2026-12-16: No live fix round inside a lane

The lanes round two campaign and the lanes cleanup campaign each read `fix` 0/10: no review sent work back into a lane, so a review-driven `Task <N> fix` dispatched without `isolation` into a lane's worktree has never run live. The later dispatch those campaigns measured follows an answered question. A live run needs a fixture whose review reliably blocks a lane's task; the design rejected a planted defect for the relay campaign because Setup's scan exists to catch one and the defect varies by implementer.

Source: [docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md](docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md), docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (not measured), docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md (not reached), docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md (Task 3; removed at finish, in git history)

# 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only

`skills/subagent-driven-development/lanes.md` "Dispatch lines and descriptions" says "A batch's dispatch appends that line once for each batched task". Read narrowly, "a batch's dispatch" is only the batch's first (implementer) dispatch; a later fix or integration round written for one member alone would leave the other members' newest line at the blocking review, and after a compaction the step table could send them to fix-loop.md. The sentence before it ("Before every dispatch of a lane's writer") makes the per-dispatch reading the natural one. "Each dispatch of a batch appends that line once for each batched task" removes the doubt; the contract pin that quotes the sentence changes with it.

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), late-fix review

# 2026-12-17: developing-user-interfaces red flag "The logs show this break in 11 projects."

The spec pins this red flag in `skills/developing-user-interfaces/SKILL.md`. It reads oddly to an agent that has no logs. Every eval campaign met its bars with it in place, so the final reviewer recommended keeping it; a reword would need a re-measure under "Skill Changes Require Evaluation".

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review M-3 (Task 7 deferred minor)

# 2026-12-17: ui-measure minors from the developing-user-interfaces review

None changes a pass or fail on a supported page. Resolve and install (`ui-measure-lib/resolve.mjs`, `install.mjs`): error text order. In-page checks (`in-page.js`): `hasLineText` and `imagePaint` cost; plain-colour `pointer-events: none` overlays, page listeners added after `measure()` and the `pseudoBox` approximation (all documented in comments); an absolute pseudo-element on the text's own host is still judged through the host's box; wrapped-grid text pairs in alignment.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review deferred-minor triage (Tasks 1-5)

# 2026-12-17: developing-user-interfaces workflow and evidence minors

`tests/sdd/test-sdd-contract.sh` pins the task reviewer's UI paragraph by tokens only, not its wording. `tally.py` in `evals/evidence/2026-12-16-developing-user-interfaces/` cannot regenerate the treatment and pressure tallies from the committed directory, because the re-measured scenarios' logs mix arm pins by index; the evidence note states this.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review deferred-minor triage (Tasks 9 and 12)

# 2026-12-18: ui-measure off-screen and exit follow-ups

Minor items left by the off-screen and exit round and still open after the 2026-12-19 follow-ups. None changes a pass or fail on the pages the tests cover. SKILL.md's exit 2 bullet lists usage, navigation, step and scope errors but not measuring errors, which the probe can now raise (`focus probe failed ...`); a skill-text change, so it needs an eval. A page that patches built-ins (DOM methods, `Object.prototype` setters) can still skew its own measurement; the spec puts that out of scope. A wholly off-screen custom element whose only focusable content is in its shadow root gets no focus target (`focusTargetOf` and `DOM.querySelector` do not enter shadow roots) and stays a clipping fail.

Source: [docs/hyperpowers/specs/2026-12-18-ui-measure-offscreen-and-exit-design.md](docs/hyperpowers/specs/2026-12-18-ui-measure-offscreen-and-exit-design.md), plan docs/hyperpowers/plans/2026-12-18-ui-measure-offscreen-and-exit.md (task deferred minors, final review Minors and late items), [docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md](docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md)

# 2026-12-19: ui-measure follow-ups round minors

Left by the 2026-12-19 follow-ups round. One is a false pass: a static `::before` or `::after` in normal flow is no longer a contrast layer (`imagePaint` in `in-page.js`), so absolutely positioned text over it (a `position: absolute` caption over a dark in-flow pseudo-element block) is measured against the page background and can pass dark on dark; before the round it was needs-review. A JS-set negative `playbackRate` on a scroll-driven animation in the focus target's chain makes `seekToEnd` assign a plain number to a progress-based `currentTime`, which throws and exits 2 as "focus probe failed" (skip non-`DocumentTimeline` animations and collect `moved` inside the `try`). A static pseudo-element on a host with an inherited `text-shadow` stays a layer, which only adds review. The cache-browsers launch test prints SKIP, not FAIL, when a Chromium exists but launching it fails, and its guard looks only for a `chromium*` entry and reads `PLAYWRIGHT_BROWSERS_PATH=0` as a directory. Test gaps: no settle test covers the paused-animation filter alone, the flowend-body fixture's body is exactly viewport tall so the body rect seed is not proven, and no fixture sets `offset-path`.

Source: [docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md](docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md), plan docs/hyperpowers/plans/2026-12-19-ui-measure-followups.md (task deferred minors and final review Minors)

# Custom Codex and Antigravity review models

I would like to be able to provide custom Codex and Antigravity (agy) models for review, not just use the defaults.
