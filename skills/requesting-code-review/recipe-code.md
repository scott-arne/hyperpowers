**Code reviews — one `gate-run` call per round, waited on in the foreground.** Every companion call in this file is the whole Bash command, run with the sandbox off from the repo or worktree root, with `$CODEX_PATH` and every other path pasted in literally — §1 of gate-preflight.md has the reason; `gate-run` makes a round's companion calls for you. The three code
recipes below all use `adversarial-review`, which the companion runs as one
long turn (typically 2–5 minutes, sometimes 10+). Never run it as a plain
blocking shell call: if the harness command timeout kills that call, the
companion dies mid-turn and never writes a terminal job state — the job is
orphaned as `running`, `result` refuses it forever, and the verdict is
unrecoverable except by a full re-run. Instead:

1. **Put the focus string in the prompt files.** `gate-run` passes each prompt file's whole content as that launch's `adversarial-review` focus, so each lens's
   `lens-<name>-prompt.md` (round 1) and the one re-review prompt file (rounds 2+) carry this file's complete focus string for the gate, as gate-lenses.md says.
2. **Run the round with one `gate-run` call** (gate-lenses.md has its shape) with `--gate <task|final|adhoc>` and `--base <BASE_SHA>`: the whole Bash command, outside the
   shell sandbox, the install passed with `--codex-path` (never a `CODEX_PATH=…` prefix), started as a tracked job and waited on as gate-setup.md says; a re-review round passes its one prompt as `--prompt rereview=<file>`.
   It runs `base-ref-ok` on the base first and launches nothing when that fails; otherwise it launches each lens as its own child process, so no harness
   timeout can reach the companion, reads its job id from `status --json` (the running review job carrying that launch's process id) before launching the next,
   waits until every launch has exited or `--budget` is spent, cancels a review still running then,
   writes each launch's output to `GATE_DIR/lens-<name>-capture`, and normalizes it with `verdict-normalize`. A lens fails closed to `incomplete` when its launch
   exits non-zero, prints no review payload, or is still running at the budget. A job id that never appears stops nothing: the job store loses entries when reviews run side by side.
3. **Watch in the foreground — never idle.** Block on the job's wait call (`tracked-job wait`, or `wait-exit` without an SDD ledger) until `gate-run` has exited:
   each wait call ends at its own bound (600000 ms at most) while the round runs on in its job, so on `running` issue the next wait call at once.
   Never launch `adversarial-review`, run `gate-wait` or `result`, or call `status <job-id> --wait` yourself for a round: `gate-run` does the waiting and the collecting, and a launch of yours beside it could be taken for a lens's job.
   `gate-run`'s stderr names what stopped it (a refused base, a missing companion); companion errors collect in `GATE_DIR/round-<R>-companion.stderr`, and each lens's launch output in `GATE_DIR/lens-<name>-launch`.
   A wait call that returns `running` is not a review round: it does not consume the §5 convergence/backstop budget.
   While the review runs, the session must always be inside one of these
   blocking watch calls — never `sleep`, never fire-and-forget and move on.
   This keeps the session visibly working in harness UIs and the wait
   interruptible, while the review itself is immune to any single call being
   killed.
4. **Read the verdict.** `gate-run` prints one line in the job's `out.log` (or the round log), `gate-run: round=<R> lenses=<n> verdict=<approved|blocking|incomplete> blocking=<count> file=<path>`: `verdict=` is the round's fail-closed merge from gate-findings.md §4b, and the verdicts file holds each lens's verdict, reason, job id and findings; the raw review text for reading findings remains at `.storedJob.result.rawOutput` in each capture.

`gate-run`'s `--budget` caps the watch (default 1200 s, about 20 minutes; at most 1500). If a job is
still not terminal then, its lens is incomplete per §4b — `gate-run` has already
cancelled the job to stop the stalled worker — and never read the absence of a
verdict as approval.

**Base validation — required before every `adversarial-review` launch.** Run:

```bash
bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/base-ref-ok" <BASE_SHA>
```

If it prints `"ok":true`, use `.resolvedBase` as the launch base. If
`"ok":false`, do NOT launch: an invalid base (empty-tree hash, no merge-base,
base==HEAD, unresolvable ref) makes the companion's merge-base fatal mid-job
and orphans the review as `running` forever. Fix the base (common causes:
wrong branch name, an unborn branch, a recorded SHA from a different
worktree) and re-validate; if it cannot be fixed, degrade with the reason —
"Codex review skipped: invalid review base (<reason>)."

**Per-task code** — use `adversarial-review` so Codex sees the diff and the
task-scoped context:

```bash
node "$CODEX_PATH/scripts/codex-companion.mjs" adversarial-review --base <BASE_SHA> --json "Task-scoped review. Requirements: <TASK_BRIEF_PATH>. Implementer report: <IMPLEMENTER_REPORT_PATH>. Review package: <REVIEW_PACKAGE_PATH>. Global constraints: <GLOBAL_CONSTRAINTS_PATH>. Review for task compliance and code quality. Severity is scoped to what this diff causes: critical or high means a defect the change introduces — in its changed lines, in an unchanged caller it breaks, or in a requirement it was asked to meet and omits — that yields a wrong result, a crash, data loss, or a reachable security hole. An untested path is medium unless the requirements named that test as a deliverable. Naming, style, and speculative hardening are low. You are a stateless reviewer for this request only; do not load or read skill bootstraps or skills. Do not edit anything."
```

`<BASE_SHA>` is the recorded task base from before the implementer was
dispatched. Apart from the severity calibration, the focus text stays short because the task brief, implementer
report, review package, and global constraints carry the real context.

**Tier applicability (SDD tasks only).** Per-task code gates run for
standard- and high-tier tasks. An SDD task whose EFFECTIVE tier is low —
declared at plan time, never lowered at
dispatch, with no escalation trigger fired — or one whose gate your human partner told you to skip (SDD's risk-tiers.md, which records that skip its own way) skips this gate entirely:
record a tier's skip with `bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/ungated-ledger" append --class tier-skip --gate task --base <TASK_BASE> --head <HEAD> --tier-declared low --tier-effective low --note "Task N: <rationale>"` and move on; the Claude task reviewer and the final whole-branch gates never tier off. Ad-hoc code-review requests have no tier and always run.
Within SDD's per-task loop, gate rounds count against the task's shared five-round fix cap; the scoped re-review (not a full task-reviewer re-run) precedes each Codex re-round.

**Final whole-branch code** — use `adversarial-review` over the branch range and
point Codex at the final-review inputs:

```bash
node "$CODEX_PATH/scripts/codex-companion.mjs" adversarial-review --base <MERGE_BASE_SHA> --json "Final whole-branch review. Branch review package: <BRANCH_REVIEW_PACKAGE_PATH>. Plan or requirements: <PLAN_OR_REQUIREMENTS_PATH>. Minor findings ledger, if present: <MINOR_LEDGER_PATH>. Tier-skip summary, if any: <TIER_SKIPS_PATH>. Review for correctness, requirements coverage, integration risk, and code quality. Severity is scoped to what this diff causes: critical or high means a defect the change introduces — in its changed lines, in an unchanged caller it breaks, or in a requirement it was asked to meet and omits — that yields a wrong result, a crash, data loss, or a reachable security hole. An untested path is medium unless the requirements named that test as a deliverable. Naming, style, and speculative hardening are low. You are a stateless reviewer for this request only; do not load or read skill bootstraps or skills. Do not edit anything."
```

When any task skipped its per-task gate, pass the tier-skip summary file as <TIER_SKIPS_PATH> AND include it among the final dossier's --adjudications inputs, so both the prompt and the delivered dossier carry it.

**Code-review requests** — use `adversarial-review` over the same range the
Claude reviewer used. If the requirements are a file, pass the file path; if
they are short text, include that text in the focus string.

```bash
node "$CODEX_PATH/scripts/codex-companion.mjs" adversarial-review --base <BASE_SHA> --json "Code review. Requirements or review context: <PLAN_OR_REQUIREMENTS_CONTEXT>. Review for correctness, requirements alignment, integration risk, and code quality. Severity is scoped to what this diff causes: critical or high means a defect the change introduces — in its changed lines, in an unchanged caller it breaks, or in a requirement it was asked to meet and omits — that yields a wrong result, a crash, data loss, or a reachable security hole. An untested path is medium unless the requirements named that test as a deliverable. Naming, style, and speculative hardening are low. You are a stateless reviewer for this request only; do not load or read skill bootstraps or skills. Do not edit anything."
```
