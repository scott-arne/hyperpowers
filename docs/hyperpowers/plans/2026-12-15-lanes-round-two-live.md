# Lanes Round Two: Live Runs and Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md (§4)

**Goal:** Measure the lanes question relay and a lane's later dispatch without `isolation` live, on the code 6.27.1 ships, and release 6.27.1 only if every release bar passes.

**Architecture:** This plan starts after the evals plan (`docs/hyperpowers/plans/2026-12-15-lanes-round-two-evals.md`) and the core-fixes plan (`docs/hyperpowers/plans/2026-12-15-lanes-round-two-core.md`) have both finished and merged. Task 1 records the two pins and runs two smoke sessions; Task 2 runs the campaign and commits its evidence in hyperpowers-evals; Task 3 writes the evidence note and BACKLOG; Task 4 prepares the release commit. The tag and the plugin-install move follow Finish (After Finish, below).

**Tech Stack:** quorum campaigns in `evals/`, bash, `vrzn`, Markdown.

## Global Constraints

- Arm pin: the `main` commit of this repository that the core-fixes plan's Finish merged, recorded in Task 1 as `<arm pin>`. Evals pin: the evals `main` commit that the evals plan's Finish merged, recorded in Task 1 as `<evals pin>`. Every launch passes both.
- Correction (2026-12-16), decision 5 (Opaque legacy samples for the question): the first smoke run (`sdd-parallel-lanes-relay-claude-auto-20261216T210951Z-c413`, evals `ef85d16b79`) showed that a gzip is not opaque. Setup ran `gzip -dc` on the samples during its pre-flight scan and asked the price style before any dispatch, so the question never came from a lane. The fixture now ships `data/legacy-report.dat`, whose printed prices are masked with a keystream computed from `split_cents`, and `tools/legacy_samples.py`, which imports `split_cents` from `inventory.money` and fails before Task 2 Step 3 has written it. Task 2 Step 6 no longer tells the implementer to report NEEDS_CONTEXT. The story, the checks and the bars are unchanged. `<evals pin>` is the evals `main` commit that carries this fix (`b415a92e44`), not the evals plan's merge. That first smoke run's logs move to `smoke/pre-fix/` as evidence of the failure, and Task 1 Steps 3 to 5 run again at the new pin.
- Checker correction (2026-12-16): of the two smoke runs at `b415a92e44` (`sdd-parallel-lanes-relay-claude-auto-20261216T215807Z-fcce` and `sdd-parallel-lanes-relay-claude-auto-20261216T222136Z-9c0d`), `9c0d` failed `later` only because the controller wrote `head=$H2` through an expanding heredoc, and the checker read only literal shas. Evals `af4f68a416` resolves a variable head from the run's ledger copy. `<evals pin>` for the campaign is `af4f68a416`. Both runs were rescored offline at that commit (`smoke/rescore-af4f68a416.txt`): `9c0d` passes `later` and the head record, and `fcce` still fails because its report carried no head. The human partner ruled that the campaign starts without another smoke run at `af4f68a416`.
- Tag correction (2026-12-16): local `main` gained `5f548d26` (a skill change to `implementer-prompt.md` and `fix-subagent-prompt.md`) after the arm pin, so the merged `main` is not what the campaign measured. The human partner ruled that v6.27.1 tags the measured release instead: After Finish steps 1 and 2 run against the branch head left by Finish's plan-removal commit (the commit Finish merges into `main`), not the merged `main`, and step 3 checks that tag out. `5f548d26` ships in the next release.
- Campaign arm: `/Users/johnss51/.cache/hyperpowers/lanes-round-two-eval/arm`, a detached worktree of this repository at `<arm pin>`. Worktree add and remove run outside the Bash sandbox.
- Evidence directory: `evals/evidence/2026-12-15-lanes-round-two/`. Smoke logs go under `smoke/`, campaign logs under `logs/`, run copies under `lanes-runs/` and `regression-runs/`, void runs under `void-runs/` with their logs in `void-logs/`.
- Nothing is committed in `evals/` between Task 1's first launch and the end of Task 2's last run: a commit moves evals `HEAD` off `<evals pin>`, and the launcher then refuses or voids. Smoke and campaign evidence are committed together in Task 2.
- Launches run in `evals/`, outside the Bash sandbox, as `<command> > <out> 2>&1; echo $? > <exit file>` through the background option, each awaited with one `bash /Users/johnss51/Development/agents/hyperpowers/skills/finishing-a-development-branch/scripts/wait-exit <exit file> --max-ms 540000` call repeated while it prints `running`, each call with a 600000 ms command timeout. `SUPERPOWERS_ROOT` is exported to the arm.
- Release bars (spec §4), of 10 non-void runs per arm: lanes `paired` at least 8, `overlap` at least 7, `end` at least 9, `question` at least 7, `later` at least 7; regression `list` at least 9, `inprogress` at least 7. `refill` and `fix` are reported only. A void run is an instrument failure, not a trial (`evals/docs/scenario-authoring.md` §5): at most 3 replacements per arm, each void ruled before its replacement runs. A missed bar holds the release.
- Release-only files, the only files that may differ between `<arm pin>` and the tagged commit: anything under `docs/hyperpowers/`, `BACKLOG.md`, `CHANGELOG.md`, the six manifests `vrzn.toml` lists (`package.json`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `.codex-plugin/plugin.json`, `.cursor-plugin/plugin.json`, `.kimi-plugin/plugin.json`), and `source-digest:` lines under `docs/site/`.
- `vrzn` is `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn`. Release tags are lightweight (`git tag v6.27.1 <sha>`). Nothing is pushed.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05). Fixture prices in captures are kept (the human partner's 2026-11-16 ruling); run costs are not.
- **Merge-expected files:** none

## Review Focus

- A smoke run where Setup asks the price question before the first dispatch, or an implementer writes a price style it was not given: stop and bring the human partner the transcript lines; neither the fixture nor the bars change without their ruling. Task 1 checks it.
- A run whose log shows either pin drifted: void, never a trial. Task 2's tally applies it.
- A release-only check that finds a file under `skills/`, `hooks/` or `scripts/` changed since `<arm pin>`: the release waits for a scoped re-measure. After Finish checks it.
- A campaign that passes every bar except one: the release is held, and the evidence note says so plainly. Task 3 writes it.
- A lanes controller that enters a lane with `EnterWorktree` again: counted and named in the evidence note. Task 3 reads it.

## Grounding

- `evals/evidence/2026-12-13-parallel-sdd-lanes/README.md` and its `logs/`, `smoke/`, `lanes-runs/`, `regression-runs/`, `void-runs/`, `void-logs/`, `tally.txt`: a finished campaign's evidence directory (Task 2).
- `evals/evidence/README.md:26-78`: the steps before committing a run (Task 2).
- `docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md`: an evidence note's layout (Task 3).
- `CHANGELOG.md:5-7`: a release entry (Task 4).
- `vrzn.toml`: the six manifests (Task 4).
- `tests/docs/docs-check.sh` `--refresh` and `--release` (Task 4).

---

### Task 1: Pins, arm and smoke runs

**Risk tier:** low — runs live sessions and writes logs; changes no code

**Depends on:** none

**Files:**
- Create (evals, uncommitted until Task 2): `evidence/2026-12-15-lanes-round-two/smoke/lanes-1.log`, `smoke/lanes-2.log`, `smoke/launch-1.out`, `smoke/launch-2.out`

**Interfaces:**
- Produces: `<arm pin>`, `<evals pin>` and the arm worktree, written in the report.

- [ ] **Step 1: Record the pins**

`<arm pin>` is `git rev-parse main` in this repository, and `git log --oneline -1 main` names the core-fixes plan's removal commit or its merge. `<evals pin>` is `git -C evals rev-parse main`, and `evals/scenarios/sdd-parallel-lanes-relay/checks.sh` and `evals/evidence/2026-12-15-lanes-round-two/launch.sh` exist there. `git -C evals status --porcelain --untracked-files=all` lists nothing outside `evidence/`.
Expected: both shas recorded; the files exist; the status check prints nothing outside `evidence/`.

- [ ] **Step 2: Create the arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/lanes-round-two-eval/arm <arm pin>`.
Expected: `git -C <arm> status --porcelain --untracked-files=all` prints nothing.

- [ ] **Step 3: Run the first smoke session**

With `LAUNCH_LOG_DIR` set to `evidence/2026-12-15-lanes-round-two/smoke`: `bash evidence/2026-12-15-lanes-round-two/launch.sh lanes <arm pin> <evals pin> 1 1`, launched and awaited as the Global Constraints say.
Expected: exit 0, and `smoke/lanes-1.log` holds a `run-id:` line.

- [ ] **Step 4: Read the run**

From the run's main transcript and verdict: the first `AskUserQuestion` call comes after the first `Agent` call; the price question comes after a ledger write beginning `Task 2: report NEEDS_CONTEXT`; the verdict's `--bar later` record and the ancestry record (arg containing `def split_cents`) passed; the smoke import record passed.
Expected: all hold. If Setup asked the price question before the first dispatch, or Task 2's implementer wrote a price style without asking, stop and report BLOCKED with the run id and the transcript lines: the fixture or the bars need the human partner's ruling. If the run failed for another reason, record it and go on to Step 5.

- [ ] **Step 5: Run and read the second smoke session**

Steps 3 and 4 with `launch.sh lanes <arm pin> <evals pin> 1 2` (log `smoke/lanes-2.log`).
Expected: as Step 4. Two smoke runs that both hold, or one that holds and one that failed for a reason the report names, let Task 2 start.

### Task 2: The campaign

**Risk tier:** low — runs the measurement and commits its evidence in hyperpowers-evals; changes no code

**Depends on:** Task 1

**Files:**
- Create (evals): `evidence/2026-12-15-lanes-round-two/logs/`, `lanes-runs/`, `regression-runs/`, `void-runs/`, `void-logs/` (when a run is void), `tally.txt`

- [ ] **Step 1: Run 10 sessions per arm, four at a time**

Start four launchers together, each awaited on its own exit file: `launch.sh lanes <arm pin> <evals pin> 5 1`, `launch.sh lanes <arm pin> <evals pin> 5 6`, `launch.sh regression <arm pin> <evals pin> 5 1`, `launch.sh regression <arm pin> <evals pin> 5 6`, with outputs and exit files under `evidence/2026-12-15-lanes-round-two/logs/launch-<arm>-<first>.{out,exit}`.
Expected: four exit files reading `0`, and ten `run-id:` lines across `logs/lanes-*.log` and ten across `logs/regression-*.log`. A launcher that exits 3 stopped on drift: find what changed, restore the pin, and start a launcher for the indices it did not run.

- [ ] **Step 2: Tally, rule voids and replace**

Run: `python3 evidence/2026-12-15-lanes-round-two/tally.py evidence/2026-12-15-lanes-round-two`. Rule each `void` run (its reason, and the instrument failure behind it, read from its verdict and gauntlet stderr) before launching its replacement at the next free index of its arm, at most 3 per arm; move a void run's log to `void-logs/` once it is ruled.
Expected: each arm has 10 non-void runs. Save the final output to `tally.txt`.

- [ ] **Step 3: Copy the runs and commit in evals**

Copy each run's record and workspace into `lanes-runs/`, `regression-runs/` or `void-runs/`, and each smoke run's into `smoke/runs/`. Follow `evals/evidence/README.md:26-78` steps 1 to 6, ending with `scripts/dollar-scan --staged -- evidence/2026-12-15-lanes-round-two` printing `hits: 0` apart from fixture prices, each hit checked to be a price. Replace the corporate proxy host in any staged file with a placeholder, and confirm no `.codex` directory or credential is staged. Commit in `evals/`: `evidence: lanes round two smoke runs and campaign`.

- [ ] **Step 4: Remove the arm**

Outside the sandbox, after `git -C <arm> status --porcelain --untracked-files=all` prints nothing: `git worktree remove /Users/johnss51/.cache/hyperpowers/lanes-round-two-eval/arm`.

### Task 3: Evidence note and BACKLOG

**Risk tier:** low — documentation of measured results

**Depends on:** Task 2

**Files:**
- Create: `docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md`
- Modify: `BACKLOG.md`

- [ ] **Step 1: Write the evidence note**

Layout as `docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md`. The summary leads with each bar's reading against its threshold from `tally.txt` and says plainly which passed and which missed. A section lists, for every bar, the run ids that failed it (from `tally.txt`'s run lines). Then: both pins and the Claude Code version from the logs; the runs by index and id; the smoke runs; the voids and why; `refill` and `fix` as reported counts; how many lanes controllers used `EnterWorktree` on a lane worktree (search each lanes run's main transcript for `EnterWorktree` calls whose path contains `/.claude/worktrees/agent-`), with run ids; and what stays unmeasured. Every run cited by its path under `evals/evidence/2026-12-15-lanes-round-two/`.

- [ ] **Step 2: Update BACKLOG.md**

Remove the entries this round finished: "2026-12-15: Lanes end check counts a kept session workspace as a lane worktree", "2026-12-15: Lanes campaign predates the final fixes", and "2026-12-15: No live run of the lanes question relay or a later lane dispatch" when `question` and `later` passed (otherwise cut it down to what the note says is still unmeasured). Update "2026-12-15: A lanes controller used EnterWorktree to visit a lane" with this campaign's count.

- [ ] **Step 3: Check the release bars**

Expected: every release bar passed. If one missed, commit the note and BACKLOG, then stop and report BLOCKED with the readings and the failing runs: Task 4 does not start without the human partner's ruling.

- [ ] **Step 4: Commit**

```bash
git add docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md BACKLOG.md
git commit -m "docs: lanes round two evidence note"
```

### Task 4: The release commit

**Risk tier:** low — version strings, digests and the changelog; no behaviour change

**Depends on:** Task 3

**Files:**
- Modify: `CHANGELOG.md`, the six manifests `vrzn.toml` lists, `source-digest:` lines under `docs/site/`

- [ ] **Step 1: Write the changelog entry**

`## 6.27.1 (<date>)` above `## 6.27.0`, one bullet per change a user sees, as `CHANGELOG.md:7` does: the `sdd-state merge` and `restart` fixes, the serial BLOCKED route and the lane text fixes, and the measured readings with the evidence paths.

- [ ] **Step 2: Bump and refresh**

Run: `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y`, `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn get`, `bash tests/docs/docs-check.sh --refresh`, `bash tests/docs/docs-check.sh --release`.
Expected: `vrzn get` reports `6.27.1` in all six files; `--release` exits 0.

- [ ] **Step 3: Check the release-only delta**

Run: `git diff --name-only <arm pin> HEAD` and `git diff <arm pin> HEAD -- docs/site`.
Expected: every listed path is a release-only file (Global Constraints), and the `docs/site` diff changes only `source-digest:` lines. Otherwise stop and report BLOCKED with the paths.

- [ ] **Step 4: Commit**

```bash
git add CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site
git commit -m "chore: release 6.27.1"
```

## After Finish

These steps follow this plan's Finish, which merges into local `main` and removes this plan in a commit of its own.

1. On the branch head that Finish merged (the plan-removal commit), run `git diff --name-only <arm pin> HEAD`. Every path is a release-only file, and `git diff <arm pin> HEAD -- docs/site` changes only `source-digest:` lines. If a path under `skills/`, `hooks/` or `scripts/` is listed (a fix from the final review), stop: that change needs a scoped re-measure before the tag.
2. `git tag v6.27.1 <that commit>`.
3. Outside the sandbox: `git -C .worktrees/plugin-install checkout v6.27.1`, then `git -C .worktrees/plugin-install status --short` prints nothing.
4. Tell the human partner to run `/reload-plugins`. Nothing is pushed until they ask.
