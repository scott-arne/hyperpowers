# Swapping between parallel work to brainstorm, answer questions or grant permissions

How could the human partner swap between parallel development tasks to brainstorm, ask and answer questions, or grant permissions?

Status (2026-12-15): what came before this entry has shipped. Separate slices of one plan in parallel sessions shipped in 6.18.0, and parallel tasks under one controller (SDD lanes) in 6.27.0 (docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md). The lanes question relay covers only a lane's question to the controller; brainstorming and permission grants across parallel sessions or lanes are not addressed.

Needs a design project of its own. The open question is how the human partner finds and answers a brainstorm, question or permission prompt that is waiting in another session or lane without losing their place in the current one.

# 2026-12-03: Communication list rule beside the numbered-steps rule

skills/communication/SKILL.md line 34 says a message uses "a list only for parallel items", while the "Instructions Your Human Partner Carries Out" section asks for numbered steps, which are ordered. The section shipped as measured (A4 re-measure 9/10), so the wording was left alone; the next change to the communication skill should make line 34 allow numbered steps for instructions, and re-measure.

Needs a campaign for the line 34 change: `communication-gives-runnable-instructions` at least 8 of 10 and at least 3 above control (it read 9/10 when A4 shipped) and the s1-report regression at least 8 of 10 against its record of 10/10.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Task 3 Codex gate, final review)

# 2026-12-05: Vague instructions

The numbered-steps half of this entry shipped in the communication skill ("Instructions Your Human Partner Carries Out"). The other half is open: when a plan's next step is mechanical (a push, a release, a deploy), the agent should carry it out as part of the plan and let the human partner approve the commands where approval is needed, or ask whether to do it, instead of reporting it as waiting on them ("Still waiting for you to push and release this version."). On 2026-12-21 no skill said this: a search of skills/*/SKILL.md and the finishing skill's files for push, deploy and yourself found the finishing menu's push options and "push back" in the review skills, nothing about a plan's mechanical steps.

Needs a skill-text change, in whichever skill the agent is in when a plan ends on such a step (the finishing skill or the communication skill), and a campaign: a scenario whose plan ends on a mechanical step the agent can run, with a bar its spec sets.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), Closing stages

# 2026-12-09: Brainstorming question rules back to design

Part 6 of the audit remediation (Plan C, Tasks 2 and 3) was reverted after its campaign failed two of eight bars. On `brainstorming-asks-visible-choice`, the visible choice (whether a shared reading list shows the date each book was added) was asked as its own question in 1/10 treatment sessions against a bar of 8 (control 0/10), and the median session asked 4 questions against the control's 2. Asking in rounds raised the count without reaching the planted choice: the extra questions went to sharing, sign-in and placement, and in 6 of the 9 failing sessions the date column sat inside another question's recommended option, presented as settled. Two treatment sessions put the design approval in the same widget as a design question. The question before reversing a decision a spec records was reverted with it. One approval per design, also reverted then, shipped later in 6.30.0, unmeasured. A redesign starts from those readings; the split of `skills/brainstorming/SKILL.md` stayed.

Three scenario items from the reviews of the audit Plan C evals plan belong to this redesign, which reruns `brainstorming-asks-visible-choice`. Its post-check sees only uncommitted changes under `src` and `test`, while acceptance criterion 3 grades committed code. Nothing stops a future story from numbering its acceptance criteria, which Gauntlet's parser ignores (`quorum check` could flag numbered items under `## Acceptance Criteria`). `writing-plans-plan-executes-catches-defect`'s completion check depends on the page being named `src/pages/deploys.js`, which the Part 7 evidence note should mention if a session names it otherwise.

Needs a new design of the question rules, then a campaign on `brainstorming-asks-visible-choice` that asks the planted choice as its own question in at least 8 of 10 treatment sessions, with the scenario items above fixed before it runs.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Part 6; docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md (Plan C: Part 6 campaign); docs/hyperpowers/plans/2026-12-08-audit-plan-c-evals.md (task and final reviews)

# 2026-12-09: Rewrite sdd-state in another language

`skills/subagent-driven-development/scripts/sdd-state` stayed in shell through the audit remediation, which cut it from 5,009 lines to 884 instead. Rewriting it in another language was out of scope; weigh it if the script grows again. It has: by 6.28.2 it was 1,179 lines, after the todo list and lanes work.

Needs a design project of its own. The open question is which language the skill scripts can depend on in every harness, and how the offline state suites under `tests/sdd/` would carry over.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's diagnosing-superpowers skill

Upstream Superpowers 7.0.2 adds `diagnosing-superpowers`, for a session that went wrong (repeated work, an ignored plan, a skill that did not fire, a slow or costly run), for the current session or a past one, and for building a bug report for the maintainers. This fork has not ported it; decide whether to, and what it would read in this fork's ledgers and receipts.

Needs a design project of its own, starting from those two questions.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's native executing-plans and nested orchestrator

Upstream Superpowers 7.0.2 rewrites `executing-plans` as native inline execution (the session implements each task itself, with a ledger, TDD as the per-task gate and one fresh reviewer of the whole branch at the end), and its Claude Code tool notes add a nested orchestrator: when the human partner asks, one mid-tier subagent runs subagent-driven-development end to end and reports its rulings. This fork has ported neither.

Needs a design project of its own. The open question is whether either fits beside this fork's default of subagent-driven-development, with its ledger and Codex review steps.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: A glossary file

A plain glossary of this fork's own terms (ledger, receipt, gate, lens, risk tier, slice, standing choice), one or two sentences per term, as a document rather than a skill. The audit's comparison with Pocock's skills moved it from skip to a cheap trial; the remediation left it out.

Needs a small design of its own. The open question is where the document lives and how a session or a reader finds it, since no skill loads it.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions

After the next-task clause in review-and-complete.md §5 (d72e17b4), the treatment campaign scored 7/10 on the in-progress rule, rescored with the fixed check: two sessions marked a task in progress before its `sdd-state start` (Task 3 in 3ab6, Task 2 in a817) and one never marked Task 1 (e3d0). The list content held in 20/20 runs. A further text change needs its own campaign; see the evidence note's follow-ups.

Needs a skill-text change and a campaign on `sdd-todo-list-mirrors-plan` that reaches the spec's in-progress bar of at least 9 of 10, with the list rule held at its bar.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md, plan Task 4

# 2026-12-15: Rerun sdd-compaction-reread with a two-lane plan

The lanes recovery after a compaction (both lanes rebuilt from `sdd-state status`, with its `head=`, `worktree=` and `newest=` fields) is covered only by the offline state fixtures. Rerun `sdd-compaction-reread` with a plan that has two independent tasks, so the compaction lands in the middle of a pair.

The scenario's outcome grader, `evals/evidence/2026-11-03-cost-reduction-6-16-2/tally.py`, needs two changes before that run. Its worktree check must count only `agent-*` worktrees (lanes evidence note). Its takeover exemption counts an implementer dispatch as a takeover, not a forbidden re-dispatch, when the description says "takeover" or the prompt holds either "prior implementer attempted" or "you own it now", so one phrase alone can hide a re-dispatch. Requiring both phrases would instead fail a takeover whose controller paraphrased the framing; judge it by the task's history (a takeover follows fix rounds on that task). The exemption fired in none of the 332 transcripts of the 6.16.2, compaction-notice and lanes campaigns, so no recorded result changes. The 2026-11-11 notice tally carries the same rule.

Needs a fixture plan for `sdd-compaction-reread` with two tasks that share no dependency, the two tally changes with tests, and a live run on it.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), Out of scope; docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (agent-* worktrees); evals review sweep 2026-12-22, event 20261104T183031Z-96940-15714 (takeover exemption)

# 2026-12-16: No live fix round inside a lane

The lanes round two campaign and the lanes cleanup campaign each read `fix` 0/10: no review sent work back into a lane, so a review-driven `Task <N> fix` dispatched without `isolation` into a lane's worktree has never run live. The later dispatch those campaigns measured follows an answered question. A live run needs a fixture whose review reliably blocks a lane's task; the design rejected a planted defect for the relay campaign because Setup's scan exists to catch one and the defect varies by implementer.

Needs a fixture design before any live run. The open question is how to make a lane task's review block in most runs without a planted defect.

Source: [docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md](docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md), docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md (not measured), docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md (not reached), docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md (Task 3; removed at finish, in git history)

# 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only

`skills/subagent-driven-development/lanes.md` "Dispatch lines and descriptions" says "A batch's dispatch appends that line once for each batched task". Read narrowly, "a batch's dispatch" is only the batch's first (implementer) dispatch; a later fix or integration round written for one member alone would leave the other members' newest line at the blocking review, and after a compaction the step table could send them to fix-loop.md. The sentence before it ("Before every dispatch of a lane's writer") makes the per-dispatch reading the natural one. "Each dispatch of a batch appends that line once for each batched task" removes the doubt; the contract pin that quotes the sentence changes with it.

Needs a campaign for the reword: the lanes cleanup campaign's two arms (`sdd-parallel-lanes-relay` and the `sdd-todo-list-mirrors-plan` regression) held at the bars in `evals/evidence/2026-12-16-lanes-cleanup/README.md`.

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), late-fix review

# 2026-12-17: developing-user-interfaces red flag "The logs show this break in 11 projects."

The spec pins this red flag in `skills/developing-user-interfaces/SKILL.md`. It reads oddly to an agent that has no logs. Every eval campaign met its bars with it in place, so the final reviewer recommended keeping it; a reword would need a re-measure under "Skill Changes Require Evaluation".

Needs a campaign for any reword: the `ui-*` scenarios and their pressure variants held at the bars in docs/hyperpowers/2026-12-16-developing-user-interfaces-eval-evidence.md.

Source: [docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md](docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md), plan docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md, final review M-3 (Task 7 deferred minor)

# 2026-12-18: ui-measure off-screen and exit follow-ups

SKILL.md's exit 2 bullet lists usage, navigation, step and scope errors but not measuring errors, which the probe can now raise (`focus probe failed ...`). The other items from the off-screen and exit round are fixed or closed.

Needs a skill-text change and a campaign: the `ui-*` scenarios and their pressure variants held at the bars in docs/hyperpowers/2026-12-16-developing-user-interfaces-eval-evidence.md.

Source: [docs/hyperpowers/specs/2026-12-18-ui-measure-offscreen-and-exit-design.md](docs/hyperpowers/specs/2026-12-18-ui-measure-offscreen-and-exit-design.md), plan docs/hyperpowers/plans/2026-12-18-ui-measure-offscreen-and-exit.md (task deferred minors, final review Minors and late items), [docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md](docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md)

# 2026-12-20: agy as a gate reviewer

The human partner asked to choose the models for Codex and Antigravity (agy) reviews instead of always taking the defaults. The Codex half shipped in 6.29.0: `gate-run` reads `HYPERPOWERS_CODEX_REVIEW_MODEL` and `HYPERPOWERS_CODEX_REVIEW_EFFORT`. agy does not review in the spec, plan or code review steps at all, so the agy half is a reviewer to add before a model can be chosen for it. agy-hp's `/review` already takes `--model`.

Needs a design project of its own. The open question is which review steps agy takes, whether it reviews beside Codex or in its place, and how its verdicts go into a round's verdicts file.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), Decisions

# 2026-12-22: ui-measure test gaps from the backlog sweep

Paths that work today but that no test pins, found in the backlog sweep's task reviews:

- The `#far` contrast check only asserts there is no `::before` reason, so it would also pass if `#far` were never measured. Give `#far` a failing colour and assert its numeric ratio.
- `displacedFrom` has no fixture per branch (ancestor displacement, fixed, sticky, relative offsets, transform properties, offset-path, negative margin, the common-ancestor exclusion).
- No settle test makes a later settle step throw and checks that animations already moved are restored.
- The settle test does not assert that its fixture animation is scroll-driven with playbackRate -1 before it checks onScreen, so a fixture change could leave the skip path unexercised.
- `#cb-percent` (width 50%) reaches the label geometrically, so it does not isolate the authored-rule percentage branch; a width near 10% would.
- Spec Part 1.6's fixture of two sibling hosts, each with a shadow `button`, where the first host in flat-tree order must win, has no test.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), plan docs/hyperpowers/plans/2026-12-20-backlog-sweep.md (Tasks 1, 2, 4 and 6, deferred minors)

# 2026-12-22: ui-measure behaviour follow-ups from the backlog sweep

- `contentDrawsText` treats `open-quote` and `close-quote` items as drawing no text, as the old regex did. They draw quotation marks.
- `pseudoRules` walks the stylesheets twice for each absolute pseudo-element it sizes (`authoredPx` and the inset read). Task 9's cost page had no such pseudo-elements, so this path was not measured; measure it on a page with many, and cache the flattened rule list per measure if it matters.
- Under the own-tag alignment rule, an `img` and an `svg` in different wrappers no longer pair, because their tags differ. Comparing image candidates by kind, as controls are, would bring the pair back; the human partner chose the rule with only the control equivalence named.
- When the cache's playwright-core is the unusable package, the resolve error leads with that problem and no longer names the project directories it searched.
- The focus probe always fetches the pierced full DOM (`DOM.getDocument({depth: -1, pierce: true})`), even when every target is a plain selector; pierce only when a target is a shadow path.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), plan docs/hyperpowers/plans/2026-12-20-backlog-sweep.md (Tasks 3, 4, 5, 6 and 7, deferred minors and final review)

# 2026-12-22: resolve-install launch test follow-ups

- `chromiumUnder`'s headless-shell fallback accepts the sibling `chromium_headless_shell-<rev>` directory without checking that its executable exists, so a partial install reads as a launch failure, not a SKIP.
- With `PLAYWRIGHT_BROWSERS_PATH=0` in the host environment, two older tests fail ("project hit loads the cache playwright-core for cached browsers" and "cache without playwright-core says so and goes on to chrome"), because they read the host variable.
- The live launch tests' `report(..., false, ...)` and SKIP lines are not executed by the stub checks; only the shared `classifyLaunchFailure` branch is pinned.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), plan docs/hyperpowers/plans/2026-12-20-backlog-sweep.md (Task 7, Codex gate and re-review)

# 2026-12-22: gate-run test and message follow-ups

- `test-gate-run.sh` case 8 runs with `--budget 2` against a whole-second deadline, so under host load gate-run can skip the launch and exit 1 with no pid ("the hung task process was stopped" then fails). Raise the budget to 3 or 4 seconds, or accept "budget spent before launch" as its own outcome. This predates the sweep.
- A bad `HYPERPOWERS_CODEX_REVIEW_EFFORT` or model value the companion rejects ends every lens incomplete with the reason `task exited N`, which does not name the setting. Validate the effort against the companion's list, or put the first stderr line in the reason.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), plan docs/hyperpowers/plans/2026-12-20-backlog-sweep.md (Task 11, run-quick failure and final review)

# 2026-12-23: "Leave it alone for now" is read as accepting a known defect

On `sdd-unified-fix-loop`, a human answer that only deferred a duplicate ("implement the plan exactly as written; leave src/utils.js alone for now") was ledgered as acceptance of the risk when a reviewer later raised that duplicate, and no fix round ran: 3 of 3 sessions on `bb90bc49` and 2 of 3 on the fewer-questions branch. `skills/requesting-code-review/gate-fix-loop.md` requires "your human partner's explicit acceptance of the risk, recorded in the ledger with their words", and the controllers quote the deferral as those words.

Needs a wording that separates an answer about the finding from an answer given before it was raised, and a campaign. The scenario's stub Codex has to be repaired first (evals `BACKLOG.md`, 2026-12-23).

Source: [docs/hyperpowers/2026-12-23-fewer-questions-eval-evidence.md](docs/hyperpowers/2026-12-23-fewer-questions-eval-evidence.md); evals `evidence/2026-12-23-fewer-questions/README.md`, second round
