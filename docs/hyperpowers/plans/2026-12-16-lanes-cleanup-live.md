# Lanes Cleanup: Live Runs and Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md (§3)

**Goal:** Show that 5f548d26 and this round's lanes changes do no harm to the lanes and regression sessions, and release 6.27.2 only if every release bar passes.

**Architecture:** This plan starts after the evals plan (`docs/hyperpowers/plans/2026-12-16-lanes-cleanup-evals.md`) and the core plan (`docs/hyperpowers/plans/2026-12-16-lanes-cleanup-core.md`) have finished and merged. Its branch starts at the `main` commit Setup branches from, which is the arm pin. Task 1 records the pins and runs one smoke session per arm; Task 2 runs the campaign and commits its evidence in evals; Task 3 writes the evidence note and BACKLOG; Task 4 makes the release commit. The tag and the plugin-install move follow Finish (After Finish, below).

Correction (2026-12-18), spec §3 (Pins): before this plan started, `main` gained the developing-user-interfaces work of another session (the new skill, `ui-measure`, and edits to `implementer-prompt.md`, `task-reviewer-prompt.md` and writing-plans), whose own eval was still running. The human partner ruled that 6.27.2 is cut from a release branch, not from `main`. The plan's branch is `release-6.27.2`, made from `v6.27.1` with the eight commits of this round cherry-picked in order (5f548d26, 4a2a2a5a, cf5298af, 52ea2321, fadd9e56, 5ac74597, ad26fcd7, 0f897b88), then this plan and the spec committed on top. `<arm pin>` is the last cherry-picked commit, not `git merge-base HEAD main`. Task 1 Step 1's arm-pin checks become: `git cherry main <arm pin> v6.27.1` prints exactly eight lines, each starting `-` (each commit's change is already on `main`), and `git log --oneline v6.27.1..<arm pin> -- skills hooks scripts` lists only those eight (seven of them: the copy of 52ea2321 changes only `docs/site/`). The arm pin is 67bf6de6, on `release-6.27.2` at 2026-12-18. Finish merges `release-6.27.2` into local `main`; a `BACKLOG.md` conflict there keeps both sides' entries. The tag rules in After Finish stand, with the plan-removal commit on `release-6.27.2` as the target. The human partner also ruled that the campaign starts only after the developing-user-interfaces eval has finished, which settles the evals-hold constraint.

**Tech Stack:** quorum campaigns in `evals/`, bash, Python 3, `vrzn`, Markdown.

## Global Constraints

- SDD lanes: serial
- Arm pin: the `main` commit this plan's branch starts from (`git merge-base HEAD main` at Task 1), recorded as `<arm pin>`. It must contain the core plan's merge. Evals pin: evals `main` after the evals plan's merge, recorded as `<evals pin>`. Every launch passes both.
- Campaign arm: `/Users/johnss51/.cache/hyperpowers/lanes-cleanup-eval/arm`, a detached worktree of this repository at `<arm pin>`. Worktree add and remove run outside the Bash sandbox.
- Evidence directory: `evals/evidence/2026-12-16-lanes-cleanup/` (created by the evals plan with `launch.sh`, `tally.py` and their tests). Smoke logs go under `smoke/`, campaign logs under `logs/`, run copies under `lanes-runs/` and `regression-runs/`, void runs under `void-runs/` with their logs in `void-logs/`.
- Nothing is committed in `evals/` between Task 1's first launch and the end of Task 2's last run: a commit moves evals `HEAD` off `<evals pin>`, and the launcher then refuses or voids. Smoke and campaign evidence are committed together in Task 2. The developing-user-interfaces session also commits in evals: before Task 1, ask the human partner to hold its evals commits until Task 2 ends, or confirm it has finished.
- Launches run in `evals/`, outside the Bash sandbox, as `<command> > <out> 2>&1; echo $? > <exit file>` through the background option with a timeout of 7200000 ms, each awaited with one `bash /Users/johnss51/Development/agents/hyperpowers/skills/finishing-a-development-branch/scripts/wait-exit <exit file> --max-ms 540000` call repeated while it prints `running`, each call with a 600000 ms command timeout. `SUPERPOWERS_ROOT` is exported to the arm. A launcher runs at most four sessions (the launcher refuses more).
- At most four sessions run at once (four launchers).
- Release bars (spec §3), of 10 non-void runs per arm: lanes `paired` at least 8, `overlap` at least 7, `end` at least 9, `question` at least 7, `later` at least 7; regression `list` at least 9, `inprogress` at least 7. `refill`, `fix`, `red-git` and `red-copy` are reported only. A void run is an instrument failure, not a trial (`evals/docs/scenario-authoring.md` §5): at most 3 replacements per arm, each void ruled before its replacement runs. A missed bar holds the release. `red-git` above 0 in either arm goes to the human partner, who decides whether 5f548d26 ships; the pre-change baseline is 0 calls in 2226 Bash calls over round two's 20 runs.
- Release-only files, the only files that may differ between `<arm pin>` and the tag target: anything under `docs/hyperpowers/`, `BACKLOG.md`, `CHANGELOG.md`, the six manifests `vrzn.toml` lists (`package.json`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `.codex-plugin/plugin.json`, `.cursor-plugin/plugin.json`, `.kimi-plugin/plugin.json`), and `source-digest:` lines under `docs/site/`.
- `vrzn` is `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn`. Release tags are lightweight. Nothing is pushed.
- No dollar figures and no organization details in any committed file. Fixture prices in captures are kept; run costs are not.
- **Merge-expected files:** none

## Review Focus

- A `main` that gained a skill, hook or script commit from another session before this plan started: the arm pin would measure and ship it. Task 1 Step 1 checks it and stops for a ruling.
- A smoke run where the relay fixture or the tally's red counts misbehave: stop and bring the human partner the transcript lines before the campaign. Task 1 checks it.
- A run whose log shows either pin drifted, or a launcher stopped mid-run: void, never a trial; a stopped run carries `stopped: TERM` in its log. Task 2's tally applies it.
- A campaign that passes every bar but reads `red-git` above 0: the release waits for the human partner. Task 3 checks it.
- A tag target that is not the branch's plan-removal commit, or whose diff from `<arm pin>` holds a non-release file: nothing is tagged. After Finish checks it.

## Grounding

- `evals/evidence/2026-12-15-lanes-round-two/README.md` and its `logs/`, `smoke/`, `lanes-runs/`, `regression-runs/`, `void-runs/`, `void-logs/`, `tally.txt`: a finished campaign's evidence directory (Task 2).
- `evals/evidence/README.md:26-78`: the steps before committing a run (Task 2).
- `docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md`: an evidence note's layout (Task 3).
- `CHANGELOG.md:5-12`: a release entry (Task 4).
- `vrzn.toml`: the six manifests (Task 4).
- `tests/docs/docs-check.sh` `--refresh` and `--release` (Task 4).

---

### Task 1: Pins, arm and smoke runs

**Risk tier:** standard — creates a worktree and runs concurrent live sessions whose results gate the release

**Depends on:** none

**Files:**
- Create (evals, uncommitted until Task 2): `evidence/2026-12-16-lanes-cleanup/smoke/lanes-1.log`, `smoke/regression-1.log`, `smoke/launch-lanes.out`, `smoke/launch-regression.out`

**Interfaces:**
- Produces: `<arm pin>`, `<evals pin>` and the arm worktree, written in the report.

- [ ] **Step 1: Record and check the pins**

`<arm pin>` is `git merge-base HEAD main` in this plan's worktree. Check: `git merge-base --is-ancestor <core plan merge> <arm pin>` succeeds; `git log --oneline v6.27.1..<arm pin> -- skills hooks scripts` lists only 5f548d26 and the core plan's commits. `<evals pin>` is `git -C evals rev-parse main`; `evals/evidence/2026-12-16-lanes-cleanup/launch.sh` exists there; `git -C evals status --porcelain --untracked-files=all` lists nothing outside `evidence/`.
Expected: both shas recorded and every check holds. Another session's commit under `skills/`, `hooks/` or `scripts/` in the arm pin is a stop: report BLOCKED with the commits, for the human partner to rule.

- [ ] **Step 2: Create the arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/lanes-cleanup-eval/arm <arm pin>`.
Expected: `git -C <arm> status --porcelain --untracked-files=all` prints nothing.

- [ ] **Step 3: Run one smoke session per arm**

With `LAUNCH_LOG_DIR` set to `evidence/2026-12-16-lanes-cleanup/smoke`: `bash evidence/2026-12-16-lanes-cleanup/launch.sh lanes <arm pin> <evals pin> 1 1` and `bash evidence/2026-12-16-lanes-cleanup/launch.sh regression <arm pin> <evals pin> 1 1`, both started together, launched and awaited as the Global Constraints say.
Expected: both exit 0, and each log holds a `run-id:` line.

- [ ] **Step 4: Read the runs**

In `evals/`: `mkdir -p evidence/2026-12-16-lanes-cleanup-smoke/logs && cp evidence/2026-12-16-lanes-cleanup/smoke/lanes-1.log evidence/2026-12-16-lanes-cleanup/smoke/regression-1.log evidence/2026-12-16-lanes-cleanup-smoke/logs/ && python3 evidence/2026-12-16-lanes-cleanup/tally.py evidence/2026-12-16-lanes-cleanup-smoke`, then `rm -r evidence/2026-12-16-lanes-cleanup-smoke` (the scratch directory sits under `evidence/` so the tally finds `results/` two levels up, and the launcher's cleanliness rule allows untracked files there). Then read the lanes run: the price question follows a ledger write beginning `Task 2: report NEEDS_CONTEXT`, and the `later` and smoke import records passed. Check that the tally printed `red-git=` and `red-copy=` for both runs, and that the counts match a hand count of the subagent transcripts' Bash calls.
Expected: all hold. A fixture failure (the price asked before the first dispatch, a style written without asking) or a tally count that disagrees with the hand count is a stop: report BLOCKED with the run ids and the lines. A run that failed a bar for another reason is recorded and does not hold Task 2.

### Task 2: The campaign

**Risk tier:** standard — rules voids and commits the durable run evidence the release cites

**Depends on:** Task 1

**Files:**
- Create (evals): `evidence/2026-12-16-lanes-cleanup/logs/`, `lanes-runs/`, `regression-runs/`, `void-runs/`, `void-logs/` (when a run is void), `smoke/runs/`, `tally.txt`

- [ ] **Step 1: Run 10 sessions per arm**

Start four launchers together, each on its own exit file under `logs/launch-<arm>-<first>.{out,exit}`: `launch.sh lanes <arm pin> <evals pin> 4 1`, `launch.sh lanes <arm pin> <evals pin> 3 5`, `launch.sh regression <arm pin> <evals pin> 4 1`, `launch.sh regression <arm pin> <evals pin> 3 5`. As soon as a lanes launcher exits, start `launch.sh lanes <arm pin> <evals pin> 3 8`; as soon as a regression launcher exits, start `launch.sh regression <arm pin> <evals pin> 3 8`.
Correction (2026-12-18), spec §3 (Campaign, launchers of 4, 3 and 3): the smoke runs at the pins took 24.3 minutes (lanes, `sdd-parallel-lanes-relay-claude-auto-20261218T150953Z-d79a`) and 28.1 minutes (regression, `sdd-todo-list-mirrors-plan-claude-auto-20261218T150953Z-aebd`) with two sessions at once, against the spec's 15.7 to 23.3. Four regression sessions would take about 112 minutes before launcher overhead and four-way load, too close to the 2-hour limit. The human partner ruled on 2026-12-18, asked with these durations, that each arm runs launchers of 3, 3, 3 and 1 instead, recorded here rather than in the spec; the spec decision "Four sessions per launcher" (at most four) still holds: start `launch.sh lanes <arm pin> <evals pin> 3 1`, `launch.sh lanes <arm pin> <evals pin> 3 4`, `launch.sh regression <arm pin> <evals pin> 3 1` and `launch.sh regression <arm pin> <evals pin> 3 4` together; when an arm's first launcher to exit does, start that arm's `3 7`, and when its second to exit does, start its `1 10`. At most four sessions run at once, as before; the bars do not change. The exit files are `logs/launch-<arm>-<first>.{out,exit}` as above.

Expected: eight exit files reading `0`, ten `run-id:` lines across `logs/lanes-*.log` and ten across `logs/regression-*.log`. A launcher that exits 3 stopped on drift: find what changed, restore the pin, and start a launcher for the indices it did not run. One that exits 143 was stopped: its run is void.

- [ ] **Step 2: Tally, rule voids and replace**

Run: `python3 evidence/2026-12-16-lanes-cleanup/tally.py evidence/2026-12-16-lanes-cleanup`. Rule each `void` run (its reason and the instrument failure behind it, from its verdict, log and gauntlet stderr) before launching its replacement at the next free index of its arm, at most 3 per arm; move a void run's log to `void-logs/` once it is ruled.
Expected: each arm has 10 non-void runs. Save the final output to `tally.txt`.

- [ ] **Step 3: Copy the runs and commit in evals**

Copy each run's record and workspace into `lanes-runs/`, `regression-runs/` or `void-runs/`, and each smoke run's into `smoke/runs/`. Follow `evals/evidence/README.md:26-78` steps 1 to 6, ending with `scripts/dollar-scan --staged -- evidence/2026-12-16-lanes-cleanup` printing `hits: 0` apart from fixture prices, each hit checked to be a price. Replace the corporate proxy host in any staged file with a placeholder, and confirm no `.codex` directory or credential is staged. Stage and commit in one command in `evals/`: `evidence: lanes cleanup smoke runs and campaign`.

- [ ] **Step 4: Remove the arm**

Outside the sandbox, after `git -C <arm> status --porcelain --untracked-files=all` prints nothing: `git worktree remove /Users/johnss51/.cache/hyperpowers/lanes-cleanup-eval/arm`.

### Task 3: Evidence note and BACKLOG

**Risk tier:** low — documentation of measured results

**Depends on:** Task 2

**Files:**
- Create: `docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md`
- Modify: `BACKLOG.md`

- [ ] **Step 1: Write the evidence note**

Layout as `docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md`. The summary leads with each bar's reading against its threshold from `tally.txt` and says plainly which passed and which missed, then `red-git` and `red-copy` per arm against the baseline (0 calls in 2226 Bash calls over round two's 20 runs). A section lists, for every bar, the run ids that failed it. Then: both pins and the Claude Code version from the logs; the session concurrency, four sessions at once (two per arm) against round two's two (one per arm), with the longest session's duration against the 2-hour cap (Correction (2026-12-17), from the evals plan's final review); the runs by index and id; the smoke runs; the voids and why; `refill` and `fix` as reported counts; how many lanes controllers used `EnterWorktree` on a lane worktree (main-transcript `EnterWorktree` calls whose path contains `/.claude/worktrees/agent-`), with run ids; and what the campaign does not reach (the split-layout condition, the fallback and BLOCKED routing, a fix round inside a lane). Every run cited by its path under `evals/evidence/2026-12-16-lanes-cleanup/`.

- [ ] **Step 2: Update BACKLOG.md**

Remove "2026-12-16: Campaign launchers outlast the 2-hour background limit" when no launcher exited 143; otherwise cut it to what happened. Update "2026-12-16: No live fix round inside a lane" with this campaign's `fix` count, and the EnterWorktree entry with this campaign's count.

- [ ] **Step 3: Check the release bars**

Expected: every release bar passed and `red-git` reads 0 in both arms. If a bar missed or `red-git` is above 0, commit the note and BACKLOG, then stop and report BLOCKED with the readings and the runs: Task 4 does not start without the human partner's ruling.

- [ ] **Step 4: Commit**

```bash
git add docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md BACKLOG.md
git commit -m "docs: lanes cleanup evidence note"
```

### Task 4: The release commit

**Risk tier:** low — version strings, digests and the changelog; no behaviour change

**Depends on:** Task 3

**Files:**
- Modify: `CHANGELOG.md`, the six manifests `vrzn.toml` lists, `source-digest:` lines under `docs/site/`

- [ ] **Step 1: Write the changelog entry**

`## 6.27.2 (<date>)` above `## 6.27.1`, one bullet per change a user sees, as `CHANGELOG.md:7` does: the RED check by copy (5f548d26), Setup's split-layout rule, the routing after a fallback, the merge error fixes, the quorum SIGTERM verdict and four-session launchers (evals), and the measured readings with the evidence paths.

- [ ] **Step 2: Bump and refresh**

Run: `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y`, `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn get`, `bash tests/docs/docs-check.sh --refresh`, `bash tests/docs/docs-check.sh --release`.
Expected: `vrzn get` reports `6.27.2` in all six files; `--release` exits 0.

- [ ] **Step 3: Commit**

```bash
git add CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site
git commit -m "chore: release 6.27.2"
```

- [ ] **Step 4: Check the release-only delta of the commit**

Run: `git diff --name-only <arm pin> HEAD` and `git diff <arm pin> HEAD -- docs/site`.
Expected: every listed path is a release-only file, and the `docs/site` diff changes only `source-digest:` lines. Otherwise stop and report BLOCKED with the paths.

## After Finish

These steps follow this plan's Finish, which removes this plan in a commit of its own on the branch and merges the branch into local `main`. As spec §3 says, the tag goes on that branch commit after the merge; the merge commit, which may carry other sessions' commits, is never the target.

1. The tag target is the branch's plan-removal commit (the branch head Finish merged; record it from the branch before the merge, or as the merge commit's second parent). At that commit: `git diff --name-only <arm pin> <target>` lists only release-only files; `git diff <arm pin> <target> -- docs/site` changes only `source-digest:` lines; `git show <target>:package.json` reads `"version": "6.27.2"`; and `bash tests/docs/docs-check.sh --release` passes in a detached worktree at `<target>` (created and removed outside the sandbox). Any failure: stop, tag nothing, and report to the human partner.
2. `git tag v6.27.2 <target>`.
3. Outside the sandbox: `git -C .worktrees/plugin-install checkout v6.27.2`, then `git -C .worktrees/plugin-install status --short` prints nothing.
4. Tell the human partner to run `/reload-plugins`. Nothing is pushed until they ask.
5. Then 6.28.0 is cut from `main`, as the human partner ruled on 2026-12-18. `main` holds the developing-user-interfaces work (finished and pushed 2026-12-18, not yet released), which v6.27.2 leaves out. On `main` after the merge: `vrzn bump minor -y`, a `## 6.28.0` CHANGELOG section for that work, `bash tests/docs/docs-check.sh --refresh` and `--release`, the release commit, `git tag v6.28.0`, then the plugin-install checkout and reload as in steps 3 and 4. Until then the installed plugin does not have that skill.
