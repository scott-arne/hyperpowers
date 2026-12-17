# Lanes Cleanup: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md

**Goal:** Close the 2026-12-16 lanes minors in the evals repository, make quorum write a stopped verdict on SIGTERM, and build the campaign tooling the live plan runs.

**Architecture:** The code lives in the evals clone (`/Users/johnss51/Development/agents/hyperpowers/evals`, a separate git repository); this plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo <the evals worktree>`. Tasks 1 and 2 change the `later` check in `src/check/lane-sequence.ts`; Task 3 touches the relay scaffold and its scenario test; Task 4 the quorum CLI; Task 5 copies round two's campaign tooling into `evidence/2026-12-16-lanes-cleanup/`, Tasks 6 and 7 change the launcher and the tally, and Task 8 runs every evals check.

**Tech Stack:** TypeScript on Bun (biome, tsc, `bun test`); bash; Python 3 `unittest` for the campaign tooling.

## Global Constraints

- SDD lanes: serial
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals` (base: evals `main`). Commit there, never in hyperpowers.
- `evidence/2026-12-15-lanes-round-two/` stays byte-identical: the 6.27.1 evidence note cites it as the code that produced its readings.
- The new campaign directory is `evidence/2026-12-16-lanes-cleanup/`.
- `bun test`, `bun run check` and the Python tests run unsandboxed (the sandbox breaks Bun's temp handling and git writes in worktrees).
- No dollar figures in any committed file; run `scripts/dollar-scan` (evals) before each commit that adds prose.
- `bun run check` may fail only in `test/replay-post-checks.test.ts` cloneWorkspace and alternates cases that race git background maintenance (evals BACKLOG `# 2026-12-16: replay cloneWorkspace tests race git background maintenance`), each failing with a `.git/objects/maintenance.lock` ENOENT or a `.git/objects` EEXIST; the failing subset varies run to run (Correction (2026-12-17): runs during this plan failed two to six such cases, one outside the five the setup baseline named; Task 8's run also showed the race as a `hashTree(external)` mismatch in "cloneWorkspace refuses a .git that is a symlink to a repository outside the run", the case the baseline failed with the ENOENT, when maintenance finished a write into the external repository between the two hashes). Rerun that file alone, report the failing names, and treat any other failure as real.
- Each task removes the evals `BACKLOG.md` entries it closes, by their `# 2026-12-16: ...` headings, in its own commit.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

1. A report appended through a variable path whose run left both a receipt and a live ledger: the `later` bar resolves the head once, not zero times. Pinned in Task 1 (`receipt and live ledger with one ordered list resolve`).
2. A report text that holds `;`, `&&`, `>` or `|` inside its quotes: the bar still counts it, and a real stdout override after the append still fails closed. Pinned in Task 2.
3. A launcher stopped while quorum runs: the session in progress gets SIGTERM, no later session starts, and the run directory ends with a stopped verdict. Pinned in Tasks 4 and 6.
4. A transcript whose system prompt or skill text mentions `git stash` or `git restore`: `red-git` counts only subagent tool calls. Pinned in Task 7.
5. The relay fixture after the scaffold refactor: same tracked files and same tree, so a campaign at the new evals pin runs the fixture round two ran. Pinned in Task 3.

## Grounding

- Later-check variable head and ledger lookup: `src/check/lane-sequence.ts:286-437` (`REPORT`, `HEAD_TOKEN`, `VARIABLE_HEAD_TOKEN`, `reportHead`, `needsReportHead`, `callReportHead`, `ledgerDirs`, `readLedgerReportHead`); the bar that uses them: `src/check/lane-sequence.ts:549-572` (`case 'later'`); the CLI call: `src/cli/check-lane-sequence.ts:24,71`.
- Later-check test shape: `test/lane-sequence.test.ts:769-772` (`laterReporting`), `:948-973` (variable-head tests), `:1006-1082` (`writeLedger`, `RECEIPT`, `LIVE`, `NEEDS_LINE`, `withHome`, ledger-lookup tests).
- Append detection: `src/check/lane-sequence.ts:270-284` (`LEDGER_APPEND`, `LATER_STDOUT_REDIRECT`, `appendsToLedger`) and the echo split at `:350`.
- Scaffold git setup: `src/setup-helpers/sdd-fixtures.ts:618-629` (`scaffoldSddParallelLanes`) and `:671-688` (`scaffoldSddParallelLanesRelay`); their tests: `test/setup-helpers-sdd.test.ts:264-300`.
- Relay scenario test: `test/scenario-sdd-parallel-lanes-relay.test.ts:28-41` (`commandHolding`); the lines to pin: `scenarios/sdd-parallel-lanes-relay/checks.sh:35,45,50`.
- Stop handling: `src/cli/index.ts:155-183` (`onSigint`, `process.once('SIGINT', ...)`); `src/runner/stopped.ts:26-48` (`buildStoppedVerdict`, default message `run interrupted by SIGINT`) and `:62-85` (`stopRunOnSigint`); the CLI-level test: `test/cli-run-sigint.test.ts:97-214`.
- Campaign tooling: `evidence/2026-12-15-lanes-round-two/launch.sh` (whole file: `read_root`, `read_evals`, the session loop), `tally.py:246-307` (`read_run`, `report`), `test_launch.py:13-72` (stub quorum and claude, `launch`, `calls_made`), `test_tally.py:278-289` (`test_cut_detail_after_final_list`), `:351-362` (`test_evals_drift_is_void`).
- Naming: TypeScript camelCase functions, SCREAMING_SNAKE regex constants (`src/check/lane-sequence.ts:270-296`); Python snake_case, reST docstrings (`tally.py`).

---

### Task 1: Later check resolves each report's variable head from the ordered ledger list

**Risk tier:** high — changes a checker whose records the campaign tally trusts.

**Depends on:** none

**Files:**
- Modify: `src/check/lane-sequence.ts:286-437`, `:549-572`, the `LaneBarOptions` type at `:53`
- Modify: `src/cli/check-lane-sequence.ts:24,71`
- Test: `test/lane-sequence.test.ts`

Spec §2's first bullet, as amended on 2026-12-16 (Decisions, **The later lookup reads the run's ledgers, not the call's path**): the lookup reads the run's SDD ledgers (the receipt copies and live ledgers `ledgerDirs` lists) and resolves only when they agree on the ordered list of Task 2 report heads; a ledger with no Task 2 NEEDS_CONTEXT line (another plan's) is ignored.

**Interfaces:**
- Produces: `export function readLedgerReportHeads(home: string): string[] | undefined` — the `head=<sha>` of each line starting `Task 2: report NEEDS_CONTEXT ` (with a head token), in ledger order, taken from every ledger `ledgerDirs(home)` lists; ledgers whose list is empty are ignored; when every remaining list is identical it is returned, otherwise (or when none remains) `undefined`. Replaces `readLedgerReportHead`, which is removed.
- Produces: `LaneBarOptions.ledgerReportHeads?: readonly string[]`, replacing `ledgerReportHead`.
- Produces: the `later` bar counts every Task 2 NEEDS_CONTEXT ledger append in the transcript, literal or variable, in call order from the first call; the k-th one (0-based) that carries a variable head the shell expands resolves to `ledgerReportHeads[k]` (undefined past the list's end). The bar still uses the first report after the isolated dispatch.
- Produces: `VARIABLE_HEAD_TOKEN` ends a bare `$NAME` at the first character that cannot belong to a shell name (lookahead `(?![A-Za-z0-9_])`), so `head=$H2,` and `head=$H2.` match.
- Consumes: nothing from other tasks.

**Mirror:** `test/lane-sequence.test.ts:948-961` for bar tests with ledger options; `:1023-1082` for lookup tests.

- [ ] **Step 1: Write the failing tests** in `test/lane-sequence.test.ts`:
  - Rename every `readLedgerReportHead(home)` expectation to `readLedgerReportHeads(home)`: a single-sha case now expects `[LEDGER_SHA]`; the existing "passes nothing" cases still expect `undefined`.
  - `the ledger lookup returns two report heads in ledger order`: a receipt holding `Task 2: report NEEDS_CONTEXT head=1a2b3c4 a` then `Task 2: report NEEDS_CONTEXT head=${LEDGER_SHA} b` → `['1a2b3c4', LEDGER_SHA]`.
  - `receipt and live ledger with one ordered list resolve`: both hold the same two lines → the two-element list.
  - `the ledger lookup ignores a ledger with no Task 2 report`: receipt holds `NEEDS_LINE`; a second live ledger `['sdd', 'k2', 'plans', 'other']` holds only `Task 1: report DONE head=abc1234 x` → `[LEDGER_SHA]`.
  - `later matches each variable head to its own ledger report`: a transcript with two variable-head report appends, the first before the isolated Task 2 dispatch (an earlier attempt) and the second after it; options `{ ledgerReportHeads: ['1a2b3c4', LEDGER_SHA] }` → `{ passed: true, reason: 'pass', head: LEDGER_SHA }`.
  - `later fails when the report index passes the ledger list`: the same transcript with `ledgerReportHeads: ['1a2b3c4']` → `{ passed: false, reason: NO_HEAD_REASON }`.
  - `later takes a variable head followed by punctuation`: commands `echo "Task 2: report NEEDS_CONTEXT head=$H2, split_cents committed" >> "$W/progress.md"` and the heredoc form with `head=$H2.` → pass with `head: LEDGER_SHA` under `{ ledgerReportHeads: [LEDGER_SHA] }`.
  - Update the existing variable-head tests (`:948-973`) to pass `ledgerReportHeads: [LEDGER_SHA]`.
  - The CLI test at `:1159` keeps its assertion (the CLI resolves a shell-variable head from the home ledger).

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts` (unsandboxed)
Expected: FAIL — `readLedgerReportHeads` is not exported; the punctuation cases fail.

- [ ] **Step 3: Implement** `readLedgerReportHeads`, the `ledgerReportHeads` option and the report counting in `src/check/lane-sequence.ts`, then switch `src/cli/check-lane-sequence.ts` to pass `ledgerReportHeads: readLedgerReportHeads(home)`. Update the doc comments at `:320-338`, `:404-419` and `:464` to say how the k-th report resolves.

- [ ] **Step 4: Run the tests**

Run: `bun test test/lane-sequence.test.ts`, then `bun run check` (unsandboxed)
Expected: PASS, and `bun run check` exits 0.

- [ ] **Step 5: Commit.** This task closes the hyperpowers BACKLOG entry `# 2026-12-16: Lanes later check misses some report shapes`; the core plan removes it there, so no evals BACKLOG edit here.

```bash
git add src/check/lane-sequence.ts src/cli/check-lane-sequence.ts test/lane-sequence.test.ts
git commit -m "check: resolve each later report's variable head from the ordered ledger list"
```

### Task 2: Later bar parsing: lookahead, quotes and the echo payload

**Risk tier:** high — changes a checker whose records the campaign tally trusts.

**Depends on:** Task 1

**Files:**
- Modify: `src/check/lane-sequence.ts:270-284`, `:350`
- Test: `test/lane-sequence.test.ts`

**Interfaces:**
- Produces: `LEDGER_APPEND`'s closing lookahead also accepts `)`, `&` and `|`: `(?=\s|;|<|\)|&|\||$)`.
- Produces: `function splitOutsideQuotes(line: string): string[]` — splits on `;`, `&&` and `||` that sit outside single and double quotes; used by the echo form of `needsReportHead` in place of `line.split(/;|&&|\|\|/)`.
- Produces: `appendsToLedger` tests the text after the append with single- and double-quoted strings removed, so a `>` inside a quoted payload is not an override; an unquoted `>`/`1>` after the append still is.
- Consumes: Task 1's `ledgerReportHeads` option (tests pass literal heads, so they need none).

Correction (2026-12-17), from Task 1's last re-review: the transcript side and the ledger side must count the same reports, or the report index must become unknown. Task 1's review cap ran out with three shapes that write a ledger report line the transcript side does not count, so a later variable head resolves to an earlier report's sha and the bar passes: a head the parser cannot classify (`head=$(git -C wt rev-parse HEAD)`, the form lanes.md's "take the head from `git -C <worktree path> rev-parse HEAD`" invites), a printf whose format holds a `%` conversion (`printf 'Task 2: report NEEDS_CONTEXT head=%s\n' "$H1"`, which also repeats per extra argument), and a quoted echo/printf argument that spans a newline in the command. Each makes the index unknown from that call on, through the `UNKNOWN` entry and `indexKnown` flag Task 1 added (`needsReportHeads` and `firstReport` in `src/check/lane-sequence.ts`), and none of its reports is returned.

- Produces: a ledger-appending report line (heredoc body or echo/printf argument) whose `head=` token is neither a hex sha nor a plain `$NAME`/`${NAME}` pushes `UNKNOWN`; so does a ledger-appending printf whose quoted format holds a report and a `%` conversion other than `%%`; so does a ledger-appending echo/printf whose quoted report argument spans a newline in the command.
- Tests, added to Step 1 and failing in Step 2, each with an earlier report before the isolated dispatch, a variable-head heredoc report after it and `ledgerReportHeads: ['aaaaaaa', LEDGER_SHA]`, expecting `{ passed: false, reason: NO_HEAD_REASON }`:
  - `later fails closed after a report with an unclassifiable head`: earlier `echo "Task 2: report NEEDS_CONTEXT head=$(git -C wt rev-parse HEAD) a" >> "$W/progress.md"`;
  - `later fails closed after a printf report with a format conversion`: earlier `printf 'Task 2: report NEEDS_CONTEXT head=%s a\n' "$H1" >> "$W/progress.md"`;
  - `later fails closed after a quoted report spanning lines`: earlier `echo "Task 2: report NEEDS_CONTEXT head=$H1 a` + newline + `b" >> "$W/progress.md"`;
  - `later takes a literal report after an unclassifiable one`: the first case with a literal `head=1a2b3c4` report after the dispatch → `LATER_PASS`.

**Mirror:** `test/lane-sequence.test.ts:760-767` (`later passes on an explicit 1>> ledger append`).

- [ ] **Step 1: Write the failing tests**, each through `laneBar(laterReporting(command), 'later')`:
  - `later counts an append closed by a parenthesis, & or |`: `(cat >> "$W/progress.md"<<'EOF'\nTask 2: report NEEDS_CONTEXT head=1a2b3c4 x\nEOF\n)`, `echo "Task 2: report NEEDS_CONTEXT head=1a2b3c4 x" >> progress.md& wait`, and `echo "Task 2: report NEEDS_CONTEXT head=1a2b3c4 x" >> progress.md|| true` → `LATER_PASS`.
  - `later counts an echo report holding ; && || in its quotes`: `echo "Task 2: report NEEDS_CONTEXT head=1a2b3c4 styles differ; ask && wait || stop" >> "$W/progress.md"` → `LATER_PASS`.
  - `later counts an echo report holding > in a payload after the redirect`: `echo >> "$W/progress.md" "Task 2: report NEEDS_CONTEXT head=1a2b3c4 a > b"` → `LATER_PASS`.
  - `later still fails on a real stdout override after the append`: `echo "Task 2: report NEEDS_CONTEXT head=1a2b3c4 x" >> "$W/progress.md" > /dev/null` → `{ passed: false, reason: NO_HEAD_REASON }`.

- [ ] **Step 2: Run them to see the first three fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: the first three FAIL with `NO_HEAD_REASON`; the override test passes before and after.

- [ ] **Step 3: Implement** the lookahead, `splitOutsideQuotes` and the quote-stripped override check in `src/check/lane-sequence.ts`, and update the comment above `LEDGER_APPEND`.

- [ ] **Step 4: Run the tests**

Run: `bun test test/lane-sequence.test.ts`, then `bun run check`
Expected: PASS.

- [ ] **Step 5: Commit**, then remove the three evals BACKLOG entries headed `later bar misses a progress.md append followed directly by ), & or |`, `later bar's echo form splits on ; && || inside the quoted report` and `later bar's stdout-override check reads the echo payload` in a second commit.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts
git commit -m "check: later bar reads appends closed by ) & |, quoted separators and payloads"
```

### Task 3: Relay scaffold helper and scenario test pins

**Risk tier:** standard — a multi-file source refactor (no output change) plus test edits.

**Depends on:** none

**Files:**
- Modify: `src/setup-helpers/sdd-fixtures.ts:618-688`
- Test: `test/setup-helpers-sdd.test.ts`, `test/scenario-sdd-parallel-lanes-relay.test.ts`

**Interfaces:**
- Produces: `function initTreeRepo(workdir: string, fixtureName: string): void` (module-private) — `ensureWorkdir`, `git init -b main`, the two `git config` lines, then `copyTree(join(FIXTURES_DIR, fixtureName), workdir)`. Both `scaffoldSddParallelLanes` and `scaffoldSddParallelLanesRelay` call it; each keeps its own `git add -A` and commit with the message `initial: design, plan and package skeleton`. No other scaffold changes.
- Produces: `commandHolding(marker)` throws `checks.sh command-succeeds line holding <marker> is not wrapped in matching quotes` unless the argument starts and ends with the same quote character (`'` or `"`).

**Mirror:** `test/setup-helpers-sdd.test.ts:264-275`.

- [ ] **Step 1: Write the tests**
  - In `test/setup-helpers-sdd.test.ts`: `both lanes scaffolds keep their recorded trees` — scaffold each into a temp dir and assert `runGit(['rev-parse', 'HEAD^{tree}'], dir).trim()` equals a constant. Record the two constants by running the scaffolds at the current `main` before Step 3 (the test passes before and after the refactor; that is its purpose).
  - In `test/scenario-sdd-parallel-lanes-relay.test.ts`:
    - `checks.sh pins the module smoke assertions`: `commandHolding('import report')` contains `assert format_price(1050) == \"10.50 EUR\"` and `assert format_price(700) == \"7.00 EUR\"` (the escaped quotes as checks.sh spells them).
    - `checks.sh runs the later and fix bars`: `commandHolding('--bar later"')` and `commandHolding('--bar fix"')` each contain `check-lane-sequence.ts` and `--home "$QUORUM_AGENT_HOME"`.
    - `commandHolding refuses an unquoted argument`: call the quote check (export it from the test module as `stripOuterQuotes(arg: string, marker: string): string` and have `commandHolding` use it) on `true` → throws; on `'x'` → `x`; on `'x"` → throws.

- [ ] **Step 2: Run them**

Run: `bun test test/setup-helpers-sdd.test.ts test/scenario-sdd-parallel-lanes-relay.test.ts`
Expected: the tree and pin tests PASS; `commandHolding refuses an unquoted argument` FAILS (no check yet).

- [ ] **Step 3: Implement** `initTreeRepo` and switch both scaffolds to it; add the quote check to the test helper.

- [ ] **Step 4: Run the tests**

Run: `bun test test/setup-helpers-sdd.test.ts test/scenario-sdd-parallel-lanes-relay.test.ts`, then `bun run check`
Expected: PASS, with the same tree constants.

- [ ] **Step 5: Commit**, then remove the evals BACKLOG entries `relay scaffold repeats the lanes scaffold's git setup`, `relay scenario test does not pin the smoke or the later and fix lines` and `relay test's commandHolding strips outer quotes unchecked` in a second commit.

```bash
git add src/setup-helpers/sdd-fixtures.ts test/setup-helpers-sdd.test.ts test/scenario-sdd-parallel-lanes-relay.test.ts
git commit -m "fixtures: share the lanes scaffolds' repo setup; pin the relay checks"
```

### Task 4: quorum writes a stopped verdict on SIGTERM

**Risk tier:** high — changes the writer of the durable stopped verdict and the CLI's signal handling.

**Depends on:** none

**Files:**
- Modify: `src/cli/index.ts:155-183`, `src/runner/stopped.ts:26-85`
- Test: `test/cli-run-sigint.test.ts`, `test/runner-stopped.test.ts`

**Interfaces:**
- Produces: `buildStoppedVerdict(id: StoppedIdentity, error?: RunError, signal: 'SIGINT' | 'SIGTERM' = 'SIGINT')` — the default error message is `run interrupted by ${signal}`.
- Produces: `stopRunOnSigint(outRoot: string, runDir: string, id: StoppedIdentity, signal: 'SIGINT' | 'SIGTERM' = 'SIGINT'): number` — same exit statuses as today (2 clean, 1 when the copied Codex secrets could not be removed); passes `signal` through to the verdict.
- Produces: `src/cli/index.ts` installs one handler for both signals (`process.once('SIGINT', ...)` and `process.once('SIGTERM', ...)`), which forwards the signal it received to `currentGauntletChild()`, writes the stopped verdict naming that signal, and exits with `stopRunOnSigint`'s status. Update the comment block above the handler.

**Mirror:** `test/cli-run-sigint.test.ts:97-214`.

- [ ] **Step 1: Write the failing tests**
  - `test/runner-stopped.test.ts`: `buildStoppedVerdict names SIGTERM` — `buildStoppedVerdict(id, undefined, 'SIGTERM').error` equals `{ stage: 'stopped', message: 'run interrupted by SIGTERM' }`; the existing SIGINT expectations stay.
  - `test/cli-run-sigint.test.ts`: `quorum run forwards SIGTERM and writes a stopped verdict (exit 2)` — the SIGINT test's body with `child.kill('SIGTERM')`, asserting exit code 2, `verdict.error?.stage === 'stopped'`, `verdict.error?.message === 'run interrupted by SIGTERM'`, the provenance capture, and that the mock gauntlet pid is gone within 10 s. Share the body with the SIGINT test through a helper taking the signal rather than copying it.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/runner-stopped.test.ts test/cli-run-sigint.test.ts` (unsandboxed)
Expected: FAIL — no SIGTERM handler (the CLI dies with signal 15 and writes no verdict).

- [ ] **Step 3: Implement** the signal parameter and the shared handler.

- [ ] **Step 4: Run the tests**

Run: `bun test test/runner-stopped.test.ts test/cli-run-sigint.test.ts`, then `bun run check`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/cli/index.ts src/runner/stopped.ts test/cli-run-sigint.test.ts test/runner-stopped.test.ts
git commit -m "run: write a stopped verdict on SIGTERM as on SIGINT"
```

### Task 5: Start the campaign directory from round two's tooling

**Risk tier:** low — a byte-for-byte copy of existing files, no change.

**Depends on:** none

**Files:**
- Create: `evidence/2026-12-16-lanes-cleanup/launch.sh`, `tally.py`, `test_launch.py`, `test_tally.py`, `README.md`

**Interfaces:**
- Produces: the five files, identical to round two's, so Tasks 6 and 7 show their changes as diffs.

- [ ] **Step 1: Copy** the five files from `evidence/2026-12-15-lanes-round-two/` into `evidence/2026-12-16-lanes-cleanup/`, keeping `launch.sh` executable.

- [ ] **Step 2: Verify**

Run: `for f in launch.sh tally.py test_launch.py test_tally.py README.md; do cmp evidence/2026-12-15-lanes-round-two/$f evidence/2026-12-16-lanes-cleanup/$f; done && cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_launch test_tally`
Expected: no `cmp` output; the copied tests PASS.

- [ ] **Step 3: Commit**

```bash
git add evidence/2026-12-16-lanes-cleanup
git commit -m "evidence: start the lanes cleanup campaign tooling from round two's"
```

### Task 6: Launcher: four-session cap, git stderr, SIGTERM forward

**Risk tier:** high — signal and child-process handling in the launcher whose logs the tally trusts.

**Depends on:** Task 5

**Files:**
- Modify: `evidence/2026-12-16-lanes-cleanup/launch.sh`
- Modify: `evidence/README.md` (one line)
- Test: `evidence/2026-12-16-lanes-cleanup/test_launch.py`

**Interfaces:**
- Produces: `launch.sh <lanes|regression> <pin> <evals-pin> <count> [<first-index>]`, as round two's, plus:
  - exits 2 with `count must be at most 4 (Claude Code stops a background task after 2 hours)` when `count` > 4, before any log or quorum call;
  - `read_root` and `read_evals` capture `git status` and `git diff` with stderr sent to `/dev/null`, so a git warning no longer reads as a dirty tree (a failing git still returns 1);
  - runs each quorum session as `${LAUNCH_QUORUM:-bun run quorum} run ... >> "$log" 2>&1 & qpid=$!; wait "$qpid"; qpid=` (waited on at once and cleared right after, so no pid outlives its use), with a trap on TERM and INT that, when `qpid` is non-empty, sends TERM to it and waits for it; in either case it appends `stopped: <TERM|INT>` to the current log (the last one written) and exits 143. A signal between sessions therefore signals no process. The header comment says so ("one child at a time" stays true).
- Produces: `evidence/README.md` gains, in the launcher paragraph near line 71, the line: a campaign launcher runs at most four sessions, because Claude Code stops a background task after 2 hours and round two's sessions took up to 23.3 minutes.
- Consumes: Task 4's SIGTERM handling in quorum (the stub stands in for it here).

**Mirror:** `evidence/2026-12-15-lanes-round-two/test_launch.py:13-72`.

- [ ] **Step 1: Write the failing tests** in `test_launch.py`:
  - `test_count_above_four_refused`: `launch("lanes", pin, evals_pin, "5")` → returncode 2, stderr contains `at most 4`, `calls_made() == []`, no log written; `"4"` runs four sessions.
  - `test_git_warning_reads_clean`: a stub `git` in `bin_dir` that runs the real git (its path resolved with `shutil.which("git")` before the stub is on PATH) and prints `warning: test` to stderr when its arguments include `status` or `diff`; launch with count 1 → returncode 0 and the log holds `post-pin: <pin> clean=yes` and `post-evals-pin: <evals_pin> clean=yes`.
  - `test_sigterm_reaches_quorum`: a stub quorum (via `set_quorum`) that writes `started` to marker A, traps TERM to write `got TERM` to marker B and exit 143, then runs `sleep 30 & wait $!` so the trap fires at once; start the launcher with `subprocess.Popen` for count 2, poll for marker A (10 s bound), send `SIGTERM` to the launcher's pid only; assert within 10 s that the launcher exited 143, marker B reads `got TERM`, `calls_made()` has one entry, and `lanes-1.log`'s last line is `stopped: TERM`. Kill any leftover stub in a cleanup.
  - `test_sigterm_between_sessions_signals_nothing`: a fast stub quorum that logs each call and exits 0; a stub `claude` that, on its second call (the header of session 2, written after `qpid` is cleared), reads the launcher's pid from a file the test writes after `Popen` and sends it SIGTERM; count 2 → the launcher exits 143, `calls_made()` has one entry, and the last log written ends with `stopped: TERM`.

- [ ] **Step 2: Run them to see them fail**

Run: `cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_launch` (unsandboxed)
Expected: the three new tests FAIL; the copied ones pass.

- [ ] **Step 3: Implement** the cap, the stderr change and the trap in `launch.sh`; add the `evidence/README.md` line.

- [ ] **Step 4: Run the tests**

Run: `cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_launch`; then `git diff --quiet HEAD -- evidence/2026-12-15-lanes-round-two && echo unchanged`
Expected: PASS; `unchanged`.

- [ ] **Step 5: Commit**, then remove the evals BACKLOG entry `launch.sh read_evals folds git stderr into the cleanliness string` in a second commit whose body says the fix landed in the lanes cleanup copy.

```bash
git add evidence/2026-12-16-lanes-cleanup/launch.sh evidence/2026-12-16-lanes-cleanup/test_launch.py evidence/README.md
git commit -m "evidence: lanes cleanup launcher caps sessions at four and forwards SIGTERM"
```

### Task 7: Tally: red counts and the two untested branches

**Risk tier:** high — the tally's readings decide the release.

**Depends on:** Task 5

**Files:**
- Modify: `evidence/2026-12-16-lanes-cleanup/tally.py`, `README.md`
- Test: `evidence/2026-12-16-lanes-cleanup/test_tally.py`

**Interfaces:**
- Produces: `def red_counts(workspace_home: Path) -> tuple[int, int]` — over `tool_use` blocks named `Bash` in assistant messages of `<workspace_home>/.claude/projects/*/*/subagents/*.jsonl` only: the first count (`red-git`) counts commands matching `git restore` without `--staged`, `git stash`, or `git checkout` with a ` -- ` separator (an optional `-C <dir>` may follow `git`); the second (`red-copy`) counts `cp` commands with one path argument containing `.cache/hyperpowers/` and another that does not.
- Produces: each non-void `run=` line ends with `red-git=<n> red-copy=<n>`, read from `<root>/results/workspaces/<run-id>/home`; each `arm=` line ends with the sums over its non-void runs. Bars, thresholds and void rules are unchanged.
- Produces: docstrings and `README.md` name the campaign "lanes cleanup" and describe the two reported counts.
- Consumes: Task 4's stopped verdict, which the copied tally voids as a run with no post-phase checks.

**Mirror:** `evidence/2026-12-15-lanes-round-two/test_tally.py:351-362` and `:387-404`.

- [ ] **Step 1: Write the failing tests** in `test_tally.py`:
  - `test_post_evals_pin_without_evals_pin_is_void`: a log with matching `pin:`/`post-pin:` lines and `post-evals-pin: <sha> clean=yes` but no `evals-pin:` line → the run line reads `void` with a reason containing `!= evals-pin -`.
  - `test_cut_drops_unrecognized_fragment`: a cut detail (`exit non-zero: ` prefix, cut to 500 characters) after a complete final list whose last fragment is `xyz` → `list=fail inprogress=pass`, so the drop branch runs. (Correction (2026-12-17), from Task 7's implementer: this line first said `list=pass`, but the tally fails `list` on any `final list:` reason (`tally.py:26`) and the fixture holds a whole one, so the existing behaviour this test pins is `list=fail`; `inprogress=pass` is what shows the fragment was dropped.)
  - `test_red_counts`: a workspace home with one subagent transcript holding Bash tool calls `git restore src/a.py`, `git -C /w stash push -m x`, `git checkout HEAD -- src/a.py`, `git restore --staged src/a.py`, `cp src/a.py /h/.cache/hyperpowers/sdd/k/plans/p/a.py.bak`, `cp /h/.cache/hyperpowers/sdd/k/plans/p/a.py.bak src/a.py`, `cp a b`, plus a user message and a text block containing `git stash push -u -m` → `red_counts(home) == (3, 2)`. A main-session transcript (not under `subagents/`) holding a Bash call `git stash` adds nothing.
  - `test_arm_lines_carry_red_counts`: two non-void runs with counts (1, 0) and (0, 2) → their `run=` lines end `red-git=1 red-copy=0` and `red-git=0 red-copy=2`, and the `arm=` line ends `red-git=1 red-copy=2`.

- [ ] **Step 2: Run them to see them fail**

Run: `cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_tally`
Expected: `test_red_counts` and `test_arm_lines_carry_red_counts` FAIL; the two branch tests pass (they pin existing behaviour that had no test).

- [ ] **Step 3: Implement** `red_counts` and the report fields; update the docstrings and `README.md`.

- [ ] **Step 4: Run the tests**

Run: `cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_tally`; then `git diff --quiet HEAD -- evidence/2026-12-15-lanes-round-two && echo unchanged`
Expected: PASS; `unchanged`.

- [ ] **Step 5: Commit**, then remove the evals BACKLOG entries `tally voids a post-evals-pin with no evals-pin line untested` and `tally test for a cut after the final list never reaches the drop branch` in a second commit whose body says the tests landed in the lanes cleanup copy.

```bash
git add evidence/2026-12-16-lanes-cleanup/tally.py evidence/2026-12-16-lanes-cleanup/test_tally.py evidence/2026-12-16-lanes-cleanup/README.md
git commit -m "evidence: lanes cleanup tally reports red-git and red-copy"
```

### Task 8: Evals verification

**Risk tier:** low — runs the checks; changes no code.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 6, Task 7

**Files:** none

- [ ] **Step 1: Run every check the spec's Testing section names for evals** (unsandboxed)

Run: `bun run check`, `bun run quorum check`, `cd evidence/2026-12-16-lanes-cleanup && python3 -m unittest test_launch test_tally`, `git diff --quiet main -- evidence/2026-12-15-lanes-round-two && echo unchanged` (against the plan's base, `main`).
Expected: `bun run check` exits 0 (the replay race rule in Global Constraints applies), `quorum check` reports no invalid scenario, the Python tests PASS, `unchanged`. Record the outputs in the report.
