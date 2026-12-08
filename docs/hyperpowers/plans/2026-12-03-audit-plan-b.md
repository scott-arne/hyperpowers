# Audit Remediation Plan B Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md (Part 4 and Part 5 with their BACKLOG inputs and round-two additions, decisions 1, 2, 4, 5, 8, 9, 10 and 11; `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, Half B, governs the additions)

**Goal:** Cut SDD state down to one host and one controller session per plan, as plain files in the cache, with tasks committing on the feature branch; match review effort to risk (a wider low tier, two-round document reviews, a one-round `gate-run`, default settlement rules); measure the two Part 5 changes live; release 6.23.0.

**Architecture:** Stage 1 adds the new state commands, then removes the old ones and the state-branch backend, then moves every reader (hooks, telemetry, tracked jobs, skill text, site pages) to the one remaining root. Stage 2 changes the review rules in writing-plans, SDD, the Codex gate documents, finishing's settlement, and adds `gate-run`. Stage 3 measures the per-task check time against its 10-minute target, runs Part 5's campaign at the release candidate with the scenarios the evals plan built, and closes out. This plan runs on the installed 6.22.0 SDD, whose state machinery it rewrites; the cut takes effect only when 6.23.0 is installed after the finish (spec decision 10). The release and the plugin move run after the finish, on `main`, and are not dispatched tasks, as in Plans A and round two.

**Tech Stack:** bash, Node (hooks, inline scripts), git, Python 3 (tally), quorum live runs.

**Depends on:** `docs/hyperpowers/plans/2026-12-03-audit-plan-b-evals.md` having finished (its six tasks merged into evals `main`). Setup confirms it before the first task; Task 12's Step 1 checks it again.

## Global Constraints

- Code repository: this repository (hyperpowers), branch `main`. Evidence-only commits land on evals `main` in `/Users/johnss51/Development/agents/hyperpowers/evals`. Nothing is pushed, in either repository.
- Supported setup, verbatim wherever a file states it: `Supported setup: one host, one controller session per plan, and the human partner's own repositories.`
- The state contract (identical in the evals plan, whose seeding helper relies on it):
  - Workspace: `$XDG_CACHE_HOME/hyperpowers/sdd/<key>/plans/<ws>/` (`hp_plain_root`), the only root. The repository lock moves to `$XDG_CACHE_HOME/hyperpowers/sdd/<key>.lock`. The `hyperpowers/state` branch is never written; nothing reads `state/<key>`.
  - `sdd-dir PLAN` creates the workspace when absent, writes `# SDD ledger — plan: <repo-relative plan path>` as the first line when `progress.md` is absent, and prints the workspace path.
  - `sdd-state start PLAN N [--session SID] [--code-repo DIR]`: checks the task's `**Depends on:**` predecessors are done, appends `Task N: start base=<40-hex HEAD> tier=<low|standard|high|none> brief=<workspace>/task-N-brief.md`, and prints `status=started task=N base=<40-hex>`. On the plan's first `start` it first appends the `plan:` line in today's form (`plan: integration <current branch> code-root <toplevel> plan-ref <ref> plan-root <dir> spec <path>`), so `code_repo_arg` and `deps` keep reading it. A task already started and not done: appends nothing, prints `status=started task=N base=<recorded> resumed=1`. A done task: appends nothing, prints `status=already-done task=N`. Blocked: appends nothing, prints `status=blocked waiting=<list>`, exit 7.
  - `sdd-state done PLAN N [--commits <base7>..<head7>]`: appends `Task N: complete (commits <base7>..<head7>)`, default range the recorded base's 7 characters to `HEAD`'s, and prints `status=done task=N`. Not started: `status=not-started task=N`, exit 4. Already done: `status=done task=N already=1`, nothing appended. The completion line keeps today's shape, so `hp_complete_ere` and the stop guard's `completePattern` are unchanged.
  - `sdd-state status PLAN`: first line `status=ok done=<list|none> started=<list|none> next=<list|none> final=<open|ready>`; then one line per started task, `task N: base=<40-hex> tier=<tier> newest=<start|report|review|fix-round|codex-gate>`, `newest` naming the kind of that task's newest ledger line among `Task N: start`, `Task N: report`, `Task N: review`, `Task N: fix round`, `Task N: codex gate round`.
  - `sdd-state next PLAN`: `status=next tasks=<list>`, started tasks first, then the claimable frontier in plan order; `status=complete` when every task is done. `--session` is accepted and ignored.
  - Kept unchanged apart from removed dependencies: `deps`, `handback`, `finish` (plain path only; refuses `status=open-tasks tasks=<list>` while a started task has no completion line, and `live-jobs` as today), `prune --receipts`.
  - Removed: `sync`, `verify`, `snapshot`, `handoff`, `import`, `register`, `claim`, `lease`, `amend`, `merge-back`, `wait`, `board`, `complete`, the branch backend in `sdd-common.sh` and `sdd-dir`, `hp_contained` on fetched trees, tip refusal, URL pinning, graft handling, the two-phase reclaim, and the recovery sidecars for an interrupted sync or removal.
  - Session line, written by the controller: `session <sid>: mode <current-branch|new-branch|worktree> on <branch> at <toplevel> started <UTC>`.
- Sizes: `skills/subagent-driven-development/scripts/sdd-state` under 1,000 lines; `cat tests/sdd/state/*.sh | wc -l` under 800; `skills/subagent-driven-development/SKILL.md` under 19,000 bytes.
- Time target (round-two decision 8): `bash tests/run-quick.sh <c>^..<c>`, `<c>` this plan's last commit changing `sdd-state`, finishes in under 10 minutes of wall time as the median of three runs from a clean tree with no other suite or campaign running. `run-quick.sh` prints `run-quick: slow suite <path> (<seconds>s)` on stderr for any suite over 300 seconds.
- Document reviews (spec, plan) pass `--ceiling 2` to `gate-round`.
- The settlement rules, in precedence order, the first matching rule deciding an item, unless the human partner's instructions say otherwise (Half B rules 1 to 6; spec decision 11 rules 7 to 10):
  1. A critical finding unrelated to the current work is asked, with a recommendation.
  2. An item a later task of the running plan resolves is dismissed, naming that task.
  3. A critical finding related to the current work is fixed.
  4. A trivial fix (a change that alters no behaviour: a typo, a name, a comment, a docstring, a log message) is made at once and gets no extra review round.
  5. An item whose recommendation is "fix" is fixed; the human partner is not asked to choose fix, defer or dismiss.
  6. An item that matches the Minor rules goes to the Minors bucket without being asked.
  7. Unused code or text a review catches is removed.
  8. An item already resolved is dismissed.
  9. A cosmetic item that is correct and affects the user is fixed; any other cosmetic item is dismissed.
  10. A finding about hardening a check, catching an error, handling malformed input or general good practice is fixed when you agree with it, and asked otherwise.
  An item no rule decides is asked; every question carries a recommendation, the impact of the choice and the cost of not fixing. The Minor rules: speculative hardening with no failure reachable in the supported setup; a test gap for a path the plan did not name as a deliverable; in round two or later of a code review, a new finding in a mechanism an earlier round already fixed, unless it is reachable in the supported setup.
- Campaign: arms at `/Users/johnss51/.cache/hyperpowers/audit-eval/arms/<arm>` (`control` is `v6.22.0`, `b4f39f1e`, created by the evals plan; `treatment` is the release candidate); coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, the installed Claude Code pinned in the manifest's `cc` row; tooling and evidence in `evals/evidence/2026-11-30-workflow-audit-remediation/`; evidence note `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`.
- No dollar figures and no organization details in any committed file. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`.
- Shell test fixtures use `printf`, not heredocs, in new code.
- Each code task runs its own suites, then `bash tests/run-quick.sh <BASE>..HEAD` over its range, and every suite that check selects passes at the task's last commit. No task leaves a known failure for a later task to repair: when a change breaks a suite another task owns, this task makes the smallest edit that keeps it green and the owning task does the full rewrite. A suite that `docs/testing.md` marks as needing an unsandboxed shell (the brainstorm server, the show-forge suite) is rerun unsandboxed before its failure counts.
- A change to a file a `docs/site/` page lists in its `sources:` front matter re-reads that page and fixes stale text; `source-digest:` lines are left for the release step.
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`, `tests/quick-map.tsv`, `docs/testing.md`, `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`

## Grounding

- `skills/subagent-driven-development/scripts/sdd-state`: dispatch table 4988-5008; `cmd_handback` 1253-1283 (option parsing, the session-token check, lock, append, `status=` line: the command shape to imitate); `cmd_next` 1051-1082 and `next_classify` 1086-1185; `cmd_complete` 1202-1248 (completion line written at 1233); `cmd_finish` 2038-2157 (plain path 2113-2126); `prune_receipts` 3619-3654; `code_repo_arg`/`code_repo_check` 157-184; `plan_line_of` 192-199; `resolve_plan` 116-125 (Tasks 1, 2).
- `skills/subagent-driven-development/scripts/sdd-common.sh`: `hp_key` 102-107, `hp_plain_root` 125, `hp_checkout_path` 124 (today's lock parent), `hp_ledger_append` 193-215, `hp_ledger_records` 229-255, `hp_complete_ere` 262-267, `hp_lock` 596, `hp_lock_at` 603-650, `hp_unlock` 675-681, `hp_plan_ws_name` 330-334; branch-only functions 111-160, 685-690, 740-955, `hp_ensure_checkout` 961-1058, `hp_materialize_plain` 1075-1151 (Task 2).
- `tests/sdd/state/lib.sh:1-98` (suite setup, `pass`/`fail`, `make_repo`, `run_state`, `state_suite_status`) and `tests/sdd/state/test-next.sh:1-60` (a suite: plan written, workspace from `sdd-dir`, exact `status=` lines compared) (Tasks 1, 2).
- `skills/subagent-driven-development/scripts/tracked-job:81-90` (path guard), `:110-146` (`ledger_line_once`, `conclude`), `:178` (`sdd-dir` call) (Task 3).
- `hooks/lib/stop-guard.mjs:13-22` (`completePattern`), `:75-81` (`LIFECYCLE_COPY`), `:115-181` (`discover`, the `['state','sdd']` loop), `:252-282` (waiting record), `:498-539` (`decideStop`); `hooks/session-start:219-237` (ledger roots); `skills/requesting-code-review/scripts/gate-telemetry:51-62`, `:175-183` (state scans) (Task 3).
- `skills/subagent-driven-development/SKILL.md:55-121` (process list, step table, waiting board), `setup.md:5-193`, `task-loop.md:30-131`, `review-and-complete.md:120-168`, `final-and-finish.md:5-19`, `:72-93`, `:109-149`, `checkpoint.md:9-18`, `example-workflow.md:1-97` (Task 4).
- `skills/using-git-worktrees/SKILL.md:112-153`, `:221-222`; `skills/finishing-a-development-branch/SKILL.md:225-230`, `:309-469` (lease and board lines) (Task 5).
- `tests/run-quick.sh:229-259` (parallel run writing `"$rc $secs"`, results loop); `tests/run-quick/test-run-quick-run.sh` (Task 6).
- `skills/writing-plans/SKILL.md:126-145` (rubric), `:265-270` (plan-gate paragraph); `skills/subagent-driven-development/risk-tiers.md:1-36`; `tests/sdd/test-sdd-contract.sh:144-188` (tier needles) (Task 7).
- `skills/requesting-code-review/gate-fix-loop.md:87`, `:104-120`; `skills/requesting-code-review/scripts/review-dossier:13-37`, `:91-107`; `tests/codex-review-gate/test-review-dossier.sh`; `tests/codex-review-gate/gate-post-split-edits.tsv:26` (Task 8).
- `skills/requesting-code-review/scripts/gate-wait` (header 1-20: `<id> <status>` lines, `all-terminal`), `verdict-normalize` (takes a FILE), `gate-lenses.md:28-42`, `gate-findings.md:24-32`, `recipe-document.md:6`, `:21`, `recipe-code.md:71`; `tests/codex-review-gate/test-gate-wait.sh` (a stub companion) (Task 9).
- `skills/finishing-a-development-branch/settle-open-items.md:1-75`; `skills/subagent-driven-development/fix-loop.md:16-27`; `tests/sdd/test-sdd-contract.sh:728-766` (`SETTLE` needles, `assert_contains FILE "needle" "message"`) (Task 10).
- `skills/finishing-a-development-branch/SKILL.md:81-88`; `task-loop.md:22-25`, `:164`; `final-and-finish.md:77-82`; the four prompt templates' wait lines (`implementer-prompt.md:74`, `task-reviewer-prompt.md:65`, `re-review-prompt.md:62`, `fix-subagent-prompt.md:49`); `docs/site/advanced/sdd-internals.md:48`, `:146`; `docs/site/skills/subagent-driven-development.md:44`, `:48` (Task 11).
- `git show 19a85e2b^:docs/hyperpowers/plans/2026-12-02-backlog-round-two.md`, Tasks 4 and 5 and "After the Finish": the campaign and release procedure this plan follows (Task 12, after the finish).
- `docs/hyperpowers/decisions/2026-11-30-decision-records-are-written-at-decision-time.md`: the record form (Task 13).

---

## Stage 1: SDD state for one host and one controller (Part 4)

### Task 1: `start`, `done` and `status`

**Risk tier:** high — durable-record writer under the repository lock

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (new `cmd_start`, `cmd_done`, `cmd_status`; usage text lists `start`, `done`, `status` with two leading spaces, as the evals helper detects `  done `). `next` is left as it is here: it already reads completion lines, which `done` writes, and its claim-free rewrite is Task 2's, together with the suites that exercise claims.
- Modify: `skills/subagent-driven-development/scripts/sdd-dir` (writes the ledger identity line when `progress.md` is absent)
- Create: `tests/sdd/state/test-start-done.sh`

**Interfaces:**
- Produces: the commands and lines in Global Constraints' state contract. Exit codes: 0 success, 2 usage or error, 4 not started, 7 blocked; an unknown task number and a busy lock answer as `cmd_complete` and `take_lock_or_busy` answer today.

**Mirror:** `cmd_handback` (`sdd-state:1253-1283`) for parsing, the session-token check and the locked append; `tests/sdd/state/test-next.sh:1-60` for the suite shape.

- [ ] **Step 1: Write the failing suite**

`tests/sdd/state/test-start-done.sh` (sources `lib.sh`; repositories from `make_repo`, never `make_pair`; a three-task plan with Task 2 depending on Task 1, Task 1 `**Risk tier:** standard`, Task 3 with no tier line). One `pass`/`fail` per check, comparing exact output:
1. `sdd-dir` on a new plan prints a workspace whose `progress.md` first line is `# SDD ledger — plan: docs/plan.md`.
2. `start docs/plan.md 1` prints `status=started task=1 base=<git rev-parse HEAD>`; the ledger has exactly one `plan: integration ` line and one `Task 1: start base=<that sha> tier=standard brief=<ws>/task-1-brief.md`.
3. A second `start ... 1` prints `status=started task=1 base=<same> resumed=1` and appends nothing (`wc -l` unchanged).
4. `start ... 2` exits 7 with `status=blocked waiting=1` and appends nothing.
5. `start ... 3` records `tier=none`.
6. `done ... 1 --commits aaaaaaa..bbbbbbb` prints `status=done task=1` and appends `Task 1: complete (commits aaaaaaa..bbbbbbb)`; a second `done ... 1` prints `status=done task=1 already=1` and appends nothing.
7. `done ... 2` (not started) exits 4 with `status=not-started task=2`.
8. After a commit, `done ... 3` without `--commits` appends `Task 3: complete (commits <base7>..<HEAD7>)`.
9. `start ... 1` after its completion prints `status=already-done task=1`.
10. `status docs/plan.md` with Task 1 done and Task 2 started and a `Task 2: review blocking r1 x` line appended prints `status=ok done=1 started=2 next=2 final=open` then `task 2: base=<sha> tier=<tier> newest=review`; with every task done it prints `... final=ready`.
11. On a fresh fixture whose Task 1 has never been started, two `start ... 1` run at once (`&` then `wait`, inside the test only): one prints `status=started task=1 base=<sha>` and the other `status=started task=1 base=<sha> resumed=1`; the ledger holds exactly one `Task 1: start` line and one `plan:` line.
12. `start ... 1 --session 'a b'` exits 2.
13. Split repositories (the spec keeps a plan and its code in different repositories): a plan repository `P` holding `docs/plan.md` and a code repository `C`. Run from `C`, `start <P>/docs/plan.md 1` records `code-root <C>` in the `plan:` line and the base from `C`'s `HEAD`; `done`, `status` and `next` run from `C` succeed; `start <P>/docs/plan.md 2 --code-repo <a third repository>` is refused with today's `status=wrong-repo` and leaves the ledger byte-identical (`cmp` against a copy taken before the call).

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/sdd/state/test-start-done.sh`
Expected: FAIL (unknown subcommand `start`).

- [ ] **Step 3: Implement**

`start` and `done` take the lock for their read-then-append, as Part 4 requires; `status` reads under the lock as `cmd_next` does today. Leave every old command in place; Task 2 removes them.

- [ ] **Step 4: Run the suites and the quick check**

Run: `bash tests/sdd/state/test-start-done.sh`, `bash tests/sdd/test-sdd-state.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`
Expected: every suite passes, including every existing state suite (nothing old changed behaviour).

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-dir tests/sdd/state/test-start-done.sh
git commit -m "sdd-state: start, done and status"
```

---

### Task 2: Remove the state branch and the commands it served

**Risk tier:** high — concurrency and locking, durable records, removal of recovery code

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (the cut, and `next_classify` reading start and completion lines with no claims), `sdd-common.sh`, `sdd-dir`, `tracked-job` (its lock goes through `hp_lock` at the new path, and its path guard accepts `sdd/*/plans/*/jobs/*` only, since `hp_checkout_path` goes)
- Delete: `tests/sdd/state/test-{amend,apply-recovery,board,claim-branches,creation,hostile-tree,import,merge-back,snapshot-claim,sync,sync-backstop,verify-handoff}.sh`
- Modify (rewrite around kept commands): `tests/sdd/state/lib.sh`, `test-next.sh`, `test-deps-register.sh` (rename to `test-deps.sh`), `test-final.sh` and `test-finish-prune.sh` (merge into `test-finish-prune.sh`), `test-complete-handback.sh` (rename to `test-handback.sh`); keep `test-start-done.sh` passing
- Modify: `tests/sdd/test-sdd-common.sh`, `tests/claude-code/test-sdd-dir-path.sh`, `tests/sdd/test-plan-stages.sh`, `tests/sdd/test-sdd-state-finish-receipt.sh`, `tests/sdd/test-tracked-job.sh`, the script-calling parts of `tests/sdd/test-sdd-contract.sh` (its calls of removed commands, about lines 213-283 and 450-595; the skill-text rewrite is Task 4's, but any check there that fails because a script changed is fixed here with the smallest edit), and `tests/quick-map.tsv` (rules naming a deleted or renamed suite name the kept one, so `tests/run-quick/test-quick-map.sh` passes and `run-quick` does not fall back to the full set)

**Interfaces:**
- Consumes: Task 1's commands.
- Produces: the state contract with nothing else. `resolve_plan` resolves to `hp_plain_root`; `hp_lock` locks `$(hp_cache_root)/sdd/<key>.lock`; `sdd-dir` creates and prints the plain workspace only (no `hp_ensure_checkout`, no import, no reclaim). Every `sdd-common.sh` function a file outside these three scripts calls stays: before deleting a function, `grep -rn '<name>' hooks skills scripts tests --include='*' | grep -v 'subagent-driven-development/scripts/'` and keep it if anything outside calls it (today: `hp_key`, `hp_legacy_key`, `hp_cache_root`, `hp_ledger_records` from `hooks/session-start`; the functions `codex-review-dir`, `gate-telemetry` and `ungated-ledger` source).

- [ ] **Step 1: Rewrite the kept suites against the plain layout**

`lib.sh` loses `make_pair`, `ensure`, `materialize`, `fp`, `registrations`, `ws_path` and `mkreg`'s `register` call (a registered fixture becomes one `start`); `STATE_ROOT` goes. `test-next.sh` covers the new `next`: the frontier in plan order; a started task listed first; a completed predecessor opening its dependent; `status=complete` when all are done; a `claims/` directory left in the workspace changes nothing; the split-repository refusal of a foreign `--code-repo` as today. `test-deps.sh` keeps the `deps` checks, including `deps` on a ledger with no `plan:` line (Setup runs `deps` before the first `start`; it reads the plan committed at `HEAD`). `test-finish-prune.sh` covers: `finish` refusing `status=open-tasks tasks=2` while Task 2 is started and not done; refusing `live-jobs` as today; finishing a plan whose tasks are all done, printing `status=finished backend=plain receipt=<path>`, the workspace gone, the receipt holding `progress.md`; `prune --receipts` as today; `prune` without `--receipts` exiting 2. `test-handback.sh` keeps the `handback` checks. `test-sdd-state-finish-receipt.sh` writes no `claims/final/owner`.

- [ ] **Step 2: Run them to see what fails**

Run: `bash tests/sdd/test-sdd-state.sh`
Expected: the rewritten suites fail where they assert the plain-only layout (`finish` still demands a final claim; the lock still sits under `state/`).

- [ ] **Step 3: Cut the scripts**

Remove the commands, functions and machinery Global Constraints lists. `finish` keeps the plain path (`remove_verified` into a tomb, `refresh_receipt`, `discard_tomb`, `commit_receipt`) and the `live-jobs` refusal, and gains the `open-tasks` refusal. `handback` drops `recover_apply`. The usage text lists exactly `deps`, `next`, `start`, `done`, `status`, `handback`, `finish`, `prune --receipts`.

- [ ] **Step 4: Update the outside suites**

`test-sdd-common.sh` keeps key, lock, ledger and plan-naming cases and asserts the lock path `$XDG_CACHE_HOME/hyperpowers/sdd/<key>.lock`; `test-sdd-dir-path.sh` drops the sync, snapshot, push and `.backend` cases and asserts that `sdd-dir` prints a path under `sdd/<key>/plans/`; `test-plan-stages.sh` uses `start` and `done` where it used `register`, `claim`, `complete` and `amend`.

- [ ] **Step 5: Check sizes and run the suites**

Run: `wc -l < skills/subagent-driven-development/scripts/sdd-state` (expected under 1000), `cat tests/sdd/state/*.sh | wc -l` (under 800), `bash tests/sdd/test-sdd-state.sh`, `bash tests/sdd/test-sdd-common.sh`, `bash tests/claude-code/test-sdd-dir-path.sh`, `bash tests/sdd/test-plan-stages.sh`, `bash tests/sdd/test-sdd-state-finish-receipt.sh`, `bash tests/sdd/test-tracked-job.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/run-quick/test-quick-map.sh`, then `bash tests/run-quick.sh <BASE>..HEAD`.
Expected: sizes under target; every suite passes, and `run-quick` runs its selection without falling back to the full set.

- [ ] **Step 6: Commit**

```bash
git add -A skills/subagent-driven-development/scripts tests/sdd tests/claude-code/test-sdd-dir-path.sh tests/quick-map.tsv
git commit -m "sdd-state: one host, one controller: remove the state branch, claims, leases and merge-back"
```

---

### Task 3: Readers move to the one root

**Risk tier:** high — the stop and dispatch guards refuse turn ends and dispatches

**Depends on:** Task 2

**Files:**
- Modify: `hooks/lib/stop-guard.mjs` (`discover` scans `sdd` only; the waiting record goes: `waitingThisTurn`, `readRecord`, `SINCE`, `decideStop`'s `waitingText` parameter and the `waiting-record` allow; `LIFECYCLE_COPY` keeps only the finish copies; the import-symlink comment goes), `hooks/lib/dispatch-guard.mjs` (comment at 47-55), `hooks/session-start` (drops `$cache/state/$key/plans`; keeps the `sdd` key and legacy key roots), `skills/requesting-code-review/scripts/gate-telemetry` (drops the `state/*` scans)
- Test: `hooks/lib/stop-guard.test.mjs`, `tests/hooks/test-sdd-stop-guard.sh`, `tests/hooks/test-sdd-dispatch-guard.sh`, `tests/hooks/test-session-start.sh`, `tests/codex-review-gate/test-gate-telemetry.sh`

**Interfaces:**
- Consumes: the lock path and workspace root from Task 2.
- Produces: `discover()` result kinds unchanged (`ledger`, `receipt`, `ambiguous`, `none`); `decideStop` without a waiting-record branch.

- [ ] **Step 1: Update the tests first**

Seeds move from `state/<key>/plans` to `sdd/<key>/plans`; the waiting-record cases are deleted (`test-sdd-stop-guard.sh:93-131`, `:172`, the matching unit tests); new cases: a ledger left under `state/<key>/plans` is not discovered; `session-start` prints no compaction notice for a ledger only under `state/`; `gate-telemetry --all` ignores a `state/` tree.

- [ ] **Step 2: Run them to see them fail**

Run: `node --test hooks/lib/stop-guard.test.mjs`, `bash tests/hooks/test-sdd-stop-guard.sh`, `bash tests/hooks/test-session-start.sh`, `bash tests/codex-review-gate/test-gate-telemetry.sh`
Expected: the new `state/` cases fail.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run every listed suite, then the quick check**

Expected: all pass; `bash tests/hooks/test-no-heredocs-in-hooks.sh` passes; `bash tests/run-quick.sh <BASE>..HEAD` passes.

- [ ] **Step 5: Commit**

```bash
git add hooks skills/requesting-code-review/scripts/gate-telemetry tests/hooks tests/codex-review-gate/test-gate-telemetry.sh
git commit -m "hooks, telemetry, tracked jobs: read SDD state from the one cache root"
```

---

### Task 4: SDD skill text for one host and one controller

**Risk tier:** standard — behaviour-shaping skill surgery

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/{SKILL.md,setup.md,task-loop.md,review-and-complete.md,final-and-finish.md,checkpoint.md,example-workflow.md}`
- Test: `tests/sdd/test-sdd-contract.sh` (skill-text needles), `tests/sdd/test-sdd-layout.sh`, `tests/sdd/test-compaction-reread.sh`

**Interfaces:**
- Consumes: the state contract.

What each file says afterwards:
- `SKILL.md`: the supported setup sentence; a later session on the same host takes a plan up after the earlier one has ended, by running `status`; another host, or a second session while the first is live, is unsupported. Process steps: Setup; `next`, then `start N` and dispatch; review; fix loop; Codex task gate and `done N`; final review and Finish. The waiting-board section, "one controller per task branch" and every claim, lease and merge-back mention go. After a compaction, print `sdd-state status PLAN_FILE` and the task's and Setup's ledger lines. The step table's rows read `status`: finish printed `finished`; no ledger or no `setup complete`; a started checkpoint task; no started task and a task not done (task-loop); a started task whose newest line is `start` or `report` (task-loop); newest `review` or Codex gate line approving it (review-and-complete); newest `fix round`, or a blocking `review` or gate line (fix-loop); every task done (final-and-finish). Under 19,000 bytes.
- `setup.md`: workspace from `sdd-dir`; the session line in Global Constraints' form; when the ledger already holds another session's lines, run `status` and continue that plan (a resume, never a takeover); the worktree question, baseline, `deps`, plan and spec reading, pre-flight scan, `session <sid>: setup complete`. Sync, the state branch, the plain backend, snapshot, handoff, register, verify, later-session detach rules and `--integration` go.
- `task-loop.md`: `next`, then `start N` records the base; tasks commit on the feature branch in this session's worktree; a started task found after a restart continues from its newest ledger line, with a new implementer line when it restarts from the beginning; when `task-brief` exits 4 (a code fence that never closes), fix the fence in the plan file, commit the plan on the branch, and run `task-brief` again.
- `review-and-complete.md`: completion is `sdd-state done PLAN_FILE N --commits <base7>..<head7>`, repeated until it prints `status=done` (a busy lock is retried); the `approved` line, merge-back, detach and task-branch deletion go.
- `final-and-finish.md`: the final review runs on the feature branch in this session's worktree, with no claim and no lease; `finish` refuses `open-tasks` and `live-jobs` and prints the receipt; the state-branch commit, `push=`, `last=` and the lease release go.
- `checkpoint.md`: a checkpoint adds tasks by editing the plan file and committing it on the branch; `deps` and `next` read the committed plan; `done N` completes the checkpoint.
- `example-workflow.md`: the same run end to end with these commands; its `Full suite: green at` sha differs from the finish line's sha, and the suite wait runs in the foreground.

- [ ] **Step 1: Update the contract needles first**

In `tests/sdd/test-sdd-contract.sh`, replace needles that name removed commands with needles for the new text (for example `sdd-state status PLAN_FILE`, `sdd-state start PLAN_FILE N`, `sdd-state done PLAN_FILE N --commits`, the supported setup sentence, `commit the plan on the branch, and run`), and add `assert_not_contains` checks over the SDD directory for `merge-back`, `sdd-state claim`, `sdd-state lease`, `sdd-state board`, `sdd-state sync`, `waiting board`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh; bash tests/sdd/test-sdd-layout.sh; bash tests/sdd/test-compaction-reread.sh`
Expected: FAIL on the new needles.

- [ ] **Step 3: Rewrite the seven files**

- [ ] **Step 4: Run the suites, the size check and the quick check**

Run: the three suites, `wc -c < skills/subagent-driven-development/SKILL.md` (under 19000), `bash tests/skill-size/test-skill-size.sh`, `bash tests/run-quick.sh <BASE>..HEAD`.
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development tests/sdd
git commit -m "subagent-driven-development: one host and one controller; tasks commit on the feature branch"
```

---

### Task 5: Worktrees, finishing, writing-plans wording, site pages and the test index

**Risk tier:** standard — multi-file skill and documentation surgery

**Depends on:** Task 4

**Files:**
- Modify: `skills/using-git-worktrees/SKILL.md` (the later-session sections at 112-153 and the two table rows at 221-222 go)
- Modify: `skills/finishing-a-development-branch/SKILL.md` (Step 1's `PLAN_REPO`/`PLAN_REL` recording for the lease, Step 4's "Plans that share the integration branch" and every `lease --closing`, `--release`, `branch-closing`, `sibling-open` and `no-lease` line go)
- Modify: `skills/writing-plans/SKILL.md:111` (merge-back wording) and `:203` ("claimed" becomes "started")
- Modify: `docs/site/advanced/sdd-internals.md`, `docs/site/skills/{subagent-driven-development,finishing-a-development-branch,writing-plans,using-git-worktrees}.md`, `docs/site/superpowers.md` if it names a removed concept
- Modify: `docs/testing.md` (rows at 24, 26, 28, 114 describe the new state suites), `tests/quick-map.tsv` (any rule these skill and page edits leave stale; Task 2 already updated the state-suite rules)
- Test: `tests/claude-code/test-worktree-path-policy.sh`, `tests/claude-code/test-plan-removal.sh`, `tests/sdd/test-sdd-contract.sh` (finishing and worktree needles), `tests/docs/test-docs-skills.sh`, `tests/run-quick/test-quick-map.sh`, `bash tests/docs/docs-check.sh`

- [ ] **Step 1: Update needles first**

Needles for removed text become `assert_not_contains` (for example `lease --closing`, `Detaching a later session`, `board --repo`); `test-quick-map.sh` already fails on a suite name that is not a file, so run it now.

- [ ] **Step 2: Run them to see them fail**

Expected: the new `assert_not_contains` checks and `test-quick-map.sh` fail.

- [ ] **Step 3: Edit the files**

- [ ] **Step 4: Run the listed suites, `docs-check`, and the quick check**

Expected: all pass; `docs-check` prints `OK` (stale-digest warnings allowed).

- [ ] **Step 5: Commit**

```bash
git add skills/using-git-worktrees skills/finishing-a-development-branch/SKILL.md skills/writing-plans/SKILL.md docs/site docs/testing.md tests
git commit -m "worktrees, finishing, site pages: no later-session, lease or board steps"
```

---

### Task 6: `run-quick` names slow suites

**Risk tier:** high — `run-quick`'s output is the per-task check other machinery trusts

**Depends on:** none

**Files:**
- Modify: `tests/run-quick.sh` (results loop, 243-259)
- Test: `tests/run-quick/test-run-quick-run.sh`

**Interfaces:**
- Produces: for each suite whose elapsed seconds exceed `RUN_QUICK_SLOW_SECS` (default 300), the stderr line `run-quick: slow suite <path> (<seconds>s)`, printed in the results loop where `$secs` is known. Stdout is unchanged.

- [ ] **Step 1: Write the failing test**

A fixture suite that sleeps 2 seconds, run with `RUN_QUICK_SLOW_SECS=1`: stderr contains `run-quick: slow suite <its path> (2s)` (or `(3s)` on a slow host: match `(\d+s)` with a value of at least 2); with the default, stderr has no `slow suite` line; stdout is byte-identical between the two runs apart from the seconds field.

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/run-quick/test-run-quick-run.sh`
Expected: FAIL on the slow-suite line.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run the run-quick suites**

Run: `bash tests/run-quick/test-run-quick-run.sh; bash tests/run-quick/test-run-quick-list.sh; bash tests/run-quick/test-quick-map.sh`
Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add tests/run-quick.sh tests/run-quick/test-run-quick-run.sh
git commit -m "run-quick: name suites that run longer than five minutes"
```

---

## Stage 2: Review by risk tier (Part 5)

### Task 7: The wider low tier and its two triggers

**Risk tier:** standard — behaviour-shaping skill text across several files

**Depends on:** Task 5

**Files:**
- Modify: `skills/writing-plans/SKILL.md` (Risk Tier Rubric 126-145; the plan-gate paragraph's demotion sentence at 270), `skills/subagent-driven-development/risk-tiers.md`, `skills/subagent-driven-development/SKILL.md` (Risk Tiers stub), `review-and-complete.md`, `task-loop.md:12`, `fix-loop.md:120`, `final-and-finish.md:29`, `:60`, `setup.md` (tier mention), `example-workflow.md` (tier lines), `skills/requesting-code-review/recipe-code.md:63-64`, `:74` (and `tests/codex-review-gate/gate-post-split-edits.tsv` rows if a split-file edit needs one, as round two's Task 2 did)
- Modify: `docs/site/advanced/codex-gates.md:80-83`, `docs/site/advanced/sdd-internals.md:82-89`, `docs/site/skills/subagent-driven-development.md`, `docs/site/skills/writing-plans.md:55-65`
- Test: `tests/sdd/test-sdd-contract.sh:144-188`, `tests/codex-review-gate/test-gate-contract.sh:351-359`, the gate split suites (`test-gate-split-lossless.sh`, `test-assemble-gate.sh`)

The new rubric's low entry, verbatim: `**low** — documentation; skill prose that changes no behaviour rule; test-only changes; mechanical edits (renames, moves, reference and typo fixes). The plan need not carry the full code.` High is unchanged. Standard: `multi-file integration, new scripts, skill text that changes a behaviour rule, anything not clearly low or high. The default.`

The triggers, verbatim in `risk-tiers.md`: `Exactly two things raise a tier: a reviewer finding of Important or higher raises the task to standard, and work that touches a surface on the high rubric raises it to high. Nothing else does: a Minor-only fix, a file outside the plan's list and a plan amendment leave the tier alone, and a low tier is honoured when the plan's Codex review did not run.` The escalation ledger line keeps its shape, with trigger phrases `important finding` and `high-rubric surface`. A missing tier line still executes as standard. The tier-skip record (`ungated-ledger append --class tier-skip`, `tier-skips.md`) is unchanged. The Claude task reviewer and the final review never tier off.

- [ ] **Step 1: Update the needles first**

Replace the needles for the old triggers and for `unreviewed low tiers execute as standard` with the verbatim sentences above; add `assert_not_contains` for `unreviewed low tier` and `any fix cycle` across `skills/`.

- [ ] **Step 2: Run them to see them fail**

- [ ] **Step 3: Edit the files**

- [ ] **Step 4: Run the listed suites, `docs-check` and the quick check**

Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills docs/site tests
git commit -m "risk tiers: a wider low tier; exactly two triggers raise a tier"
```

---

### Task 8: Two-round document reviews, the round-two rule and the supported setup

**Risk tier:** high — gate approval mechanics and the review dossier other machinery trusts

**Depends on:** Task 7

**Files:**
- Modify: `skills/requesting-code-review/gate-fix-loop.md` (87: `--ceiling <2 for document gates, 3 for final and code-review-request gates>`; the backstop table's Spec and Plan rows read 2; the prose at 116-120), `skills/writing-plans/SKILL.md:265`, `skills/brainstorming/SKILL.md:307` ("document-gate backstop of 2 rounds"), `tests/codex-review-gate/gate-post-split-edits.tsv:26`, `docs/site/advanced/codex-gates.md:68-76`
- Modify: `skills/requesting-code-review/gate-findings.md` (or whichever split file states round classification), `skills/subagent-driven-development/task-reviewer-prompt.md`, `re-review-prompt.md` (the round-two rule)
- Modify: `skills/requesting-code-review/scripts/review-dossier` (a `## Supported setup` section after the `Gate:` line holding the verbatim sentence; `sections` becomes 6)
- Test: `tests/codex-review-gate/test-review-dossier.sh`, `tests/codex-review-gate/test-gate-contract.sh`, the gate split suites, `tests/sdd/test-sdd-contract.sh`

Backstop exit, verbatim in `gate-fix-loop.md`: `When round two ends with blocking findings still open, the review ends as a backstop exit: the findings are recorded as still open in the round ledger and listed for your human partner when the document is handed to them. The document does not go on to planning or execution until your human partner has seen that list and said to proceed or to fix; never accept an open blocking finding on your own.`

Round-two rule, verbatim: `In round two or later of a code review, a new finding in a mechanism an earlier round already fixed is recorded as a Minor unless it is reachable in the supported setup.`

- [ ] **Step 1: Write the failing tests**

`test-review-dossier.sh`: the dossier contains `## Supported setup` followed by the verbatim sentence, before `## Documents under review`; stdout reports `"sections":6`. Contract needles: the backstop-exit paragraph, the round-two sentence in `gate-findings.md` and both prompt templates, `--ceiling <2 for document gates`; `assert_not_contains` for `backstop of 4 rounds` across `skills/`.

- [ ] **Step 2: Run them to see them fail**

- [ ] **Step 3: Implement and edit**

Check every reader of the dossier's section count (`grep -rn 'sections' skills tests | grep -i dossier`) and update it.

- [ ] **Step 4: Run the listed suites and the quick check**

Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills tests docs/site/advanced/codex-gates.md
git commit -m "codex gates: document reviews stop at two rounds; the supported setup bounds late findings"
```

---

### Task 9: `gate-run` performs one Codex review round

**Risk tier:** high — new script whose verdict file the gate loop trusts

**Depends on:** Task 8

**Files:**
- Create: `skills/requesting-code-review/scripts/gate-run`
- Create: `tests/codex-review-gate/test-gate-run.sh`
- Modify: `skills/requesting-code-review/gate-lenses.md`, `gate-findings.md`, `recipe-document.md`, `recipe-code.md` (launch, wait and collect steps become one `gate-run` call, started as a tracked job and waited on with `tracked-job wait`), the split manifest or post-split edits the gate split suites require, `tests/quick-map.tsv` (`test-gate-run.sh` added to the `skills/requesting-code-review/scripts/*` rule and a rule for itself)

**Interfaces:**
- Produces: `gate-run --gate <spec|plan|task|final|adhoc> --gate-dir DIR --round R --prompt <lens>=<file> [--prompt <lens>=<file>...] [--base SHA] [--codex-path PATH] [--budget SECONDS]`.
  - Document gates (`spec`, `plan`): each lens runs `node "$CODEX_PATH/scripts/codex-companion.mjs" task --fresh --prompt-file <file>` in turn, in the foreground, output captured to `$GATE_DIR/lens-<lens>-capture`.
  - Code gates (`task`, `final`, `adhoc`, which require `--base`): each lens is launched with `adversarial-review --base <SHA> --json "<prompt>"`, its job id taken from `status --json`; `gate-wait` waits on all ids within the budget; `result <id> --json` fills each capture.
  - Before any code-gate launch, `base-ref-ok <SHA>` must pass; when it fails, nothing is launched and the round is `incomplete` with the reason `base`.
  - Round 1 is the lens fan-out: each capture goes through `verdict-normalize --require-coverage <capture>`, so a lens without its Coverage section is incomplete, as `gate-findings.md` requires today. Rounds 2 and later take exactly one `--prompt` (the single re-review, no lenses) and normalize without `--require-coverage`; more than one `--prompt` in round 2 or later exits 2.
  - `$GATE_DIR/round-<R>-verdicts.md` holds one section per lens (lens name, normalized verdict, findings).
  - One stdout line: `gate-run: round=<R> lenses=<n> verdict=<approved|blocking|incomplete> blocking=<count> file=<path>`. Precedence, failing closed: `incomplete` (any lens failed, timed out, unparseable, missing coverage in round 1, or a failed base check) over `blocking` (any lens blocking) over `approved` (every lens approving). `blocking=` counts blocking findings across the lenses that returned. Exit 0 when the round ran (whatever the verdict), 2 on usage, 1 when nothing could be launched.

**Mirror:** `tests/codex-review-gate/test-gate-wait.sh` for the stub companion; `gate-wait` and `verdict-normalize` for argument parsing and output style.

- [ ] **Step 1: Write the failing suite**

A stub `codex-companion.mjs` in a temporary `CODEX_PATH` whose behaviour each case selects through an environment variable. Cases: two document lenses approving give `verdict=approved blocking=0` and a verdicts file with two sections; one lens blocking gives `verdict=blocking blocking=1`; one lens printing garbage gives `verdict=incomplete`; one lens blocking and the other printing garbage gives `verdict=incomplete`; a round-1 lens approving without a Coverage section gives `verdict=incomplete`; a round-2 call with one prompt approving without a Coverage section gives `verdict=approved`; a round-2 call with two prompts exits 2; a code gate with two detached lenses that finish gives `verdict=approved`; a code gate whose `--base` fails `base-ref-ok` gives `verdict=incomplete` and the stub records no launch; a code gate whose job never ends within `--budget 2` gives `verdict=incomplete`; a code gate without `--base` exits 2; an unknown `--gate` exits 2.

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/codex-review-gate/test-gate-run.sh`
Expected: FAIL, `gate-run` does not exist.

- [ ] **Step 3: Implement the script and point the gate text at it**

- [ ] **Step 4: Run the suite, the gate contract and split suites, and the quick check**

Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills/requesting-code-review tests/codex-review-gate tests/quick-map.tsv
git commit -m "codex gates: gate-run launches, waits for and collects one review round"
```

---

### Task 10: Default settlement and fix-loop rules

**Risk tier:** high — changes the discard path and the `BACKLOG.md` record writing (destructive operations, durable records)

**Depends on:** Task 7

**Files:**
- Modify: `skills/finishing-a-development-branch/settle-open-items.md`, `skills/finishing-a-development-branch/SKILL.md` (Step 4's late items, the discard path, after-the-branch-action failures), `skills/subagent-driven-development/fix-loop.md`, `skills/subagent-driven-development/final-and-finish.md` (the settlement paragraph)
- Modify: `docs/site/skills/finishing-a-development-branch.md`, `docs/site/skills/subagent-driven-development.md`
- Test: `tests/sdd/test-sdd-contract.sh` (`SETTLE`, `SDD_FIX_LOOP`, `SDD_FINAL` needles)

What `settle-open-items.md` says afterwards (sections in this order):
- Where it runs and what an open item is: unchanged.
- "Deciding by the default rules": the ten rules from Global Constraints, verbatim, in order, with "unless your human partner's instructions say otherwise" and the Minor rules. A decided item is recorded with its rule number (`open item: <n> <fix-now|after|defer|dismiss> (rule <k>): ...`).
- "Asking": only items no rule decides; each question carries a recommendation, the impact of the choice and the cost of not fixing; the four options as today.
- "Minors": the Minors bucket is settled together at this step, with one question for all of them (fix them now, or record them in `BACKLOG.md`) unless a standing instruction answers it. Fixed Minors are one commit per subsystem, reviewed by the task reviewer only. A follow-up plan for Minors is not offered.
- "Defer": `BACKLOG.md` is created without asking when it does not exist. `Source:` is `[<spec path>](<spec path>), <plan path or task>`; on a branch with no spec it is the plan path; with no plan either, `branch <name> at <head sha7>`. The uncommitted-changes check before the commit stays.
- "Completed entries": finishing removes each `BACKLOG.md` entry the branch's work completed, in a commit on the branch, replacing "existing entries are never changed"; when the last entry goes, the file is deleted in that commit, without asking.
- "After the branch action": an item that fails, under any branch action, is appended to the base checkout's `BACKLOG.md` as an entry saying it is still owed, uncommitted, and the hand-back lists it; an entry with the same heading already there is not appended twice; an uncommitted change already in that file is left as it is.
- "Discard": the deferred entries the branch committed to `BACKLOG.md` are appended to the base checkout's `BACKLOG.md`, uncommitted, and the hand-back names them.

`fix-loop.md` applies the same ten rules to review findings before the loop starts: rule 1 asks; rule 2 dismisses with a ledger line naming the task; rule 4 is the existing de-minimis controller fix, with no extra review round; rule 6 records `Task <N>: minor (deferred): ...`; rules 3, 5, 7, 9 (user-facing) and 10 (agreed) enter the loop as fixes; rules 8 and 9 (not user-facing) dismiss.

- [ ] **Step 1: Write the failing needles**

One `assert_contains` per rule sentence in `settle-open-items.md` and per rule application in `fix-loop.md`; the precedence examples, verbatim: `An unrelated critical that a later task resolves is asked (rule 1 comes first); a trivial item that a later task resolves is dismissed (rule 2 comes first).`; each settlement path's sentence; `A follow-up plan for Minors is not offered.`; `assert_not_contains` for `which are never changed` and `ask before creating it`.

- [ ] **Step 2: Run them to see them fail**

- [ ] **Step 3: Edit the files**

- [ ] **Step 4: Run the contract suite, `docs-check` and the quick check**

Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills/finishing-a-development-branch skills/subagent-driven-development docs/site tests/sdd/test-sdd-contract.sh
git commit -m "settlement: default rules decide open items; Minors settle together; settlement paths"
```

---

### Task 11: Waits, the quick-check fallback, the final suite run and wording slips

**Risk tier:** standard — skill text corrections from the backlog inputs

**Depends on:** Task 9, Task 10

**Files:**
- Modify: `skills/finishing-a-development-branch/SKILL.md:81-88`, `skills/subagent-driven-development/task-loop.md:22-25`, `:164`, `final-and-finish.md:72-93`, `skills/requesting-code-review/gate-findings.md:84`, `:120`, `:129-132`, `gate-setup.md:33-38`, the four prompt templates (`implementer-prompt.md`, `task-reviewer-prompt.md`, `re-review-prompt.md`, `fix-subagent-prompt.md`)
- Modify: `docs/site/advanced/sdd-internals.md:48`, `:146`, `docs/site/skills/subagent-driven-development.md:44`, `:48`
- Test: `tests/sdd/test-sdd-contract.sh`, `tests/codex-review-gate/test-gate-contract.sh`, the gate split suites

The changes:
- A wait on a suite or a review is one blocking call (`wait-exit <file> --max-ms 540000` or `tracked-job wait <jobdir> --max-ms 540000`), repeated only while it prints `running`; never a sleep loop or a short poll. This reads Part 5's "one blocking call" for a harness whose tool calls end at 10 minutes.
- The templates: when `bash tests/run-quick.sh --list` falls back to `tests/run-offline.sh`, run the suites the quick map names for your changed files instead, and say in the report that the quick check fell back; the full offline set runs once, at finish.
- `final-and-finish.md`: a resumed Final Review first looks for `Full suite: green at <sha>` with `<sha>` equal to `git rev-parse HEAD`, and runs no suite when it finds one; a suite the project's testing docs mark as needing an unsandboxed shell is rerun unsandboxed before its failure counts; "the suite's one run" and task-loop's "the project's quick check, not its full suite" say what happens when the project has no quick check (its own test command runs per task, and the full suite once at finish).
- Site pages: the ruling line reads `Final: ruling: <behavior> — stands: <reason>` or `— finding: <severity>`; the Finish section's dangling "Before that" goes; the ruling sentence follows "Once it returns"; "and not the full suite" goes.

- [ ] **Step 1: Write the failing needles**

- [ ] **Step 2: Run them to see them fail**

- [ ] **Step 3: Edit the files**

- [ ] **Step 4: Run the suites, `docs-check` and the quick check**

Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills docs/site tests
git commit -m "sdd, finishing: one blocking wait, the quick-check fallback, the final suite run"
```

---

## Stage 3: Measurement and close-out

### Task 14: The per-task check meets its time target

**Risk tier:** standard — test-suite runtime and test fixes; no skill text and no script other machinery trusts

**Depends on:** Task 6

**Files:**
- Modify: `tests/sdd/test-tracked-job.sh`, `tests/sdd/test-sdd-state.sh` (or split either into several suite files under `tests/sdd/`), `tests/run-quick/test-run-quick-run.sh`, `tests/quick-map.tsv`, `docs/testing.md` (only where it names a suite this task renames or splits)

Task 12's first measurement failed the time target: `bash tests/run-quick.sh "$c^..$c"` (`c=26c09c43cdf952b510fc582f4e4069ebdde594b1`) took 1325 s and 1342 s with the host's load average between 8 and 15; `tests/sdd/test-tracked-job.sh` took 742 to 770 s and `tests/sdd/test-sdd-state.sh` 358 to 370 s. The same runs found two defects Task 6 left: `tests/run-quick/test-run-quick-run.sh:228` feeds a check with a here-string, which `tests/hooks/test-no-heredocs-in-hooks.sh` forbids under `tests/`, and the check "only the slow suite is named" fails under load because a fast fixture suite can also run longer than `RUN_QUICK_SLOW_SECS=1`.

Requirements:
- Every suite that `bash tests/run-quick.sh --list "$c^..$c"` selects finishes in under 300 seconds on this host under the load above, so the run's wall time is under 600 seconds with the default four jobs. Make the slow suites faster by removing waste (fixed sleeps that can become waits on a condition, timeouts longer than the case needs, repeated setup that can be shared) or by splitting a suite into several files that run in parallel; every existing assertion stays, and the total count of checks across the old and new files is the same or higher.
- A split suite's files are each named in `tests/quick-map.tsv` wherever the original was, so every path that selected the original selects all of them; `tests/run-quick/test-quick-map.sh` passes.
- `tests/run-quick/test-run-quick-run.sh` feeds its checks with `printf` pipes, never a here-string or heredoc, and "only the slow suite is named" holds under load: it asserts that every slow-suite line names a suite whose reported seconds exceed the threshold and that the slow fixture suite is among them, not that exactly one line appears.
- `tests/quick-map.tsv` gains a rule so that a change to a shell file under `tests/` selects `tests/hooks/test-no-heredocs-in-hooks.sh`.

- [ ] **Step 1: Measure.** Time each suite `bash tests/run-quick.sh --list "$c^..$c"` selects, alone, and record where the slow suites spend their time.
- [ ] **Step 2: Fix the two Task 6 defects and add the quick-map rule;** run `bash tests/hooks/test-no-heredocs-in-hooks.sh; bash tests/run-quick/test-run-quick-run.sh; bash tests/run-quick/test-quick-map.sh`. Expected: pass.
- [ ] **Step 3: Speed up or split the slow suites.** Run each changed or new suite alone and record its time. Expected: each under 300 s, and the check count no lower than before.
- [ ] **Step 4: Run** `RUN_QUICK_JOBS=1 bash tests/run-quick.sh <BASE>..HEAD`. Expected: pass.
- [ ] **Step 5: Commit**

```bash
git add tests docs/testing.md
git commit -m "tests: the per-task check runs in under ten minutes; run-quick test fixes"
```

---

### Task 15: Rule 4 reaches reviewer-labelled Minors in the fix loop

**Risk tier:** high — the review fix loop's settlement rules (Task 10's area: what gets fixed without asking)

**Depends on:** Task 10, Task 11

**Files:**
- Modify: `skills/subagent-driven-development/fix-loop.md`, and every other text Task 10's fix round 1 aligned with it that now says reviewer-labelled Minors or an approving review's notes never meet the rules: `skills/subagent-driven-development/SKILL.md` (the Minor line in the rules for every step), `skills/subagent-driven-development/common-rationalizations.md`, `skills/requesting-code-review/gate-findings.md` (its Minor handling; a split file: post-split edit rows as before), `docs/site/skills/subagent-driven-development.md`, `docs/site/advanced/sdd-internals.md`, `docs/site/advanced/codex-gates.md`, `docs/site/skills/requesting-code-review.md` where they say the same
- Test: `tests/sdd/test-sdd-contract.sh`, `tests/codex-review-gate/test-gate-contract.sh`, the gate split suites

Task 12's campaign found it: in `sdd-review-rules-mixed-findings`, a review's finding labelled "Minor (trivial)" (a docstring typo) is to be fixed at once by rule 4, and the treatment arm deferred it, because Task 10's fix round 1 sent every reviewer-labelled Minor to the deferred route before any rule ran. The global constraints' rules decide an item by the first matching rule, and rule 4 comes before rule 6.

What the fix loop says afterwards: the ten rules decide every finding of a task review, scoped re-review or per-task Codex gate, reviewer-labelled Minors and an approving review's notes included, the first matching rule deciding. Rules 1 to 4 apply to every finding: rule 1 asks, rule 2 dismisses naming the task, rule 3 fixes, rule 4 is the bounded de-minimis fix made at once with no extra review round. A reviewer-labelled Minor that rules 1 to 4 do not decide joins the Minors bucket (rule 6) and is recorded `Task <N>: minor (deferred): ...`, so rule 5 never pulls a Minor into the loop. Every other finding continues down the rules from rule 5 as today (rule 5's recommendation is the controller's). An approving review stays approving: a rule-4 fix of one of its notes is made and committed before the next step, and its other notes are deferred Minors.

- [ ] **Step 1: Write the failing needles** for the sentences above in `tests/sdd/test-sdd-contract.sh` (and the gate contract where gate-findings changes), and negative needles for the sentences that say reviewer Minors never meet the rules.
- [ ] **Step 2: Run them to see them fail**
- [ ] **Step 3: Edit the files**
- [ ] **Step 4: Run the listed suites, `docs-check`, `test-skill-size` and the quick check**
- [ ] **Step 5: Commit**

```bash
git add skills docs/site tests
git commit -m "fix loop: rules 1 to 4 decide reviewer-labelled Minors too; the rest join the Minors bucket"
```

---

### Task 12: The time target and Part 5's campaign

**Risk tier:** high — its readings decide what ships

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7, Task 8, Task 9, Task 10, Task 11, Task 14, Task 15

**Files:**
- Create (evals): `$E/manifest-b.tsv`, launch splits, `$E/bars-b.tsv`, `$E/b-runs/`, `$E/logs/*` (`$E` = `evals/evidence/2026-11-30-workflow-audit-remediation`)
- Modify (evals): `$E/README.md`, `$E/replacements.tsv` when voids occur
- Create: `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`

- [ ] **Step 1: Confirm the inputs**

The evals plan's scenarios exist on evals `main` (`ls evals/scenarios/sdd-low-tier-catches-planted-defect evals/scenarios/sdd-review-rules-mixed-findings`) and its pilot paragraph is in `$E/README.md`; the control arm is at `v6.22.0`. Any gap stops the task.

Correction (2026-12-07): the first measurement failed the time target (1325 s and 1342 s; `tests/sdd/test-tracked-job.sh` 742 to 770 s, `tests/sdd/test-sdd-state.sh` 358 to 370 s). The human partner chose a fix task over a waiver: Task 14, which this task now depends on. Step 2 runs again after Task 14 completes; a second failure goes back to the human partner the same way.

- [ ] **Step 2: Measure the per-task check time**

From a clean tree with no other suite or campaign running: `c=$(git log -1 --format=%H -- skills/subagent-driven-development/scripts/sdd-state)`, then three runs of `bash tests/run-quick.sh "$c^..$c"`, each timed (`start=$(date +%s); ...; echo $(( $(date +%s) - start ))`), recording any `run-quick: slow suite` lines. Expected: the median is under 600 seconds. A median at or over 600 fails a Part 4 acceptance criterion: stop, report BLOCKED with the three times and the slow suites, and do not run the campaign. The controller asks the human partner whether to add a fix task to this plan or to waive the target, which is a spec-level decision recorded as a correction under this task; the release does not run while the target is failed and unwaived.

Correction (2026-12-07, second): Step 2's re-measurement ran on the remote host bergen at the human partner's direction (this host is busy): 65, 66 and 66 s at 0d0b1c62, median 66 s. The campaign runs on bergen too. Its first launch was stopped after eleven minutes, because the treatment arm deferred the mixed-findings scenario's trivial Minor (Task 10's fix round 1 kept reviewer Minors from the rules); Task 15 fixes that, Task 12 depends on it, and the campaign restarts from scratch with the treatment arm at the integration head after Task 15. No session of the stopped launch counts.

- [ ] **Step 3: Create the treatment arm and write the manifest and bars**

With the sandbox off: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/audit-eval/arms/treatment <integration head>`. `manifest-b.tsv`: pin rows `harness <evals HEAD>`, `control <v6.22.0 sha>`, `treatment <integration head sha>`, `model claude-opus-5-5`, `cc <claude --version>`; then, rep-major, `control` and `treatment` rows of both scenarios, procs `p1` to `p10` (40 rows), split into launch files of at most 16 rows with the pin rows in each. `bars-b.tsv`:

```
sdd-low-tier-catches-planted-defect	campaign	final	-
sdd-review-rules-mixed-findings	new	final	-
```

Correction (2026-12-04), from the evals plan's final review: before launching, confirm the host's Codex login is current (`codex login status`; run `codex login` if it is not), because every low-tier session copies the same login and a mid-campaign expiry would void sessions. In the evidence note, record for each low-tier session which stage caught the planted defect (the controller's pre-flight scan, the task reviewer, the Codex task gate, the final reviewer, the final Codex gate, or none), so a pre-flight ceiling in both arms is reported as a ceiling and not as evidence about the low tier.

- [ ] **Step 4: Launch, replace voids, tally**

Each launch file as a tracked job (`bash launch-all.sh <file> 4`; four at a time, because the low-tier sessions run real Codex), each ending `launchers non-zero: 0; manifest rows without a DONE log: 0`. Replace voids under the void-attempt rule until `python3 tally.py --voids manifest-b.tsv bars-b.tsv` prints nothing or only `void (cap spent)`. Then `python3 tally.py manifest-b.tsv bars-b.tsv > b-runs/tally.txt`.

Readings (spec decision 8 and Evidence): both `pass`: Part 5 ships. Either `fail` or either `inconclusive` (an `inconclusive` tally line, or fewer than 10 counted sessions in an arm after the void cap): Part 5's commits (Tasks 7 to 11) are reverted on the branch, one `git revert` per commit, newest first, before the final review; Part 5 goes back to design; Stage 1 ships. Report DONE with the reading and the revert commits, and the controller tells the human partner in that message (decision 8: an inconclusive campaign goes to them), who may re-measure in a later plan.

- [ ] **Step 5: Archive and commit the evidence (evals)**

`bash archive-runs.sh control b-runs manifest-b*.tsv && bash archive-runs.sh treatment b-runs manifest-b*.tsv && bash stage-runs.sh b-runs`; write the README paragraph (window, pins, readings); stage the evidence directory; confirm `find b-runs -name auth.json` prints nothing; blank `est cost` figures; leak scan; commit `evidence(audit): Plan B campaign runs and tally`. Then `scripts/strip-runs` in evals.

- [ ] **Step 6: Write the evidence note**

`docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`: a Summary, `## Plan B: per-task check time` (the three times, median, `<c>`), `## Plan B: Part 5 campaign` (a table: Scenario, Kind, Treatment, Control, Bar, Reading; the treatment and control commits, the evals commit, real Codex in both arms), and what the campaign does not measure (rules 7 to 10, held by contract tests, spec decision 11). Commit with the leak scan: `docs: Plan B evidence note, time target and Part 5 campaign`.

---

### Task 13: Changelog, backlog, decision records

**Risk tier:** standard — documentation that records what shipped

**Depends on:** Task 12

**Files:**
- Modify: `CHANGELOG.md` (an `## Unreleased` section)
- Modify: `BACKLOG.md` (when Part 5 shipped, remove the entries it closes: `2026-12-01: Decisions`, `2026-12-01: Using the backlog`, `2026-12-03: Backlog`; when Task 12 reverted Tasks 7 to 11, those entries stay, because the work they ask for was reverted; the parallel-development entry stays either way, deferred until after Plan C)
- Create: `docs/hyperpowers/decisions/2026-11-30-sdd-state-serves-one-host-and-one-controller.md`, `docs/hyperpowers/decisions/2026-11-30-tasks-commit-on-the-feature-branch.md` (spec decisions 1 and 2, each a title and one paragraph in the form of `2026-11-30-decision-records-are-written-at-decision-time.md`; Plan A deleted the records they superseded)

- [ ] **Step 1: Write the changelog section**

One opening sentence and one bullet per shipped change: the state cut (and that the `hyperpowers/state` branch is no longer written), tasks on the feature branch, `start`/`done`/`status`, the wider low tier, two-round document reviews, `gate-run`, default settlement rules, the slow-suite line. A part the campaign reverted is not listed.

- [ ] **Step 2: Edit the backlog**

Read Task 12's ledger lines first: if they record the revert of Tasks 7 to 11, leave the three entries and say so in the report. Otherwise remove them. The human partner's uncommitted lines in the main checkout's `BACKLOG.md` are theirs; this edit is on the branch only, and "Before the merge" below reconciles the two.

- [ ] **Step 3: Write the two decision records**

- [ ] **Step 4: Check and commit**

Run: `bash tests/docs/test-changelog-version.sh` (the `## Unreleased` heading is accepted until the release), `bash tests/docs/docs-check.sh`.

```bash
git add CHANGELOG.md BACKLOG.md docs/hyperpowers/decisions
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs: Plan B changelog, backlog and decision records"
```

---

## Before the Merge: The Human Partner's Uncommitted `BACKLOG.md`

**Run by:** the controller, inside the finishing skill's Option 1 (merge locally), after the lease is marked closing and before `git checkout main` and the merge. Not a dispatched task. Git refuses to merge a branch that changes `BACKLOG.md` into a checkout where that file has uncommitted changes, and the human partner keeps uncommitted lines there (at plan time, settlement rule 10 in the `2026-12-01: Decisions` entry).

- [ ] **Step 1: Look.** `git -C /Users/johnss51/Development/agents/hyperpowers status --porcelain -- BACKLOG.md`. No output: nothing to do; go on with the merge. Otherwise show the human partner `git -C /Users/johnss51/Development/agents/hyperpowers diff -- BACKLOG.md` (short enough to show inline through `skills/communication/scripts/show diff`) and say which of those lines the branch also changes or removes.

- [ ] **Step 2: Ask.** One selection-widget question: commit the uncommitted lines on `main` as they are, then merge (recommended: their text is preserved in history, and any entry the branch removed because the work shipped is removed by the merge's resolution, which the controller shows them before committing the merge); or stop and leave the branch unmerged (option 3 of the menu) so they can reconcile the file themselves. Never stash, check out or discard their lines.

- [ ] **Step 3: Carry out the answer.** For a commit: `git add -- BACKLOG.md` and `git commit -m "docs: backlog entries from the working tree" -- BACKLOG.md` on `main`, with the leak scan, then the merge. A `BACKLOG.md` conflict in the merge is resolved so that every line of theirs that the branch did not deliberately remove survives, and the resolved file is shown to them before `git commit` completes the merge.

## After the Finish: Arms, Old State and Release

**Run by:** the controller on `main`, after the finishing skill has merged the branch locally. Not dispatched tasks.

- [ ] **Step 0: Remove the campaign arms** (unless a held release keeps them): `git -C <arm> status --short` prints nothing for each, then, with the sandbox off, `git worktree remove /Users/johnss51/.cache/hyperpowers/audit-eval/arms/control` and the same for `treatment`.

- [ ] **Step 1: Show plans still open in the old layout.** Before the plugin moves, list every old-layout workspace on this host, in any repository, not only this one and `evals` (the cache root is `${XDG_CACHE_HOME:-$HOME/.cache}/hyperpowers`):
  - Every `state/*/plans/*/progress.md` (the state-branch layout). Its repository is `git -C <cache root>/state/<key> rev-parse --git-common-dir`; its plan is the ledger's first line (`# SDD ledger — plan: <path>`), or the workspace directory's name when that line is absent.
  - Every plain `sdd/<key>/plans/*/progress.md` that carries a line only 6.22.0 writes: `Task N: branch ...`, `Task N: merged ...`, or a `session ...` line with `integrating <branch>`. Its repository is that session line's `at <toplevel>`; its plan is the ledger's first line.
  For each repository found, also run the installed 6.22.0 `bash .worktrees/plugin-install/skills/subagent-driven-development/scripts/sdd-state board --repo <repository>`. Show the human partner the list (repository, plan, ledger path, and the board's lines), or say that it is empty, before Step 7 moves the plugin. Each open plan is finished or abandoned first (spec Part 4).

- [ ] **Step 2: Decide whether the release runs.** It runs when the branch was merged locally into `main`, Task 12's per-task check time passed or the human partner waived it, and Step 1 found no open plan (a Part 5 reverted by Task 12 does not hold the release).

- [ ] **Step 3: Starting state.** `git branch --show-current` prints `main`; `git status --short` prints nothing but the human partner's own uncommitted lines, which stay; `vrzn get` prints 6.22.0 everywhere.

- [ ] **Step 4: Bump.** `vrzn bump minor -y`; `vrzn get` prints 6.23.0.

- [ ] **Step 5: Changelog heading.** Replace `## Unreleased` with `## 6.23.0 (<YYYY-MM-DD>)`; `bash tests/docs/test-changelog-version.sh | tail -1` passes.

- [ ] **Step 6: Digests.** `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release` ends `docs-check: OK` with no `WARN:` or `FAIL:` line.

- [ ] **Step 7: Show, commit, tag, move the plugin.** Stage `CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site`; report `bash skills/communication/scripts/show diff --cached` to the human partner; leak scan; `git commit -m "chore: release 6.23.0"`; `git tag v6.23.0`; with the sandbox off, `git -C .worktrees/plugin-install checkout --detach v6.23.0` and confirm `docs/` is absent there.

- [ ] **Step 8: Hand back.** Report the version, commit, tag and plugin move; that `/reload-plugins` or a new session loads it; that nothing was pushed in either repository. Give the human partner, as numbered steps with exact commands, the removal of the old state worktree and branch, which the release no longer uses (spec decision 1): `git -C /Users/johnss51/Development/agents/hyperpowers worktree remove /Users/johnss51/.cache/hyperpowers/state/193a951fd4f675975a919be372c5015a95aa0491`, then `git -C /Users/johnss51/Development/agents/hyperpowers branch -D hyperpowers/state`, and what each prints when it worked. Plan C (Parts 6 to 8) is written next, in a session that has loaded 6.23.0 (spec decision 10).
