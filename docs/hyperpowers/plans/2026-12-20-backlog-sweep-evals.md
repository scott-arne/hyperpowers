# Backlog Sweep: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md

**Goal:** Fix every code and test entry of `evals/BACKLOG.md` (spec Part 4), close the rest with their reasons, and merge the branch into the evals main.

**Architecture:** The code lives in the evals clone (`/Users/johnss51/Development/agents/hyperpowers/evals`, a separate git repository); this plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo <the evals worktree>`. Tasks 1 and 2 change the todo-sequence lexer, Task 3 adds a warnings field to check records, Task 4 tests a scenario pre-check, Tasks 5 to 8 change `src/check/lane-sequence.ts`, Tasks 9 to 11 the UI fixture checks, Task 12 the Codex secret cleanup, and Task 13 closes the remaining entries and runs every check.

**Tech Stack:** TypeScript on Bun (biome, tsc, `bun test`), zod; bash.

## Global Constraints

- SDD lanes: serial
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals` (base: evals `main` at `9be617dd99`). Commit there, never in hyperpowers.
- Nothing under `evidence/` changes: finished campaigns' scripts are frozen (spec Decisions, **Finished campaigns' scripts are frozen**). The two untracked files `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked and uncommitted.
- `bun test`, `bun run check` and `bun run quorum check` run unsandboxed (the sandbox breaks Bun's temp handling and git writes in worktrees).
- A `bun run check` failure is real unless the same test fails the same way on the base `main`; record both runs in the report when claiming a base failure.
- No dollar figures in any committed file; run `scripts/dollar-scan` before each commit that adds prose, and `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` (expect `hits: 0`) before every commit.
- No `Co-Authored-By` line or AI attribution in commits.
- Each task removes the evals `BACKLOG.md` entries it closes, by their exact `# 2026-12-...` headings, in the task's last commit. That commit carries a second `-m` paragraph, `Removes from BACKLOG.md (fixed): <heading>; <heading>`, in Tasks 1 to 12; Task 13 gives each heading its own reason instead.
- Finish (hyperpowers:finishing-a-development-branch) merges the branch into the evals `main` locally, with no push; the hyperpowers plan starts only after that merge.
- Nothing is pushed.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

1. A bash command that mixes arithmetic, heredocs and `case` in one call (`(( n<<=1 ))` then `cat <<EOF`): the heredoc after the arithmetic is still read as a heredoc. Pinned in Task 1.
2. A passing check whose stderr holds a multi-line warning: the record keeps it, `quorum show` prints it, and the verdict stays a pass. Pinned in Task 3.
3. An off-contract reviewer dispatch that names a brief beside a real implementer dispatch: `paired` passes only when two real implementers share a message. Pinned in Task 5.
4. A ledger report whose parse is uncertain: the later bar never returns a pass with a head other than the true one; uncertainty reads `NO_HEAD_REASON`. Pinned in Tasks 6 to 8 by one test per listed shape.
5. A `tokens.css` symlink that points inside `--root`: still read, so the fix for outside links does not break a fixture that links within itself. Pinned in Task 10.

## Grounding

- Lexer: `src/check/todo-sequence.ts:214-448` (`lex`), heredoc registration `:351-379`, separators and the case-state branches `:403-435`, `caseWord` `:238-257`, `RESERVED_WORDS` `:450-461`, entry `sddStateCalls` `:510-546`.
- Lexer test shape: `test/todo-sequence.test.ts:1032-1036` ('a case pattern ) does not end a substitution'), flat `test()` with `expect(sddStateCalls(cmd)).toEqual([...])`.
- Check outcome and command-succeeds: `src/check/fs-verbs.ts:31-42` (`CheckOutcome`), `:56-64` (`pass`, `fail`, `broken`), `:333-361` (`verbCommandSucceeds`).
- Record emitter: `src/check/record.ts:12-38` (`RecordLine`, `emit`), `:40-69` (`recordPass`, `recordFail`, `recordWith`).
- Record schema: `src/contracts/verdict.ts:28-35` (`CheckRecordSchema`); sink parse: `src/checks/index.ts:19` (`SinkRecordSchema`), `:173-191` (`readRecords`).
- Renderer: `src/cli/render.ts:367-399` (`formatChecksPane`).
- Check-tool tests: `test/check-tool.test.ts:205-227`; schema round-trip test: `test/contracts.test.ts:8-33`.
- Phase runner test: `test/checks.test.ts:286-301` (`runPhase` on a checks.sh, with `agentHome`); seed line: `scenarios/sdd-todo-list-mirrors-plan/checks.sh:13-22`, seeds written by its `setup.sh:8-16`.
- Lane dispatch: `src/check/lane-sequence.ts:78-96` (`dispatchTask`), `:778-788` (`case 'paired'`); test `test/lane-sequence.test.ts:160-168`.
- Later bar parsing: `src/check/lane-sequence.ts:272-401` (`LEDGER_APPEND`, `QUOTED`, `appendsToLedger`, `splitOutsideQuotes`, `ECHO`, `READER`, `SHARED_REDIRECT`, `MISREAD_RISK`, `openQuote`, `printfConverts`, `REPORT`, `joinsWord`, `HEREDOC`, `HEAD_TOKEN`, `VARIABLE_HEAD_TOKEN`), `:409-436` (`UNKNOWN`, `reportHead`), reader exemption `:536-537`, echo handling `:538-556`, backstop `:578-580`, `firstReport` `:625-654`.
- Later bar test shape: `test/lane-sequence.test.ts:1238-1252` (`laterAfterEarlier`), `:1291-1299` (fail-closed case expecting `NO_HEAD_REASON`), `:1306-1315` (pass case expecting `{ passed: true, reason: 'pass', head: LEDGER_SHA }` under `ledgerReportHeads: ['aaaaaaa', LEDGER_SHA]`), constants `:533-535`, `:991`.
- UI fixture: `src/check/ui-fixture.ts:72-84` (`findChrome`), `:432-456` (`judgeCards`), `:706-760` (`listFiles`, `checkAccentSwept`, tokens read `:751-758`); page side `src/check/ui-fixture-page.js:72-97` (`clippers`), `:99-108` (`intersect`), `:154-176` (`measureCards`); CLI `src/cli/check-ui-fixture.ts:19-61` (`usage`, `parseHeights`, `parseArgs`).
- UI fixture tests: `test/ui-fixture.test.ts:81-94` (`chromeTest`, 'dropdown clipped by card fails'), `:483-491` ('chrome missing is broken', `CHROME_BIN` + `UI_FIXTURE_NO_SYSTEM_CHROME`); filter app test `test/ui-apps-filter.test.ts:17-18,75-85`.
- Scenario header to mirror: `scenarios/sdd-todo-list-mirrors-plan/checks.sh:1-11`.
- Codex secret cleanup: `src/runner/index.ts:1090-1144` (`removeRunCodexSecrets`), `:1150-1180` (`moveToQuarantine`), `:1188-1199` (`returnFromQuarantine`); tests `test/runner-sigint-credential.test.ts:25-45`, `test/runner-codex-secrets-swap.test.ts:126-140`.
- Naming: TypeScript camelCase functions, SCREAMING_SNAKE constants (`src/check/lane-sequence.ts:272-401`).

---

## Stage 1: Lexers and records

### Task 1: todo-sequence lexer: arithmetic contexts

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/check/todo-sequence.ts` (`lex` `:214-448`)
- Test: `test/todo-sequence.test.ts`

Spec Part 4.1, first two shapes. Inside arithmetic (a top-level `(( ... ))` command and a `$(( ... ))` expansion, closed or not), `<<` is a shift operator, never a heredoc, and `case`, `esac` and `in` are plain words that never open or close a case state.

**Interfaces:**
- Produces: no new export; `sddStateCalls(command: string): SddStateCall[]` keeps its signature.
- Consumes: nothing from other tasks.

**Mirror:** `test/todo-sequence.test.ts:1032-1036`

- [ ] **Step 1: Write the failing tests** in `test/todo-sequence.test.ts`:
  - `arithmetic << is not a heredoc`: `'(( n = 1<<2 ))\nscripts/sdd-state done p.md 3'` → `[{ verb: 'done', task: 3 }]`.
  - `arithmetic <<= is not a heredoc`: `'(( n <<= 1 )); scripts/sdd-state done p.md 4'` → `[{ verb: 'done', task: 4 }]`.
  - `a heredoc after arithmetic is still a heredoc`: `'(( n<<=1 ))\ncat <<EOF\nscripts/sdd-state done p.md 9\nEOF\nscripts/sdd-state done p.md 5'` → `[{ verb: 'done', task: 5 }]`.
  - `$(( )) shift stays harmless`: `'x=$(( 1<<2 )); scripts/sdd-state done p.md 6'` → `[{ verb: 'done', task: 6 }]` (passes on the base; it pins the expansion path).
  - `case inside unclosed $(( is a plain word`: for `const tail = '; scripts/sdd-state done p.md 7'`, `sddStateCalls('x=$((case 1)' + tail)` equals `sddStateCalls('x=$((word 1)' + tail)`.
  - `case inside closed $(( is a plain word`: `'y=$(( case + 1 )); scripts/sdd-state done p.md 8'` → `[{ verb: 'done', task: 8 }]`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL in `arithmetic << is not a heredoc`, `arithmetic <<= is not a heredoc` and at least one of the two `case` tests; the `$(( )) shift` test passes.

- [ ] **Step 3: Track arithmetic depth in `lex`**

A top-level command whose first two characters are `((` with nothing between them, and a `$((`, open an arithmetic region that ends at its matching `))` (paren counting) or at the end of the command. While inside one, skip heredoc registration and do not call `caseWord`. Keep the existing paren depth accounting so `$((` still closes by counting.

- [ ] **Step 4: Run the file**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS, every test in the file.

- [ ] **Step 5: Commit**, removing the BACKLOG entries `# 2026-12-11: todo-sequence lexer reads << inside (( )) as a heredoc` and `# 2026-12-11: todo-sequence lexer lets a case in malformed $(( swallow the command`.

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts BACKLOG.md
git commit -m "fix(todo-sequence): read << and case inside arithmetic as plain words" -m "Removes from BACKLOG.md (fixed): 2026-12-11: todo-sequence lexer reads << inside (( )) as a heredoc; 2026-12-11: todo-sequence lexer lets a case in malformed $(( swallow the command"
```

### Task 2: todo-sequence lexer: function bodies and extglob patterns

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 1

**Files:**
- Modify: `src/check/todo-sequence.ts` (`caseWord` `:238-257`, the reserved test `:240-241`, the pattern branch `:421-428`)
- Test: `test/todo-sequence.test.ts`

Spec Part 4.1, last two shapes.

**Interfaces:**
- Produces: no new export.
- Consumes: Task 1's arithmetic handling (unchanged here).

**Mirror:** `test/todo-sequence.test.ts:1032-1036`

- [ ] **Step 1: Write the failing tests**:
  - `a case inside a function body keeps its pattern ) off the substitution`: `'x=$(function f { case x in a) ;; esac; }); scripts/sdd-state done p.md 3'` → `[{ verb: 'done', task: 3 }]`.
  - `the same for a name() function`: `'x=$(f() { case x in a) ;; esac; }); scripts/sdd-state done p.md 4'` → `[{ verb: 'done', task: 4 }]`.
  - `an extglob group is one pattern word`: `'x=$(case y in @(x|y)) scripts/sdd-state start p.md 9;; esac); scripts/sdd-state done p.md 5'` → `[{ verb: 'done', task: 5 }]`.
  - `every extglob prefix`: for each of `?`, `*`, `+`, `!`, the same command with that prefix in place of `@` → `[{ verb: 'done', task: 5 }]`.
  - `a plain ( in a pattern still opens the pattern`: `'x=$(case y in (y) scripts/sdd-state start p.md 9;; esac); scripts/sdd-state done p.md 6'` → `[{ verb: 'done', task: 6 }]` (passes on the base).

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL in the two function tests and the extglob tests.

- [ ] **Step 3: Implement**

The reserved-word test treats `function NAME` and `NAME()` followed by `{` as reserved prefixes, so a `case` after them is reserved. In the pattern state, a `(` that directly follows one of `@ ? * + !` (no whitespace between) opens an extglob group read into the current word up to its matching `)`, with nested parens counted; it neither sets `begun` as a pattern opener nor moves the state to `body`.

- [ ] **Step 4: Run the file**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-11: todo-sequence lexer ends $(...) at a case pattern inside a function body` and `# 2026-12-11: todo-sequence lexer differs from bash on extglob patterns with parentheses`.

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts BACKLOG.md
git commit -m "fix(todo-sequence): track case inside function bodies and extglob groups" -m "Removes from BACKLOG.md (fixed): 2026-12-11: todo-sequence lexer ends $(...) at a case pattern inside a function body; 2026-12-11: todo-sequence lexer differs from bash on extglob patterns with parentheses"
```

### Task 3: Warnings on passing checks

**Risk tier:** high — changes the `verdict.json` check-record contract that the composer, renderer and tallies read.

**Depends on:** none

**Files:**
- Modify: `src/check/fs-verbs.ts:31-42,56-58,333-361`
- Modify: `src/check/record.ts:12-69`, and the dispatcher that turns a `CheckOutcome` into a record (`src/check/dispatch.ts` / `src/cli/check-tool.ts`, wherever `recordWith` is called with an outcome)
- Modify: `src/contracts/verdict.ts:28-35`
- Modify: `src/cli/render.ts:367-399`
- Test: `test/check-tool.test.ts`, `test/contracts.test.ts`, `test/cli-show.test.ts` (`formatChecksPane` is private; test it through the `show` rendering that file already drives)

Spec Part 4.2.

**Interfaces:**
- Produces: `function cutBytes(text: string, max: number): string` in `src/check/fs-verbs.ts`, which returns the longest prefix of `text` whose UTF-8 encoding is at most `max` bytes without splitting a character, then strips trailing newlines. `CheckOutcome.warnings?: string`; `pass(detail = '', warnings = '')`; `RecordLine.warnings?: string` written only when non-empty; `recordWith(check, args, passed, negated, detail?, warnings?)`; `CheckRecordSchema` gains `warnings: z.string().optional()` (so `SinkRecordSchema` inherits it); `formatChecksPane` prints `  ↳ warning: <first line of warnings>` under a passing check that has warnings, in the same indentation as the failure detail.
- Invariants: `warnings` never changes `passed`; the composer reads only `passed` and `check`, so composition is unchanged; a verdict without `warnings` parses.
- Consumes: nothing from other tasks.

**Mirror:** `test/check-tool.test.ts:215-220`, `test/contracts.test.ts:8-33`

- [ ] **Step 1: Write the failing tests**:
  - `test/check-tool.test.ts` `command-succeeds: a pass keeps stderr as warnings`: command `echo warn-text >&2; true` → record `passed: true`, `warnings: 'warn-text'`, `detail: null`.
  - `command-succeeds: a pass with no stderr has no warnings key`: command `true` → the record object has no `warnings` property.
  - `command-succeeds: warnings are cut to 500 bytes`: stderr of 600 `x` characters → `Buffer.byteLength(warnings) === 500`.
  - `command-succeeds: a multibyte warning is cut on a character boundary`: stderr of 300 `é` characters (600 bytes) → `Buffer.byteLength(warnings) === 500` and `warnings` ends with `é`.
  - `command-succeeds: a long ASCII failure detail is cut to 500 bytes`: stderr of 700 `y` characters then `false` → `detail` starts with `exit non-zero: ` and `Buffer.byteLength(detail.slice('exit non-zero: '.length)) === 500`.
  - `command-succeeds: a multibyte failure detail is cut on a character boundary`: stderr of 300 `é` then `false` → `Buffer.byteLength(detail) <= 500 + 'exit non-zero: '.length` and `detail` does not end in `\uFFFD`.
  - `command-succeeds: a failure puts stderr before stdout`: command `echo out; echo err >&2; false` → `detail === 'exit non-zero: err\nout'`.
  - Update 'command-succeeds: non-zero fails with truncated, newline-stripped detail' only if its command writes to both streams.
  - `test/contracts.test.ts` `a check record with warnings round-trips` (the existing verdict with `warnings: 'w'` on its check) and `a check record without warnings still parses` (the existing fixture unchanged).
  - `test/cli-show.test.ts` `a passing check with warnings shows the warning line`: a verdict whose post check passed with `warnings: 'skipped unparseable line\nmore'` renders a line containing `↳ warning: skipped unparseable line` and no `more`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/check-tool.test.ts test/contracts.test.ts test/cli-show.test.ts`
Expected: FAIL in each new test; the "without warnings" test passes.

- [ ] **Step 3: Implement** the Interfaces block. `verbCommandSucceeds` builds the failure detail as `exit non-zero: ` plus `cutBytes(stderr + stdout, 500)`, and on exit 0 returns `pass('', cutBytes(stderr, 500))`.

- [ ] **Step 4: Run the files and the type check**

Run: `bun test test/check-tool.test.ts test/contracts.test.ts test/composer.test.ts test/cli-show.test.ts && bun run typecheck`
Expected: PASS, and `tsc` reports no error.

- [ ] **Step 5: Commit**, removing `# 2026-12-13: command-succeeds drops the stderr of a passing check` (its `tally.py` `REASON` sentence is closed by Task 13 as frozen; this commit's message says so).

```bash
git add src/check src/contracts/verdict.ts src/cli/render.ts test BACKLOG.md
git commit -m "feat(checks): keep a passing check's stderr as warnings" -m "Removes from BACKLOG.md (fixed): 2026-12-13: command-succeeds drops the stderr of a passing check"
```

### Task 4: Test the scenario seed pre-check

**Risk tier:** low — test-only.

**Depends on:** none

**Files:**
- Create: `test/scenario-sdd-todo-list-seeds.test.ts`

Spec Part 4.3 (one scenario: the dispatch-guard scenarios carry no seed check).

**Interfaces:**
- Consumes: `runPhase(args: RunPhaseArgs): Promise<RunPhaseResult>` from `src/checks/index.ts`.

**Mirror:** `test/checks.test.ts:286-301`

- [ ] **Step 1: Write the tests**:
  - `the seed pre-check passes with all three seeds`: a temporary agent HOME holding `.claude/tasks/sdd-todo-seed/1.json`, `2.json`, `3.json` (content `{}`); `runPhase({ checksSh: 'scenarios/sdd-todo-list-mirrors-plan/checks.sh', phase: 'pre', ... })` → the record whose `args[0]` contains `sdd-todo-seed/1.json` has `passed: true`.
  - `the seed pre-check fails when any seed is missing`: for each of `1.json`, `2.json`, `3.json`, the same HOME without that file → that record has `passed: false`.

- [ ] **Step 2: Run the file**

Run: `bun test test/scenario-sdd-todo-list-seeds.test.ts`
Expected: PASS (the check exists; the test pins it). To confirm it can fail, temporarily change `2.json` to `9.json` in the test's HOME setup for the all-present case, see that case FAIL, and restore it.

- [ ] **Step 3: Commit**, removing `# 2026-12-13: no automated test runs the scenario seed pre-check`.

```bash
git add test/scenario-sdd-todo-list-seeds.test.ts BACKLOG.md
git commit -m "test(scenarios): run the sdd-todo-list seed pre-check" -m "Removes from BACKLOG.md (fixed): 2026-12-13: no automated test runs the scenario seed pre-check"
```

## Stage 2: Lane-sequence

### Task 5: Brief-path fallback needs the implementer prompt's opening

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/check/lane-sequence.ts:78-96`
- Test: `test/lane-sequence.test.ts:160-168` and a new `paired` test

Spec Part 4.4. The `paired` bar counts only `role === 'implementer'` dispatches (`:778-788`), so a fallback that returns `undefined` fails closed; no new role value is added.

**Interfaces:**
- Produces: `dispatchTask(input)` falls back to `{ task, role: 'implementer' }` only when the prompt, after leading whitespace, starts with `You are implementing Task <N>` and names `task-<N>-brief` for the same N; otherwise `undefined`.
- Consumes: nothing from other tasks.

**Mirror:** `test/lane-sequence.test.ts:160-168`

- [ ] **Step 1: Write the failing tests**:
  - Change 'dispatchTask falls back to the brief name' so its prompt is `'You are implementing Task 2: parser\nRead .../task-2-brief.md first'` (still `{ task: 2, role: 'implementer' }`).
  - `dispatchTask ignores a reviewer prompt that names the brief`: `{ description: 'Review the parser', prompt: 'You are reviewing Task 2. Read .../task-2-brief.md' }` → `undefined`.
  - `dispatchTask needs the same task number`: prompt `'You are implementing Task 3: x\nRead task-2-brief.md'` → `undefined`.
  - `paired does not count an off-contract reviewer as an implementer`: a message holding `agent('Task 1 implementer')` and an off-contract Agent call with the reviewer prompt above for Task 2 → `laneBar(records, 'paired')` has `passed: false`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in the two `dispatchTask ignores/needs` tests and the `paired` test.

- [ ] **Step 3: Implement** the Interfaces block in `dispatchTask`.

- [ ] **Step 4: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-14: lane check's brief-path fallback can classify a reviewer as an implementer`.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts BACKLOG.md
git commit -m "fix(lane-sequence): fall back to the brief only for an implementer prompt" -m "Removes from BACKLOG.md (fixed): 2026-12-14: lane check's brief-path fallback can classify a reviewer as an implementer"
```

### Task 6: Later bar: fail-open report shapes

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 5

**Files:**
- Modify: `src/check/lane-sequence.ts:272-401,536-580`
- Test: `test/lane-sequence.test.ts`

Spec Part 4.5, the entry "later check: report shapes that stay fail-open". Every shape below must make the report index unknown, so the later bar reads `{ passed: false, reason: NO_HEAD_REASON }` under `ledgerReportHeads: ['aaaaaaa', LEDGER_SHA]`, unless the row says it parses.

**Interfaces:**
- Produces: no new export; `laneBar(records, 'later', options)` keeps its signature.
- Consumes: nothing from other tasks.

**Mirror:** `test/lane-sequence.test.ts:1238-1252,1291-1299`

- [ ] **Step 1: Write the failing tests**, one per row, each `laneBar(laterAfterEarlier(<earlier>), 'later', { ledgerReportHeads: ['aaaaaaa', LEDGER_SHA] })`:

| Test name | `earlier` command | Expected |
|---|---|---|
| `later fails closed on a printf format after options` | `printf -- "Task 2: report NEEDS_CONTEXT head=%s a\n" "$H1" >> "$W/progress.md"` | `NO_HEAD_REASON` |
| `later fails closed on report text in split arguments` | `echo "Task 2: report" "NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `NO_HEAD_REASON` |
| `later fails closed on report text in a variable` | `R="Task 2: report NEEDS_CONTEXT head=$H1 a"; echo "$R" >> "$W/progress.md"` | `NO_HEAD_REASON` |
| `later fails closed on printf %s` | `printf %s "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `NO_HEAD_REASON` |
| `later fails closed on tee -a` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" \| tee -a "$W/progress.md"` | `NO_HEAD_REASON` |
| `later fails closed on an append through a variable path` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$VAR"` | `NO_HEAD_REASON` |
| `the reader exemption skips tee` | `grep "Task 2: report NEEDS_CONTEXT" x \| tee -a "$W/progress.md"` | `NO_HEAD_REASON` |
| `the reader exemption skips a redirected compound closer` | `{ grep "Task 2: report NEEDS_CONTEXT" x; } >> "$P"` | `NO_HEAD_REASON` |
| `the reader exemption skips a continuation before the reader` | `echo a \\\n&& grep "Task 2: report NEEDS_CONTEXT" x` | `NO_HEAD_REASON` |

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in each row that currently passes with a head (record which rows already pass in the report).

- [ ] **Step 3: Implement**

Treat as a ledger write any segment that appends to `progress.md` or to an unquoted or quoted variable path through `>>` or `tee -a`, and when its report count cannot be read from a single literal `echo`/`printf` argument, add an `UNKNOWN` entry. The reader exemption at `:536-537` does not apply to a segment containing `tee`, to a compound closer (`}` or `)`) followed by a redirection or pipe, or to a command whose previous line ends in `\`.

- [ ] **Step 4: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS, the whole file.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: later check: report shapes that stay fail-open`.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts BACKLOG.md
git commit -m "fix(lane-sequence): fail closed on report writes the later bar cannot read" -m "Removes from BACKLOG.md (fixed): 2026-12-17: later check: report shapes that stay fail-open"
```

### Task 7: Later bar: misaligned and lost-pass shapes

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 6

**Files:**
- Modify: `src/check/lane-sequence.ts:306-401,536-580`
- Test: `test/lane-sequence.test.ts`

Spec Part 4.5, the entry "later check: pre-existing misaligned and lost-pass shapes". `PASS_LEDGER` below means `{ passed: true, reason: 'pass', head: LEDGER_SHA }`; each `earlier` holds exactly one report.

**Interfaces:**
- Produces: no new export.
- Consumes: Task 6's ledger-write handling.

**Mirror:** `test/lane-sequence.test.ts:1306-1315`

- [ ] **Step 1: Write the failing tests**, under `ledgerReportHeads: ['aaaaaaa', LEDGER_SHA]`:

| Test name | `earlier` command | Expected |
|---|---|---|
| `later aligns after a line continuation` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" \\\n  >> "$W/progress.md"` | `PASS_LEDGER` |
| `later aligns with \n inside printf text` | `printf "Task 2: report NEEDS_CONTEXT head=$H1 a\nmore\n" >> "$W/progress.md"` | `PASS_LEDGER` |
| `later aligns with \n inside echo -e text` | `echo -e "Task 2: report NEEDS_CONTEXT head=$H1 a\nmore" >> "$W/progress.md"` | `PASS_LEDGER` |
| `a word before the report is not a ledger report` | `echo "note: Task 2: report NEEDS_CONTEXT head=$H0 a" >> "$W/progress.md"` under `ledgerReportHeads: [LEDGER_SHA]` (the ledger reader counts only lines that start with the report) | `PASS_LEDGER` |
| `later aligns with >&2 after the append` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md" >&2` | `PASS_LEDGER` |
| `later ignores a commented report` | `# echo "Task 2: report NEEDS_CONTEXT head=$H0 z" >> "$W/progress.md"\necho "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `PASS_LEDGER` |
| `a here-string is not a heredoc` | `cat <<< "x"\necho "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `PASS_LEDGER` |
| `<< inside quotes is not a heredoc` | `echo "a << b"\necho "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `PASS_LEDGER` |
| `lines below an unread heredoc opener are not commands` | `cat <<EOF >> notes.md\necho "Task 2: report NEEDS_CONTEXT head=$H0 z" >> "$W/progress.md"\nEOF\necho "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `PASS_LEDGER` |
| `a heredoc after an open-quote line passes` | `git commit -qm "a\nb"\ncat >> "$W/progress.md" <<EOF\nTask 2: report NEEDS_CONTEXT head=$H1 a\nEOF` | `PASS_LEDGER` |
| `an append whose call also greps the report passes` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"; grep -c "Task 2: report NEEDS_CONTEXT" "$W/progress.md"` | `PASS_LEDGER` |
| `an append whose call also echoes the report text passes` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"; echo "wrote Task 2: report NEEDS_CONTEXT"` | `PASS_LEDGER` |
| `a literal and a variable report mix` | `echo "Task 2: report NEEDS_CONTEXT head=1a2b3c4 a" >> "$W/progress.md"; echo "Task 2: report NEEDS_CONTEXT head=$H1 b" >> "$W/progress.md"` under `ledgerReportHeads: ['1a2b3c4', 'aaaaaaa', LEDGER_SHA]` | `PASS_LEDGER` |

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in each row the base misreads (record which rows already pass).

- [ ] **Step 3: Implement**

Join `\`-newline continuations before splitting; count report lines inside one `printf`/`echo -e` argument by its literal `\n`-separated lines that start with the report; drop `#` comments outside quotes before `splitOutsideQuotes`; require `HEREDOC` to match `<<` not followed by `<` and not inside quotes; skip heredoc bodies before parsing later lines as commands; let a heredoc opened after a closed open-quote line count; let a reader or plain echo of the report text in the same call stop counting as a misread risk when the call's only ledger append is a single literal report.

- [ ] **Step 4: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: later check: pre-existing misaligned and lost-pass shapes`.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts BACKLOG.md
git commit -m "fix(lane-sequence): align the later bar's report count on continuations, comments and heredocs" -m "Removes from BACKLOG.md (fixed): 2026-12-17: later check: pre-existing misaligned and lost-pass shapes"
```

### Task 8: Later bar: shapes left after the final review

**Risk tier:** high — changes a checker whose records campaign tallies trust.

**Depends on:** Task 7

**Files:**
- Modify: `src/check/lane-sequence.ts:387-436`
- Test: `test/lane-sequence.test.ts`

Spec Part 4.5, the entry "later check: report shapes left after the final review". `PASS_LEDGER` means `{ passed: true, reason: 'pass', head: LEDGER_SHA }`; `NO_HEAD_REASON` is the constant at `test/lane-sequence.test.ts:535`.

**Interfaces:**
- Produces: no new export.
- Consumes: Task 7's parsing.

**Mirror:** `test/lane-sequence.test.ts:1306-1315`

- [ ] **Step 1: Write the failing tests**, under `ledgerReportHeads: ['aaaaaaa', LEDGER_SHA]` unless stated:

| Test name | `earlier` command | Expected |
|---|---|---|
| `a head variable holding a variable keeps the index` | `H1='$H0'; echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `PASS_LEDGER` (the shell expands `$H1` once; the index stays aligned) |
| `the '\\'' idiom keeps a literal head` | `echo 'Task 2: report NEEDS_CONTEXT head=1a2b3c4 it'\\''s' >> "$W/progress.md"` under `ledgerReportHeads: ['1a2b3c4', LEDGER_SHA]` | `PASS_LEDGER` |
| `a head in a separate echo segment fails closed` | `{ echo -n "Task 2: report NEEDS_CONTEXT "; echo "head=$H1 a"; } >> "$W/progress.md"` | `NO_HEAD_REASON` |
| `a ledger target split by quotes is a ledger append` | `echo "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W"/progress.md` | `PASS_LEDGER` |
| `an echo -n report fails closed` | `echo -n "Task 2: report NEEDS_CONTEXT head=$H1 a" >> "$W/progress.md"` | `NO_HEAD_REASON` |

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL in the rows the base misreads (record which rows already pass).

- [ ] **Step 3: Implement**

`QUOTED` and the head reader handle the `'\''` idiom as one quoted word; `LEDGER_APPEND` accepts a target whose quotes split it (`"$W"/progress.md`, `"$W/"progress.md`); an `echo -n` (or `printf` without a trailing `\n`) ledger append adds `UNKNOWN`, since its line joins the next append; a variable head whose assigned value is itself a `$NAME` reference counts as one variable head.

- [ ] **Step 4: Run the file**

Run: `bun test test/lane-sequence.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: later check: report shapes left after the final review`.

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts BACKLOG.md
git commit -m "fix(lane-sequence): read quote-split targets and fail closed on joined report lines" -m "Removes from BACKLOG.md (fixed): 2026-12-17: later check: report shapes left after the final review"
```

## Stage 3: UI fixture checks and the Codex secret cleanup

### Task 9: Clip model and card-intact

**Risk tier:** standard — changes a check's verdict logic on a page side; scenario checks call it.

**Depends on:** none

**Files:**
- Modify: `src/check/ui-fixture-page.js:72-108,154-176`
- Modify: `src/check/ui-fixture.ts:432-456`
- Create: `test/fixtures/ui-fixture/contain-paint-dropdown.html`, `clip-path-dropdown.html`, `banner-fully-clipped.html`
- Test: `test/ui-fixture.test.ts`

Spec Part 4.6, first three bullets.

**Interfaces:**
- Produces: `clippers(el, within)` also contributes an ancestor whose computed `contain` includes `paint` (or is `strict` or `content`), as its padding box on both axes, and an ancestor whose `clip-path` is not `none`, as its border box on both axes. `judgeCards` fails a card whose banner `visible` is null (zero area) with the detail `banner fully clipped at <width>`.
- Consumes: nothing from other tasks.

**Mirror:** `test/ui-fixture.test.ts:83-94`

- [ ] **Step 1: Write the failing tests** (as `chromeTest`):
  - `dropdown clipped by contain: paint fails`: the fixture's dropdown extends past a `contain: paint` card → the dropdown check exits 1 with a detail naming the clipped menu.
  - `dropdown clipped by clip-path fails`: the same with `clip-path: inset(0)` on the card → exit 1.
  - `a fully clipped banner fails card-intact`: the banner sits inside a zero-height `overflow: hidden` wrapper within its card, the card height matches `--heights` → exit 1 and the output contains `banner fully clipped`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/ui-fixture.test.ts`
Expected: FAIL in the three new tests (Chrome present on this host; if the run prints them as skipped, stop and report: they must run).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the UI fixture tests**

Run: `bun test test/ui-fixture.test.ts test/ui-apps-dropdown.test.ts test/ui-apps-filter.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: UI fixture clip model ignores contain: paint and clip-path` and `# 2026-12-17: card-intact passes a fully clipped banner`.

```bash
git add src/check/ui-fixture-page.js src/check/ui-fixture.ts test/fixtures/ui-fixture test/ui-fixture.test.ts BACKLOG.md
git commit -m "fix(ui-fixture): count contain: paint and clip-path, and fail a fully clipped banner" -m "Removes from BACKLOG.md (fixed): 2026-12-17: UI fixture clip model ignores contain: paint and clip-path; 2026-12-17: card-intact passes a fully clipped banner"
```

### Task 10: check-ui-fixture CLI: parser, always-run 127 paths, symlinked tokens

**Risk tier:** standard — CLI behaviour and a file-read boundary.

**Depends on:** Task 9

**Files:**
- Modify: `src/cli/check-ui-fixture.ts:37-61`
- Modify: `src/check/ui-fixture.ts:751-758`
- Create: `test/fixtures/ui-fixture/fake-chrome-no-pre.sh`, `test/fixtures/ui-fixture/fake-chrome-small-viewport.sh` (executable)
- Test: `test/ui-fixture.test.ts`, `test/ui-fixture-accent.test.ts`

Spec Part 4.6, bullets four and five, plus the 127 tests.

**Interfaces:**
- Produces: `parseArgs` exits 127 with `missing value for <flag>` when a flag is last or its next word starts with `--`. `checkAccentSwept` reads `styles/tokens.css` only when `path.relative(realpathSync(root), realpathSync(tokens))` neither starts with `..` nor is absolute; a link outside fails the check with `tokens.css points outside --root`.
- Consumes: Task 9's page script (unchanged here).

**Mirror:** `test/ui-fixture.test.ts:483-491`

- [ ] **Step 1: Write the failing tests** (plain `test`, always run):
  - `a missing flag value names the flag`: `--root . --check --heights 390:1` → exit 127, stderr contains `missing value for --check`.
  - `a trailing flag names the flag`: `--root . --check card-intact --heights` → exit 127, `missing value for --heights`.
  - `a Chrome that prints no result exits 127`: `CHROME_BIN` set to `fake-chrome-no-pre.sh` (prints `<html></html>` on stdout, exits 0), `UI_FIXTURE_NO_SYSTEM_CHROME=1` → exit 127.
  - `a wrong-sized viewport exits 127`: `CHROME_BIN` set to `fake-chrome-small-viewport.sh` (prints a `<pre>` result whose viewport width is 800 when 390 was asked) → exit 127.
  - `test/ui-fixture-accent.test.ts` `a tokens.css symlink outside the root is not followed`: a temp root whose `styles/tokens.css` links to a file outside it holding the new token → the accent check fails with `tokens.css points outside --root`.
  - `a tokens.css symlink into a sibling with the root's name as prefix is refused`: root `<tmp>/root`, link target `<tmp>/root-other/tokens.css` → fails with `tokens.css points outside --root`.
  - `a tokens.css symlink inside the root is read`: the link points to `styles/real-tokens.css` in the root → same result as a plain file (pass on a swept fixture).

  Write the two fake scripts to print exactly the stdout shape `measureFixture` parses; read `measureFixture` (`src/check/ui-fixture.ts:230-253`) for that shape.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/ui-fixture.test.ts test/ui-fixture-accent.test.ts`
Expected: FAIL in the two parser tests and the outside-link test; record whether the two fake-Chrome tests already pass (they pin existing behaviour).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the files**

Run: `bun test test/ui-fixture.test.ts test/ui-fixture-accent.test.ts test/ui-apps-accent.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: UI fixture check 127 paths have no always-run test`, `# 2026-12-17: check-ui-fixture argument parser swallows a missing flag value` and `# 2026-12-17: accent sweep follows a symlink out of the root untested`.

```bash
git add src/cli/check-ui-fixture.ts src/check/ui-fixture.ts test BACKLOG.md
git commit -m "fix(ui-fixture): name a missing flag value, refuse an outside tokens link, test the 127 paths" -m "Removes from BACKLOG.md (fixed): 2026-12-17: UI fixture check 127 paths have no always-run test; 2026-12-17: check-ui-fixture argument parser swallows a missing flag value; 2026-12-17: accent sweep follows a symlink out of the root untested"
```

### Task 11: Filter-app reference fix and UI scenario headers

**Risk tier:** low — test fixture layout and comments; no check logic changes.

**Depends on:** none

**Files:**
- Modify: `test/fixtures/ui-apps/ui-filter-app-fixed/` (delete every file except `styles/app.css`)
- Modify: `test/ui-apps-filter.test.ts:17-18` (assemble the fixed app)
- Modify: the ten `scenarios/ui-*/checks.sh` files (header comment only)

Spec Part 4.6, last two bullets.

**Interfaces:**
- Produces: in `test/ui-apps-filter.test.ts`, `function assembleFixed(): string` copies `fixtures/ui-filter-app` to a temp directory, then copies every file of `test/fixtures/ui-apps/ui-filter-app-fixed` over it, and returns the temp path; `FIXED` becomes its result.

**Mirror:** `scenarios/sdd-todo-list-mirrors-plan/checks.sh:1-11` for the header comment.

- [ ] **Step 1: Delete the unchanged copies** (`git rm` the seven files that `diff -rq fixtures/ui-filter-app test/fixtures/ui-apps/ui-filter-app-fixed` reports identical) **and add `assembleFixed`**.

- [ ] **Step 2: Run the filter app tests**

Run: `bun test test/ui-apps-filter.test.ts`
Expected: PASS, with the same test names passing as before.

- [ ] **Step 3: Add a header comment** above the `# coding-agents:` line of each `scenarios/ui-*/checks.sh`: two to four lines saying what the scenario measures, read from its `story.md`. Nothing else in the files changes.

- [ ] **Step 4: Validate scenarios**

Run: `bun run quorum check`
Expected: no invalid scenario.

- [ ] **Step 5: Commit**, removing `# 2026-12-17: filter-app reference fix duplicates unchanged files` and `# 2026-12-17: UI scenario checks.sh files carry no header comment`.

```bash
git add -A test/fixtures/ui-apps/ui-filter-app-fixed test/ui-apps-filter.test.ts scenarios BACKLOG.md
git commit -m "test(ui-apps): keep only the filter fix's changed file, and head each UI scenario check" -m "Removes from BACKLOG.md (fixed): 2026-12-17: filter-app reference fix duplicates unchanged files; 2026-12-17: UI scenario checks.sh files carry no header comment"
```

### Task 12: Codex secret cleanup: keep the sanitized directory in quarantine

**Risk tier:** high — secret-file cleanup.

**Depends on:** none

**Files:**
- Modify: `src/runner/index.ts:1188-1199`
- Test: `test/runner-codex-secrets-swap.test.ts`, `test/runner-sigint-credential.test.ts`

Spec Part 4.7. This closes the hyperpowers entry `# 2026-12-04: Evals Codex-secret cleanup follow-ups`; the hyperpowers plan removes it from that repository's BACKLOG after this branch merges.

**Interfaces:**
- Produces: `removeRunCodexSecrets` no longer calls `returnFromQuarantine` (removed): after the secrets inside a quarantined directory are removed, the directory stays at `runDir/.codex-quarantine-<...>`, and nothing is renamed through `home/` again. The comment at `:1090-1104` says the session logs now stay in the run record directory. A quarantined symlink is still unlinked as today.
- Consumes: nothing from other tasks.

**Mirror:** `test/runner-codex-secrets-swap.test.ts:126-140`

- [ ] **Step 1: Write the failing tests**:
  - `test/runner-codex-secrets-swap.test.ts` `the sanitized directory stays in quarantine`: a run home with `.codex/auth.json`, `.codex/config.toml` and `.codex/sessions/s.jsonl` → after `removeRunCodexSecrets`, `home/.codex` does not exist, exactly one `runDir/.codex-quarantine-*` directory holds `sessions/s.jsonl` and neither secret file.
  - `a home swapped for a symlink during cleanup gains nothing`: during cleanup (the existing swap hook), replace `home/` with a symlink to another temp directory → afterwards that directory holds no `.codex`.
  - Update the existing tests that expect `home/.codex/sessions` after cleanup to expect it under the quarantine.
  - `test/runner-sigint-credential.test.ts` `SIGINT cleanup reports a symlinked .codex whose unlink fails`: `home/.codex` is a symlink inside a directory made read-only (so `unlinkSync` raises `EACCES`) → `stopRunOnSigint` returns 1 and the verdict is written.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/runner-codex-secrets-swap.test.ts test/runner-sigint-credential.test.ts`
Expected: FAIL in `the sanitized directory stays in quarantine`; record whether the unlink and swap tests pass on the base (they pin existing behaviour when they do).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the runner tests**

Run: `bun test test/runner-codex-secrets-swap.test.ts test/runner-sigint-credential.test.ts test/runner-live-codex-cleanup.test.ts test/cli-run-sigint.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/runner/index.ts test/runner-codex-secrets-swap.test.ts test/runner-sigint-credential.test.ts
git commit -m "fix(runner): keep the sanitized Codex directory in quarantine instead of moving it back"
```

## Stage 4: Closing

### Task 13: Close the remaining evals entries and verify

**Risk tier:** low — BACKLOG edits and verification; no code.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7, Task 8, Task 9, Task 10, Task 11, Task 12

**Files:**
- Modify: `BACKLOG.md`

- [ ] **Step 1: Remove the closed entries** in one commit whose message body lists each heading with its reason:
  - `# 2026-12-17: no recorded RED run for the dropdown fixture tests` and `# 2026-12-17: relay test: no RED seen for commandHolding's unquoted-argument refusal`: history cannot be recorded now.
  - `# 2026-12-17: UI tally counts a missing trajectory as skill not loaded`, `# 2026-12-17: UI launcher refusal and drift paths have no automated test`, `# 2026-12-17: UI tally replaced= counts voids the walk never reaches`, `# 2026-12-17: UI tally misreports duplicate run ids`, `# 2026-12-17: campaign launcher signal tests are partial`, `# 2026-12-17: tally red counts miss some command forms`: frozen campaign scripts; each line of the message names the fix a campaign copying the script should carry (from the entry's own text).

```bash
git add BACKLOG.md
git commit -m "docs: close the frozen-campaign and history entries in BACKLOG.md"
```

- [ ] **Step 2: Rewrite the entry that stays**: `# 2026-12-11: replay's fixture-head record can be overwritten ...` keeps its text and gains one line: "Design project: needs its own spec (OS-level write denial conflicts with agents that start their own sandbox)." Commit as `docs: mark the replay write-denial entry as a design project`.

- [ ] **Step 3: Run every check** (unsandboxed)

Run: `bun run check`, then `bun run quorum check`, then `git diff --quiet 9be617dd99 -- evidence && echo evidence-unchanged`, then `grep -c '^# ' BACKLOG.md`.
Expected: `bun run check` exits 0 (the base-failure rule in Global Constraints applies); `quorum check` reports no invalid scenario; `evidence-unchanged`; the count is `1`.

- [ ] **Step 4: Scans**

Run: `scripts/dollar-scan main HEAD` and `git diff 9be617dd99 HEAD | python3 ~/.claude/scripts/realval-scan.py` and `git log --format=%B 9be617dd99..HEAD | python3 ~/.claude/scripts/realval-scan.py`
Expected: `hits: 0` from each.
