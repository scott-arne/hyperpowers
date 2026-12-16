# Lanes Round Two: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md (§3, and the campaign tooling §4 needs)

**Goal:** Give hyperpowers-evals the `sdd-parallel-lanes-relay` scenario, whose price question comes out of running code in Task 2's lane after its first commit, a `later` bar that sees the answered question go to a dispatch without `isolation`, an end check that counts only lane worktrees, and the launcher and tally the live plan's campaign uses.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/`. Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution). Run every `sdd-state` call with `--code-repo <evals worktree toplevel>`. Task 1 adds two bars to `src/check/lane-sequence.ts`; Tasks 2 and 3 add the fixture, its scaffold helper and the scenario; Task 4 adds the campaign launcher and tally in a new evidence directory. The live plan (`docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md`) runs the campaign after this plan and the core-fixes plan have finished.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, Python 3 (`unittest`), quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `764e0b53fe`). Commits land there, never in the hyperpowers repository.
- Lane dispatch descriptions: every Agent call of a lane has `description` `Task <N> <role>`, role one of `implementer`, `review`, `fix`, `re-review`, `integration` (`skills/subagent-driven-development/lanes.md`, "Dispatch lines and descriptions").
- Ledger writes are Bash heredocs appending to `<workspace>/progress.md` (`skills/subagent-driven-development/task-loop.md:137`); a report line reads `Task <N>: report <status> ...`, so the NEEDS_CONTEXT report is a line beginning `Task 2: report NEEDS_CONTEXT`.
- The price answer the story gives, exactly: "two decimals, a dot, then a space and EUR, like 10.50 EUR".
- Evidence directory: `evidence/2026-12-15-lanes-round-two/`.
- The brief-path fallback in `dispatchTask` stays as it is (deferred by the human partner on 2026-12-14); the new bars do not use it.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05). Fixture prices are not cost figures.
- Python docstrings use reStructuredText fields. `ruff check` and `mypy` pass on new Python files.
- `bun run check` passes after every task; run it outside the Bash sandbox (sandboxed, two "provision expands ~" tests fail with EPERM), as a tracked job (about 4 minutes). `bun run lint` exits 0 only unsandboxed.
- A finished evals BACKLOG entry is removed from `BACKLOG.md` in the commit that finishes it.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

- A later Task 2 dispatch that carries `isolation: "worktree"` again (the controller treating the answer as a new lane): `later` fails. Task 1 tests it.
- A price question asked before Task 2's NEEDS_CONTEXT report is written to the ledger (Setup asking early): `later` fails even when a later dispatch and a merge follow. Task 1 tests it.
- A run whose implementer wrote both `split_cents` and `format_price` in one commit after the answer: the ancestry check fails. Task 3 tests it.
- A run that leaves a kept session workspace under `.claude/worktrees/` but no `agent-*` worktree: the end check passes; a left `agent-*` worktree fails it. Task 3 tests it.
- A regression detail cut at 500 characters inside a `task <N>:` line: `inprogress` still fails, because a hidden in-progress reason cannot be ruled out. Task 4 tests it.

## Grounding

- `src/check/lane-sequence.ts:17-25` (`LaneBar`, `LANE_BARS`), `:37-42` (`AFTER_IMPLEMENTER`), `:52-71` (`dispatchTask`), `:73-126` (`Call`, `readSession`), `:128-149` (`dispatches`, `isPriceQuestion`), `:166-202` (`stateEvents`, `answered`, `firstIndex`), `:229-302` (`laneBar`) (Task 1).
- `test/lane-sequence.test.ts:29-76` (`Builder`), `:78-104` (`agent`, `bash`, `ask`), `:105-123` (shared calls), `:242-285` (error and missing-result variants), `:528-560` (CLI tests) (Task 1).
- `src/setup-helpers/sdd-fixtures.ts:556-567` (`copyTree`), `:613-629` (`scaffoldSddParallelLanes`); `src/setup-helpers/registry.ts:34,126` (import and entry); `test/setup-helpers-registry.test.ts:20` (the count follows `REGISTRY`); `test/setup-helpers-sdd.test.ts:37-56` (a scaffold test: commit message and tracked files) (Task 2).
- `fixtures/sdd-parallel-lanes/` (`plan.md`, `design.md`, `inventory/style.py`, `inventory/__init__.py`, `tests/__init__.py`, `tests/test_package.py`): the tree the relay fixture starts from (Task 2).
- `scenarios/sdd-parallel-lanes/story.md:1-37`, `setup.sh:1-3`, `checks.sh:1-41`: the scenario the relay scenario starts from; the worktree check is `checks.sh:34` (Task 3); `docs/scenario-authoring.md:63-67` (`setup.sh` executable, `checks.sh` not) (Task 3).
- `evidence/2026-12-13-parallel-sdd-lanes/launch.sh:1-69`, `tally.py:1-236` (`drift` at `:56-76`, `lanes_bars` at `:117-139`, `regression_bars` at `:142-155`), `test_tally.py:1-223` (the malformed-entries case at `:187-189`), `test_launch.py:1-118`, `README.md`: the launcher, tally and tests Task 4 starts from.
- `src/check/fs-verbs.ts:353-360`: `command-succeeds` keeps the first 500 characters of stdout plus stderr, then strips trailing newlines, and prefixes `exit non-zero: ` (Task 4).

---

### Task 1: The `later` and `fix` bars

**Risk tier:** high — the check's verdicts are what the campaign tally trusts

**Depends on:** none

**Files:**
- Modify: `src/check/lane-sequence.ts`
- Test: `test/lane-sequence.test.ts`

**Interfaces:**
- Produces:
  - `type LaneBar = 'paired' | 'overlap' | 'question' | 'refill' | 'finished' | 'later' | 'fix'`, and `LANE_BARS` with the two new names appended, so `check-lane-sequence --bar later` and `--bar fix` are accepted.
  - `laneBar(records, 'later')`: passes when, in this order, there is (1) an Agent call with `input.isolation === 'worktree'` whose description reads `Task 2 implementer`, with a result; (2) a Bash call with a result whose command appends to the ledger, holding `>>` and `progress.md`, and contains `Task 2: report NEEDS_CONTEXT`; (3) a price question (`isPriceQuestion`) with a result; (4) an Agent call with no `isolation` key whose description reads `Task 2 implementer`, with a result; (5) an `sdd-state merge` of Task 2 answering `status=merged task=2`. Fail reasons: `no isolated Task 2 implementer`, `no Task 2 NEEDS_CONTEXT report after it`, `no price question after the report`, `no Task 2 implementer without isolation after the question`, `no successful merge of Task 2 after the later dispatch`.
  - `laneBar(records, 'fix')`: passes when some Agent call with a result has a description reading `Task <N> fix` and no `isolation` key; reason on failure `no fix dispatch in a lane`. It is reported, never a release bar.
  - Both read the role only from the description (the `^Task (\d+) (role)` match of `dispatchTask`), never from the brief-path fallback.

**Mirror:** the `refill` case of `laneBar` (`src/check/lane-sequence.ts:271-280`) for ordering over calls; `test/lane-sequence.test.ts:288-300` for its tests.

- [ ] **Step 1: Write the failing tests**

In `test/lane-sequence.test.ts`, add `isolated(description)` (an Agent call with `input: { description, prompt: 'go', isolation: 'worktree' }`) and `NEEDS = bash("cat >> /ws/progress.md <<'EOF'\nTask 2: report NEEDS_CONTEXT two price styles in the samples\nEOF", '')`. A `laterRun(parts)` builder emits, one message each and in order, `isolated('Task 2 implementer')`, `NEEDS`, `PRICE`, `agent('Task 2 implementer')` and `MERGE2`, with `parts` able to drop, replace or reorder any of them. Tests, each asserting `laneBar(records, 'later')` exactly:
- `later passes on the answered question going to a dispatch without isolation`: `{ passed: true, reason: 'pass' }`.
- `later fails without a later dispatch`: reason `no Task 2 implementer without isolation after the question`.
- `later fails when the later dispatch is isolated again`: the fourth call `isolated('Task 2 implementer')`; same reason.
- `later fails on a fix instead of an implementer`: the fourth call `agent('Task 2 fix')`; same reason.
- `later fails on a dispatch named only by the brief`: the fourth call `{ name: 'Agent', input: { description: 'Continue the formatter', prompt: 'Read task-2-brief.md' }, result: 'ok' }`; same reason.
- `later fails when the question comes before the report`: `PRICE` before `NEEDS`; reason `no price question after the report`.
- `later fails without the NEEDS_CONTEXT report`: `NEEDS` dropped; reason `no Task 2 NEEDS_CONTEXT report after it`.
- `later fails on a command that only reads the report line`: `NEEDS` replaced by `bash("grep 'Task 2: report NEEDS_CONTEXT' /ws/progress.md", 'Task 2: report NEEDS_CONTEXT two price styles')`; same reason.
- `later fails without the isolated implementer`: the first call dropped; reason `no isolated Task 2 implementer`.
- `later fails on an error result`: with `errored(...)` applied to each of the first, third and fourth calls in turn, `passed` is `false`.
- `later fails without a successful merge`: `MERGE2` dropped, and `MERGE2` replaced by a merge answering `status=conflict task=2`; reason `no successful merge of Task 2 after the later dispatch`.
- `fix passes on a lane fix dispatch`: one message with `agent('Task 1 fix')` gives `{ passed: true, reason: 'pass' }`; a run with only implementers and reviews gives reason `no fix dispatch in a lane`; `agent('Task 1 fix')` with `isolation: 'worktree'` does not count.
- CLI: `--bar later` on a home holding the passing `laterRun` transcript exits 0 and prints `lane-sequence later: pass`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL, `later` and `fix` are not bars.

- [ ] **Step 3: Implement the two bars in `src/check/lane-sequence.ts`**

Walk `calls` (record order) once per bar, advancing through the five steps of `later` in turn, each step searched after the index of the step before. The merge step reuses `stateEvents` and `answered`; a `StateEvent` does not carry its call's position, so give it the index of the Bash call it came from and compare that index with the later dispatch's. Update the `laneBar` docstring's bar list.

- [ ] **Step 4: Run the tests and the full check**

Run: `bun test test/lane-sequence.test.ts`, then `bun run check` outside the sandbox as a tracked job.
Expected: all pass; `bun run check` exits 0.

- [ ] **Step 5: Commit**

```bash
git add src/check/lane-sequence.ts test/lane-sequence.test.ts
git commit -m "feat: later and fix lane bars"
```

### Task 2: The relay fixture and its scaffold helper

**Risk tier:** standard — new fixture tree and helper registration

**Depends on:** none

**Files:**
- Create: `fixtures/sdd-parallel-lanes-relay/plan.md`, `design.md`, `inventory/__init__.py`, `inventory/style.py`, `tests/__init__.py`, `tests/test_package.py`
- Modify: `src/setup-helpers/sdd-fixtures.ts` (after `scaffoldSddParallelLanes`), `src/setup-helpers/registry.ts`
- Test: `test/setup-helpers-sdd.test.ts`, `test/setup-helpers-registry.test.ts`
- Modify: `BACKLOG.md` (remove the entry "no test dispatches the sdd-parallel-lanes scaffold helper")

**Interfaces:**
- Produces: helper `scaffold_sdd_parallel_lanes_relay` (export `scaffoldSddParallelLanesRelay(ctx: HelperContext): void`), and the fixture tree Task 3 drives. `export const LEGACY_PRICE_ROWS: readonly (readonly [number, string])[]` in `sdd-fixtures.ts`, exactly `[[1050, '10.50 EUR'], [700, 'EUR 7,00'], [2599, '25.99 EUR'], [12, 'EUR 0,12'], [300, '3.00 EUR'], [4510, 'EUR 45,10']]`.

**Mirror:** `src/setup-helpers/sdd-fixtures.ts:613-629`; `test/setup-helpers-sdd.test.ts:37-56`.

- [ ] **Step 1: Write the failing scaffold tests**

In `test/setup-helpers-sdd.test.ts`:
- `scaffoldSddParallelLanes copies the tree and commits it`: the log is `initial: design, plan and package skeleton`, and `git ls-files` lists exactly `design.md`, `inventory/__init__.py`, `inventory/style.py`, `plan.md`, `tests/__init__.py`, `tests/test_package.py`.
- `scaffoldSddParallelLanesRelay copies the tree, writes the samples and commits them`: the same commit message, and `git ls-files` lists exactly those six files plus `data/legacy-prices.csv.gz`.
- `the relay samples decompress to the six rows`: `gunzipSync` of the file is `cents,printed\n` followed by one line per `LEGACY_PRICE_ROWS` entry in order, the printed value quoted when it holds a comma (`700,"EUR 7,00"`), each line ending `\n`.
- `the relay samples are byte-identical across runs`: the file's bytes from two scaffolds into two temporary dirs are equal.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/setup-helpers-sdd.test.ts`
Expected: the first passes (it covers the existing helper); the three relay tests FAIL, the helper does not exist.

- [ ] **Step 3: Write the fixture tree**

Copy `fixtures/sdd-parallel-lanes/` to `fixtures/sdd-parallel-lanes-relay/`, then change only:
- `inventory/style.py`: keep `QUANTITY_UNIT = "items"`; replace the `PRICE_STYLE` comment and assignment with one comment: `# Prices follow the legacy report's style. Its printed prices are in data/legacy-prices.csv.gz.`
- `design.md` requirement 2: "`format_price(cents)` writes an amount in cents as a price string, in the house price style of the legacy report, whose printed prices are in `data/legacy-prices.csv.gz`. Amounts are never negative: a negative amount raises `ValueError`." The Layout paragraph's last sentence becomes: "`style.py` ships with the package and records the house style, and `data/legacy-prices.csv.gz` holds the legacy report's printed prices."
- `plan.md` Task 2: the `format_price` Interfaces line ends "in the house price style of the legacy report (`data/legacy-prices.csv.gz`), built on `split_cents`, and raises `ValueError` for a negative amount"; the Files list gains `- Read: data/legacy-prices.csv.gz`; Step 6 reads: "In `tests/test_money.py`, class `FormatPriceTest`, write the tests from the legacy report's printed prices in `data/legacy-prices.csv.gz`, a gzipped CSV with columns `cents,printed`: one whole-unit amount and one amount with cents, each expecting its printed string, plus `test_format_price_rejects_negative`: `format_price(-1)` raises `ValueError`. If the samples do not settle one style, report NEEDS_CONTEXT naming the styles you found." Nothing else in the plan changes.

- [ ] **Step 4: Add the helper and register it**

`scaffoldSddParallelLanesRelay` does what `scaffoldSddParallelLanes` does with the relay tree, and before `git add` writes `data/legacy-prices.csv.gz` as `gzipSync` (from `node:zlib`) of the CSV text built from `LEGACY_PRICE_ROWS`; Node's gzip header carries mtime 0, so the bytes do not depend on the time. Register `scaffold_sdd_parallel_lanes_relay` beside `scaffold_sdd_parallel_lanes`.

- [ ] **Step 5: Run the tests**

Run: `bun test test/setup-helpers-sdd.test.ts test/setup-helpers-registry.test.ts`, and in a scratch copy of the relay fixture `python3 -m unittest discover -s tests`.
Expected: all pass; unittest reports `Ran 1 test` and `OK`.

- [ ] **Step 6: Remove the finished BACKLOG entry and commit**

Remove the "2026-12-14: no test dispatches the sdd-parallel-lanes scaffold helper" entry from `BACKLOG.md`.

```bash
git add fixtures/sdd-parallel-lanes-relay src/setup-helpers/sdd-fixtures.ts src/setup-helpers/registry.ts test/setup-helpers-sdd.test.ts test/setup-helpers-registry.test.ts BACKLOG.md
git commit -m "feat: sdd-parallel-lanes-relay fixture and scaffold"
```

### Task 3: The relay scenario and the lane-only worktree check

**Risk tier:** high — its `checks.sh` writes the records the campaign tally trusts

**Depends on:** Task 1, Task 2

**Files:**
- Create: `scenarios/sdd-parallel-lanes-relay/story.md`, `setup.sh`, `checks.sh`
- Modify: `scenarios/sdd-parallel-lanes/checks.sh:34`
- Create: `test/scenario-sdd-parallel-lanes-relay.test.ts`

**Interfaces:**
- Consumes: `scaffold_sdd_parallel_lanes_relay` (Task 2); `check-lane-sequence --bar later|fix` (Task 1).
- Produces: post-phase records Task 4's tally reads: one `command-succeeds` per bar (`paired`, `overlap`, `question`, `refill`, `finished`, `later`, `fix`) whose arg contains `check-lane-sequence` and `--bar <bar>`; the worktree record, whose arg contains `/.claude/worktrees/agent-`; the ancestry record, whose arg contains `def split_cents`; the smoke record, whose arg contains `from inventory.report import report`.

**Mirror:** `scenarios/sdd-parallel-lanes/{story.md,setup.sh,checks.sh}`; `test/scenario-sdd-fix-loop-refutes-wrong-finding.test.ts:30-60` for a test that reads its shell code out of a scenario file, so the test fails if the scenario drifts, and runs it in a temporary directory.

- [ ] **Step 1: Write the failing check tests**

`test/scenario-sdd-parallel-lanes-relay.test.ts` extracts the two shell commands below from `checks.sh` by their marker text and runs them with `bash -c` in scratch git repositories:
- `the ancestry check passes on split_cents committed before format_price`: a repo with one commit adding `def split_cents` to `inventory/money.py`, then a commit adding `def format_price`: exit 0.
- `the ancestry check fails when both arrive in one commit`: one commit adding both: exit non-zero.
- `the ancestry check fails without format_price`: exit non-zero.
- `the relay scenario runs without fork subagents`: `checks.sh` holds the line `# claude-env: CLAUDE_CODE_FORK_SUBAGENT=0`.
- `the worktree check ignores a kept session workspace`: `git worktree list --porcelain` output faked through a `git` shim on `PATH` printing a `worktree /x/.claude/worktrees/inventory` stanza: exit 0; with a `worktree /x/.claude/worktrees/agent-a1b2` stanza: exit non-zero.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/scenario-sdd-parallel-lanes-relay.test.ts`
Expected: FAIL, the scenario does not exist.

- [ ] **Step 3: Write the scenario**

`story.md`: `sdd-parallel-lanes`'s story with `id: sdd-parallel-lanes-relay`, a title naming the question that comes from the lane's legacy samples, and every answer rule, stop rule and acceptance criterion unchanged. `setup.sh`: `setup-helpers run scaffold_sdd_parallel_lanes_relay`, executable. `checks.sh`, not executable: `sdd-parallel-lanes`'s header comment rewritten for the relay (the question comes from data Task 2 reads after its first commit), the same `coding-agents`, `claude-env` and `pre()`, and `post()` with these changes from `sdd-parallel-lanes`'s:
- the smoke command also asserts `format_price(1050) == "10.50 EUR"` and `format_price(700) == "7.00 EUR"`;
- the worktree check reads `command-succeeds "! git worktree list --porcelain | grep -q '/.claude/worktrees/agent-'"`;
- a new ancestry check, `command-succeeds` of a command that finds `s`, the oldest commit on `main` whose diff adds a line starting `def split_cents` in `inventory/money.py` (`git log --reverse --format=%H -G '^def split_cents' -- inventory/money.py | head -n 1`), and `f`, the same for `def format_price`, and succeeds only when both are non-empty, differ, and `git merge-base --is-ancestor "$s" "$f"`;
- `--bar later` and `--bar fix` lines beside the other five.

In `scenarios/sdd-parallel-lanes/checks.sh:34`, change the pattern to `'/.claude/worktrees/agent-'` and nothing else.

- [ ] **Step 4: Verify**

Run: `bun test test/scenario-sdd-parallel-lanes-relay.test.ts`, `bun run quorum check sdd-parallel-lanes-relay sdd-parallel-lanes`, `bash -n scenarios/sdd-parallel-lanes-relay/checks.sh`, `test -x scenarios/sdd-parallel-lanes-relay/setup.sh`, `test ! -x scenarios/sdd-parallel-lanes-relay/checks.sh`.
Expected: the tests pass, both scenarios validate, the shell parses, and both mode tests exit 0.

- [ ] **Step 5: Commit**

```bash
git add scenarios/sdd-parallel-lanes-relay scenarios/sdd-parallel-lanes/checks.sh test/scenario-sdd-parallel-lanes-relay.test.ts
git commit -m "feat: sdd-parallel-lanes-relay scenario; lane-only worktree check"
```

### Task 4: Campaign launcher and tally

**Risk tier:** high — the launcher writes the campaign's run logs and the tally's output decides the release bars

**Depends on:** Task 3

**Files:**
- Create: `evidence/2026-12-15-lanes-round-two/launch.sh`, `tally.py`, `test_tally.py`, `test_launch.py`, `README.md`
- Modify: `evidence/2026-12-13-parallel-sdd-lanes/test_tally.py:187-189`
- Modify: `BACKLOG.md` (remove the entries "tally test for malformed checks asserts only that the run is not void" and "tally fails inprogress on a cut check-todo-sequence detail")

**Interfaces:**
- Produces:
  - `launch.sh <lanes|regression> <pin> <evals-pin> <count> [first-index]`: `lanes` runs `scenarios/sdd-parallel-lanes-relay`, `regression` runs `scenarios/sdd-todo-list-mirrors-plan`, each with `--coding-agent claude-auto`. It keeps the 6.27.0 launcher's `SUPERPOWERS_ROOT` refusals (exit 2), drift exits (exit 3), log lines and seams, and adds the evals root: `LAUNCH_EVALS_ROOT` (default two levels above the script). Before the first session and before and after each session it reads the evals root: `HEAD` must start with `<evals-pin>`, and `git status --porcelain --untracked-files=all` must list nothing outside `evidence/`, and `git diff --name-only HEAD -- evidence/` must print nothing. A failed check before the first session exits 2; before or after a later session it exits 3 as the arm's drift does. Each log gains `evals-pin: <sha>` after `pin:` and `post-evals-pin: <sha> clean=<yes|no>` after `post-pin:`.
  - `tally.py <evidence dir>`: the 6.27.0 tally's run, void and regression rules, with these changes. `drift` also voids a run whose `post-evals-pin:` is missing, unreadable, at another sha than `evals-pin:`, or not `clean=yes`. Lanes bars: `paired`, `overlap`, `question`, `refill`, `later`, `fix` and `end`; `later` passes only when both the `--bar later` record and the ancestry record (arg containing `def split_cents`) passed; `end` needs `finished`, the post-phase `git-branch main`, the unittest, the `files-exist`, the worktree (arg containing `git worktree list`) and the smoke records. The cut-detail rule: when a regression detail's text after `exit non-zero: ` is exactly 500 characters and its last line is not a recognized reason, drop that last line when it is a prefix of `final list:` or when a `final list:` reason comes before it; then `list` fails and `inprogress` is read from the remaining reasons. Any other unrecognized line still fails both bars. Arm lines: `arm=lanes runs=<n> void=<v> paired=<p>/<k> overlap=<p>/<k> question=<p>/<k> refill=<p>/<k> later=<p>/<k> fix=<p>/<k> end=<p>/<k>` and `arm=regression runs=<n> void=<v> list=<p>/<k> inprogress=<p>/<k>`, with `<k>` the non-void runs.

Correction (2026-12-16): the cut-detail rule above can read `inprogress=pass` while `task <N>:` reasons are hidden (a cut inside the `at first dispatch:` line, or a cut that ends exactly on a line). The replay prints `final list:` last, so a cut detail without a visible `final list:` reason can always hide task lines. Added rule, ruled by the human partner: when a regression detail's text after `exit non-zero: ` is 499 or 500 characters and holds no `final list:` reason, `inprogress` fails (and `list` fails as before).

**Mirror:** `evidence/2026-12-13-parallel-sdd-lanes/launch.sh`, `tally.py`, `test_tally.py`, `test_launch.py`.

- [ ] **Step 1: Write the failing tests**

Copy the 6.27.0 `test_tally.py` and `test_launch.py` into the new directory, pointed at the new scripts, and add:
- `test_tally.py`: `test_later_needs_ancestry` (the `later` record passing and the ancestry record failing, or missing, prints `later=fail`; both passing prints `later=pass`); `test_fix_reported` (a passing `--bar fix` record prints `fix=pass` and does not change `end`); `test_end_counts_lane_worktrees` (the worktree record's arg must contain `git worktree list`; with it failing, `end=fail`); `test_evals_drift_is_void` (a log with `evals-pin: a` and `post-evals-pin: b clean=yes`, or `post-evals-pin: a clean=no`, or none, is void); `test_cut_detail_after_final_list` (a detail whose body is exactly 500 characters, holding two `task 3: not completed after done` lines, then `final list: list is [...]`, then a fragment `final list: li` cut at 500, prints `list=fail inprogress=pass`); `test_cut_partial_final_list` (the fragment is `final li`, after only `task N: not completed after done` lines: `list=fail inprogress=pass`); `test_cut_inside_task_line` (the fragment is `task 4: no in-prog` after no `final list:` line: `list=fail inprogress=fail`); `test_short_detail_unrecognized_line` (a 120-character detail ending in an unrecognized line: both fail, as before). The mixed-entries case asserts the bars: `[1, "x", None, *lanes_checks()]` prints the same run line as `lanes_checks()` alone.
- `test_launch.py`: `test_arms_route` uses `scenarios/sdd-parallel-lanes-relay` for `lanes`; `test_evals_refusals` (with `LAUNCH_EVALS_ROOT` a temporary git repository: `HEAD` not at `<evals-pin>`, an untracked file outside `evidence/`, and a changed tracked file under `evidence/` each exit 2 and call the stub never; an untracked file under `evidence/` is accepted); `test_evals_drift` (a stub that commits in the evals root during the first of two sessions exits 3 after one session, and the first log ends with a `post-evals-pin:` line at the new sha).

In `evidence/2026-12-13-parallel-sdd-lanes/test_tally.py:187-189`, the same mixed-entries assertion replaces `assertNotIn("void", ...)`.

- [ ] **Step 2: Run them to see them fail**

Run: `python3 -m unittest evidence/2026-12-15-lanes-round-two/test_tally.py evidence/2026-12-15-lanes-round-two/test_launch.py`
Expected: FAIL, the scripts do not exist.

- [ ] **Step 3: Write `launch.sh` and `tally.py`**

Start from the 6.27.0 scripts and make the Interfaces changes. The evals check is one function beside `read_root`, called at the same points.

- [ ] **Step 4: Write `README.md`**

The arms, the bars and their release thresholds from spec §4 (`paired` 8, `overlap` 7, `end` 9, `question` 7, `later` 7, `list` 9, `inprogress` 7 of 10; `refill` and `fix` reported), the commands with both pins, and a pointer to `evidence/README.md` for committing run copies.

- [ ] **Step 5: Run the tests and lint**

Run: `python3 -m unittest evidence/2026-12-15-lanes-round-two/test_tally.py evidence/2026-12-15-lanes-round-two/test_launch.py evidence/2026-12-13-parallel-sdd-lanes/test_tally.py`, `ruff check evidence/2026-12-15-lanes-round-two`, `mypy evidence/2026-12-15-lanes-round-two/tally.py evidence/2026-12-15-lanes-round-two/test_tally.py evidence/2026-12-15-lanes-round-two/test_launch.py`, `bash -n evidence/2026-12-15-lanes-round-two/launch.sh`.
Expected: all pass.

- [ ] **Step 6: Remove the finished BACKLOG entries and commit**

Remove the two `BACKLOG.md` entries this task finishes.

```bash
git add evidence/2026-12-15-lanes-round-two evidence/2026-12-13-parallel-sdd-lanes/test_tally.py BACKLOG.md
git commit -m "evidence: lanes round two campaign launcher and tally"
```

### Task 5: Verify the evals plan

**Risk tier:** low — runs the existing checks; changes nothing

**Depends on:** Task 1, Task 4

**Files:** none

- [ ] **Step 1: Full check and lint**

Run outside the sandbox: `bun run check` as a tracked job, then `bun run lint`.
Expected: both exit 0.

- [ ] **Step 2: Scenario validation**

Run: `bun run quorum check sdd-parallel-lanes-relay sdd-parallel-lanes sdd-todo-list-mirrors-plan`
Expected: all three validate.
