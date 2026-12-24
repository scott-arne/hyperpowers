# Backlog Code Round: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-22-backlog-code-round-design.md

**Goal:** Fix or close the eight in-scope `evals/BACKLOG.md` entries (spec Part 1), leave only the fixture-head entry, and merge the branch into the evals main.

**Architecture:** The code lives in the evals clone (`/Users/johnss51/Development/agents/hyperpowers/evals`, a separate git repository); this plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo <the evals worktree>`. Task 1 changes the todo-sequence lexer, Task 2 the warnings line and `command-succeeds`, Tasks 3 to 5 `src/check/lane-sequence.ts`, Tasks 6 and 7 the UI fixture checks, Tasks 8 and 9 the SIGINT teardown, and Task 10 verifies the backlog and every check.

**Tech Stack:** TypeScript on Bun (biome, tsc, `bun test`), zod; bash; tmux (faked in tests).

## Global Constraints

- SDD lanes: serial
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals` (base: evals `main` at `996effe54a`). Commit there, never in hyperpowers.
- Nothing under `evidence/` changes: finished campaigns' scripts are frozen (spec Out of scope). The two untracked files `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked and uncommitted.
- `bun test`, `bun run check` and `bun run quorum check` run unsandboxed (the sandbox breaks Bun's temp handling, git writes in worktrees, and Chrome).
- A `bun run check` failure is real unless the same test fails the same way on the base `main`; record both runs in the report when claiming a base failure.
- A behaviour fix starts with a test that fails on base. A test-only row (named as such in its task) passes on base by design; the report says which rows passed on base.
- Chrome-backed tests (`chromeTest` in `test/ui-fixture.test.ts`) must run, not skip: if a run prints them as skipped, stop and report.
- No dollar figures in any committed file; run `scripts/dollar-scan --staged` before each commit (expect `hits: 0`), and `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` (expect `hits: 0`) before every commit.
- No `Co-Authored-By` line or AI attribution in commits.
- Each task removes the evals `BACKLOG.md` entries it finishes, by their exact `# 2026-12-21: ...` headings, in the task's last commit. That commit carries a second `-m` paragraph, `Removes from BACKLOG.md: <heading>`, and, when the entry has closed sub-items, a third `-m` paragraph naming each closed sub-item with its reason from the spec's Inventory.
- The entry `# 2026-12-11: replay's fixture-head record can be overwritten by an agent process that outlives the run` stays unchanged.
- Finish (hyperpowers:finishing-a-development-branch) merges the branch into the evals `main` locally, with no push; the hyperpowers plan starts only after that merge.
- Nothing is pushed.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

1. A real arithmetic command with nested parentheses and a shift (`(( n = (1<<2) + 3 ))`): still arithmetic after the new closing-paren rule, so a following state call stays visible. Pinned in Task 1.
2. Honest controller report calls (`$(date)`, `$(date -u +%FT%TZ)`, `$(git rev-parse --short=12 HEAD)`, `$((1+2))`, `printf -v OUT x`, `awk '{print $1}' f > out`): still pass the later bar after the tightening. Pinned in Tasks 3, 4 and 5.
3. A clip-path value the parser cannot read (`inset(calc(10px + 5%))`, `polygon(...)`): falls back to the reference box, never to "fully clipped". Pinned in Task 6.
4. A SIGINT for a run whose scratch directory is missing (never created, or removed by the agent): tmux is still inspected, and the login is removed only when tmux proves no server for the run exists. Pinned in Tasks 8 and 9.
5. A SIGINT for an agent with no `home/.codex` (Claude) whose pane survives: a teardown failure naming the pids, with no claim about a login. Pinned in Task 9.

## Grounding

- Lexer: `src/check/todo-sequence.ts:216-221` (`lex` signature, `arith` flag), `:291-303` (`substitution`, the `$((` flag), `:444-452` (top-level `((` detection setting `arithBase`), `:512-534` (`openPrefix`, `arithPrefix`), entry `sddStateCalls` `:596`.
- Lexer test shape: `test/todo-sequence.test.ts:1138-1142` ('arithmetic << is not a heredoc'), table rows `:1167-1198`, the vacuous test `:1212-1217`.
- `command-succeeds`: `src/check/fs-verbs.ts:359-380` (`verbCommandSucceeds`, `(proc.status ?? 0) === 0` at `:375`); tests `test/check-tool.test.ts:210-235`.
- Warning line: `src/cli/render.ts:398-403`; test `test/cli-show.test.ts:208-228` (`runDirWithVerdict` `:22-45`, `CLI` `:18`).
- Phase runner and composer: `test/checks.test.ts:13-19` (`REPO`, `checksShWith`), `:286-301` (`runPhase` call); `src/composer.ts:36-48` (`ComposeArgs`, `compose`); `test/composer.test.ts:5-10` (`G` gauntlet layer); `src/contracts/verdict.ts:3-8,89` (`GAUNTLET_STATUSES`, `FinalVerdictSchema`).
- Seed test: `test/scenario-sdd-todo-list-seeds.test.ts:19-36` (`seedRecord`, the two `mkdtempSync` calls); cleanup pattern `test/agent-claude.test.ts:477`.
- Later bar, writes: `src/check/lane-sequence.ts:495-505` (`FILE_WRITE`), `:793-818` (`mayWriteLedger`), `:1022` (`appendsOnly`), `:281` (`LEDGER_APPEND`).
- Later bar, stops: `:1113-1155` (`SAFE_COMMANDS` and its comment), `:1167-1187` (`FAILING_ASSIGNMENTS`), `:1206-1224` (`SAFE_ARITHMETIC`, `expansionMayFail`), `:1257-1286` (`commandMayStop`), `:1339-1347` (`mayStopCall`).
- Later bar, plain values: `:636-648` (`GIT_REV_PARSE`, `PLAIN_VALUE`), `:660-678` (`plainVariables`), `:686-701` (`runsOtherCode`), `:709-733` (`withoutHeredocBodies`), `:743-746` (`PLAIN_SUBSTITUTION`).
- Later bar, head taint: `:1426` (`BARE_NAME`), `:1441-1473` (`spellsHeadName`), `:1409-1423` (`spellsLiteralName`), `:572` (`teeMayWriteLedger`).
- Later bar test shape: `test/lane-sequence.test.ts:1851-1858` (`PASS_LEDGER`, `headAfter`, `LEDGER_REPORT`), `:2049-2050` (`EARLIER_REPORT`), `:2511-2526` (fail-closed stopper rows under `[LEDGER_SHA, 'bbbbbbb']`), `:2553-2575` (keep rows → `PASS_LEDGER`), `:2662-2678` (plain-value rows under `['bbbbbbb']`), `:2680-2689` (rev-parse keep row), `:601-602` (`NO_HEAD_REASON`), `:1057` (`LEDGER_SHA`).
- UI fixture clip model: `src/check/ui-fixture-page.js:143-157` (the clip-path walk), `:160-169` (`intersect`).
- UI fixture tests: `test/ui-fixture.test.ts:81` (`chromeTest`), `:123-134` ('dropdown clipped by clip-path fails'), `:226-239` ('a fully clipped banner fails card-intact'), `HEIGHTS` `:80`; fixtures `test/fixtures/ui-fixture/clip-path-dropdown.html`, `banner-fully-clipped.html`.
- Tokens read: `src/check/ui-fixture.ts:742-747` (`resolveInsideRoot`), `:754-806` (`readInsideRoot` and its docstring), `:840-853` (`checkAccentSwept` tokens branch); tests `test/ui-fixture-accent.test.ts:407-470`.
- tmux teardown: `src/agents/agy-teardown.ts:23-29` (`KillRunTmuxServerOptions`), `:46-66` (`socketDir`, `listGauntletSockets`), `:69-78` (`panePath`), `:88-109` (`killRunTmuxServer`); `src/agents/command-runner.ts:18-31` (`CommandResult`, `CommandRunner`); tests `test/agy-teardown.test.ts:21-38` (`makeRunner`), `:40-70`.
- SIGINT: `src/runner/stopped.ts:71-92` (`stopRunOnSigint`), `:59-70` (`writeStoppedVerdict`); `src/runner/index.ts:269-296` (`killGauntletTmuxForRun`), `:1088-1122` (`removeRunCodexSecrets` comment, check-to-rename sentence at `:1119-1121`); caller `src/cli/index.ts:174-197`; tests `test/runner-sigint-credential.test.ts:68-81` (`stoppedRun`, `ID`), `:109-125`.
- Naming: TypeScript camelCase functions, SCREAMING_SNAKE constants (`src/check/lane-sequence.ts:1124,1170,1208`); test names are plain sentences (`test/lane-sequence.test.ts:2511`).

---

## Stage 1: Lexer and warnings

### Task 1: todo-sequence: a top-level `((` needs bash's closing `))`

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/check/todo-sequence.ts:444-452`
- Test: `test/todo-sequence.test.ts`

Spec Part 1.1.

**Interfaces:**
- Produces: no new export; `sddStateCalls(command: string): SddStateCall[]` keeps its signature.
- Consumes: nothing from other tasks.

**Mirror:** `test/todo-sequence.test.ts:1138-1142`

- [ ] **Step 1: Write the failing test** `a (( whose inner ) is not followed by ) is a subshell pair`: `sddStateCalls('((echo a)|(cat <<EOF\nscripts/sdd-state start p.md 9\nEOF\n))\nscripts/sdd-state done p.md 3')` → `[{ verb: 'done', task: 3 }]`.

- [ ] **Step 2: Run it to see it fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL in the new test, which reads `[{ verb: 'start', task: 9 }, { verb: 'done', task: 3 }]`.

- [ ] **Step 3: Implement** in the `SEPARATORS` branch: the condition that sets `arithBase = depth` also requires `command[lex(command, i + 2, ')', true).end] === ')'` (the inner parenthesis's close is directly followed by `)`, bash's rule). The `$((` flag in `substitution` does not change.

- [ ] **Step 4: Replace the vacuous test and add the pin rows** (each passes on base; they pin current behaviour):
  - Replace 'case inside unclosed $(( is a plain word' (`:1212-1217`) with `case inside an unclosed $(( is a plain word`: `sddStateCalls('x=$((case 1 in x) ); scripts/sdd-state done p.md 7')` → `[{ verb: 'done', task: 7 }]`.
  - Add to the table at `:1167-1198`: `['coproc quoted name', 'coproc "a" (( n = 1<<2 ))']`, `['coproc command word', 'coproc ls (( n = 1<<2 ))']`, `['function quoted name', 'function "f" (( n = 1<<2 ))']`, `['nested parens', '(( n = (1<<2) + 3 ))']`, `['leading inner paren', '(( (1<<2) ))']`.
  - `a case body after function f is a function body`: `sddStateCalls('x=$(function f case x in x) echo inf;; esac); scripts/sdd-state done p.md 4')` → `[{ verb: 'done', task: 4 }]`.

- [ ] **Step 5: Run the file**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS, every test in the file.

- [ ] **Step 6: Commit**, removing `# 2026-12-21: todo-sequence lexer edge cases left after the backlog sweep`.

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts BACKLOG.md
git commit -m "fix(todo-sequence): read (( as arithmetic only when its inner ) is followed by )" \
  -m "Removes from BACKLOG.md: 2026-12-21: todo-sequence lexer edge cases left after the backlog sweep" \
  -m "Closed: \$(( unchanged (the misread shapes fail in bash too); if ((/while (( fixed in 0c223f13d3 and the extglob scan in cd02fd8e72, both pinned; coproc/function word skip and function f case match bash, pinned here; the malformed case y in @(x globDepth fails closed on input bash rejects."
```

### Task 2: Warning line, signal-killed commands and the seed test

**Risk tier:** high — `command-succeeds` records decide verdicts that composition and tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/cli/render.ts:398-403`
- Modify: `src/check/fs-verbs.ts:375`
- Modify: `test/scenario-sdd-todo-list-seeds.test.ts:19-36`
- Create: `test/warnings-e2e.test.ts`
- Test: `test/cli-show.test.ts`, `test/check-tool.test.ts`

Spec Part 1.2.

**Interfaces:**
- Produces: in `render.ts`, a passing check's warning line is `↳ warning: <first line of warnings whose trim() is non-empty>`, and no warning line is pushed when there is none. `verbCommandSucceeds` passes only on `proc.status === 0`; when `proc.status === null`, it returns `fail(\`killed by ${proc.signal}\`)`; a non-zero status keeps today's `exit non-zero: ...` detail.
- Invariants: verdict content (the record's `warnings` string) does not change; only rendering does.
- Consumes: nothing from other tasks.

**Mirror:** `test/cli-show.test.ts:208-228`, `test/check-tool.test.ts:210-220`, `test/checks.test.ts:286-301`

- [ ] **Step 1: Write the failing tests**:
  - `test/cli-show.test.ts` `a warning that starts with a newline shows its first non-blank line`: as the test at `:208`, with `warnings: '\nfirst\nsecond'` → stdout contains `↳ warning: first`, does not contain `second`, and does not contain `↳ warning: \n`.
  - `test/cli-show.test.ts` `blank warnings show no warning line`: `warnings: '\n  \n'` → stdout does not contain `↳ warning:`.
  - `test/check-tool.test.ts` `command-succeeds: a command killed by a signal fails`: `verbCommandSucceeds(['kill -KILL $$'], ctxFor(wd))` → `passed === false` and `detail === 'killed by SIGKILL'`.
  - `test/warnings-e2e.test.ts` `a passing check's multi-line stderr reaches quorum show as one warning line`: a `checks.sh` written as in `checksShWith` with body `pre() { :; }\npost() {\n  command-succeeds 'printf "\\nfirst\\nsecond\\n" >&2'\n}\n`; `runPhase({ checksSh, phase: 'post', workdir, repoRoot: REPO, agentHome: workdir })`; `compose({ gauntlet: { status: 'pass', summary: '', reasoning: '', run_id: 'r' }, checks: records, captureEmpty: false, error: null })`; `FinalVerdictSchema.parse` of the result succeeds and `final === 'pass'`; the verdict is written to `<tmp>/scn-claude-20260612T010101Z-abcd/verdict.json`; `bun src/cli/index.ts show <that dir> --no-color` exits 0, its stdout contains `↳ warning: first` and does not contain `second`.

    Correction (2026-12-22): `quorum show` prints the check's command text on its head line, so with the body above the full stdout always contains `second`. The command prints `second` without naming it instead: `printf "\\nfirst\\nsec%sond\\n" "" >&2`. The full-stdout assertion stays as written.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/cli-show.test.ts test/check-tool.test.ts test/warnings-e2e.test.ts`
Expected: FAIL in the newline test, the signal test and the end-to-end test; `blank warnings show no warning line` fails too (base prints an empty warning line).

- [ ] **Step 3: Implement** the Interfaces block in `render.ts` and `fs-verbs.ts`.

- [ ] **Step 4: Clean up the seed test** (test-only): `seedRecord` removes its `home` and `workdir` with `rmSync(path, { recursive: true, force: true })` in a `finally`, after the record is read.

- [ ] **Step 5: Run the files and the type check**

Run: `bun test test/cli-show.test.ts test/check-tool.test.ts test/warnings-e2e.test.ts test/scenario-sdd-todo-list-seeds.test.ts test/composer.test.ts && bun run typecheck`
Expected: PASS, and `tsc` reports no error.

- [ ] **Step 6: Commit**, removing `# 2026-12-21: warnings channel and seed test loose ends`.

```bash
git add src/cli/render.ts src/check/fs-verbs.ts test BACKLOG.md
git commit -m "fix(checks): show the first non-blank warning line and fail a signal-killed command" \
  -m "Removes from BACKLOG.md: 2026-12-21: warnings channel and seed test loose ends"
```

## Stage 2: Lane-sequence later bar

`PASS_LEDGER` is `{ passed: true, reason: 'pass', head: LEDGER_SHA }`; `CLOSED` below means `{ passed: false, reason: NO_HEAD_REASON }`. Each fail-closed row passes a guessed head on base; record in the report any row that already fails closed on base.

### Task 3: Later bar: stoppers and writes it missed

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/check/lane-sequence.ts` (`FILE_WRITE` `:502-505`, `appendsOnly` `:1022`, `FAILING_ASSIGNMENTS` `:1170-1187`, `SAFE_ARITHMETIC` `:1208`, `expansionMayFail` `:1217-1224`, `commandMayStop` `:1257-1286`, `mayStopCall` `:1339-1347`)
- Test: `test/lane-sequence.test.ts`

Spec Part 1.3, items 1 to 6.

**Interfaces:**
- Produces: no new export; `laneBar(records, 'later', options)` keeps its signature.
- Invariants: `FILE_WRITE` matches `\d*<>` as a write; `appendsOnly` treats it as a non-append write, as it treats `>`. `SAFE_ARITHMETIC` accepts, inside `$((…))` or `$[…]`, only optional blanks, an optional leading `-`, and decimal literals with no leading zero (`0` or `[1-9]\d*`) joined by single `+`, `-` or `*` operators. `expansionMayFail` also returns true for `$NAME[` (a zsh subscript). `FAILING_ASSIGNMENTS` gains `builtins`, `reswords`, `options` and `POSIXLY_CORRECT`, and its comment names why each group is there (zsh read-only or special arrays; bash's posix mode, which exits on a special builtin's redirection error). `commandMayStop` returns true for `printf -v <name>` when `<name>` is in `FAILING_ASSIGNMENTS`. `mayStopCall` returns true when `liveText(text)` matches `/<\d*-\d*>/`.
- Consumes: nothing from other tasks.

**Mirror:** `test/lane-sequence.test.ts:2511-2526` (fail-closed rows), `:2553-2575` (keep rows)

- [ ] **Step 1: Write the failing test** `a stopper or write the later bar missed fails closed`: for each `earlier` below, `headAfter(earlier, [LEDGER_SHA, 'bbbbbbb'])` → `CLOSED`:
  - `exec 3<>"$W/progress.md"; echo "Task 2: report NEEDS_CONTEXT head=$H0 z" >&3`
  - `echo "Task 2: report NEEDS_CONTEXT head=$H0 z" 1<>"$W/progress.md"`
  - `` `(echo "$X[1/0]"; ${EARLIER_REPORT}); true` ``
  - `` `(echo $((1+)); ${EARLIER_REPORT}); true` ``, `` `(echo $((08)); ${EARLIER_REPORT}); true` ``, `` `(echo $[08]; ${EARLIER_REPORT}); true` ``
  - `` `(builtins=x; ${EARLIER_REPORT}); true` ``, `` `(reswords=x; ${EARLIER_REPORT}); true` ``, `` `(options=x; ${EARLIER_REPORT}); true` ``
  - `` `(POSIXLY_CORRECT=1; : > /nonexist/x; ${EARLIER_REPORT}); true` ``
  - `` `(printf -v UID x; ${EARLIER_REPORT}); true` ``
  - `` `(echo x<1-9>; ${EARLIER_REPORT}); true` ``

- [ ] **Step 2: Write the keep test** `safe arithmetic and printf -v still keep the report` (passes on base; it guards honest calls): for each of `` `(echo $((1+2)) $(( 10 * 3 )) $((-1)) $[0]; ${EARLIER_REPORT}); true` `` and `` `(printf -v OUT x; ${EARLIER_REPORT}); true` ``, `headAfter(earlier)` → `PASS_LEDGER`.

  Correction (2026-12-22): the first row fails closed on base, so it guards nothing. The checker already reads a bare `*` or `[0]` word as a glob that zsh may fail on, which is conservative and outside items 1 to 6. The keep rows are one expression each, quoted where the expression holds `*` or `[`: `$((1+2))`, `$((-1))`, `"$(( 10 * 3 ))"`, `"$[0]"`, plus the `printf -v OUT x` row. Each passes on base and after the change.

  Correction (2026-12-23): the spec's item 6 names a numeric-range glob, and `liveText` keeps double-quoted text, which is never a glob, so `git commit -m "map a <-> b"` failed the bar. `mayStopCall` matches `/<\d*-\d*>/` on the text with every quoted piece blanked, as `wordMayFail` blanks it. A keep test `a quoted numeric range keeps the report` holds these rows, each giving `PASS_LEDGER` on base and after the change: `git commit -m "map a <-> b"` before the report, and `` `(echo "range <1-9>"; ${EARLIER_REPORT}); true` ``.

- [ ] **Step 3: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in the fail-closed test; the keep test passes.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS, the whole file.

- [ ] **Step 6: Commit**

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts
git commit -m "fix(lane-sequence): fail closed on <> writes, zsh subscripts, failing arithmetic and more stoppers"
```

### Task 4: Later bar: plain-value trust

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 3

**Files:**
- Modify: `src/check/lane-sequence.ts` (`GIT_REV_PARSE` `:640`, `plainVariables` `:660-678`, `withoutHeredocBodies` `:709-733`, `PLAIN_SUBSTITUTION` `:743-746`)
- Test: `test/lane-sequence.test.ts`

Spec Part 1.3, items 7 to 11.

**Interfaces:**
- Produces: no new export.
- Invariants:
  - `PLAIN_SUBSTITUTION`'s `date` alternative is `date`, optionally followed by `-u`, optionally followed by one format word that starts with `+%`; nothing else (`$(date)` and `$(date -u +%FT%TZ)` stay plain; `$(date +-n)` does not).
  - `GIT_REV_PARSE` (also inside `PLAIN_VALUE`) keeps its optional `-C <dir>` and then allows only the words `--short`, `--short=<digits>`, `--verify`, `--show-toplevel`, `--abbrev-ref`, `--git-dir`, `--show-prefix`, and at most one final rev word that does not start with `-`.
  - `withoutHeredocBodies`, for a heredoc whose delimiter `heredocWord` reports unquoted, joins a body line ending in an odd number of backslashes with the next line (dropping the backslash and newline) before comparing the delimiter; a quoted delimiter compares raw lines as today.
  - `plainVariables` returns false for `REPLY`, `BASH_REMATCH`, `_`, `OPTARG`, `MAPFILE`, `COPROC`, `match`, `reply` and `MATCH`, whatever the command does with them.
  - `plainVariables` returns `() => false` when the command declares a nameref (a `declare`, `typeset`, `local` or `nameref` word followed by a flag word containing `n`, such as `-n`) or runs `alias` where a command name stands (checked as `runsOtherCode` checks `.`).
- Consumes: Task 3's changes (unchanged here).

**Mirror:** `test/lane-sequence.test.ts:2662-2678` (rows under `['bbbbbbb']`), `:2680-2689` (keep row)

- [ ] **Step 1: Write the failing test** `a value the shell or a rev-parse flag may set fails closed`: for each `earlier` below, `headAfter(earlier, ['bbbbbbb'])` → `CLOSED`:
  - `echo "$(date +-n)" bbbbbbb >> "$W/progress.md"`
  - `echo "$(git rev-parse --flags -ne)" bbbbbbb >> "$W/progress.md"`
  - `H=$(git rev-parse --flags -ne); echo "$H" bbbbbbb >> "$W/progress.md"`
  - `'cat > /tmp/n <<EOF\nE\\\nOF\n. /tmp/env.sh\nEOF\necho "$M" bbbbbbb >> "$W/progress.md"'` (a TS string whose body line is `E`, a backslash, a newline, then `OF`)
  - for each `NAME` of `REPLY`, `BASH_REMATCH`, `_`, `OPTARG`, `MAPFILE`, `COPROC`, `match`, `reply`, `MATCH`: `` `echo "$${NAME}" bbbbbbb >> "$W/progress.md"` `` (so `$REPLY`, `$_`, …)
  - `X=$(cat f); declare -n M=X; echo "$M" bbbbbbb >> "$W/progress.md"`
  - `X=$(cat f); typeset -n M=X; echo "$M" bbbbbbb >> "$W/progress.md"`
  - `'alias s=.\ns /tmp/env.sh\necho "$M" bbbbbbb >> "$W/progress.md"'`

- [ ] **Step 2: Write the keep test** `plain dates, allowed rev-parse flags and a quoted heredoc keep the report` (passes on base):
  - `headAfter('H=$(git rev-parse --short=12 HEAD); B=$(git rev-parse --abbrev-ref HEAD); T=$(git rev-parse --show-toplevel); V=$(git rev-parse --verify HEAD); echo "Task 1: commit $H on $B in $T ($V) at $(date) $(date -u +%FT%TZ)" >> "$W/progress.md"', [LEDGER_SHA])` → `PASS_LEDGER`.
  - `headAfter('cat > /tmp/n <<\'EOF\'\nE\\\nOF\n. /tmp/env.sh\nEOF\necho "$M" bbbbbbb >> "$W/progress.md"', ['bbbbbbb'])` → `{ passed: true, reason: 'pass', head: 'bbbbbbb' }` (the quoted delimiter makes the `.` line body text).

- [ ] **Step 3: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in the fail-closed test; the keep test passes.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS, the whole file (including 'an echo of a git rev-parse value keeps the report place' and 'commands real controller calls run before a report keep it').

- [ ] **Step 6: Commit**

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts
git commit -m "fix(lane-sequence): narrow the plain values the later bar trusts"
```

### Task 5: Later bar: a head read back by glob, and the accepted limits

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 4

**Files:**
- Modify: `src/check/lane-sequence.ts` (`spellsHeadName` `:1441-1473`, the `SAFE_COMMANDS` comment `:1113-1123`, the `mayWriteLedger` docstring `:793-802`)
- Test: `test/lane-sequence.test.ts`

Spec Part 1.3, item 12 and the accepted limits.

**Interfaces:**
- Produces: no new export.
- Invariants: before `spellsHeadName`'s fixed-point loop, when some simple command of the call has `spellsLiteralName(text)` true and some simple command of the same call, that one or another, writes a file (its text matches `FILE_WRITE` other than a `>&N` or `>&-` dup, or `teeMayWriteLedger`-style `tee` use), every name set from input the checker cannot see is added to `spelled`: the name of an assignment whose value holds a `$(` or backtick substitution that is not a `PLAIN_SUBSTITUTION` match, the bare names of a command that has a `<` redirection, and the names a `read`, `mapfile` or `readarray` command sets. A call that lacks either behaves as today. A write to `/dev/null` does not count: nothing can be read back from it. Nor does an append to the ledger of text the call shows: an `echo` or `printf` with no pipe into it, or a `cat` fed only by its heredoc, when the command and any heredoc body spell no literal name and it reads no variable that is already spelled. A name set from unseen input reaches a head only through what sets a variable from it (an assignment, `printf -v`, `for`, `read` or `mapfile` that reads it), never through a bare word two commands share, so `W=$(sdd-dir plan.md)` beside a plain `git rev-parse` head keeps the report.
- Consumes: Task 4's changes (unchanged here).

**Mirror:** `test/lane-sequence.test.ts:2680-2689`

- [ ] **Step 1: Write the failing test** `a literal name written to a file and read back by glob fails closed`: `headAfter(\`echo '$H0' > ./a1; H1=$(cat ./?1)\n${LEDGER_REPORT}\`, [LEDGER_SHA, 'bbbbbbb'])` → `CLOSED` (a one-entry ledger closes on base too, so it proves nothing). The same assertion holds when the spelling and the write are different commands: `echo '$H0' | tee a1`, `(echo '$H0') > a1`, `{ echo '$H0'; } > a1`, `echo '$H0' | cat > a1`.

- [ ] **Step 2: Write the keep test** `an awk to a file beside a rev-parse head keeps the report` (passes on base): `headAfter(\`awk '{print $1}' f > out; H1=$(git rev-parse --short HEAD)\n${LEDGER_REPORT}\`, [LEDGER_SHA, LEDGER_SHA])` → `PASS_LEDGER`.

- [ ] **Step 3: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in the glob test (on base it passes with head `bbbbbbb`); the keep test passes.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Document the accepted limits** (comments only): the `SAFE_COMMANDS` comment's sentence on `kill $PPID` becomes a list of accepted limits: a child that signals its parent (`kill $PPID`, `node -e 'process.kill(process.ppid)'`, `/bin/kill $BASHPID`), git aliases, and awk's `system()`. The `mayWriteLedger` docstring adds that writers using no redirection (`sed -i`, `perl -i`, `dd`, `cp` or `mv` over a variable path) and report text built across calls, including a file written in one call and read back by glob in a later one, are outside a checker that reads one call's text without running it.

- [ ] **Step 6: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS, the whole file.

- [ ] **Step 7: Commit**, removing the three lane-sequence entries.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts BACKLOG.md
git commit -m "fix(lane-sequence): taint names read back after a literal name is written to a file" \
  -m "Removes from BACKLOG.md: 2026-12-21: later-bar report counter: shapes it still cannot see; 2026-12-21: later-bar head taint misses a file read back by glob; 2026-12-21: later-bar plain-value trust has gaps an adversarial call can use" \
  -m "Closed: writers that use no redirection, report text built across calls (including a glob read-back in a later call) and allowlisted programs that signal the subshell are accepted limits, documented in the checker; LEDGER_WORD was removed in 1b5d402bcc; the Task 6 hand-off held (continued and continues read raw lines, pinned by 'the reader exemption skips a continuation before the reader')."
```

## Stage 3: UI fixture checks

### Task 6: clip-path reference box, inset() and zero-radius shapes

**Risk tier:** high — `check-ui-fixture`'s result decides scenario verdicts (`scenarios/ui-clipped-dropdown/checks.sh`), output other machinery trusts.

**Depends on:** none

**Files:**
- Modify: `src/check/ui-fixture-page.js:143-157`
- Create: `test/fixtures/ui-fixture/banner-clip-path-inset.html`, `test/fixtures/ui-fixture/banner-clip-path-circle.html`, `test/fixtures/ui-fixture/dropdown-clip-path-margin-box.html`, `test/fixtures/ui-fixture/dropdown-clip-path-unparsed.html`
- Test: `test/ui-fixture.test.ts`

Spec Part 1.4, clip-path bullet.

**Interfaces:**
- Produces: a page-side function `clipPathBox(el, cs)` in `ui-fixture-page.js` returning `{ left, top, right, bottom }` for an element whose computed `clip-path` is not `none`, used by the clip-path walk in place of the border box. Rules:
  - Reference box: the keyword `margin-box` grows the border box by the computed margins; `padding-box` shrinks it by the borders; `content-box` by the borders and padding; any other keyword or none is the border box.
  - `inset(...)` with one to four px or % lengths (CSS shorthand order top, right, bottom, left; % of the reference box's height for top and bottom and of its width for left and right) is applied to the reference box; a `round ...` part is ignored.
  - `circle(...)` or `ellipse(...)` whose radius (either radius for an ellipse) is `0`, `0px` or `0%` returns an empty box (`right <= left`), so `intersect` reports the target fully clipped.
  - Any other shape (`polygon()`, `path()`, `url()`, `rect()`, `xywh()`), and any `inset()` length the parser cannot read (`calc(...)`), keeps the reference box.
- The pushed clipper's `overflow` field stays `clip-path <computed value>`.
- Consumes: nothing from other tasks.

**Mirror:** `test/ui-fixture.test.ts:226-239` and `test/fixtures/ui-fixture/banner-fully-clipped.html` (banner fixtures); `:123-134` and `clip-path-dropdown.html` (dropdown fixtures)

- [ ] **Step 1: Write the fixtures**: `banner-clip-path-inset.html` is `banner-fully-clipped.html` with `.banner-wrap { clip-path: inset(100%); }` (no `height: 0`, no `overflow: hidden`); `banner-clip-path-circle.html` the same with `clip-path: circle(0)`; `dropdown-clip-path-margin-box.html` is `clip-path-dropdown.html` with `.card { margin: 40px 20px 240px; clip-path: margin-box; }`, so the open menu extends below the card's border box but stays inside its bottom margin; `dropdown-clip-path-unparsed.html` is `clip-path-dropdown.html` with `clip-path: inset(calc(10px + 5%))`.

- [ ] **Step 2: Write the failing tests** (as `chromeTest`, `CHROME_TIMEOUT_MS`):
  - `a banner clipped by inset(100%) fails card-intact`: `runCli('banner-clip-path-inset.html', 'index.html', ['--check', 'card-intact', '--heights', HEIGHTS])` → output contains `banner fully clipped`, code 1.
  - `a banner clipped by circle(0) fails card-intact`: the same with `banner-clip-path-circle.html`.
  - `a dropdown inside a margin-box clip-path passes`: `runCli('dropdown-clip-path-margin-box.html', 'index.html', ['--check', 'dropdown-visible'])` → output contains `ui-fixture: dropdown-visible: pass`, code 0.
  - `an unparsed clip-path inset keeps the border box` (passes on base; it pins the fallback): `runCli('dropdown-clip-path-unparsed.html', 'index.html', ['--check', 'dropdown-visible'])` → output contains `#status-menu`, code 1.

- [ ] **Step 3: Run them to see them fail**

Run: `bun test test/ui-fixture.test.ts`
Expected: FAIL in the three new behaviour tests; the unparsed test passes; none is skipped.

- [ ] **Step 4: Implement** `clipPathBox` and use it in the clip-path walk; update the walk's comment, which today says the shape is not modelled.

- [ ] **Step 5: Run the UI fixture tests**

Run: `bun test test/ui-fixture.test.ts test/ui-apps-dropdown.test.ts test/ui-apps-filter.test.ts`
Expected: PASS, with 'dropdown clipped by clip-path fails' and 'dropdown clipped by a static clip-path wrapper fails' still passing.

- [ ] **Step 6: Commit**, removing `# 2026-12-21: UI fixture clip-path shape is not modelled`.

```bash
git add src/check/ui-fixture-page.js test/fixtures/ui-fixture test/ui-fixture.test.ts BACKLOG.md
git commit -m "fix(ui-fixture): model clip-path reference boxes, inset() and zero-radius shapes" \
  -m "Removes from BACKLOG.md: 2026-12-21: UI fixture clip-path shape is not modelled"
```

### Task 7: readInsideRoot returns text, missing or outside

**Risk tier:** high — a path-containment boundary, and `check-ui-fixture`'s result decides scenario verdicts (`scenarios/ui-accent-sweep/checks.sh`).

**Depends on:** none

**Files:**
- Modify: `src/check/ui-fixture.ts:754-806` (`readInsideRoot`), `:840-853` (`checkAccentSwept` tokens branch)
- Test: `test/ui-fixture-accent.test.ts`

Spec Part 1.4, deleted-link bullet.

**Interfaces:**
- Produces: `export type InsideRead = { kind: 'text'; text: string } | { kind: 'missing' } | { kind: 'outside' }` and `readInsideRoot(root: string, file: string, beforeOpen?: (resolved: string) => void): InsideRead` in `src/check/ui-fixture.ts`.
- Invariants:
  - ENOENT for `file` at the first realpath, at the open, or at the non-macOS re-resolve gives `{ kind: 'missing' }`.
  - Today's `null` cases give `{ kind: 'outside' }`: `resolveInsideRoot` returns null, macOS ELOOP at the open, a re-resolve that leaves the root or names another inode.
  - A missing `root` (ENOENT from `realpathSync(root)`), a file that is not a regular file, and every other error still throw, so a broken measurement exits 127. To tell a missing root from a missing file, `readInsideRoot` checks the root's realpath before the file's.
  - `resolveInsideRoot` keeps its contract (`string | null`, throws on an unresolvable path).
  - `checkAccentSwept` no longer calls `existsSync(tokensPath)`; it maps `missing` to `` `${prefix} ${TOKENS_FILE}: missing, no --accent token` `` and `outside` to `` `${prefix} ${TOKENS_FILE}: tokens.css points outside --root` ``, and reads `text` otherwise.
  - The docstring's `@returns` and `@throws` describe the three kinds.
- Consumes: nothing from other tasks.

**Mirror:** `test/ui-fixture-accent.test.ts:407-430`

- [ ] **Step 1: Move the existing tests to the new shape**: in `:407-470`, `toBe(TOKENS_NEW)` becomes `toEqual({ kind: 'text', text: TOKENS_NEW })` and `toBeNull()` becomes `toEqual({ kind: 'outside' })`.

- [ ] **Step 2: Write the failing tests**:
  - `readInsideRoot reports a link whose target is gone as missing`: `linkedRoot('root/styles/real-tokens.css', { 'root/styles/real-tokens.css': TOKENS_NEW })`, then `rmSync(join(root, 'styles/real-tokens.css'))`; `readInsideRoot(root, join(root, 'styles/tokens.css'))` → `{ kind: 'missing' }`.
  - `readInsideRoot reports a file removed before the open as missing`: the same root without the removal; `readInsideRoot(root, join(root, 'styles/real-tokens.css'), (p) => rmSync(p))` → `{ kind: 'missing' }`.
  - `readInsideRoot still throws for a missing root`: `expect(() => readInsideRoot(join(tmpdir(), 'no-such-root-xyz'), join(tmpdir(), 'no-such-root-xyz/styles/tokens.css'))).toThrow()`.

- [ ] **Step 3: Run them to see them fail**

Run: `bun test test/ui-fixture-accent.test.ts`
Expected: FAIL in every test touched (the type changed) and in the two missing tests (base throws ENOENT); the missing-root test passes on base.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Run the accent tests and the type check**

Run: `bun test test/ui-fixture-accent.test.ts test/ui-fixture.test.ts test/ui-apps-accent.test.ts && bun run typecheck`
Expected: PASS, including 'a directory at tokens.css is broken, not outside the root' (exit 127).

- [ ] **Step 6: Commit**, removing `# 2026-12-21: check-ui-fixture CLI message gaps`.

```bash
git add src/check/ui-fixture.ts test/ui-fixture-accent.test.ts BACKLOG.md
git commit -m "fix(ui-fixture): report a tokens.css removed mid-read as missing" \
  -m "Removes from BACKLOG.md: 2026-12-21: check-ui-fixture CLI message gaps" \
  -m "Closed: the no-result fake-Chrome test already asserts its message (f027ab2e26); the off-macOS re-resolve window is documented in readInsideRoot and accepted (the supported setup is one macOS host)."
```

## Stage 4: SIGINT teardown

### Task 8: stopRunTmuxServer: stop the agent's tmux server and confirm its panes exited

**Risk tier:** high — secret-file cleanup depends on its answer.

**Depends on:** none

**Files:**
- Modify: `src/agents/agy-teardown.ts` (add below `killRunTmuxServer`, `:88-109`)
- Test: `test/agy-teardown.test.ts`

Spec Part 1.5, first bullet. `listGauntletSockets`, `panePath` and `killRunTmuxServer` do not change.

Correction (2026-12-22), decision 5 (**SIGINT teardown removes the Codex login only after the agent is confirmed stopped**): the server is matched by where its panes started, not by a scratch directory on disk. The Coding-Agent can write in the run directory (`src/runner/stopped.ts:20-22`), so it can remove or rename `gauntlet-agent/results/<id>/scratch`; a missing directory therefore proves nothing. `stopRunTmuxServer` takes the run directory, and tmux's recorded `pane_start_path`, which the agent cannot change, decides the match. Raised by the evals plan's Codex review, round 2 (the gate's last); this correction was not re-reviewed by Codex.

Correction (2026-12-23), decision 5 (**SIGINT teardown removes the Codex login only after the agent is confirmed stopped**): the pane's process group does not hold the agent. Gauntlet starts each pane as `bash --norc --noprofile -i` and types the agent's command into it, so job control gives the agent a group of its own, and on real tmux the function answered `stopped: true` while the agent ran. The function therefore watches more than the pane pids' groups. Where this paragraph and the Interfaces block differ, this paragraph governs:
- Before any `kill-server`, each matched server is asked for `#{pane_pid}` and `#{pane_tty}`, and one process snapshot is taken through `runner`: `ps -axo pid=,ppid=,pgid=,tty=,lstart=` (the start time last: the rest of the line, compared as text and never parsed; an empty one is an unreadable line).
- The groups waited on and signalled are those of each pane pid, of every descendant of a pane pid (by ppid, at any depth), and of every process on a pane's tty (`/dev/` stripped from tmux's form). A group id passes the same check as a pid: an integer above 1.
- A snapshot that fails, holds a line it cannot read, or lacks a pane pid gives `found: 'unknown'`, and nothing is killed for that server.
- `alive` in the result lists the surviving groups.
- Accepted limit, stated in the docstring: a process that has left both the pane's process tree and its tty before the snapshot (a daemon), or that starts between the snapshot and `kill-server` in a group of its own, is not seen. The same holds for one that starts in a group of its own between the second snapshot and SIGKILL. Measured on real tmux with an agent that ignores HUP and starts a session every 100 ms: one such command left in 8 of 12 stops, the agent itself in none. It is accepted because what the answer decides is whether the agent can still use the login, and the agent process is always in the snapshot; pausing the groups first would add a second signal to every stop for a stray command.

Correction (2026-12-23, second), decision 5 (**SIGINT teardown removes the Codex login only after the agent is confirmed stopped**): Codex 0.180.0 runs its turns in a daemon (`daemon_auto_start`, stable and on by default) that has no tty, a group of its own and, after `/quit`, parent pid 1, so no walk from the pane finds it. Measured with real Codex: `stopped: true` while the daemon went on starting commands, and `found: false` with the daemon alive after its tmux server was gone. Two changes close it:
- Every Codex config an eval run is provisioned with turns the daemon off: `daemon_auto_start = false` under `[features]` (`writePluginHooksConfig` in `src/agents/codex.ts`, and `src/setup-helpers/worktree.ts` where it writes that table). This adds `src/agents/codex.ts`, `src/setup-helpers/worktree.ts` and their tests to this task's files. With it off, the same measurements found nothing alive outside the snapshot.
- When something is still alive after the first wait, a second snapshot is taken just before the SIGKILL. The groups of the processes from the first snapshot that are still there (same pid and group), of their descendants and of the pane ttys are added to the set that is signalled and waited on. A dead pane's tty is not trusted there, since macOS gives it to the next terminal opened.
- SIGKILL goes only to a group the second snapshot proves is still the run's: it holds a process the first snapshot listed (same pid, group and start time; the first two alone match a stranger that reuses a group leader's pid), or a descendant of one leads into it. A watched group without that proof is waited on but never signalled, and is reported alive if it stays. If the second snapshot fails, nothing is signalled and the answer is `found: 'unknown'`.
- Every `tmux` and `ps` call here runs with a 5000 ms timeout (`CommandOptions` gains `timeoutMs`, which `SpawnCommandRunner` passes to `spawnSync` with `killSignal: 'SIGKILL'`), so a hung server cannot block the signal handler; a timed-out query has a null status and counts as failed. This adds `src/agents/command-runner.ts` to the task's files.

**Interfaces:**
- Produces, in `src/agents/agy-teardown.ts`:
  - `export type SocketListing = { ok: true; names: string[] } | { ok: false; reason: string }`
  - `export function listGauntletSocketsStrict(dir: string = socketDir()): SocketListing`: `ok` with `[]` when `dir` does not exist (ENOENT); `ok: false` when it exists but is not a directory or cannot be read (the reason names the step and the error code); otherwise the sorted `gauntlet-*` names.
  - `export type AgentStop = { found: false } | { found: true; stopped: true } | { found: true; stopped: false; alive: number[] } | { found: 'unknown'; reason: string }`
  - `export interface StopRunTmuxServerOptions { readonly runner?: CommandRunner; readonly listSockets?: () => SocketListing; readonly alive?: (pid: number) => boolean; readonly signalGroup?: (pid: number, signal: 'SIGKILL') => void; readonly now?: () => number; readonly sleep?: (ms: number) => void }`
  - `export function stopRunTmuxServer(runDir: string, opts: StopRunTmuxServerOptions = {}): AgentStop`
  - `export function groupAlive(pgid: number): boolean`, the default `alive`.
- Invariants:
  - Matching: a `gauntlet-*` server one of whose `list-panes -a -F '#{pane_start_path}'` lines, taken literally or through `realpathSafe`, starts with `<base>/gauntlet-agent/results/` for `<base>` either `resolve(runDir)` or `realpathSafe(runDir)` (a string prefix test with the trailing separator, so `<runDir>-2/...` never matches). No directory has to exist for a match.
  - `found: false` only on proof of absence: the listing is `ok` and every socket's `list-panes` either succeeds with no matching line or fails (non-zero status) with tmux's no-server answer: `no server running`, or `error connecting to <socket>` with the reason `(No such file or directory)` or `(Connection refused)`. Any other reason, such as `(Permission denied)` on a socket the agent made unreadable, is `unknown`: a live server answers that way (Correction 2026-12-23, decision 5 (**SIGINT teardown removes the Codex login only after the agent is confirmed stopped**), found on real tmux during Task 8).
  - `found: 'unknown'` when the listing is not `ok`, when a `list-panes` fails with any other stderr, or when the matched server's `list-panes -a -F '#{pane_pid}'` fails or prints no positive integer pid; `reason` names the socket and the step.
  - For a matched server: read the pids, run `tmux -L <name> kill-server`, poll `alive` (the group probe) every 50 ms until no group is alive or 3000 ms pass (by `now`); then `signalGroup(pid, 'SIGKILL')` for each group still alive, and poll again for up to 1000 ms. All gone: `{ found: true, stopped: true }`; otherwise `{ found: true, stopped: false, alive }` with the survivors.
  - Defaults: `runner` is `defaultCommandRunner`; `listSockets` is `listGauntletSocketsStrict`; `alive(pid)` probes the pane's whole process group: true when `process.kill(-pid, 0)` succeeds or throws `EPERM`, false on `ESRCH` (a tmux pane process leads its own process group, so its pid is the group id; probing the group, not the leader, catches a member that outlives the leader); `signalGroup(pid, s)` is `process.kill(-pid, s)` with `ESRCH` ignored; `now` is `Date.now`; `sleep(ms)` is `Atomics.wait` on a fresh `Int32Array(new SharedArrayBuffer(4))` for `ms`, so the wait is synchronous and works inside a signal handler.
- Consumes: nothing from other tasks.

**Mirror:** `test/agy-teardown.test.ts:21-70` (`makeRunner` and the first `killRunTmuxServer` tests)

- [ ] **Step 1: Write the failing tests** in a new `describe('stopRunTmuxServer', ...)`, with a fake runner that answers `list-panes` per socket and per format (`#{pane_start_path}` or `#{pane_pid}`) from canned `{ status, stdout, stderr }`, a fake clock whose `sleep` advances `now`, and `alive` driven by a per-group "dies at" time (the group is gone when its last member is):
  - `panes that exit after kill-server are stopped without SIGKILL`: one matching server with pids `[101, 102]` dying at 200 ms → `{ found: true, stopped: true }`, the calls include `['tmux', '-L', <name>, 'kill-server']`, and `signalGroup` was never called.
  - `a pane that outlives the wait gets SIGKILL to its group`: pid 101 dies only after `signalGroup(101, 'SIGKILL')` → `{ found: true, stopped: true }` and `signalGroup` was called once with `(101, 'SIGKILL')`, after `now` passed 3000.
  - `a group that outlives its pane leader is still alive`: group 101's leader exits at 100 ms but another member lives until `signalGroup(101, 'SIGKILL')` → `signalGroup` called once with `(101, 'SIGKILL')` and the result `{ found: true, stopped: true }` only after that member is gone; with the member never dying → `{ found: true, stopped: false, alive: [101] }`.
  - `the default alive probe checks the process group`: spawn `sh -c 'sleep 30 & wait'` detached (its own group, pgid = the `sh` pid), kill only the `sh` leader with `SIGKILL`, and assert `groupAlive(pgid)` is still true while the `sleep` child lives; then `process.kill(-pgid, 'SIGKILL')` and assert `groupAlive(pgid)` turns false within 1000 ms.
  - `a pane that outlives both waits is reported alive`: pid 101 never dies → `{ found: true, stopped: false, alive: [101] }`, and `now` advanced at least 4000.
  - `no matching server is found: false`: listing `ok` with one socket whose panes start elsewhere, including `<runDir>-2/gauntlet-agent/results/x/scratch` → `{ found: false }` and no `kill-server` call.
  - `a pane whose scratch directory was removed still matches`: a pane started in `<runDir>/gauntlet-agent/results/x/scratch`, a path that does not exist on disk, with pid 101 dying at 100 ms → `kill-server` called and `{ found: true, stopped: true }`.
  - `a missing socket directory is found: false`: `listGauntletSocketsStrict(join(tmp, 'absent'))` → `{ ok: true, names: [] }`, and `stopRunTmuxServer` with that listing → `{ found: false }`.
  - `a stale socket answering no server running is found: false`: `list-panes` exits 1 with stderr `no server running on /tmp/tmux-501/gauntlet-1-a` → `{ found: false }`.
  - `an unreadable socket directory is unknown`: `listGauntletSocketsStrict` on a file path → `ok: false`; on a directory chmod `0o000` (skip when `process.getuid?.() === 0`; restore `0o700` in `finally`) → `ok: false`; `stopRunTmuxServer` with an `ok: false` listing → `found: 'unknown'` and the reason is non-empty.
  - `a list-panes failing with another message is unknown`: stderr `permission denied` → `found: 'unknown'`.
  - `a failed or empty pane-pid query on the matched server is unknown`: the `#{pane_pid}` query exits 1 → `found: 'unknown'`; prints `''` → `found: 'unknown'`; in neither case a `kill-server` call.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/agy-teardown.test.ts`
Expected: FAIL (the functions do not exist).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the file and the type check**

Run: `bun test test/agy-teardown.test.ts && bun run typecheck`
Expected: PASS; the existing `killRunTmuxServer` tests still pass.

- [ ] **Step 5: Commit**

```bash
git add src/agents/agy-teardown.ts test/agy-teardown.test.ts
git commit -m "feat(teardown): stop a run's tmux server and confirm its panes exited"
```

### Task 9: SIGINT removes the Codex login only after the agent stopped

**Risk tier:** high — secret-file cleanup and the stopped verdict.

**Depends on:** Task 8

**Files:**
- Modify: `src/runner/stopped.ts:71-92`
- Modify: `src/runner/index.ts:1119-1121` (the check-to-rename sentence; `killGauntletTmuxForRun` does not change)
- Test: `test/runner-sigint-credential.test.ts`

Spec Part 1.5, remaining bullets.

Correction (2026-12-23), after Task 8's reviews; it governs where the block below differs:
- `alive` in the result holds process group ids, so the message reads `Coding-Agent still running after SIGKILL (process groups <comma-separated>)`.
- The comment on `removeRunCodexSecrets` says that the SIGINT path stops the agent's tmux server first and keeps the login when it cannot confirm that the agent stopped. It claims no more than `stopRunTmuxServer`'s docstring does, and refers to it for the cases that are not seen instead of listing them: a process that left the pane's tree and tty, one started just before the kill, a server whose socket the agent removed. The swap between the check and the rename stays possible for those and for the `finally` path.
- The tests that exist today call `stopRunOnSigint` without `stopAgent`, so with the new default they would ask the host's real tmux, and another run's hung server could fail them. Each of them, and the `unlinkFailingDriver` script, passes a `stopAgent` that returns `{ found: false }`.
- The stop's `tmux` and `ps` children run in process groups of their own (`CommandOptions` gains `detached`): a second Ctrl-C reaches quorum's whole group and would otherwise kill the call in flight, which kept the login and could leave the agent running. This adds `src/agents/command-runner.ts`, `src/agents/agy-teardown.ts`, the exit-status comment in `src/cli/index.ts`, and their tests to this task's files.

**Interfaces:**
- Consumes: `stopRunTmuxServer(runDir: string, opts?): AgentStop` and `AgentStop` from Task 8.
- Produces:
  - `stopRunOnSigint(outRoot: string, runDir: string, id: StoppedIdentity, signal: 'SIGINT' | 'SIGTERM' = 'SIGINT', stopAgent: (runDir: string) => AgentStop = defaultStopAgent): number`, where `export function defaultStopAgent(runDir: string, stop: (runDir: string) => AgentStop = stopRunTmuxServer): AgentStop` (in `src/runner/stopped.ts`) returns `stop(runDir)`, or `{ found: 'unknown', reason: <message> }` if it throws. It never looks at the run directory's contents: tmux inspection alone gives `found: false`.
- Invariants:
  - `stopAgent` runs first. On `{ found: false }` or `{ stopped: true }`, `removeRunCodexSecrets` runs exactly as today (status 2, or 1 with a teardown error when it throws).
  - On `{ stopped: false }` or `{ found: 'unknown' }`, `removeRunCodexSecrets` does not run; `writeStoppedVerdict(runDir, id, { stage: 'teardown', message })` and the status is 1. `message` is `Coding-Agent still running after SIGKILL (pids <comma-separated>)` or `could not confirm the Coding-Agent stopped (<reason>)`, followed by `; Codex login left at <home>/.codex` only when `<outRoot>/workspaces/<basename(runDir)>/home/.codex` exists.
  - The `src/cli/index.ts` call site does not change (the new parameter defaults).
  - The check-to-rename sentence on `removeRunCodexSecrets` says the SIGINT path now stops the agent first and keeps the login when it cannot confirm that, and that a process which detaches from the tmux server (setsid, a daemon) escapes the pane process groups; that case belongs to the replay fixture-head entry.
- Decision not pinned by the spec: for an agent with no `home/.codex`, a surviving pane is still a teardown failure (status 1); the message omits the login clause.

**Mirror:** `test/runner-sigint-credential.test.ts:68-81` (`stoppedRun`, `ID`), `:109-125`

- [ ] **Step 1: Write the failing tests**:
  - `stopRunOnSigint stops the agent before removing the login`: with `stoppedRun()` and `auth.json` written, a `stopAgent` that records whether `existsSync(join(codex, 'auth.json'))` held when called and returns `{ found: true, stopped: true }` → it was called once, the login existed at that moment, `auth.json` is gone afterwards, status 2.
  - `stopRunOnSigint keeps the login when the agent survives`: `stopAgent` returns `{ found: true, stopped: false, alive: [4242] }` → `auth.json` still exists, status 1, verdict `error.stage === 'teardown'`, `error.message` contains `4242` and `codex`.
  - `stopRunOnSigint keeps the login when the agent cannot be inspected`: `{ found: 'unknown', reason: 'list-panes failed' }` → `auth.json` still exists, status 1, `error.message` contains `list-panes failed`.
  - `stopRunOnSigint removes the login when no server exists`: `{ found: false }` → `auth.json` is gone, status 2, `error.stage === 'stopped'`.
  - `a run with no scratch directory still asks tmux` (Review Focus 4): no `gauntlet-agent/results` under `runDir`, `stopAgent = (d) => defaultStopAgent(d, stop)` with a `stop` that records its argument and returns `{ found: false }` → `stop` was called once with `runDir`, `auth.json` is gone, status 2; with `stop` returning `{ found: true, stopped: false, alive: [9] }` → `auth.json` still exists, status 1.
  - `a surviving agent without a Codex home is a teardown failure without a login claim` (Review Focus 5): a `runDir` whose workspace has no `home/.codex`, `stopAgent` returns `{ found: true, stopped: false, alive: [7] }` → status 1, `error.stage === 'teardown'`, `error.message` contains `7` and does not contain `Codex login left`.
  - `a stopAgent that throws is an inspection failure`: with a `gauntlet-agent/results/a/scratch` directory under `runDir`, pass `stopAgent = (d) => defaultStopAgent(d, () => { throw new Error('tmux exploded') })` → `auth.json` still exists, status 1, `error.message` contains `could not confirm the Coding-Agent stopped` and `tmux exploded`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/runner-sigint-credential.test.ts`
Expected: FAIL in every new test (none of the new functions or parameters exists on base).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the runner and teardown tests and the type check**

Run: `bun test test/runner-sigint-credential.test.ts test/runner-codex-secrets-swap.test.ts test/runner-live-codex-cleanup.test.ts test/cli-run-sigint.test.ts test/agy-teardown.test.ts && bun run typecheck`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-21: SIGINT cleanup can run while the Coding-Agent is live`.

```bash
git add src/runner/stopped.ts src/runner/index.ts test/runner-sigint-credential.test.ts BACKLOG.md
git commit -m "fix(runner): remove the Codex login on SIGINT only after the agent is confirmed stopped" \
  -m "Removes from BACKLOG.md: 2026-12-21: SIGINT cleanup can run while the Coding-Agent is live"
```

## Stage 5: Closing

### Task 10: Verify the backlog and every check

**Risk tier:** low — verification only; no code.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7, Task 8, Task 9

**Files:**
- Modify: `BACKLOG.md` only if a heading above was left behind

- [ ] **Step 1: Check the backlog**

Run: `grep '^# ' BACKLOG.md`
Expected: exactly one line, `# 2026-12-11: replay's fixture-head record can be overwritten by an agent process that outlives the run`, with that entry's text unchanged from `996effe54a` (`git diff 996effe54a -- BACKLOG.md` shows only removed entries). If another heading remains, remove it in a commit whose message carries the reason from the spec's Inventory.

- [ ] **Step 2: Run every check** (unsandboxed)

Run: `bun run check`, then `bun run quorum check`, then `git diff --quiet 996effe54a -- evidence && echo evidence-unchanged`, then `git status --short evidence`.
Expected: `bun run check` exits 0 (the base-failure rule in Global Constraints applies), with no `chromeTest` skipped; `quorum check` reports no invalid scenario; `evidence-unchanged`; status lists only the two untracked `launch.exit` and `launch-2.exit` files.

- [ ] **Step 3: Scans**

Run: `scripts/dollar-scan HEAD 996effe54a` (TIP then NOT_REF: what the branch adds) and `git diff 996effe54a HEAD | python3 ~/.claude/scripts/realval-scan.py` and `git log --format=%B 996effe54a..HEAD | python3 ~/.claude/scripts/realval-scan.py`
Expected: `hits: 0` from each.
