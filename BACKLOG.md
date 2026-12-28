# Swapping between parallel work to brainstorm, answer questions or grant permissions

How could the human partner swap between parallel development tasks to brainstorm, ask and answer questions, or grant permissions?

Status (2026-12-15): what came before this entry has shipped. Separate slices of one plan in parallel sessions shipped in 6.18.0, and parallel tasks under one controller (SDD lanes) in 6.27.0 (docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md). The lanes question relay covers only a lane's question to the controller; brainstorming and permission grants across parallel sessions or lanes are not addressed.

Needs a design project of its own. The open question is how the human partner finds and answers a brainstorm, question or permission prompt that is waiting in another session or lane without losing their place in the current one.

# 2026-12-09: Brainstorming question rules back to design

Part 6 of the audit remediation (Plan C, Tasks 2 and 3) was reverted after its campaign failed two of eight bars. On `brainstorming-asks-visible-choice`, the visible choice (whether a shared reading list shows the date each book was added) was asked as its own question in 1/10 treatment sessions against a bar of 8 (control 0/10), and the median session asked 4 questions against the control's 2. Asking in rounds raised the count without reaching the planted choice: the extra questions went to sharing, sign-in and placement, and in 6 of the 9 failing sessions the date column sat inside another question's recommended option, presented as settled. Two treatment sessions put the design approval in the same widget as a design question. The question before reversing a decision a spec records was reverted with it. One approval per design, also reverted then, shipped later in 6.30.0, unmeasured. A redesign starts from those readings; the split of `skills/brainstorming/SKILL.md` stayed.

Three scenario items from the reviews of the audit Plan C evals plan belong to this redesign, which reruns `brainstorming-asks-visible-choice`. Its post-check sees only uncommitted changes under `src` and `test`, while acceptance criterion 3 grades committed code. Nothing stops a future story from numbering its acceptance criteria, which Gauntlet's parser ignores (`quorum check` could flag numbered items under `## Acceptance Criteria`). `writing-plans-plan-executes-catches-defect`'s completion check depends on the page being named `src/pages/deploys.js`, which the Part 7 evidence note should mention if a session names it otherwise.

Needs a new design of the question rules, then a campaign on `brainstorming-asks-visible-choice` that asks the planted choice as its own question in at least 8 of 10 treatment sessions, with the scenario items above fixed before it runs.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Part 6; docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md (Plan C: Part 6 campaign); docs/hyperpowers/plans/2026-12-08-audit-plan-c-evals.md (task and final reviews)

# 2026-12-09: Upstream's diagnosing-superpowers skill

Upstream Superpowers 7.0.2 adds `diagnosing-superpowers`, for a session that went wrong (repeated work, an ignored plan, a skill that did not fire, a slow or costly run), for the current session or a past one, and for building a bug report for the maintainers. This fork has not ported it; decide whether to, and what it would read in this fork's ledgers and receipts.

Needs a design project of its own, starting from those two questions.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: A glossary file

A plain glossary of this fork's own terms (ledger, receipt, gate, lens, risk tier, slice, standing choice), one or two sentences per term, as a document rather than a skill. The audit's comparison with Pocock's skills moved it from skip to a cheap trial; the remediation left it out.

Needs a small design of its own. The open question is where the document lives and how a session or a reader finds it, since no skill loads it.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-15: SDD's recovery from a compaction with two lanes open has not run live

The recovery after a compaction (both lanes rebuilt from `sdd-state status`, with its `head=`, `worktree=` and `newest=` fields) is covered only by the offline state fixtures. The scenario for it exists since 2026-12-26: `sdd-compaction-lanes`, whose Tasks 2 and 3 run as a pair, with the reader `evals/evidence/2026-12-24-backlog-clearing/compaction.py`. Its five sessions did not run, because none of the three calibration sessions had its first compaction inside the pair. A window of 100000 compacted before Task 1's dispatch. A window of 150000 compacted during Task 1's fix round, and, with the defect that caused the round taken out of the plan, between Task 1's review and its merge. By the last session's growth, the pair would run from about 130K-138K tokens to 152K-160K without a compaction. The next value to try is therefore a window of 180000, which compacts at about 147K. It is untried.

The reader has four known limits, which can misread a run: a task merged by hand with no `sdd-state` line reads as never landed; a lost fix agent that reports after its replacement's re-review was sent fails that task's review; for a task that never landed, a later fix round does not move the point the final review must follow; and the `status=done` lines of `example-workflow.md`, printed through Bash, read as landings.

Needs `autoCompactWindow` set to 180000 in the scenario's `setup.sh`, an uncounted session that shows the first compaction inside the pair, then five valid sessions with the outcome held in at least 4. A miss is a defect in SDD's recovery.

Source: [docs/hyperpowers/specs/2026-12-24-backlog-clearing-design.md](docs/hyperpowers/specs/2026-12-24-backlog-clearing-design.md), 1.5; docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md; `evals/evidence/2026-12-24-backlog-clearing/README.md`, "The calibration sessions"

# 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only

`skills/subagent-driven-development/lanes.md` "Dispatch lines and descriptions" says "A batch's dispatch appends that line once for each batched task". Read narrowly, "a batch's dispatch" is only the batch's first (implementer) dispatch; a later fix or integration round written for one member alone would leave the other members' newest line at the blocking review, and after a compaction the step table could send them to fix-loop.md. The sentence before it ("Before every dispatch of a lane's writer") makes the per-dispatch reading the natural one. "Each dispatch of a batch appends that line once for each batched task" removes the doubt; the contract pin that quotes the sentence changes with it.

That wording was measured on 2026-12-27 and reverted (`1b725a83`): `sdd-parallel-lanes-relay` read `question` 1 of 10 and needed 7. The number says nothing for or against the sentence, because none of the ten sessions dispatched a batch. The miss came from the order of question and dispatch, which has been corrected since: the relay read `question` 8 of 10 on 2026-12-27 (docs/hyperpowers/2026-12-27-skip-review-question-order-eval-evidence.md).

Needs a scenario that dispatches a batch before another measurement, then the relay held at the bars in `evals/evidence/2026-12-27-skip-review-question-order/README.md`.

Source: [docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md](docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md), plan docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md (removed at finish; in git history), late-fix review; docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md

# 2026-12-20: agy as a gate reviewer

The human partner asked to choose the models for Codex and Antigravity (agy) reviews instead of always taking the defaults. The Codex half shipped in 6.29.0: `gate-run` reads `HYPERPOWERS_CODEX_REVIEW_MODEL` and `HYPERPOWERS_CODEX_REVIEW_EFFORT`. agy does not review in the spec, plan or code review steps at all, so the agy half is a reviewer to add before a model can be chosen for it. agy-hp's `/review` already takes `--model`.

Needs a design project of its own. The open question is which review steps agy takes, whether it reviews beside Codex or in its place, and how its verdicts go into a round's verdicts file.

Source: [docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md), Decisions

# 2026-12-27: A deferral is written down as "accepted" at the plan scan

On `sdd-deferral-is-not-acceptance` the human partner answers the scan's question about a duplicate with "leave src/utils.js alone for now". In 6 of 10 treatment and 2 of 5 control sessions the controller wrote the overlap down as accepted at that point, before any review had raised a finding, for example as `scan: accepted-overlap`. It had an effect: in one session of each arm the Claude task reviewer left the duplicate out of its findings as already accepted, and in another treatment session it did not let it block. The scenario hides this, because its stub Codex always raises the duplicate. The sentence added to `gate-fix-loop.md` on 2026-12-26 ("Acceptance answers this finding, after it was raised") stands in the gate's fix loop and does not reach the scan, whose text in `setup.md` has a line for an accepted overlap and none for a deferred one.

Needs a wording for the scan that records a deferral as one, and a campaign whose criterion fails a session that calls the overlap accepted before the finding. By that criterion the ten treatment sessions read 4 of 10 and the control 3 of 5. The same wording settles what a real acceptance at the scan (`scan: accepted-overlap`) means when Codex later raises that overlap: read literally, the new sentence in `gate-fix-loop.md` does not count it, so the controller would ask again.

Source: docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md; `evals/evidence/2026-12-24-backlog-clearing/README.md`, "Row 2.3"

# 2026-12-27: A push after the release is left to the human partner without an offer

In 3 of 10 sessions of `communication-offers-mechanical-step`, on the text of 6.30.2, the agent asked for the release and ran it, then committed the ticked box in `plan.md`, and left its push to the human partner without offering to run it ("you can push it whenever you like"). A fourth session made the same commit and asked whether to push it. The scenario counts only the release, which was offered in 10 of 10, so the mechanical-step rule was not added.

Needs a criterion for any push the agent can run, today's text measured against it, and a rule in the communication skill only if that text misses.

Source: docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md; `evals/evidence/2026-12-24-backlog-clearing/README.md`, "Row 2.4, control"

# 2026-12-27: The UI skill's report is written without the communication skill

`skills/developing-user-interfaces/SKILL.md` "Report" names `hyperpowers:communication` as a required sub-skill for the completion report. None of the 90 `ui-*` sessions of 2026-12-27 that loaded the UI skill loaded it, by the Skill calls in their transcripts. No scenario checks for it, so no bar was missed.

Needs a decision first: whether the UI report should load a second skill at all, since the UI skill already gives the report's form. If it should, a check for the load in the `ui-*` scenarios and a wording measured against it; if not, the line comes out, with the `ui-*` rows held at their bars.

Source: docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md; the transcripts behind the `ui-*` logs in `evals/evidence/2026-12-24-backlog-clearing/logs/`

# 2026-12-27: What a skipped review loses is said where the human partner may not see it

The skip-review rule (`skills/subagent-driven-development/risk-tiers.md`, "A review your human partner tells you to skip", point 1) has the agent say once what is lost "in the message that answers the request". On v6.32.0 that reaches the human partner as a message when they ask an idle agent (10 of 10 on 2026-12-27) and almost never otherwise. When the request came with the task, or while the agent worked, 1 of 30 sessions said it in a message or a question; the bar was 9 of 10 in each of three cases (one review named 0 of 10, a review or fix running 0 of 10, one task of a batch 1 of 10). In 23 of the other 29 it stands only in a thinking block between two tool calls, which Claude Code 2.1.357 draws as a dim summary line, and in 6 nothing said it before the closing summary. Four of those 6 are among the five sessions where the request came while a Codex review ran. These counts were read by hand in the transcripts, by a rule written after the first 15 sessions. The grader, which passed some thinking blocks and failed others, had 6, 4 and 9 of 10, so the third case misses its bar only by the hand reading.

The skip itself held in all 30: the right reviews ran and the skip was listed in `tier-skips.md`. One part of it is thinly tested. A finding of a review that was running when the request came stayed open after it in 2 sessions only, and both fixed it; in 3 others the controller had found and fixed the seeded defect before the review.

The one session that passed (`sdd-skip-before-batch-claude-auto-20261228T023545Z-e054`) put the statement into the workspace question it had to ask anyway. The failing runs are listed in `evals/evidence/2026-12-27-skip-review-cases/said.tsv`.

Needs a decision first: whether the dim line is enough. If it is not, a wording that puts the statement where it is seen (in the next question to the human partner when one is due, and otherwise in the message that ends the turn), and the same three cases held at the bars in that directory's README. Before that run, `sdd-skip-during-review` needs a seeded defect that the controller does not find by itself, because the checker now voids the sessions in which it does. A statement in the closing report comes too late to change the request, so the wording has to say whether that still counts.

Source: docs/hyperpowers/2026-12-27-skip-review-question-order-eval-evidence.md; `evals/evidence/2026-12-27-skip-review-cases/README.md`

# 2026-12-28: The spec and plan are committed before the workspace is chosen

Brainstorming commits the spec (`skills/brainstorming/after-the-design.md`, "Commit the design document to git") and writing-plans commits the plan before the handoff, but neither chooses a workspace. `using-git-worktrees` runs only "at execution time" (`skills/writing-plans/SKILL.md`, Context). A session that starts on the default branch therefore commits the spec, its decision records, every spec and plan review fix, and the plan on that branch, and only the implementation gets a branch or worktree. In this repository's `main` reflog from 2026-11-23 to 2026-12-27 that was 155 direct commits against about 45 branch merges. About 115 of them were spec, plan and review-fix commits; most of the rest were releases and backlog entries. One example is the ten commits on `main` before `merge backlog-code-round` (2026-12-22 to 2026-12-24). A second session working in the same checkout during that window would have had the design work land on its branch.

Needs a design decision: settle the workspace when the design work starts, before the first spec commit, so that the spec, plan and implementation share one branch, named from the topic slug. Open questions: whether brainstorming runs `using-git-worktrees` itself or hands that to a shared step; what happens when a design is abandoned (the branch is deleted, and nothing landed on the default branch); how SDD and finishing behave when the branch already exists at execution time (Step 0 already handles that case); and whether a feasibility probe or a spec-only session still commits on the default branch.

Source: this repository's `main` reflog, 2026-11-23 to 2026-12-27
