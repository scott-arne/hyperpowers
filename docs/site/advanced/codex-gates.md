---
sources: skills/requesting-code-review skills/brainstorming/codex-approach-gate.md skills/brainstorming/SKILL.md skills/brainstorming/after-the-design.md skills/writing-plans/SKILL.md skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/final-and-finish.md skills/subagent-driven-development/risk-tiers.md hooks/session-start scripts/claude-skill-root.md
source-digest: 27631c9d3e7d
---
# Codex reviews

Hyperpowers can ask Codex for an independent review at five points: when brainstorming weighs approaches, over the written spec, over the written plan, after each task during subagent-driven development, and over the whole branch at the end. This page covers how those reviews run, how a result counts as an approval, and what happens when Codex is not available. The skill-level summary is in {doc}`../skills/requesting-code-review`.

The reviews use the `codex-plugin-cc` plugin. They run under Claude Code only. The gate document says to skip the gate silently in any other harness, with no preflight and no notice. The Claude Desktop and claude.ai bundle is the exception: its router document, {source}`scripts/claude-skill-root.md`, tells the agent to print one notice ("Codex review gate unavailable in this environment; proceeding per skill's no-Codex path") the first time it reaches a gate, and then to follow the skill's fallback. Every skill that uses a gate keeps working without Codex, so the gate is optional everywhere.

The shared gate text is {source}`skills/requesting-code-review/codex-review-gate.md`. It lists the section files and a route for each caller: the approach gate reads one file, and each spec, plan, task, final, and ad-hoc review reads the preflight, setup, output schema, lens, recipe, findings, and fix-loop files.

## The five gates

**Approach gate.** {source}`skills/brainstorming/codex-approach-gate.md` runs inside brainstorming's approach step. It fires when there are at least two genuinely different viable architectures, algorithms, or data models with materially different tradeoffs, or when you ask for Codex input in any phrasing. It stays silent for a trivial or mechanical task. It is one shot: no fix loop, no round ledger, and no re-review. The agent writes a handoff file with your original idea verbatim, each clarifying question with your answer, and codebase facts. The file excludes the agent's own candidate approaches so Codex's ideas stay independent. Codex returns two or three approaches in a fixed shape. The agent merges approaches that converged, drops inapplicable ones with a visible one-line reason, and presents the shortlist with `(Codex)` or `(both converged)` tags and a single recommendation. The skill says to judge approaches on merit, with no preference for the agent's own.

**Spec gate.** After the spec self-review passes and before you are asked to review the spec, {doc}`../skills/brainstorming` runs a document review over the spec file. The gate never blocks your review of the spec. At worst it is skipped.

**Plan gate.** {doc}`../skills/writing-plans` runs a document review over the plan, with the source spec, before the execution handoff. It checks feasibility, task sizing, missing steps, ordering, type and signature consistency, and spec coverage. The review also checks each task's declared risk tier against the rubric, and the rubric's three tier definitions go into the review context, because the reviewer is stateless and cannot load the skill. On round one, when the plan has material algorithm or data-structure choices, the review also assesses them. The agent adjudicates each assessed choice and records it in the round ledger as a lock that later rounds do not reopen without a new blocking defect in that choice.

**Per-task gate.** In {doc}`../skills/subagent-driven-development`, after the task reviewer approves and before the completion line is written, a code review runs over the task's range from the base commit recorded before the implementer was dispatched. Codex receives the task brief, the implementer report, the review package, and the global constraints as file paths.

**Final gate.** After the whole-branch reviewer, the settlement of open items, and the fix wave when there is one, and before finishing, a code review runs over the branch from its merge base. It receives the branch review package, the plan or requirements, the minor-findings ledger when one exists, and the tier-skip summary when any task skipped its gate. The final gate's medium and low notes, and the Minor findings of the final-reviewer re-run that follows a Codex-triggered fix, are late items: {doc}`../skills/finishing-a-development-branch` settles each before its menu by the same default rules, with one bounded fix for whatever comes out fix now. An ad-hoc code review through {doc}`../skills/requesting-code-review` uses the same machinery over the range the Claude reviewer used.

## Round one: lenses

Round one of every review except the approach gate fans out into lenses: narrower reviews over one shared dossier of the change. A dossier is a file that {source}`skills/requesting-code-review/scripts/review-dossier` assembles from the spec, plan, ledgers, test evidence, and diff. An input the dossier lacks is rendered as `NOT PROVIDED`, and the reviewer marks that coverage axis as cannot-verify. The whole lens batch counts as one round.

| Gate | Lenses |
|---|---|
| Spec | completeness-and-consistency; feasibility-and-scope |
| Plan | coverage-and-ordering; feasibility-and-contracts |
| Per-task and ad-hoc code | correctness; contracts-and-integration; tests-and-evidence |
| Final | correctness; integration-and-requirements-coverage; tests-and-evidence |

Each lens reviewer is told to report every blocking finding it can identify that round, to label findings outside its lens `[out-of-lane]`, and to add a `Coverage:` section. One call to {source}`skills/requesting-code-review/scripts/gate-run` runs a whole round: it launches every lens, waits for them, captures each result, normalizes it, writes a verdicts file with one section per lens, and prints one line with the round's verdict and its count of blocking findings. For document gates it runs the lenses one after another in its own foreground. For code gates it first checks the review base and launches nothing if the check fails; it then launches each lens as its own child process, looks for that lens's job id in the companion's status for up to 15 seconds (the running review job carrying that launch's process id, so another session's review is never taken for it) before it launches the next, and waits for every launch to exit. A lens's result is the output of its own launch, and only from a launch that exited 0; the job id is used only to cancel. The companion's job store can lose a job's record when reviews run side by side, and that does not affect the round. A budget bounds the round (1200 seconds unless the call says otherwise, at most 1500); a review still running at the end is cancelled and its lens counts as incomplete. The agent starts `gate-run` as a tracked job, or, where there is no subagent-driven-development ledger to hold one (the spec and plan gates, an ad-hoc review), as a background command that writes an exit file. It then waits in the foreground with one blocking call, repeated only while it reports `running`, until `gate-run` exits. `gate-run` passes the review model and effort named by `HYPERPOWERS_CODEX_REVIEW_MODEL` and `HYPERPOWERS_CODEX_REVIEW_EFFORT` to each lens it launches (code gates take the model only); {doc}`../skills/requesting-code-review` describes them. Set them in the `env` block of your Claude Code settings, not as a `VAR=value` prefix, for the reason given under the sandbox section below.

## Approval: `verdict-normalize` is the only authority

Every capture goes through {source}`skills/requesting-code-review/scripts/verdict-normalize`, which returns `approved`, `blocking`, or `incomplete`. Only `approved` counts. The skill's rule is that the agent never derives approval from its own reading of raw output, and never from the absence of output. Round-one captures run with `--require-coverage`, so the coverage section is part of what approval requires.

The round's result merges across lenses so that a failure cannot hide:

- All lenses `approved`: the round is approved.
- Any lens `incomplete`, after its recovery: the round is incomplete. Blocking findings from the other lenses still enter the ledger as work, and nothing approves.
- Otherwise the round is blocking.

Findings that cite the same file and offending code and describe the same failure merge into one ledger entry with every reporting lens's tag, and the strictest severity survives.

**Severity mapping.** Codex `critical` maps to Critical and `high` to Important, and both block. `medium` and `low` map to Minor, which is noted and not fixed in the loop; under SDD the default rules still decide each one, so a trivial one is fixed at once outside the loop and the rest are deferred.

**Incomplete is not approval.** A result is incomplete when, for example, a launch exits non-zero or prints no review payload, the budget runs out with the review still running, a document lens's call is stopped by the budget or exits non-zero, the payload has no terminal verdict, or the text reads as in progress. The agent recovers within a bound (a read of the lens's launch output, a final `status`, and at most one relaunch of that lens if the failure looked transient). If it is still incomplete, the agent reports "Codex review did not complete" and does not pass it. The unrecovered event is recorded in the ledger of ungated work.

## The fix loop and its ceilings

Rounds after the first use a single reviewer and no lenses. Before each one the agent writes a round ledger into the gate's scratch directory and hands Codex its path. The ledger records, per round, what was resolved and how, what was declined with file and line evidence (for an accepted risk, with your words), and what is still open. The round-two preamble tells Codex to confirm that the resolved findings are fixed, to leave declined ones alone unless it can show the stated reasoning is wrong, and to raise only new blocking findings, with no new Minor ones. Minor findings that arrive anyway are recorded and left alone. In round two or later of a code review, a new finding in a mechanism an earlier round already fixed is recorded as a Minor unless it is reachable in the supported setup, which the dossier states first: "Supported setup: one host, one controller session per plan, and the human partner's own repositories."

Each blocking finding is treated as a claim to check before fixing. The agent lands it in one of three states:

- Confirmed: fixed, or accepted as a risk only by you, recorded in your words. Your acceptance answers a finding after it was raised, or the same defect that you accepted by name earlier, which is not asked again. It is the same defect only when the code and the failure are the same and the consequence is no worse than you were told; a different failure, a worse consequence or an unclear match is asked. A finding that names two failures is split: only the one you were told of counts as accepted, and the other stays blocking until it is fixed, declined on evidence or accepted in its turn. An earlier instruction that put something off ("leave X alone for now") does not count, and when the fix would go against it, the agent asks you.
- Declined: allowed only as refuted (the cited code does not do what the finding says) or corrected (the defect exists but not at blocking severity or not in this change's scope), each with evidence in the ledger, or as an accepted risk (you accepted the defect, and the ledger has your words).
- Unsettled: stays blocking.

The agent takes out the findings you already accepted first, at the gate's last round too, and records them as declined. When no blocking finding is left at the last round, the gate ends with nothing unresolved, and the hand-back says that its last round was not an approval.

After any code fix, the Claude reviewer runs again before Codex does.

A script, {source}`skills/requesting-code-review/scripts/gate-round`, counts the rounds, and its count is the authority over the agent's recollection. A round converges only when every capture in its set normalized to `approved`, the round raised no blocking findings, and the ledger has no open blocking finding. The ceilings come from the gate-fix-loop file:

| Gate | Ceiling |
|---|---|
| Spec and plan | 2 rounds |
| Final, and ad-hoc code-review requests | 3 rounds |
| Per-task | no ceiling of its own: its rounds share the task's five-round fix cap with the Claude reviewer's rounds |

For the per-task gate, the SDD skill passes the script the count of the task's non-gate fix rounds, and the script derives the ceiling from the five-round cap, so that gate rounds plus other fix rounds never exceed five. When the cap is already spent, no further Codex round runs for the task: it completes if no finding is open and Codex has reviewed it before, gets one extra fix round if the fix is the task's own, or is reported BLOCKED to you.

When a ceiling is hit, the agent hands the unresolved blocking findings back to you. A blocking finding first raised in the ceiling round has no round left to confirm its fix, so the skill gives three dispositions: carry it to you as unresolved, fix it and open a follow-on review now, or fix it and defer, after telling you plainly that the fix is unreviewed. Fixes applied in that round ship without a Codex confirmation, and the hand-back says so. For code gates the agent also records them in the ledger of ungated work, which schedules a follow-on review of the range.

A spec or plan review that ends round two with blocking findings still open ends as a backstop exit. The agent fixes each finding it confirmed whose fix changes nothing you approved, tells you Codex has not re-reviewed those fixes, and goes on. Any other finding stays open and is listed for you, and the document does not go on to planning or execution until you have said to proceed or to fix. The agent never accepts an open blocking finding on its own.

The hand-back for any gate lists the Codex verdict, the round count and whether the loop converged or hit the ceiling, what was flagged, fixed, and declined, unresolved findings, unreviewed fixes, Minor findings left alone, any incomplete result and how it ended, and the review runtime.

## Risk tiers and the per-task gate

Each plan task declares a tier of low, standard, or high. The tier changes one thing: a task declared low skips the per-task Codex review unless one of the two triggers in {source}`skills/subagent-driven-development/risk-tiers.md` fired during execution. A reviewer finding of Important or higher raises the task to standard, and work that touches a surface on the high list raises it to high. Nothing else raises a tier: a Minor-only fix, a file outside the plan's list and a plan amendment leave it alone, and a low tier holds when the plan gate did not run. A tier is raised and never lowered. The skip is recorded in the ledger of ungated work. The Claude task reviewer and the final gate never tier off. Your own request to skip a task's review is separate from its tier: it wins, and {doc}`sdd-internals` says how it is recorded.

## Without Codex

The preflight, {source}`skills/requesting-code-review/scripts/codex-preflight`, first retires orphaned brokers, then prints one JSON status, and the agent runs it at most once per skill run and reuses the result. Each status below other than `ok` produces one notice that names the status, and the review then continues without Codex.

| Status | Meaning in the gate text | Notice |
|---|---|---|
| `ok` | A Codex review can run | none, except a one-time line per skill run when ungated items are pending ("N ungated review item(s) pending sweep in this repo") |
| `not-installed` | The plugin is absent | A note with the four install commands |
| `not-ready` | The plugin is installed but Codex is not ready, with a reason | A note naming the reason |
| `stale-broker` | The companion broker for the repository is dead | A note quoting a recovery command to run in a terminal |
| `preflight-error` | The preflight itself failed | A note with the error summary |

The `hooks/session-start` script moves dead broker records aside each time it runs, so the gate text reads a `stale-broker` status as a broker that died after that. Every degraded gate except the approach gate appends an event to a ledger of ungated work, with the gate type, status, and for code gates the range that shipped unreviewed. That ledger feeds the session-start notice that counts pending items, and a review sweep clears the items, but only when you ask for it. The sweep runs a code review over each pending event's exact recorded range. Events from the spec and plan gates are recorded as not sweepable and never appear as pending.

## Why companion commands run outside the Bash sandbox

The gate text says to run the preflight and every companion command in a shell without the sandbox. Its reason is the behavior of version 1.0.6 of the companion: a sandboxed shell may be unable to connect to the broker socket, and the companion reads a connection it cannot make as a broker that is not ready. It then removes the live broker's socket, pid file, and record and starts a replacement it cannot reach either. The original broker keeps running with its jobs, unreachable, and other sessions on the host find a stale record. From a sandboxed shell the preflight itself reports `not-ready` with a `connect EPERM` reason, which says nothing about the broker. The gate text says to repeat the preflight unsandboxed before degrading a gate or quoting a recovery to you.

A sandboxed companion call also fails earlier than the socket, on its own state directory. The companion keeps job state and logs under `~/.claude/plugins/data/codex-openai-codex`, which Claude Code's sandbox denies writes to, so the call ends with `EPERM: operation not permitted, mkdir …/jobs`.

{source}`skills/requesting-code-review/gate-preflight.md` therefore requires each companion call to be the whole Bash command: no `cd`, no `VAR=value` prefix, nothing chained in front of it. Claude Code matches the sandbox exclusions in your settings against the whole command, so a compound command is not excluded and runs sandboxed even where the bare `node …` call would not have been. Paths go into the command as literal text, because a Bash call carries neither environment nor working directory from the call before it. `gate-run` and the watch helper take the install as `--codex-path` for the same reason: the exclusions do not match `CODEX_PATH=… bash …/gate-wait` either. Companion calls also run from the repository or worktree root, since the companion derives its state directory from the working directory, and a call made from the scratch directory gives that run its own broker and state.
