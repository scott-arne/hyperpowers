## 4. Interpret — severity mapping

Map Codex severities to Hyperpowers' vocabulary:

| Codex | Hyperpowers | Blocking? |
|-------|-------------|-----------|
| critical | Critical | yes |
| high | Important | yes |
| medium / low | Minor | no |

**Blocking = Critical + Important.** Minor findings are noted, not fixed in the loop; a skill with default settlement rules still decides each one by them, so a trivial one is fixed at once, outside the loop (subagent-driven-development's fix-loop.md). In round two or later of a code review, a new finding in a mechanism an earlier round already fixed is recorded as a Minor unless it is reachable in the supported setup. The dossier's `## Supported setup` section states that setup.

## 4b. Completion check — incomplete is not approval

A Codex result has three outcomes, not two: *approve*, *blocking findings*, and
**incomplete**. An incomplete result carries no verdict and must never be read as
approval or as "no findings."

**Mechanical normalization — the only approval authority.** `gate-run` (gate-lenses.md) writes each
captured result (the foreground `task` stdout, or `result <job-id> --json` output) to `GATE_DIR/lens-<name>-capture` and runs the command that follows on each; you run it only on a capture you re-fetch in recovery. `gate-run` prints one line, `gate-run: round=<R> lenses=<n> verdict=<approved|blocking|incomplete> blocking=<count> file=<path>`, whose `verdict=` is the round's merge (the rule in this section) and `blocking=` the blocking findings of the lenses that returned; it exits 0 when the round ran, 1 when nothing launched or the verdicts file could not be written (the line still says `incomplete`, and a file left at that path is not this round's), and 2 on a usage error
to fix before re-running. The command it runs:

```bash
bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/verdict-normalize" "$GATE_DIR/<captured-output-file>"
```

Round-1 captures (every lens, dossier-backed or fallback) add `--require-coverage` to this command; re-review rounds run it without the flag.

**Round-1 lens captures.** Every round-1 capture is normalized with `verdict-normalize --require-coverage` — the coverage floor is part of the approval authority. `gate-run` captures each lens's output to its own file in `GATE_DIR` and normalizes each:

```bash
bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/verdict-normalize" --require-coverage "$GATE_DIR/lens-<name>-capture"
```

The round's verdict merges fail-closed (`gate-run`'s `verdict=` is this merge before any recovery): ALL lenses `approved` → the round is approved. ANY lens
`incomplete` — after per-lens recovery (the bounded re-fetch below, plus at most one relaunch of
THAT lens if the failure looked transient, run as one more `gate-run` call with that lens's `--prompt` alone after renaming the first call's verdicts file, the two files' lens verdicts then merged by this rule) — → the round is incomplete: surviving lenses' blocking
findings still enter the round ledger as actionable work, but nothing approves. Otherwise → blocking.
Deduplicate findings into the ONE round ledger: same file/section + same defect = ONE merged entry
— never one entry per lens — written once with every reporting lens's tag appended, e.g. `[lens:
correctness] [lens: contracts-and-integration]`; every entry carries its source tag `[lens: <name>]`
(plus `[out-of-lane]` where the lens said so). Re-review rounds normalize their single capture
WITHOUT the flag, exactly as today. Two findings are the same defect when they cite the same file and the same offending code AND describe the same failure: the same violated requirement, trigger, and bad outcome. Titles and line numbers do not decide it: each lens phrases a title differently and line numbers drift, but the quoted evidence and the failure do not. Location alone is not identity: one fragment can carry two independent defects, and those stay separate. When entries merge, the strictest severity survives.

Its tri-state `.result` is the review outcome: `approved`, `blocking`, or
`incomplete`. Only a `verdict-normalize` result of `approved` counts as
approval — never your own reading of the raw output, and never the absence
of output. On `approved` reached through a `needs-attention` verdict, the capture carries medium/low notes: read them and record each in the round ledger (and in the skill's Minor ledger, if it keeps one) before treating the round as converged. On `blocking`, read the raw findings text as usual to do the
fixing; normalization gates only the decision. On `incomplete`, follow the
recovery steps below, re-capture, and re-normalize; if it remains
`incomplete`, surface "Codex review did not complete — not an approval."

**Why this matters (grounding).** Within the companion, `adversarial-review` is
**foreground-only**: `handleReviewCommand` always calls `runForegroundCommand`,
and the review command's own `--wait`/`--background` flags are parsed but
ignored. The background path for code gates therefore comes from the harness
side — `gate-run`'s child launches, run as a tracked job (gate-lenses.md) — and it is required, not optional. If the
review is instead run as a plain blocking call and the harness command timeout
kills it, the companion process dies mid-turn and never writes a terminal job
state: the job record stays `running` with a dead worker, `status <job-id>
--wait` burns its full deadline, and `result` refuses forever. No recovery can
conjure the verdict in that case; prevention (the detached launch) is the
mitigation. The 240 s `waitTimedOut` deadline belongs to `status --wait` —
hitting it is not a review failure, just the cue to issue the next watch call.

**A review result is incomplete when any hold:**

- the background launch exits non-zero, or its job never appears in
  `status --json`,
- `gate-run`'s `--budget` is spent with `.job.status` still `queued`/`running`,
- a document lens's foreground `task` call is stopped by `gate-run`'s `--budget`
  before returning, or exits non-zero,
- the `--json` payload has no terminal verdict / no structured `result` payload
  (`.storedJob.result.result` null — check `.storedJob.result.parseError` for a
  schema-compliance failure that still exits 0),
- the rendered text reads as in-progress ("still verifying", "continuing to
  review", partial findings with no verdict).

**Required handling:**

1. Do not interpret an incomplete result as approval, and do not interpret it as findings — `verdict-normalize` returns `incomplete` for exactly this case, and only `approved` exits the gate.
2. Recover best-effort, bounded. When `gate-run` could not write the verdicts file, the lens captures stay in `GATE_DIR` and `gate-run`'s stderr names the failure: recover from those.
   - **Code gates:** `gate-run` *is* the recovery path for a slow job — it keeps waiting on every job id
     across as many `gate-wait` calls as its `--budget` allows, and the verdicts file keeps each lens's job id. A lens whose `result <job-id>
     --json` call failed (the job store has lost entries) gets one re-fetch of that call into a fresh capture, normalized with this section's command.
     A job still running when the budget ended was cancelled by `gate-run`, and a lens whose job id never appeared has no job: either way the worker
     was stalled, dead or never registered, so read that lens's launch output in `GATE_DIR`,
     run `status <job-id> --json` one final time when it has an id,
     and stop — relaunch that lens at most once, and only if
     the failure looked transient. If the job id was lost, find it again with
     `status --json`, whose snapshot exposes `running` (active jobs),
     `latestFinished`, and `recent` (each job carries `id` and
     `jobClass: "review"`) — there is no flat `jobs[]` array.
   - **Document gates:** a lens's foreground `task` call inside `gate-run` returned without a verdict.
     Check `status --json` for a completed job holding the result
     (`result <job-id> --json`); if none, relaunch that lens once through `gate-run`, as the merge rule in this section says,
     waiting on it as gate-setup.md says, if the failure looked
     transient, otherwise surface it.
   - The authoritative signals everywhere are `.job.status` (`queued`/`running` = not done; `completed`/`failed`/`cancelled` = terminal) for job lifecycle, and the captured result file + `verdict-normalize` for the review outcome. The raw review text for reading findings remains at `.storedJob.result.rawOutput` or `.storedJob.result.codex.stdout`. Do not hand-roll a `sleep`-then-re-query loop; `status <job-id> --wait --json` is the condition-based primitive (2 s interval, 240 s deadline by default) and returns as soon as Codex is done; agents reach it through `gate-run`, which runs `gate-wait` over every job of the round. A wait cycle is not a review round — it does not consume the §5 convergence/backstop budget.
3. If still incomplete after the bounded recovery, hand back to the user as
   "Codex review did not complete (still running / aborted before verdict)" —
   never silently pass. Like every other gate failure this degrades to "no Codex
   review," not "Codex approved."
   Before continuing past an unrecovered incomplete, record it durably (code
   gates with the range; document gates without):

   ```bash
   bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/ungated-ledger" append --class incomplete-review --gate <spec|plan|task|final|adhoc> [--base <BASE sha> --head "$(git rev-parse HEAD)"] --status incomplete --gate-dir "$GATE_DIR" --note "review did not complete"
   ```

The companion itself offers no working `--background` for `adversarial-review`;
`gate-run`'s child launches, started as a tracked job, supply the background path from the harness side.
A plain blocking call turns any harness timeout into an unrecoverable lost
review — that is why the detached launch is the required form, not an
optimization.

Document gates (spec/plan) need none of the job-id machinery: `gate-run` runs `task` in
its own foreground for each lens, and that call blocks and returns the
verdict inline. Do not add
`--background` and do not poll beyond the round's one blocking wait (gate-setup.md) — backgrounding a document review only replaces a
clean blocking call with a detached worker you then have to chase through
`status`/`result`. If you ever do need a job's terminal state, use
`bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/gate-wait" --codex-path <CODEX_PATH> <job-id>` (outside the shell sandbox, and with the install passed as the flag rather than a `CODEX_PATH=…` prefix), never a blind `sleep`.

> **Red Flag — Never** treat an unfinished, timed-out, or "still verifying"
> Codex result as "no findings" / approval. Incomplete is not a pass. Recover via
> `status`/`result` or surface it — do not infer a verdict Codex did not give.

> **Red Flag — Never** background a document review, and never `sleep`-then-poll
> for any Codex result. Foreground `task` returns the verdict inline, and a round
> is awaited with one blocking `tracked-job wait <jobdir> --max-ms 540000` (or `wait-exit <file> --max-ms 540000`) call, repeated only while it prints `running`, that returns the instant `gate-run` is
> done. A blind wait-then-poll burns wall-clock and risks reading a verdict
> before it exists.

> **Red Flag — Never** launch a code review and move on (or fall idle) while it
> runs. The wait in gate-setup.md keeps a blocking wait on `gate-run` in the
> foreground for the whole review — launch-and-forget hides that work is in
> flight and risks acting before the verdict exists.

> **Red Flag — Never** launch `adversarial-review` without a passing `base-ref-ok`
> on the exact base you pass. A bad base does not fail fast — it orphans the
> review as `running` forever with no verdict.

> **Red Flag — Never** derive approval yourself from raw companion output:
> only a `verdict-normalize` result of `approved` counts as approval. If the
> script says `incomplete`, there is no verdict, no matter how finished the
> raw text looks.

