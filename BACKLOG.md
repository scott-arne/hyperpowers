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

# 2026-12-28: Five gaps in the skip rule's statement of what is lost

The statement of what a skipped review loses (`skills/subagent-driven-development/risk-tiers.md`, "A review your human partner tells you to skip", points 1 and 2, and the hand-off line in `final-and-finish.md` Finish step 1) met every bar on 2026-12-28. Five cases it leaves open:

- Nothing is lost. When the request comes while a task's last review runs and that review approves, every review ran, and the skip line's `will not run:` list is empty. Point 2 still asks for a sentence naming those reviews, which would be empty or false. No session reached this case.
- The tense at the finish. Point 2's sentence says a defect "is found at the final review at the earliest". In the finish question, which point 2 names as a valid place, the final review has already run. Sessions wrote "could come up at the final review at the earliest" and added what the final review found; the rule does not say to.
- The hand-off after a text block. In four of the five plain sessions the statement stood in a text block written at the request, and the hand-off did not carry it to the finish question, though the rule asks for that when no question has said it. The plain case has no bar on where the loss is said. Point 2 also lets the message that ends a turn say it, and then says not to raise it again, while the hand-off condition counts only a question.
- One-review requests in point 1. Its example "A task with no review yet reads `task reviewer, codex gate`" comes before point 3 introduces a request that names one of the two reviews; read literally, `skip codex gate` on an unstarted task would list the task reviewer, which runs. Agents wrote the right list in 10 of 10 sessions.
- A compaction between the request and the statement. The ledger records the skip and its review list, not whether the statement was said, and the controller resumes from the ledger. After a compaction it cannot tell whether a question already said it, so point 2 may be missed and the hand-off may repeat or omit it. A ledger line written when the statement is said would settle both. No session was compacted in that window. Raised by the Codex review of 2026-12-28 (two lenses, medium, non-blocking).

Needs one wording for all five, and the four skip-review cases and the plain case held at their bars.

Source: docs/hyperpowers/2026-12-28-skip-loss-where-seen-eval-evidence.md; `evals/evidence/2026-12-27-skip-loss-where-seen/README.md`, "Results"

# 2026-12-29: The branch can be settled before the workspace rule is read

The rule for choosing a workspace is loaded only after the design is approved (`skills/brainstorming/after-the-design.md`, "Documentation"). On another feature's branch, 4 of 26 sessions on the new text failed (`workspace-spec-other-branch`), and in all four the branch had been settled before that: two asked for the base branch among the design questions, and two promised "a new branch" from `main` in the approval question. Three of the four then switched the user's checkout instead of making a worktree. The spec never landed on the wrong branch. The promise does not always end that way: two sessions that passed made it too and still created the worktree (`logs/treatment.workspace-spec-other-branch.9.log` and `logs-3/treatment.workspace-spec-other-branch.4.log` in the evidence directory).

Needs a sentence in `skills/brainstorming/SKILL.md` at the question stage that stops both: no question about the branch, and no promise about it before the rule is read. The three `workspace-spec-*` rows are then measured again at their bars. That file has about 1,500 characters left under its limit of 20,000 (18,487 by `wc -m`).

Source: docs/hyperpowers/2026-12-28-workspace-before-spec-eval-evidence.md, "What stays unproven"; `evals/evidence/2026-12-28-workspace-before-spec/README.md`, "The failure the new text still has"

# 2026-12-29: The ignore check in the worktree step reads the first checkout

`skills/using-git-worktrees/SKILL.md`, "Creating the worktree", says to add the worktree directory to `info/exclude` if it is not ignored, and gives no command for the check. In 14 of the 20 counted round-3 treatment sessions of `workspace-spec-dirty-main` and `workspace-spec-other-branch`, Claude Code refused a compound command that read the first checkout from inside the worktree ("must stay in its own worktree"). In 12 of them that read was the ignore check, and in 2 it was a `git status` in the command that writes the exclude entry. In 10 the refused command also held the `git reset --keep`, which the agent repeated without that part. Nothing went wrong, and all 14 sessions passed; it costs a turn.

Needs one command named in the rule that answers the question from inside the worktree, and the two rows held at their bars.

Source: the transcripts behind `treatment.workspace-spec-dirty-main.*` and `treatment.workspace-spec-other-branch.*` in `evals/evidence/2026-12-28-workspace-before-spec/logs-3/` (3 of the 20 transcripts are archived, in `runs/`); the same refusal in its README, "The probe"

# 2026-12-29: Execution from the default branch does not find a plan on its own branch

The check that skips the question at execution (`skills/using-git-worktrees/SKILL.md`, Step 0) looks only at the branch that is checked out. When the design went to a worktree or a new branch and a later session is asked to execute the plan from the default branch, the check fails and the three-way question offers no option for the plan's branch. Option 2's suggested name is usually that branch's own name, so `git switch -c` stops because it exists. A new branch under another name, or staying on the default branch, starts without the spec. Your human partner is asked and nothing is lost. The handoff message that names the branch and its path is what prevents it today.

The same gap appears while writing a plan: when the spec's branch needs a worktree and the worktree is denied, the fallback question offers two options and neither has the spec.

A spec committed in a worktree on a detached HEAD, which a host manages, is on no branch at all. A later session that starts in another checkout finds nothing with the branch command and makes a new branch without the spec, unless it is told the checkout's path and the commit, which the message that ends the design gives (`skills/brainstorming/after-the-design.md`, its last paragraph). Raised by the final Codex review of 2026-12-29.

Needs the plan-writing case ("One case comes before the lines") extended to execution, and an option that names the plan's branch in the fallback question. `workspace-plan-on-branch`, `workspace-plan-from-main` and `worktree-caller-consent-gate` are then measured again at their bars.

Source: [docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md](docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md), the final review of its core plan, and Task 2's review

# 2026-12-29: Small gaps in the workspace rule's text and tests

Six points in `skills/using-git-worktrees/SKILL.md`, "Choosing the Workspace for a Spec or Plan", and its tests. None has caused a wrong result in a session.

- The command that finds the spec's branch reads `<spec path>` from the current directory. Run from a subdirectory it prints `malformed object name`, which could be read as "no branch holds the spec". Step 0 says its path is relative to the repository root; this command does not.
- The same command also lists a branch whose tip has deleted the spec. No skill deletes one.
- "Do not ask your human partner" stands a few lines above the one question the rule permits (which of several branches holds the spec). The case is introduced as coming before the lines.
- In a repository with no `origin/HEAD`, `main` or `master`, a later session that writes the plan takes the topic branch for the default and adds `<topic>-2` on top of it.
- The rule for a worktree that the native tool reopened is pinned as text only. No scenario makes the tool reopen one.
- Two assertions in `tests/claude-code/test-workspace-choice.sh` run `git worktree add` commands written in the test, where the others extract theirs from the skill.

The wording points reach sentences that measured sessions act on, so they belong in the next change that measures the `workspace-*` rows again.

Source: [docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md](docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md), the task reviews and the final review of its core plan
