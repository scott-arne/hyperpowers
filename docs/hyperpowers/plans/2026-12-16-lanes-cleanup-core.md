# Lanes Cleanup: Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md

**Goal:** Make Setup record `lanes=1` for a split plan/code layout, close the `sdd-state merge` and `start_info` leftovers, and settle the routing text after a `lanes=1` fallback.

**Architecture:** Two independent tasks in this repository: Task 1 changes `skills/subagent-driven-development/scripts/sdd-state` and its state tests; Task 2 changes the SDD skill text (`setup.md`, `lanes.md`, `SKILL.md`'s step table), its contract pins, the two `docs/site/` pages that describe them, and BACKLOG.md. The plan ends with SDD's final review, the Codex final gate and the full offline suite, `bash tests/run-offline.sh`, which SDD's Final Review runs once as a tracked job (it can take over 2 hours under load; give its tracked job a budget of 3 hours) and which must end green.

**Tech Stack:** bash (sdd-state, state and contract tests), Markdown skill text.

## Global Constraints

- Code repository: this one (`/Users/johnss51/Development/agents/hyperpowers`), base `main`. Another session commits docs to `main` meanwhile; work in the plan's worktree and never stage outside the task's files.
- 5f548d26 (RED check by copy) stays as it is on `main`; no task edits `implementer-prompt.md` or `fix-subagent-prompt.md`.
- `SKILL.md` stays under 19,000 characters (`wc -c`), the bound `docs/site/advanced/sdd-internals.md` states.
- A changed skill or script that a `docs/site/` page lists in its `sources:` has that page re-read and fixed where stale; `source-digest:` lines are left alone (the release refreshes them).
- The voice stays: "your human partner", the existing table and list shapes.
- Run tests unsandboxed: git writes in a worktree fail inside the sandbox. A new worktree needs `npm ci` in `tests/brainstorm-server` before the offline suite.
- No dollar figures; no attribution lines in commits.

## Review Focus

1. A merge collision under the human partner's own non-English locale: the BLOCKED line still lists every colliding path. Pinned in Task 1 (locale case, skipped with a reason when the host git has no translations).
2. A colliding path holding `"` or `\`: the BLOCKED line stays one parseable item per path. Pinned in Task 1.
3. A task that ran in a lane, then was restarted serially after a fallback, and later goes BLOCKED: it routes to fix-loop.md, not lanes.md, because its dispatch line predates its `restart` line. Pinned in Task 2's contract text.
4. A resumed session whose own setup line says `lanes=1` while an earlier session's lane is still in flight: lanes.md's exception covers that lane. Pinned in Task 2.
5. A plan run with `--code-repo` on a harness that could run lanes: Setup records `lanes=1`. Pinned in Task 2.

## Grounding

- Merge path: `skills/subagent-driven-development/scripts/sdd-state:578-592` (`merge_error_line` and its comment), `:651-680` (the `git merge` calls, the abort with its `HYPERPOWERS_TEST_WRITER_AT=merge-abort-fails` seam, `merge_error_line "$out" >&2`).
- `start_info`: `skills/subagent-driven-development/scripts/sdd-state:355-405` (field comment and the awk `END` print of nine fields); no caller reads fields 8 or 9 (`grep -n 'info_field "$info" [89]'` prints nothing).
- Merge state tests: `tests/sdd/state/test-merge.sh:12-28` (`merge_fixture`, `lane`, `merge`, `has_line`), `:120-137` (case 5b, untracked collision with the exact error line), `:174-184` (case 8, failed abort), `:186-200` (case 9, unparsable plan); runner `tests/sdd/test-sdd-state.sh:24` globs `tests/sdd/state/test-*.sh`.
- Lane conditions: `skills/subagent-driven-development/setup.md:149-162`; "When lanes run": `skills/subagent-driven-development/lanes.md:14-23`.
- Step table rows: `skills/subagent-driven-development/SKILL.md:77-78`; their pins: `tests/sdd/test-sdd-contract.sh:974-975`; lanes.md pins: `:985-988`; helpers `assert_contains`/`assert_not_contains`: `:33-66`.
- Site pages: `docs/site/advanced/sdd-internals.md:54` (lane conditions) and `:66` (failures), `docs/site/skills/subagent-driven-development.md:42` (lane conditions).

---

### Task 1: sdd-state merge and start_info leftovers

**Risk tier:** high — sdd-state writes the ledger and its output drives the controller's records.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:355-405`, `:578-592`, `:651-680`
- Test: `tests/sdd/state/test-merge.sh`
- Create: `tests/sdd/state/test-start-info.sh`

**Interfaces:**
- Produces: `cmd_merge` runs its two `git merge` calls and the `git merge --abort` as `LC_ALL=C git -C "$code" merge ...`, so git's messages are English in every locale.
- Produces: `merge_error_line` writes each colliding path as `"` + the path with `\` replaced by `\\` and `"` by `\"` + `"`; paths without those characters print as today.
- Produces: `start_info` prints seven tab-separated fields (base, tier, newest, head, worktree, dispatch, report); the comment's entries 8 and 9 and the sentence about them go.
- Consumes: nothing from Task 2.

**Mirror:** `tests/sdd/state/test-merge.sh:120-137` (case 5b).

Unknown: whether git prints a path holding `"` or `\` raw after the tab in the "would be overwritten by merge" list, validate via Step 2's first run of case 5c, before Step 3. If git already C-quotes it, the expected line keeps git's text as the path and escapes it the same way; record what git printed in the task report.

- [ ] **Step 1: Write the failing tests** in `tests/sdd/state/test-merge.sh`:
  - Case 5c, `an untracked collision escapes quotes and backslashes in paths`: the case 5b fixture with lane files `q"t.txt` and `b\s.txt` and untracked copies on main; expect `rc=2`, `out=status=error`, and `err` equal to `$hdr "b\\s.txt" "q\"t.txt"` (git's sort order), main at `B`, ledger unchanged.
  - Case 5d, `an untracked collision under a non-English locale names the paths`: pick the first of `de_DE.UTF-8 fr_FR.UTF-8 es_ES.UTF-8` that `locale -a` lists; with `LANG` and `LC_ALL` set to it, compare `git -C "$r" checkout no-such-branch 2>&1` against the same under `LC_ALL=C`. When no locale is listed or the two messages are equal, print `  [SKIP] non-English locale: <reason>` and skip. Otherwise run the case 5b collision with that locale exported and expect exactly the case 5b error line.
  - Case 8: replace `[[ $err == *"merge --abort failed"* ]]` with `[ "$err" = "sdd-state: merge --abort failed: error: unknown option \`no-such-option'" ]`.
  - Case 9, unparsable plan: capture `before=$(cat "$MP_WS/progress.md" 2>/dev/null)` after `mkplan badplan` and add `[ "$(cat "$MP_WS/progress.md" 2>/dev/null)" = "$before" ]` to the pass condition.
  - New `tests/sdd/state/test-start-info.sh` (sourcing `lib.sh` like the others): extract `start_info` with `sed -n '/^start_info() {/,/^}/p' "$SDD_STATE"` into a temp file, source it in a subshell, call it on a ledger text holding `session s1: setup complete lanes=2`, `Task 1: start base=aaaaaaa tier=low`, `Task 1: implementer a1 (model m, session s1, worktree /w/a, branch b)`, `Task 1: dispatch implementer report=/r/1.md`, and assert the output has exactly seven tab-separated fields: `awk -F'\t' '{print NF}'` prints `7`, field 1 `aaaaaaa`, field 5 `/w/a`. `lib.sh` defines `SDD_STATE` (line 16).

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/state/test-merge.sh; bash tests/sdd/state/test-start-info.sh` (unsandboxed)
Expected: 5c FAILS (unescaped or raw path), 5d FAILS or SKIPs with its reason, case 8 FAILS only if git's message differs under the current locale, case 9 PASSES (the refusal already leaves the ledger alone; the assertion pins it), start-info FAILS with `9` fields.

- [ ] **Step 3: Implement** `LC_ALL=C` on the three git calls, the escaping in `merge_error_line` (update its comment), and the seven-field `start_info` (update its comment block).

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/state/test-merge.sh; bash tests/sdd/state/test-start-info.sh; bash tests/sdd/state/test-restart.sh; bash tests/sdd/state/test-lanes-status.sh`
Expected: every case PASS (5d may SKIP with its reason); restart and lanes-status unchanged.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-merge.sh tests/sdd/state/test-start-info.sh
git commit -m "fix(sdd): merge errors in any locale with escaped paths; start_info drops unused fields"
```

### Task 2: Split-layout lanes rule and routing after a fallback

**Risk tier:** standard — skill text that changes behaviour rules.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/setup.md:149-162`
- Modify: `skills/subagent-driven-development/lanes.md:14-23`
- Modify: `skills/subagent-driven-development/SKILL.md:77-78`
- Modify: `tests/sdd/test-sdd-contract.sh:974-988`
- Modify: `docs/site/advanced/sdd-internals.md:54`, `docs/site/skills/subagent-driven-development.md:42`
- Modify: `BACKLOG.md`

**Interfaces:**
- Produces, in `setup.md`'s `lanes=2` list, a fifth bullet after the `SDD lanes: serial` bullet: `- the plan and the code share a repository: Setup passes no \`--code-repo\` (lanes.md, "When lanes run", says why);`
- Produces, in `lanes.md`'s "When lanes run", after the paragraph ending "this file does not apply.", replacing that paragraph's last sentence: `With \`lanes=1\` the run is serial and this file does not apply, except to a task with a \`dispatch\` line after its newest \`start\` or \`restart\` line: an earlier session started it as a lane, and it finishes under this file, which is why the step table sends \`newest=dispatch\` here.` Then a new paragraph: `A plan whose code lives in another repository than the plan runs \`lanes=1\`: an Agent call with \`isolation: "worktree"\` makes its worktree in the session's repository, so a lane implementer would work in the plan's repository, not the code repository.`
- Produces, in `SKILL.md`'s step table, rows 77-78 replaced by:
  - `| a started task's newest line is \`dispatch\` (\`newest=dispatch\`), \`question\` or \`answer\`, or \`blocked\` when the task has a \`dispatch\` line after its newest \`start\` or \`restart\` line | [lanes.md](lanes.md) |`
  - `| its newest line is \`blocked\` (\`newest=blocked\`) and the task has no \`dispatch\` line after its newest \`start\` or \`restart\` line | [fix-loop.md](fix-loop.md) |`
- Consumes: nothing from Task 1.

**Mirror:** `tests/sdd/test-sdd-contract.sh:973-988`.

- [ ] **Step 1: Write the failing contract pins** in `tests/sdd/test-sdd-contract.sh`, replacing the two step-table pins at `:974-975` with `assert_contains` of the two new rows exactly as above, and adding:
  - `assert_contains "$SDD_SETUP" '- the plan and the code share a repository: Setup passes no \`--code-repo\`' "Setup records lanes=1 for a split layout"` (`SDD_SETUP` is defined at `:6`).
  - `assert_contains "$SDD_LANES" 'except to a task with a \`dispatch\` line after its newest \`start\` or \`restart\` line' "lanes.md covers a lane an earlier session left in flight"`.
  - `assert_contains "$SDD_LANES" 'makes its worktree in the session'"'"'s repository' "lanes.md says why a split layout runs lanes=1"`.
  - `assert_not_contains "$SDD" 'when Setup recorded \`lanes=1\` |' "the step table no longer routes blocked by Setup's mode"`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh 2>&1 | grep -E 'FAIL|passed|failed' | tail -8`
Expected: the new pins FAIL; nothing else fails.

- [ ] **Step 3: Edit** `setup.md`, `lanes.md` and `SKILL.md` with the text in Interfaces. Then re-read `docs/site/advanced/sdd-internals.md` (lines 54 and 66) and `docs/site/skills/subagent-driven-development.md` (line 42): add the split-layout condition to each list of lane conditions, and in sdd-internals' "When lanes run" add that a task with a dispatch line after its newest start or restart line finishes under lanes.md after a fallback. Leave `source-digest:` lines alone.

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/test-sdd-contract.sh 2>&1 | tail -3; wc -c skills/subagent-driven-development/SKILL.md; bash tests/docs/docs-check.sh 2>&1 | tail -3`
Expected: contract suite reports 0 failed; `SKILL.md` under 19000 bytes; docs-check exits 0 (stale-digest warnings allowed).

- [ ] **Step 5: Edit BACKLOG.md**: delete the entries `# 2026-12-16: Lanes cannot run when the plan and the code live in different repositories`, `# 2026-12-16: Lanes round two review leftovers` and `# 2026-12-16: Lanes later check misses some report shapes` (the last is closed by the evals plan's Task 1, merged before this plan starts).

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/setup.md skills/subagent-driven-development/lanes.md skills/subagent-driven-development/SKILL.md tests/sdd/test-sdd-contract.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md BACKLOG.md
git commit -m "fix(sdd): split layouts run lanes=1; route a fallback's blocked and in-flight lanes by dispatch line"
```
