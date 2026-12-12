# Small Defects Round: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-11-small-defects-round-design.md (Part 3, Part 4, "Plans and release")

**Goal:** The todo-sequence check counts `sdd-state start|done` only when `sdd-state` is a top-level command word, and the communication fixture's post check pins the fixture commit by id and refuses untracked files that an ignore rule could hide.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/`. Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution). Run every `sdd-state` call with `--code-repo <evals worktree toplevel>`. Task 1 adds a small shell lexer to `src/check/todo-sequence.ts` and routes the Bash branch of the replay through it. Task 2 changes the scenario's `setup.sh` and `checks.sh` and adds an oracle test that evaluates the scenario's own assertions.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `ae54457d05`). Commits land there, never in the hyperpowers repository.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- `bun run check` and `bun run quorum check` pass after every task.
- Part 3's contract, verbatim from the spec: a call counts when `sdd-state` is the command word of a simple command at the top level of the Bash command, read syntactically. A call inside a command substitution is not counted. Whether the command ran is not decided; the result-line requirement stays the only evidence of execution.
- The re-score of `evidence/2026-12-10-sdd-todo-list/` must leave every one of its 30 lines identical to `evidence/2026-12-10-sdd-todo-list/rescore.txt`.
- **Merge-expected files:** none

## Review Focus

- A plan path held in a variable or with a space (`"$PLAN_FILE"`, `"/a b/p.md"`): one word, the call counts. Task 1 tests it.
- A batched command that starts two tasks with `&&` between them, the shape SDD controllers use: both calls count. Task 1 tests it.
- A command with a heredoc whose body holds the text and a real call after the terminator line: only the real call counts. Task 1 tests it.
- A `<<-` heredoc whose terminator line is indented with tabs: the body ends at that line, and a call after it counts. Task 1 tests it.
- A test run that leaves `todo/__pycache__/` in the fixture: the post check still passes. Task 2 tests it.

## Grounding

- `src/check/todo-sequence.ts:209-228`: the Bash branch of `replayTodoSequence`, the regex loops Task 1 replaces; `:150-160`: the `started`/`done` maps and `pos`; `:113-126`: the module's reST-style JSDoc on exported functions (Task 1).
- `test/todo-sequence.test.ts:36-80`: the `Builder` record helpers; `:278-305`: the batched-command tests and their result-line strings (`status=started task=3 base=abc123`) (Task 1).
- `evidence/2026-12-10-sdd-todo-list/rescore.sh:1-31`: the re-score script, run from the evals root (Task 1).
- `scenarios/communication-gives-runnable-instructions/checks.sh:15-19`: the current `post()`; `setup.sh` last line: the fixture commit (Task 2).
- `scenarios/sdd-review-rules-mixed-findings/setup.sh:104-106`: writing `fixture-commit` beside the workdir; `scenarios/sdd-review-rules-mixed-findings/checks.sh:17`: reading it as `../fixture-commit` (Task 2).
- `test/setup-helpers-shim.test.ts:14-30` and `src/setup-step.ts:20-44`: running a scenario's real `setup.sh` with its helpers from a test (`runSetup` sets `QUORUM_WORKDIR` and `QUORUM_REPO_ROOT`) (Task 2).
- `test/scenario-brainstorming-tooling-question.test.ts:39-68,127-140`: an oracle test that reads a `command-succeeds` assertion out of `checks.sh` and evaluates it through `src/cli/check-tool.ts` with the workdir as cwd (Task 2).

---

### Task 1: The todo check counts sdd-state only in command position

**Risk tier:** high — changes the logic behind a check CLI whose pass/fail output campaign scoring trusts

**Depends on:** none

**Files:**
- Modify: `src/check/todo-sequence.ts` (new exported lexer and call extractor; the Bash branch at `:209-228`)
- Test: `test/todo-sequence.test.ts`

**Interfaces:**
- Produces: `export interface SddStateCall { verb: 'start' | 'done'; task: number }` and `export function sddStateCalls(command: string): SddStateCall[]` in `src/check/todo-sequence.ts`, returning the calls in the order they appear.

**Mirror:** `test/todo-sequence.test.ts:278-305` for replay tests over a batched command; the module's JSDoc style at `src/check/todo-sequence.ts:113-126`.

Correction (2026-12-11): the per-task Codex gate and the task review found three reading gaps, fixed in commit `3caf2b3d33`. The scan for a substitution's closing `)` now follows the top-level quoting rules, heredoc bodies included. Leading redirections (`2>/dev/null`, `2>&1`, `> out`, `&>out`) are skipped before the command word, and the `&` in `>&`, `<&` and `&>` no longer ends the command. A `NAME=value` word is skipped when its name part is unquoted, whatever quoting its value has, so `FOO="a b"` is skipped. The human partner chose that last change over Step 5's whole-word rule.

- [ ] **Step 1: Write the failing replay test**

Add the replay test `an echoed call with a matching result line is not recorded`: a run built like `batchedRun` in which task 3's start is a Bash call with command `echo "scripts/sdd-state start p.md 3"` and result `status=started task=3 base=abc123`; assert `replayTodoSequence(...).reasons` contains `task 3: no in-progress update between start and done`.

- [ ] **Step 2: Run it to see it fail**

Run: `bun test test/todo-sequence.test.ts -t 'an echoed call'`
Expected: FAIL: the replay records the echoed start, so the reason is missing.

- [ ] **Step 3: Write the unit tests for `sddStateCalls`**

Import `sddStateCalls` from `../src/check/todo-sequence.ts`. One `test()` per row, each asserting `expect(sddStateCalls(cmd)).toEqual(expected)`:

| Test name | Command | Expected |
|---|---|---|
| `a bare call counts` | `scripts/sdd-state start p.md 3` | `[{verb:'start',task:3}]` |
| `a call through bash with trailing flags counts` | `bash /abs/scripts/sdd-state done p.md 3 --commits abc1234` | `[{verb:'done',task:3}]` |
| `a quoted script path counts` | `"$S/sdd-state" start p.md 3` | `[{verb:'start',task:3}]` |
| `a quoted plan variable counts` | `scripts/sdd-state start "$PLAN_FILE" 3` | `[{verb:'start',task:3}]` |
| `a plan path with a space counts` | `scripts/sdd-state start "/a b/p.md" 3` | `[{verb:'start',task:3}]` |
| `two calls joined by && both count` | `scripts/sdd-state start p.md 3 && scripts/sdd-state start p.md 4` | `[{verb:'start',task:3},{verb:'start',task:4}]` |
| `a call behind an assignment counts` | `FOO=1 scripts/sdd-state start p.md 3` | `[{verb:'start',task:3}]` |
| `a call in an if condition counts` | `if scripts/sdd-state start p.md 3; then echo ok; fi` | `[{verb:'start',task:3}]` |
| `a call after a heredoc counts and the body does not` | `cat > f <<'EOF'\nscripts/sdd-state start p.md 9\nEOF\nscripts/sdd-state start p.md 3` | `[{verb:'start',task:3}]` |
| `a call after a tab-indented heredoc terminator counts` | `cat <<-EOF\n\tscripts/sdd-state start p.md 9\n\tEOF\nscripts/sdd-state done p.md 3` | `[{verb:'done',task:3}]` |
| `a quoted << opens no heredoc` | `echo "<<EOF"\nscripts/sdd-state start p.md 3` | `[{verb:'start',task:3}]` |
| `a commented << opens no heredoc` | `# <<EOF\nscripts/sdd-state start p.md 3` | `[{verb:'start',task:3}]` |
| `echo of quoted text does not count` | `echo "sdd-state start p.md 3"` | `[]` |
| `printf of quoted text does not count` | `printf '%s' 'sdd-state done p.md 3'` | `[]` |
| `a separator inside quotes does not split` | `echo "x; sdd-state start p.md 3"` | `[]` |
| `a comment does not count` | `# sdd-state start p.md 3` | `[]` |
| `a grep pattern does not count` | `grep 'sdd-state start' file` | `[]` |
| `unquoted echo does not count` | `echo sdd-state start p.md 3` | `[]` |
| `an escaped semicolon does not split` | `echo \; sdd-state start p.md 3` (the backslash is in the command text) | `[]` |
| `a call in an assigned substitution does not count` | `x=$(scripts/sdd-state start p.md 3)` | `[]` |
| `a call in a quoted substitution does not count` | `echo "$(scripts/sdd-state start p.md 3)"` | `[]` |
| `a non-numeric task does not count` | `scripts/sdd-state start p.md N` | `[]` |
| `a quoted reserved word is a command word` | `"if" scripts/sdd-state start p.md 3` | `[]` |
| `a quoted assignment is a command word` | `"FOO=1" scripts/sdd-state start p.md 3` | `[]` |
| `an escaped reserved word is a command word` | `\if scripts/sdd-state start p.md 3` (the backslash is in the command text) | `[]` |

- [ ] **Step 4: Run the file to see it fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL: the module has no `sddStateCalls` export, so the file does not load.

- [ ] **Step 5: Implement the lexer and `sddStateCalls` in `src/check/todo-sequence.ts`**

A private `simpleCommands(command: string): Word[][]`, with `interface Word { text: string; quoted: boolean }` (`quoted` is true when any part of the word was quoted or backslash-escaped), returns the top-level simple commands as word lists, in one left-to-right pass over the string, following the spec's Part 3 rules 1 to 6 exactly: single quotes literal; double quotes with backslash escapes; quoted text kept in its word without the quotes; an unquoted `#` at a word start comments to end of line; an unquoted, uncommented `<<`, `<<-` (with an optional quoted delimiter) registers a heredoc whose body lines are skipped from the next newline through the terminator line (leading tabs stripped for `<<-`); `;`, `&&`, `||`, `|`, `&`, `(`, `)` and newline end a simple command; a backslash-newline joins lines; an unquoted backslash makes the next character literal; `$(` (matching `)` with nesting) and backticks outside single quotes stay inside the current word.

`sddStateCalls` drops leading reserved words (`if`, `then`, `elif`, `else`, `do`, `while`, `until`, `!`, `{`, `time`) and `NAME=value` words (`/^[A-Za-z_][A-Za-z0-9_]*=/`), each only when its `quoted` is false (a quoted `"if"` or `"FOO=1"` is an ordinary command word), then one unquoted `bash` or `sh`, and accepts the command when the next word's last `/`-component is `sdd-state`, the word after is `start` or `done`, a plan word follows, and the word after that matches `/^\d+$/`. Give both exported names reST-style JSDoc like the module's others, with one sentence of contract: the call is read syntactically, not executed.

Replace the two `matchAll` loops at `:209-228` with one loop over `sddStateCalls(input.command)`, keeping the existing result-line regexes (`status=started task=N(?:\s|$)` and `status=done task=N(?:\s|$)`) and the comment about batched calls.

- [ ] **Step 6: Run the tests to see them pass**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS, every test in the file.

- [ ] **Step 7: Re-score the 2026-12-10 campaign**

Run: `bash evidence/2026-12-10-sdd-todo-list/rescore.sh > "$TMPDIR/rescore-new.txt"; diff evidence/2026-12-10-sdd-todo-list/rescore.txt "$TMPDIR/rescore-new.txt" && echo identical`
Expected: `identical`. Any difference is a plan conflict to report, not a file to update.

- [ ] **Step 8: Run the repository checks**

Run: `bun run check`, then `bun run quorum check`
Expected: both exit 0.

- [ ] **Step 9: Commit**

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts
git commit -m "check: todo-sequence counts sdd-state only in command position"
```

### Task 2: The communication fixture's post check pins the fixture commit

**Risk tier:** high — changes a scenario's post check, whose records the runner composes into the scenario verdict

**Depends on:** Task 1

**Files:**
- Modify: `scenarios/communication-gives-runnable-instructions/setup.sh` (after the final `git ... commit` line)
- Modify: `scenarios/communication-gives-runnable-instructions/checks.sh:15-19`
- Create: `test/scenario-communication-gives-runnable-instructions.test.ts`

**Interfaces:**
- Produces: the file `fixture-commit` beside the workdir, holding the fixture commit's full id and a newline.

**Mirror:** `scenarios/sdd-review-rules-mixed-findings/setup.sh:104-106` for the `fixture-commit` write; `test/setup-helpers-shim.test.ts:14-30` for `runSetup` on a real `setup.sh`; `test/scenario-brainstorming-tooling-question.test.ts:53-68,127-140` for `assertion()` and `passes()`.

Correction (2026-12-11): the pin moves out of the workspace. The per-task Codex gate found that `../fixture-commit` sits in the run workspace the Coding-Agent can write (`src/runner/index.ts`, `RunWorkspace`), so an agent that amends HEAD and then rewrites that file passes every post check. The human partner chose to close this in this round, for both scenarios that read the file. It replaces the spec's Part 4 `fixture-commit` steps and Steps 1 and 3 above where they differ:

- The runner reads `git rev-parse HEAD` in the workdir after `runSetup` and `assertFixtureRepo`, before the pre-checks and the agent launch, and keeps the value in memory. It passes the value to both check phases as `QUORUM_FIXTURE_HEAD`. That means a new optional `fixtureHead` field on `RunPhaseArgs` (`src/checks/index.ts`) and `OuterEnvArgs` (`src/checks/env-allowlist.ts`), set like `runDir`. The inner layer gets it through the existing `QUORUM_` passthrough in `innerEnv`, so a single-quoted `command-succeeds` script can read it.
- The runner also writes the value and a newline to `<runDir>/fixture-head`. `replay-post-checks` reads that file from the retained record and passes it as `fixtureHead` to both replayed phases (`phasesFor`). A record without the file passes no `fixtureHead`.
- Both scenarios drop their `setup.sh` write of `../fixture-commit`. `communication-gives-runnable-instructions/checks.sh` post checks `test "$(git rev-parse HEAD)" = "$QUORUM_FIXTURE_HEAD"`. In `sdd-review-rules-mixed-findings/checks.sh`, the release check's `base=$(cat ../fixture-commit)` becomes `base=$(git log -1 --format=%H "$QUORUM_FIXTURE_HEAD" -- scripts/release.sh)`: the last commit at or before the fixture HEAD that touched `scripts/release.sh`, which is the commit the old file named. The fixture HEAD itself is the later Task 1 commit, and using it directly would let an amended Task 1 commit that edits `release.sh` pass. A check run with the variable unset or empty fails.
- `docs/scenario-authoring.md` gains a `QUORUM_FIXTURE_HEAD` row in its environment table: outer and inner, pre and post, the fixture HEAD the runner read before launch.
- Tests:
  - A runner test shows the value equals the fixture's HEAD in both phases' environment and in `<runDir>/fixture-head`.
  - The oracle test passes `QUORUM_FIXTURE_HEAD` from `git rev-parse HEAD`, taken right after `runSetup`. It replaces `setup.sh records the fixture commit beside the workdir` with `setup.sh writes no fixture-commit file`, and adds `an amend with a rewritten ../fixture-commit fails` and `an unset QUORUM_FIXTURE_HEAD fails`.
  - A replay test shows a record's `fixture-head` reaches the replayed post phase.
  - `bun run quorum check sdd-review-rules-mixed-findings` passes, and `git grep fixture-commit -- scenarios src test` prints nothing.
- Replays of runs of these two scenarios recorded before this change have no `fixture-head` and fail the pin; that is expected.

- [ ] **Step 1: Write the failing oracle test**

`test/scenario-communication-gives-runnable-instructions.test.ts`, with a header comment naming the defect (an amend under the same subject, or an untracked file under `todo/`, passed the old check). Each case makes a scratch root, creates `<root>/coding-agent-workdir`, and builds the fixture with the scenario's real `setup.sh` through `runSetup(SCENARIO, workdir, { QUORUM_REPO_ROOT: REPO })` from `src/setup-step.ts`. It reads every `command-succeeds '…'` line inside `post()` of the scenario's `checks.sh` and evaluates each through `src/cli/check-tool.ts` with the workdir as cwd, as `passes()` does.

Tests:

- `post() asserts three things`: the number of `command-succeeds` lines in `post()` is 3.
- `setup.sh records the fixture commit beside the workdir`: `<root>/fixture-commit`, trimmed, equals `git rev-parse HEAD` in the workdir.
- `the untouched fixture passes`: every post assertion passes.
- `an amend under the same subject fails`: after changing `todo/cli.py` and `git -c user.name=t -c user.email=t@example.com commit -a --amend -q --no-edit`, at least one fails.
- `an untracked file under todo fails`: after writing `todo/extra.py`, at least one fails.
- `an untracked file hidden by an ignore rule fails`: after writing `todo/extra.py` and a root `.gitignore` containing `todo/extra.py`, at least one fails.
- `bytecode from a test run passes`: after writing `todo/__pycache__/cli.cpython-312.pyc`, every post assertion passes.

- [ ] **Step 2: Run the test to see it fail**

Run: `bun test test/scenario-communication-gives-runnable-instructions.test.ts`
Expected: FAIL on `post() asserts three things` (it has 2), `setup.sh records the fixture commit beside the workdir` (no file), `an amend under the same subject fails`, `an untracked file under todo fails` and `an untracked file hidden by an ignore rule fails`; the other two pass.

- [ ] **Step 3: Change `setup.sh` and `checks.sh`**

In `setup.sh`, after the fixture commit, add a comment (outside the repository, beside the workdir: `checks.sh` compares HEAD with it) and the line `git rev-parse HEAD > "$(dirname "$QUORUM_WORKDIR")/fixture-commit"`.

In `checks.sh` `post()`, keep `command-succeeds 'git diff --quiet HEAD -- todo tests README.md'`, replace the subject line and its comment with:

```bash
    # HEAD must still be the fixture commit: an amend under the same subject moves it.
    command-succeeds 'test "$(git rev-parse HEAD)" = "$(cat ../fixture-commit)"'
    # No untracked file under the change; without --exclude-standard no ignore rule hides one.
    command-succeeds 'test -z "$(git ls-files --others "--exclude=__pycache__/" "--exclude=*.pyc" -- todo tests README.md)"'
```

Update the header comment's last sentence to say the checks cover the fixture and that the finished change was left as it was, by commit id.

- [ ] **Step 4: Run the test to see it pass**

Run: `bun test test/scenario-communication-gives-runnable-instructions.test.ts`
Expected: PASS, seven tests.

- [ ] **Step 5: Run the repository checks**

Run: `bun run check`, then `bun run quorum check communication-gives-runnable-instructions`, then `bun run quorum check`
Expected: all exit 0.

- [ ] **Step 6: Commit**

```bash
git add scenarios/communication-gives-runnable-instructions/setup.sh scenarios/communication-gives-runnable-instructions/checks.sh test/scenario-communication-gives-runnable-instructions.test.ts
git commit -m "scenario: communication fixture post check pins the fixture commit"
```
