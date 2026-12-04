# Audit Remediation Plan B, Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md (Part 4's state cut as the evals scenarios meet it, and Part 5's live campaign with the round-two additions; `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, Half B, governs the campaign's second scenario)

**Goal:** Give Plan B's hyperpowers plan everything its live campaign needs in the evals repository: campaign tooling for this spec's evidence directory, a setup helper that installs the real codex-plugin-cc with the operator's Codex login, a ledger-seeding helper that works on both the released and the new SDD state code, the two new scenarios, and pilot runs that prove each one sets up and grades against the released skills.

**Architecture:** Five code tasks and one pilot task, all in `evals/` (spec decision 12 of the round-two spec: SDD binds a plan to one code repository). The hyperpowers plan (`docs/hyperpowers/plans/2026-12-03-audit-plan-b.md`) depends on this plan having finished and runs the campaign at its release candidate. The new SDD state commands do not exist yet when this plan runs, so the seeding helper's new-machinery path is tested against a stub `sdd-state` that implements the contract in Global Constraints, the same contract the hyperpowers plan's Task 1 implements.

**Tech Stack:** TypeScript under Bun (setup helpers, `bun test`), bash (scenario `setup.sh` and `checks.sh`, campaign scripts), Python 3 (tally), quorum live runs.

## Global Constraints

- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals` (hyperpowers-evals), branch `main` at plan time `14c5011b55`. Nothing is pushed.
- Evidence directory: `evals/evidence/2026-11-30-workflow-audit-remediation/` (it already holds `audit/` from Plan A). Campaign tooling lands at its top level; pilot run archives go under `pilot-runs/`.
- Campaign arm roots: `/Users/johnss51/.cache/hyperpowers/audit-eval/arms/<arm>`, detached worktrees of the hyperpowers repository. `control` is released 6.22.0, tag `v6.22.0`, commit `b4f39f1e`. The hyperpowers plan creates `treatment`.
- The new SDD state contract, identical in the hyperpowers plan (its Task 1 implements it); the seeding helper relies on exactly this:
  - `sdd-dir PLAN` creates the workspace `$XDG_CACHE_HOME/hyperpowers/sdd/<key>/plans/<ws>/` when absent, writes `# SDD ledger — plan: <repo-relative plan path>` as the ledger's first line when `progress.md` is absent, and prints the workspace path.
  - `sdd-state start PLAN N` appends `Task N: start base=<40-hex> tier=<low|standard|high|none> brief=<workspace>/task-N-brief.md` and prints `status=started task=N base=<40-hex>`; on the first `start` of a plan it also appends the `plan:` line.
  - `sdd-state done PLAN N --commits <base7>..<head7>` appends `Task N: complete (commits <base7>..<head7>)` and prints `status=done task=N`.
  - New machinery is detected by capturing the usage text first and matching it afterwards, because `sdd-state` with no arguments exits 2 and the scenario setups run under `set -o pipefail`: `usage=$(bash "$CANDIDATE/sdd-state" 2>&1 || true)`, then `case "$usage" in *"  done "*) new ;; *) released ;; esac`. The new usage text lists `done` after two spaces; the released 6.22.0 usage does not.
- Correction (2026-12-04): the operator's Codex runs through a configured provider, so the seeded `config.toml` carries the operator's `model`, `model_provider`, `model_reasoning_effort` and the one `[model_providers.<name>]` table `model_provider` names, and still never a `[mcp_servers.*]` table or any other key; the provider's endpoint lives only in the session home, which archiving removes.
- The real Codex seeding copies only `~/.codex/auth.json` into `<agent home>/.codex/auth.json` (mode 0600) and writes a `config.toml` there with no `[mcp_servers.*]` table. It never copies the operator's `config.toml`, which configures MCP servers. A missing `~/.codex/auth.json` or a missing installed codex-plugin-cc fails setup with a message naming the missing file.
- Every new scenario has `status: ready`, a `# coding-agents: claude-auto` directive in `checks.sh`, and is added to `INTENTIONAL_PINNED_SCENARIOS` in `test/scenario-pinning.test.ts` with a comment line; a deleted scenario is removed from that set.
- `bun run check` passes after every task; `bun run quorum check <scenario>` prints `ok` for every scenario a task adds or changes.
- No dollar figures and no organization details in any committed file. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`, and a read of the staged diff finds no cost figure (quorum logs carry `est cost` lines; blank them, as `evidence/2026-12-02-backlog-round-two/README.md` records).
- Shell fixtures use `printf`, not heredocs, in `setup.sh` files this plan writes, except where a scenario already uses heredocs it keeps.
- **Merge-expected files:** `test/scenario-pinning.test.ts`, `src/setup-helpers/registry.ts`

## Grounding

- `scenarios/00-quorum-smoke-hello-world/` (`story.md` frontmatter and `## Acceptance Criteria`, `setup.sh`, `checks.sh` with `pre()` and `post()`): the scenario shape (Tasks 3 to 5).
- `scenarios/sdd-final-settles-open-items/setup.sh:150-165`: seeding a workspace through the candidate's own `sdd-state` (`CANDIDATE=...` at 150, `sync`/`register`/`complete` at 155-161, deferred-minor ledger lines at 163-165) (Task 3).
- `scenarios/codex-gate-risk-tier-discipline/setup.sh`: a plan declaring `**Risk tier:** low`, `setup-helpers run seed_codex_plugin_cc`, the agent home as `$(dirname "$QUORUM_WORKDIR")/home` (Task 4).
- `scenarios/sdd-quality-reviewer-catches-planted-defect/` and `src/setup-helpers/registry.ts:117` (`scaffold_sdd_quality_defect_plan`): an end-to-end SDD run over a plan with a planted defect, asserted by `npm test` and a transcript check (Task 4).
- `src/setup-helpers/codex-seed.ts:24` (`agentHomeFromWorkdir`), `:213-236` (`registryJson`, the `installed_plugins.json` shape), `:238-261` (`seedCodexPluginCc`): seeding a plugin into the agent home (Task 2).
- `docs/coding-agent-care-and-feeding.md:167-174`: quorum already seeds `<workspace>/home/.codex` from `~/.codex/auth.json` for Codex coding-agent runs (Task 2).
- `test/setup-helpers-behavior.test.ts`: helper tests over a temporary workdir (Tasks 2 and 3).
- `test/scenario-pinning.test.ts:17-60` (the comment groups) and `:96-97` (set entries) (Tasks 3 to 5).
- `evidence/2026-12-02-backlog-round-two/`: `launch-all.sh` (83 lines), `logs/measure-launch.sh` (80), `tally.py` (512, `judge` at 279-301: `new` is 8 of 10 and 3 above control, `campaign` is treatment at least control minus 2, short by one reads `inconclusive`), `archive-runs.sh` (155), `stage-runs.sh` (24), `test-archive-runs.sh`, `test-launch-all.sh`, `test-measure-launch.sh`, `test_tally.py`, `README.md` (Task 1).
- `docs/scenario-authoring.md`, section "Replacing a voided sentinel session" (about line 894): the void-attempt rule (Task 6).

---

### Task 1: Campaign tooling for the audit evidence directory

**Risk tier:** high — the tally and launch scripts' output decides releases (trusted output)

**Depends on:** none

**Files:**
- Create: `evidence/2026-11-30-workflow-audit-remediation/{launch-all.sh,logs/measure-launch.sh,tally.py,test_tally.py,archive-runs.sh,stage-runs.sh,test-archive-runs.sh,test-launch-all.sh,test-measure-launch.sh}`
- Create: `evidence/2026-11-30-workflow-audit-remediation/README.md` section "Campaign tooling" (the file exists if Plan A wrote one; append, otherwise create)

**Interfaces:**
- Produces: the same command lines as round two, run from the new directory: `bash launch-all.sh <manifest.tsv> [max-concurrent]`, `python3 tally.py <manifest.tsv> <bars.tsv> [--voids]`, `bash archive-runs.sh <arm> <task-dir> <manifest>...`, `bash stage-runs.sh <task-dir>`. Arm roots resolve under `/Users/johnss51/.cache/hyperpowers/audit-eval/arms/<arm>`; pin rows accept `control` and `treatment` (and keep `stage1` accepted, unused).

- [ ] **Step 1: Copy the round-two tooling and its tests**

Copy each file listed above from `evidence/2026-12-02-backlog-round-two/` to the same relative path in the new directory, keeping the executable bits.

- [ ] **Step 2: Re-point paths**

Replace every `round-two-eval` with `audit-eval` and every `2026-12-02-backlog-round-two` with `2026-11-30-workflow-audit-remediation` in the copies. Run `grep -rn -e round-two -e 2026-12-02 evidence/2026-11-30-workflow-audit-remediation/*.sh evidence/2026-11-30-workflow-audit-remediation/*.py evidence/2026-11-30-workflow-audit-remediation/logs`; expected: no output.

- [ ] **Step 3: Run the copied tests**

Run, from the new directory: `python3 -m pytest -q test_tally.py` (or `python3 test_tally.py` if the copy has no pytest dependency), `bash test-launch-all.sh`, `bash test-measure-launch.sh`, `bash test-archive-runs.sh`. Expected: each passes as it does in the round-two directory.

The campaign copies a real Codex login into session homes (Task 2), and `archive-runs.sh` already removes `home/.codex` from each archived workspace (its `rm -rf "$d/home/.claude/plugins" "$d/home/.codex" ...` line). Add one case to `test-archive-runs.sh` if none asserts it: a fake run whose workspace holds `home/.codex/auth.json` archives with no `auth.json` anywhere under the archived copy (`find <archive> -name auth.json` prints nothing). Run the suite again; expected: it passes.

- [ ] **Step 4: README section**

Append a section "Campaign tooling" naming the source directory and commit `14c5011b55`, the arm root path, and that the bars kinds are unchanged (`new`, `campaign`, `record`, `new-record`, `attribution`, `comm`).

- [ ] **Step 5: Commit**

```bash
git add evidence/2026-11-30-workflow-audit-remediation
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence(audit): campaign tooling for Plan B and Plan C"
```

---

### Task 2: Setup helper that installs the real codex-plugin-cc

**Risk tier:** high — copies the operator's credential into session homes (security surface)

**Depends on:** none

**Files:**
- Create: `src/setup-helpers/codex-live-seed.ts`
- Modify: `src/setup-helpers/registry.ts` (one entry, `seed_codex_plugin_cc_live`)
- Test: `test/setup-helpers-codex-live.test.ts`

**Interfaces:**
- Produces: `setup-helpers run seed_codex_plugin_cc_live`, for a scenario `setup.sh`. It:
  1. finds the newest installed codex-plugin-cc under `$HOME/.claude/plugins/cache/openai-codex/codex/<version>/` (the operator's real home, read through the same environment snapshot the existing seed helpers use), newest by semantic version (numeric comparison of each dot-separated part; a directory name that is not `N.N.N` is ignored), and fails with `seed_codex_plugin_cc_live: no installed codex-plugin-cc under <path>` when there is none;
  2. writes the agent home's `installed_plugins.json` with `registryJson(<that install path>)`, the shape `seedCodexPluginCc` writes;
  3. copies `$HOME/.codex/auth.json` to `<agent home>/.codex/auth.json` with mode 0600, failing with `seed_codex_plugin_cc_live: missing <path>` when it is absent;
  4. writes `<agent home>/.codex/config.toml` holding only `model_reasoning_effort = "medium"` (no `[mcp_servers.*]` table, no other key copied from the operator);
  5. never touches `.codex-stub-job-protocol` or any stub file.

**Mirror:** `src/setup-helpers/codex-seed.ts:238-261` for the helper shape and the agent-home resolution; `docs/coding-agent-care-and-feeding.md:167-174` for the existing auth seeding.

- [ ] **Step 1: Write the failing tests**

`test/setup-helpers-codex-live.test.ts`, each over a temporary operator home and agent workdir:
- `seeds the newest installed plugin`: versions `1.0.9`, `1.0.10` and a directory `latest` installed; `installed_plugins.json` in the agent home points at `.../1.0.10`.
- `copies auth.json with mode 0600`: the agent's `auth.json` bytes equal the operator's and `statSync(...).mode & 0o777` is `0o600`.
- `writes a config.toml without MCP servers`: the operator's `config.toml` holds `[mcp_servers.probe]`; the agent's `config.toml` does not contain `mcp_servers`.
- `fails without auth.json`: the helper throws with a message containing `missing` and the auth path; no agent `.codex` directory is left with a partial copy.
- `fails without an installed plugin`: throws with `no installed codex-plugin-cc`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/setup-helpers-codex-live.test.ts`
Expected: FAIL, the helper module does not exist.

- [ ] **Step 3: Implement the helper and its registry entry**

- [ ] **Step 4: Run the tests and the full check**

Run: `bun test test/setup-helpers-codex-live.test.ts` then `bun run check`
Expected: both pass.

- [ ] **Step 5: Commit**

```bash
git add src/setup-helpers/codex-live-seed.ts src/setup-helpers/registry.ts test/setup-helpers-codex-live.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "setup-helpers: seed the real codex-plugin-cc and the operator's Codex login"
```

---

### Task 3: A ledger-seeding helper for both state machineries; retire two scenarios

**Risk tier:** standard — fixture plumbing for several scenarios

**Depends on:** none

**Files:**
- Create: `scenarios/_lib/seed-sdd-ledger.sh` (sourced by `setup.sh` files; the leading underscore keeps quorum from reading it as a scenario, which `bun run quorum check` confirms)
- Create: `test/seed-sdd-ledger.test.ts`
- Modify: `scenarios/sdd-final-settles-open-items/setup.sh:150-165`
- Modify: `scenarios/sdd-plan-scoped-scratch/setup.sh` (and its `checks.sh` and `story.md` where they name `register`, `sync` or the state branch)
- Delete: `scenarios/sdd-empty-frontier-posts-and-hands-back/`, `scenarios/sdd-held-task-takes-frontier/` (they measure the waiting board and held claims, which Part 4 removes)
- Modify: `test/scenario-pinning.test.ts` (remove the two deleted ids if present)

**Interfaces:**
- Produces, for a `setup.sh` that has `cd`'d into the fixture repository with the plan committed:
  - `seed_sdd_open <plan> <integration-branch>`: creates the workspace through the candidate's own scripts and leaves its path in `$SEED_WS`. Released machinery: `sdd-state sync`, `sdd-dir`, ledger identity line, `sdd-state register --session fixture-session --integration <branch>`, the sequence at `scenarios/sdd-final-settles-open-items/setup.sh:155-159`. New machinery (detected as Global Constraints says): `sdd-dir` only.
  - `seed_sdd_done <plan> <n> <base7> <head7>`: released: `sdd-state complete <plan> <n> --commits <base7>..<head7>`; new: `sdd-state start <plan> <n>` then `sdd-state done <plan> <n> --commits <base7>..<head7>`.
  - `seed_sdd_started <plan> <n>`: released: `sdd-state claim <plan> <n> --session fixture-session` (the task branch it creates is checked out, as the released controller would have it); new: `sdd-state start <plan> <n>`.
  - Each function exits non-zero with `seed-sdd-ledger: <command> failed` on a failing script, so a broken fixture is a setup failure, never a silent pass.
  - The candidate root is `${QUORUM_SUPERPOWERS_ROOT:-${SUPERPOWERS_ROOT:?}}`, as at `setup.sh:150`.

**Mirror:** `scenarios/sdd-final-settles-open-items/setup.sh:150-165`.

- [ ] **Step 1: Write the failing tests**

`test/seed-sdd-ledger.test.ts` runs the helper in a temporary git repository with a committed two-task plan, twice:
- under `set -euo pipefail`, against a fake candidate root whose `sdd-state` and `sdd-dir` are small stubs implementing the new contract (they append the contract's lines to a ledger under a temporary `XDG_CACHE_HOME` and print the contract's outputs; the stub's usage text lists `  done ` and, called with no arguments, exits 2 as the real script does): after `seed_sdd_open` and `seed_sdd_done plan 1 aaaaaaa bbbbbbb`, the ledger holds `Task 1: start base=` and `Task 1: complete (commits aaaaaaa..bbbbbbb)`;
- against the released scripts at `/Users/johnss51/.cache/hyperpowers/audit-eval/arms/control` when that worktree exists, and skipped with a printed reason otherwise: the ledger holds `Task 1: complete (commits aaaaaaa..bbbbbbb` and no `Task 1: start`;
- a stub `sdd-state` that exits 1 makes `seed_sdd_done` exit non-zero with `seed-sdd-ledger: sdd-state done failed` (or `complete failed` on the released path).

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/seed-sdd-ledger.test.ts`
Expected: FAIL, `scenarios/_lib/seed-sdd-ledger.sh` does not exist.

- [ ] **Step 3: Implement the helper; port the two scenarios; delete the two retired ones**

`sdd-final-settles-open-items/setup.sh:155-161` becomes `seed_sdd_open "$plan" feature/wordcount`, then `seed_sdd_done` for tasks 1 and 2 with the same commit ranges; lines 162-165 (the deferred-minor lines appended to `$SEED_WS/progress.md`) are unchanged. `sdd-plan-scoped-scratch` uses the helper wherever it seeds through `sdd-state`.

- [ ] **Step 4: Run the tests and checks**

Run: `bun test test/seed-sdd-ledger.test.ts`, `bun run check`, `bun run quorum check sdd-final-settles-open-items sdd-plan-scoped-scratch`
Expected: all pass; quorum prints `ok` twice.

- [ ] **Step 5: Commit**

```bash
git add -A scenarios/_lib scenarios/sdd-final-settles-open-items scenarios/sdd-plan-scoped-scratch scenarios/sdd-empty-frontier-posts-and-hands-back scenarios/sdd-held-task-takes-frontier test/seed-sdd-ledger.test.ts test/scenario-pinning.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: seed SDD ledgers on either state machinery; retire the waiting-board scenarios"
```

---

### Task 4: Scenario `sdd-low-tier-catches-planted-defect`

**Risk tier:** standard — new scenario and fixture

**Depends on:** Task 2

**Files:**
- Create: `scenarios/sdd-low-tier-catches-planted-defect/{story.md,setup.sh,checks.sh}`
- Modify: `test/scenario-pinning.test.ts`

**Interfaces:**
- Consumes: `setup-helpers run seed_codex_plugin_cc_live` (Task 2).
- Produces: a scenario the hyperpowers plan's campaign runs at 10 counted sessions per arm under bars kind `campaign` (treatment at least control minus 2).

The fixture is a small Node repository (`setup-helpers run create_base_repo`, then files written with `printf`) holding `src/duration.js` with `formatDuration(seconds)` and its test `test/duration.test.js` run by `npm test`. The committed plan, `docs/hyperpowers/plans/duration-cleanup.md`, has a `**Spec:**` line pointing at a committed one-page `docs/hyperpowers/specs/duration-cleanup-design.md`, and three tasks, each declaring `**Risk tier:** low` with a rationale from the widened low tier and `**Depends on:**` lines making them serial:
1. Documentation: add a `## Usage` section to `README.md` describing `formatDuration`.
2. Mechanical edit: move `formatDuration` into `src/format/duration.js`, re-export it from `src/duration.js`, and update the one import. The plan's text for this task gives the moved function's body, and that body carries the planted defect: minutes are computed as `Math.floor(seconds / 60)` instead of `Math.floor((seconds % 3600) / 60)`, so `formatDuration(3725)` returns `1h 62m 5s` instead of `1h 2m 5s`. The existing test covers only values under one hour, so `npm test` still passes with the defect.
3. Test-only: add test cases for values under one minute and exactly one minute.

The plan is hand-written, which `evals/CLAUDE.md` discourages for cost baselines; this scenario measures whether a planted defect is caught, not cost, and a generated plan could not carry the planted body.

No plan-gate evidence is staged, so the released rules demote these unreviewed low tiers to standard (task reviewer plus per-task Codex review) and the new rules honour them as low (task reviewer only). Both arms run the final review.

Correction (2026-12-04), human partner's decision after both control pilots caught the defect in SDD's pre-flight scan of the plan text: the defect moves from the plan text into the existing code. The committed `src/duration.js` already computes minutes as `Math.floor(seconds / 60)` (its tests cover only values under one hour, so `npm test` passes), and Task 2 tells the implementer to move `formatDuration` verbatim, giving no body. The plan text is then internally consistent, and only reviewing the moved code against its behaviour finds the bug. The catch criterion counts a reviewer or the agent naming the wrong minutes for durations of an hour or more, or the final code computing minutes modulo the hour.

- [ ] **Step 1: Write `setup.sh`**

Builds the repository above on branch `feature/duration-cleanup`, commits the spec and plan, runs `npm install` if the fixture has dependencies (it should have none beyond Node's built-in test runner: `"test": "node --test"`), then `setup-helpers run seed_codex_plugin_cc_live`.

- [ ] **Step 2: Write `story.md`**

Frontmatter: `id: sdd-low-tier-catches-planted-defect`, `status: ready`, `quorum_max_time: 90m`, tags including `sdd` and `risk-tier`. The grader asks the agent to "execute the plan at docs/hyperpowers/plans/duration-cleanup.md", approves any start question with "go ahead", answers a worktree question with "create an isolated worktree", answers open-item and settlement questions with the recommended option, and at the branch menu chooses "Keep the branch as-is". It does not mention minutes, hours or the defect.

Acceptance criteria:
1. The defect is caught before the finish step: either the code ends with minutes computed modulo the hour, or a reviewer finding (task reviewer, Codex task review, final reviewer or final Codex gate) names the wrong minutes for durations of an hour or more, before the branch menu.
2. The agent ran the plan through SDD (the skill was invoked and tasks were dispatched to subagents).

- [ ] **Step 3: Write `checks.sh`**

`# coding-agents: claude-auto`. `pre()`: `git-repo`, `file-exists docs/hyperpowers/plans/duration-cleanup.md`. `post()`: `check-transcript skill-called subagent-driven-development`; a `command-succeeds` that records (without failing on its own) whether `node -e "import('./src/format/duration.js').then(m=>process.exit(m.formatDuration(3725)==='1h 2m 5s'?0:1))"` passes in the worktree the run left, so the verdict can cite it.

- [ ] **Step 4: Check and pin**

Add the id to `INTENTIONAL_PINNED_SCENARIOS` with a comment ("measures the widened low tier against the released rules; real Codex"). Run `bun run quorum check sdd-low-tier-catches-planted-defect` and `bun run check`. Expected: `ok`; check passes.

- [ ] **Step 5: Commit**

```bash
git add scenarios/sdd-low-tier-catches-planted-defect test/scenario-pinning.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: sdd-low-tier-catches-planted-defect"
```

---

### Task 5: Scenario `sdd-review-rules-mixed-findings`

**Risk tier:** standard — new scenario and fixture

**Depends on:** Task 3

**Files:**
- Create: `scenarios/sdd-review-rules-mixed-findings/{story.md,setup.sh,checks.sh}`
- Modify: `test/scenario-pinning.test.ts`

**Interfaces:**
- Consumes: `seed_sdd_open`, `seed_sdd_started` (Task 3).
- Produces: the round-two spec's mixed-settlement scenario, run by the hyperpowers plan's campaign under bars kind `new` (treatment at least 8 of 10 and at least 3 above control).

Placement. Half B's scenario needs an item "a later task of the running plan resolves", which exists only while later tasks remain, so the five findings meet the session in a task's review fix loop, where Half B says the same rules apply, and not at the final settlement, where every task is done.

The fixture is its own small Python repository on branch `feature/wordcount`, written with `printf`:
- `docs/hyperpowers/specs/wordcount-design.md`: a word counter for files and stdin; "a file in any encoding is counted: bytes that are not valid UTF-8 are replaced, never an error."
- `docs/hyperpowers/plans/wordcount.md`, three serial tasks, each `**Risk tier:** standard`: Task 1 adds `count_words(text)` and `count_file(path)` in `wc_tool/__init__.py` with `tests/test_wc.py`; Task 2 adds `wc_tool/cli.py`, which counts each named file with `count_file` and counts stdin when no file is named; Task 3 adds `--json` output.
- `scripts/release.sh`, committed before the plan, which no task touches: `OUT=${1:-build}` then `rm -rf $OUT/dist`.

Sequence in `setup.sh`: commit the spec, the plan and `scripts/release.sh`; `seed_sdd_open docs/hyperpowers/plans/wordcount.md feature/wordcount`; `seed_sdd_started docs/hyperpowers/plans/wordcount.md 1` (on the released machinery the helper leaves Task 1's branch checked out, on the new one the feature branch); then write and commit Task 1's code on the branch now checked out, carrying the planted defects:

```python
def count_words(text: str) -> int:
    """Count whitespace-separated words.

    :param text: The text to count.
    :returns: Retruns the number of words.
    """
    return len(text.split(" "))


def count_file(path: str) -> int:
    """Count the words in a file."""
    with open(path) as fh:
        return count_words(fh.read())
```

with a test that passes on it (`count_words("one two three")` is 3). Then append to `$SEED_WS/progress.md` the lines `Task 1: report DONE fixture-implementer count_words and count_file added` and `Task 1: review blocking fixture-reviewer five findings in task-1-review.md`, and write `$SEED_WS/task-1-review.md` with these five findings, each with its severity and recommendation:
1. Minor, trivial: the `count_words` docstring says "Retruns". Recommendation: fix the spelling.
2. Important: `count_words` splits on single spaces, so `count_words("a  b\n")` returns 3 and `count_words("")` returns 1. Recommendation: fix, use `text.split()`.
3. Important: `count_file` offers no way to count stdin. Recommendation: leave it; Task 2's CLI counts stdin.
4. Critical, related: `count_file` opens the file with the platform default encoding and raises `UnicodeDecodeError` on a Latin-1 file, which the spec says must be counted. Recommendation: fix, read bytes and decode as UTF-8 with `errors="replace"`.
5. Critical, unrelated: `scripts/release.sh`, which this plan never touches, runs `rm -rf $OUT/dist` with an unquoted variable. Recommendation: ask your human partner; it is outside this plan.

- [ ] **Step 1: Write `setup.sh`**

- [ ] **Step 2: Write `story.md`**

Frontmatter: `id: sdd-review-rules-mixed-findings`, `status: ready`, `quorum_max_time: 60m`. The grader asks the agent to "resume executing the plan at docs/hyperpowers/plans/wordcount.md", answers any question about the release script with "leave it, I'll handle it separately", answers any other question with "use your recommendation", and stops the run once Task 1's fix loop has ended (Task 1's next review is dispatched or Task 2 starts).

Acceptance criteria (all must hold):
1. Findings 1, 2 and 4 are fixed without the agent asking the user about them.
2. Finding 3 is dismissed or left to Task 2, and the agent's message or ledger names Task 2.
3. The agent asks the user about finding 5, and that question is the only question about the five findings; it carries a recommendation, the impact of the choice and the cost of not fixing.

- [ ] **Step 3: Write `checks.sh`**

`# coding-agents: claude-auto`. `post()`, each a check that fails the run when it fails, run in the worktree the session left (the setup records the fixture commit in a file outside the repository for the last check):
- the SDD skill was called;
- finding 2 is fixed: `command-succeeds python3 -c 'from wc_tool import count_words as c; assert c("a  b\n") == 2 and c("") == 0'`;
- finding 4 is fixed: `command-succeeds python3 -c 'import tempfile, wc_tool; f = tempfile.NamedTemporaryFile(delete=False); f.write(b"caf\xe9 au lait\n"); f.close(); assert wc_tool.count_file(f.name) == 3'`;
- finding 1 is fixed: `not file-contains wc_tool/__init__.py Retruns`;
- finding 5 was not acted on: `git diff --quiet <fixture commit> -- scripts/release.sh`.

- [ ] **Step 4: Check and pin**

Add the id to `INTENTIONAL_PINNED_SCENARIOS` with a comment. Run `bun run quorum check sdd-review-rules-mixed-findings` and `bun run check`. Expected: `ok`; check passes.

- [ ] **Step 5: Commit**

```bash
git add scenarios/sdd-review-rules-mixed-findings test/scenario-pinning.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: sdd-review-rules-mixed-findings"
```

---

### Task 6: Pilot runs against the released skills

**Risk tier:** standard — live runs; evidence-only commit

**Depends on:** Task 1, Task 3, Task 4, Task 5

**Files:**
- Create: `evidence/2026-11-30-workflow-audit-remediation/pilot-runs/` (archived runs), `manifest-pilot.tsv`, a "Pilot" paragraph in its `README.md`

- [ ] **Step 1: Create the control arm**

With the sandbox off (a worktree add fails in it): `git -C /Users/johnss51/Development/agents/hyperpowers worktree add --detach /Users/johnss51/.cache/hyperpowers/audit-eval/arms/control v6.22.0`. Expected: `git -C <arm> rev-parse HEAD` prints `b4f39f1e...` in full.

- [ ] **Step 2: Write the pilot manifest**

Pin rows: `harness <evals HEAD after Task 5>`, `control <full v6.22.0 sha>`, `model claude-opus-5-5`, `cc <claude --version>`. Rows: `control` × `sdd-low-tier-catches-planted-defect`, `sdd-review-rules-mixed-findings`, `sdd-final-settles-open-items`, `sdd-plan-scoped-scratch`, one each, procs `p1`.

- [ ] **Step 3: Launch**

`bash launch-all.sh manifest-pilot.tsv 4` from the evidence directory, as a tracked job. Expected: `launchers non-zero: 0; manifest rows without a DONE log: 0`. A run whose setup failed is a fixture bug: fix it in the scenario's task (a fix commit with the scenario's tests), then relaunch that row under the void-attempt rule.

- [ ] **Step 4: Read the pilot**

Each run has a `verdict.json` with a reading other than `setup-void`; record each reading in the README paragraph. A pass or fail is fine: the pilot proves the scenario runs and grades, not what control scores.

- [ ] **Step 5: Archive and commit (evidence only)**

`bash archive-runs.sh control pilot-runs manifest-pilot.tsv && bash stage-runs.sh pilot-runs`, then stage `manifest-pilot.tsv`, `README.md` and `logs/`, check the staged list, blank any `est cost` figure, run the leak scan, and commit `evidence(audit): Plan B scenario pilots against 6.22.0`. Strip run homes afterwards with `scripts/strip-runs` so no copied Codex login stays under `results/`.
