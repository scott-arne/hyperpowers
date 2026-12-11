# Small Defects Round: hyperpowers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-11-small-defects-round-design.md (Part 1, Part 2, "Plans and release")

**Goal:** `sdd-dir` refuses to open a fresh ledger for a plan that still has a 6.22.0 ledger in the old state checkout, the SDD stop guard allows a stop while a Monitor is still watching, and the round ships as 6.25.1.

**Architecture:** Task 1 adds one check to `sdd-dir` before it creates a workspace. Task 2 teaches `hooks/lib/stop-guard.mjs` to recognize a Monitor launch, clear it by its end notice, a TaskStop or its own timeout, and allow the stop with reason `live-monitor`. Task 3 is the release commit. The evals plan `docs/hyperpowers/plans/2026-12-11-small-defects-round-evals.md` runs first and shares no files with this one.

**Tech Stack:** bash (`sdd-dir`, `sdd-common.sh`, the claude-code test suites), Node ESM (`node --test`), Markdown (docs site, CHANGELOG), vrzn.

## Global Constraints

- The evals plan `docs/hyperpowers/plans/2026-12-11-small-defects-round-evals.md` is finished and merged into the evals clone's `main` before Task 3, because Task 3 removes its two BACKLOG entries.
- The old-layout path is `$(hp_cache_root)/state/<key>/plans/<ws>/progress.md`, with `<key>` from `hp_key "$plan_dir"` and `<ws>` from `hp_plan_ws_name "$plan"`, the same values `sdd-dir` already computes.
- The stop guard fails open (decision record 2026-10-23): a monitor whose launch metadata cannot be read stays live, which allows the stop.
- Version 6.25.1, bumped with `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y` (vrzn is not on `PATH` here). No hand-edited version strings.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- `docs/site` pages keep their `source-digest:` until Task 3, which refreshes every digest.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`

## Review Focus

- A resume where the new ledger already exists and an abandoned old ledger is still under `state/`: no refusal. Task 1 tests it.
- A dangling `progress.md` link under the old workspace: refused like a file. Task 1 tests it.
- A Monitor launched in an earlier turn, with a human prompt since: still live on this turn's stop. Task 2 tests it.
- A TaskStop of a Bash job whose id differs from the monitor's: the monitor stays live. Task 2 tests it.
- A foreground Bash whose output quotes `Monitor started (task`: not a launch. Task 2 tests it.

## Grounding

- `skills/subagent-driven-development/scripts/sdd-dir:64-90`: key, workspace name, root and the link refusals before the workspace is created, with a one-line stderr message ending in what to do; `:92-96`: the workspace creation the new check precedes; `:105`: the `HYPERPOWERS_SDD_DIR_NO_LEDGER` switch (Task 1).
- `skills/subagent-driven-development/scripts/sdd-common.sh:24`: `hp_cache_root` (Task 1).
- `tests/claude-code/test-sdd-dir-path.sh:20-47`: the suite's `pass`/`fail`, `make_repo`, `state_key`, and the pinned `XDG_CACHE_HOME`; `:200-208`: a plan-argument case; `:520-534`: a refusal case asserting rc 2, empty stdout and the stderr text, then the suite's exit (Task 1).
- `hooks/lib/stop-guard.mjs:509-560`: the launch markers, `completionIds` and `launchKind`; `:592-599`: `earlierRecord`; `:601-666`: `readTurn`; `:473-507`: `decideStop` and its `live-agent` allow; `:694`: the decision line's `live` list in `main` (Task 2).
- `hooks/lib/stop-guard.test.mjs:762-776`: the transcript record builders (`human`, `assistant`, `result`, `notice`, `transcript`); `:797-806`: a launch-and-clear test; `:815-825`: an earlier-turn launch test; `:505-510` and `:546-557`: `turn()`, `decide()` and the `live-agent` decision test (Task 2).
- `docs/site/advanced/sdd-internals.md:13` (the workspace paragraph) and `:106` (the stop guard paragraph); `docs/site/skills/subagent-driven-development.md:46` (Turn ends) (Tasks 1 and 2).
- `CHANGELOG.md:5-8`: a release entry's shape; commit `ccf0996f` (`chore: release 6.25.0`): the files a release commit touches (Task 3).

---

### Task 1: sdd-dir refuses when a 6.22.0 ledger exists for the plan

**Risk tier:** high — touches `sdd-dir`, the writer of the durable SDD ledger; the change adds a refusal before any write

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-dir` (between `refuse_ws_links || exit 2` at `:88` and the workspace creation at `:92`)
- Modify: `docs/site/advanced/sdd-internals.md:13`
- Test: `tests/claude-code/test-sdd-dir-path.sh` (new cases before the final status block)

**Interfaces:**
- Produces: `sdd-dir <plan>` exits 2 with empty stdout and one stderr line containing the old ledger's absolute path and the words `finish the plan on the release that started it` and `move that workspace directory aside`.

**Mirror:** the refusal cases at `tests/claude-code/test-sdd-dir-path.sh:520-534`; the stderr style of `sdd-dir:66-68`.

- [ ] **Step 1: Write the failing cases**

New block `# 12. A plan with a 6.22.0 ledger in the old state checkout is refused when sdd-dir would open a new ledger.` in a fresh repository `repo-old` holding a committed `plan.md`. Compute `old_ws="$XDG_CACHE_HOME/hyperpowers/state/$(state_key "$repo_old")/plans/$(cd "$repo_old" && . "$LIB" && hp_plan_ws_name plan.md)"` and `new_ws` the same under `sdd/`. Cases, each removing what the previous one created:

1. `mkdir -p "$old_ws"`, a `progress.md` holding `# SDD ledger — plan: plan.md`: `sdd-dir plan.md` exits 2, stdout empty, stderr contains `$old_ws/progress.md`, `finish the plan on the release that started it` and `move that workspace directory aside`; `$new_ws` does not exist.
2. Same old ledger, and `$new_ws/progress.md` already written with the identity line: exit 0, stdout `$new_ws`.
3. Same old ledger, no new workspace, `HYPERPOWERS_SDD_DIR_NO_LEDGER=1`: exit 0.
4. `$old_ws` exists with no `progress.md`: exit 0, and `$new_ws/progress.md` is created.
5. `$old_ws/progress.md` a symlink to an existing file, then a dangling symlink: exit 2 both times, `$new_ws` absent both times.

- [ ] **Step 2: Run the suite to see the new cases fail**

Run: `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: `STATUS: FAILED`, with cases 1 and 5 failing.

- [ ] **Step 3: Add the check to `sdd-dir`**

After `refuse_ws_links || exit 2`: when `HYPERPOWERS_SDD_DIR_NO_LEDGER` is empty and `$dir/progress.md` neither exists nor is a link, set `old="$(hp_cache_root)/state/$key/plans/$ws/progress.md"`; if `[ -e "$old" ] || [ -L "$old" ]`, print `sdd-dir: a ledger from 6.22.0 or earlier exists for this plan at $old; finish the plan on the release that started it, or, if the plan is abandoned, move that workspace directory aside and run sdd-dir again` to stderr and exit 2. A two-line comment above it gives the reason: 6.23.0 stopped reading the state checkout, so a fresh ledger here would dispatch the plan's finished tasks again.

- [ ] **Step 4: Run the suite to see it pass**

Run: `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 5: Update the site page**

In `docs/site/advanced/sdd-internals.md`, append to the workspace paragraph at `:13`: `sdd-dir` refuses to open a new ledger for a plan whose 6.22.0 ledger is still in the old state checkout (`state/<key>/plans/<ws>/`), and names it: finish that plan on the release that started it, or move its workspace aside. Leave `source-digest:` alone.

- [ ] **Step 6: Run the quick check and the docs check**

Run: `bash tests/run-quick.sh`, then `bash tests/docs/docs-check.sh`
Expected: run-quick exits 0; docs-check exits 0 (a stale-digest warning is expected).

- [ ] **Step 7: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-dir tests/claude-code/test-sdd-dir-path.sh docs/site/advanced/sdd-internals.md
git commit -m "sdd-dir: refuse a new ledger while a 6.22.0 ledger exists for the plan"
```

### Task 2: The stop guard counts a running Monitor

**Risk tier:** high — changes the Stop hook's block/allow decision, output the harness trusts on every SDD turn end

**Depends on:** none

**Files:**
- Modify: `hooks/lib/stop-guard.mjs` (`launchKind`, `earlierRecord`, `readTurn`, `decideStop`, `main`)
- Modify: `docs/site/advanced/sdd-internals.md:106`
- Test: `hooks/lib/stop-guard.test.mjs`

**Interfaces:**
- Produces: `readTurn(transcriptPath, { capBytes, chunkBytes, now })` returns `liveMonitors: string[]` (tool-use ids) beside `liveAgents` and `liveShells`; `now` is epoch milliseconds, default `Date.now()`. `decideStop` returns `{ decision: 'allow', reason: 'live-monitor', state }` when `turn.liveMonitors` is non-empty, checked right after the `live-agent` allow.

**Mirror:** `hooks/lib/stop-guard.test.mjs:797-806` and `:815-825` for readTurn tests; `:546-557` for the decision test.

- [ ] **Step 1: Write the failing tests**

Add builders beside the others at `:762-776`: `monitorResult(t, id, taskId, { timeoutMs = 1800000, persistent = false } = {})`, a `result` record whose text is `Monitor started (task ${taskId}, expires in 30m unless the source ends first; you get one notice at expiry — re-arm if you still need the watch). You will be notified on each event.` and which carries `toolUseResult: { taskId, timeoutMs, persistent }`; `monitorEvent(t, taskId)`, a user record `<task-notification>\n<task-id>${taskId}</task-id>\n<summary>Monitor event: "x"</summary>\n<event>line</event>\n</task-notification>`; `monitorEnd(t, id, taskId)`, the same with `<tool-use-id>${id}</tool-use-id>`, `<status>completed</status>` and `<summary>Monitor "x" stream ended</summary>`; `taskStopResult(t, id, taskId)`, a `result` whose text is `{"message":"Successfully stopped task: ${taskId} (cmd)","task_id":"${taskId}","task_type":"local_bash"}`. Monitor tool uses go through `assistant(t, '', [[id, 'Monitor', { command: 'tail -f x', description: 'x', timeout_ms: 1800000 }]])`.

Tests, each with `now` set to `T0 + 60 * 1000` unless stated:

1. `a Monitor launched in the turn with no notice is live`: `liveMonitors` is `['m1']`.
2. `a Monitor event notice does not clear it`: still `['m1']`.
3. `a Monitor end notice naming its tool-use id clears it`: `[]`.
4. `a TaskStop naming its task id clears it; a TaskStop of another task does not; a TaskStop before the launch does not`: `[]`, then `['m1']`, then, with the matching TaskStop placed before the Monitor launch, `['m1']`.
5. `a non-persistent Monitor past its timeout is not live`: launch at `t=1`, `timeoutMs: 1000`, `now` `T0 + 10 * 1000`: `[]`.
6. `a persistent Monitor with an old launch is live`: `persistent: true`, `timeoutMs: 1000`, `now` `T0 + 3600 * 1000`: `['m1']`.
7. `a Monitor whose metadata is missing stays live past any timeout`: a result without `toolUseResult`, `now` a day later: `['m1']`.
7a. `a Monitor whose timeout or timestamp is malformed stays live`: with `now` a day later, once with `timeoutMs: '1000'` (a string), and once with the result record's `timestamp` set to `'not-a-date'`: `['m1']` each time.
8. `a Monitor launched before the human prompt is live in the next turn`: launch, `human(50, 'status?')`, `assistant(51, 'Still watching.')`: `['m1']`.
9. `a foreground Bash that prints the Monitor marker is not a launch`: a `Bash` use whose result text starts `Monitor started (task b1,`: `liveMonitors` `[]`, `liveShells` `[]`.
10. In the decision tests: `a live Monitor allows as live-monitor`: `decide(e, ws, turn({ liveMonitors: ['m1'] })).reason` is `live-monitor`, and with `liveShells: ['b1']` beside it still `live-monitor`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `node --test hooks/lib/stop-guard.test.mjs`
Expected: FAIL on all eleven: `readTurn` returns no `liveMonitors` yet, so every assertion on it fails, and `decideStop` has no `live-monitor` reason.

- [ ] **Step 3: Implement**

In `stop-guard.mjs`: a constant `LAUNCH_MONITOR = 'Monitor started (task '`; `launchKind` returns `'monitor'` for `name === 'Monitor'` with a result starting with it. `readTurn` keeps, for each monitor launch, its tool-use id, the task id (`toolUseResult.taskId`, else the text up to the first `,` after the marker), the result record's timestamp, and `timeoutMs` and `persistent` from the record's `toolUseResult`; monitors are recorded whether the result is in the turn or earlier, as agents are. A `TaskStop` result (tool name from the `uses` map) yields a stopped task id from `JSON.parse(text).task_id`, else `/Successfully stopped task: (\S+)/`. Records are walked in order, so a TaskStop clears only monitors launched before it (a later launch that reuses the task id stays live). A monitor is live unless its tool-use id is in `completed`, a TaskStop after its launch named its task id, or `persistent === false && typeof timeoutMs === 'number' && Number.isFinite(timeoutMs) && timeoutMs > 0 && !Number.isNaN(Date.parse(ts)) && Date.parse(ts) + timeoutMs < now`. `earlierRecord` also keeps lines that contain `"Monitor"` or `"TaskStop"` tool uses, `Monitor started (task ` or `Successfully stopped task`. `decideStop` adds the `live-monitor` allow after `live-agent`; `main` appends `turn.liveMonitors` to the decision line's `live` list. Update the comment above `readTurn` to say monitors are read like agents and why (a Monitor's notice wakes the session).

- [ ] **Step 4: Run the tests to see them pass**

Run: `node --test hooks/lib/stop-guard.test.mjs`, then `bash tests/hooks/test-sdd-stop-guard.sh`
Expected: both pass; the wrapper suite prints its four `# bench` lines and `STATUS: PASSED` (or its own pass line).

- [ ] **Step 5: Update the site pages**

In `docs/site/advanced/sdd-internals.md:106`, extend the allow cases: a turn end is also allowed while a Monitor started in this session is still watching (not ended, not stopped with TaskStop, not past its timeout), because its notices wake the session. Re-read `docs/site/skills/subagent-driven-development.md:46` and change it only if a sentence there is now wrong. Leave `source-digest:` alone.

- [ ] **Step 6: Run the quick check and the docs check**

Run: `bash tests/run-quick.sh`, then `bash tests/docs/docs-check.sh`
Expected: run-quick exits 0; docs-check exits 0 (a stale-digest warning is expected).

- [ ] **Step 7: Commit**

```bash
git add hooks/lib/stop-guard.mjs hooks/lib/stop-guard.test.mjs docs/site/advanced/sdd-internals.md
git commit -m "stop guard: a running Monitor allows the stop"
```

### Task 3: Release 6.25.1

**Risk tier:** low — mechanical: version bump by vrzn, changelog entry, digest refresh, BACKLOG entries removed

**Depends on:** Task 1, Task 2

**Files:**
- Modify: the files `vrzn bump patch -y` changes (the six manifests listed in `vrzn.toml`, `package.json` among them)
- Modify: `CHANGELOG.md` (new `## 6.25.1 (<date>)` entry above `## 6.25.0`)
- Modify: `docs/site/**` `source-digest:` lines (by `docs-check.sh --refresh`)
- Modify: `BACKLOG.md` (remove four entries)

**Interfaces:**
- Consumes: Tasks 1 and 2 committed; the evals plan merged into evals `main`.

**Mirror:** commit `ccf0996f` and `CHANGELOG.md:5-8`.

- [ ] **Step 1: Remove the four BACKLOG entries**

Delete the sections `# 2026-12-02: Fixture post check identifies the commit by subject only`, `# 2026-12-08: sdd-dir guard against a 6.22.0-layout ledger`, `# 2026-12-10: The stop guard does not count a running Monitor` and `# 2026-12-11: The evals todo check reads sdd-state text anywhere in a command`, each through the line before the next `# ` heading. Check: `grep -c '^# ' BACKLOG.md` prints 14.

- [ ] **Step 2: Bump the version**

Run: `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y`, then `git diff --stat`
Expected: the six manifests move from 6.25.0 to 6.25.1.

- [ ] **Step 3: Write the CHANGELOG entry**

`## 6.25.1 (<today's date>)` with two bullets in the style of `CHANGELOG.md:7`: sdd-dir refuses to open a new ledger while a 6.22.0 ledger exists for the plan in the old state checkout, naming it (a resumed 6.22.0 plan used to start fresh and dispatch finished tasks again); the stop guard allows a stop while a Monitor is still watching, cleared by its end notice, a TaskStop or its timeout. A third line names the hyperpowers-evals changes in one sentence: the todo-sequence check counts `sdd-state` only as a top-level command (the 2026-12-10 re-score unchanged) and the communication fixture's post check pins its commit.

- [ ] **Step 4: Refresh the site digests and run the release check**

Run: `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release`
Expected: the refresh rewrites `source-digest:` lines; the release check exits 0.

- [ ] **Step 5: Commit**

```bash
git add -A BACKLOG.md CHANGELOG.md docs/site package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin
git commit -m "chore: release 6.25.1"
```

Expected: `git status --short` is empty afterwards. Tagging `v6.25.1` and checking the tag out in `.worktrees/plugin-install` happen after the merge into `main`, in the finishing step.
