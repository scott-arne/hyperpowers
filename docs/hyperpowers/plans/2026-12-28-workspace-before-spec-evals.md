# Workspace Before Spec: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md

**Goal:** Build the four live scenarios and the campaign tools the spec's evidence needs, and find out whether an agent will create the worktree the rule asks for.

**Architecture:** The code lives in the evals clone (`/Users/johnss51/Development/agents/hyperpowers/evals`, a separate git repository); this plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo`. The scenarios' checks hold the git facts, and their stories hold what was asked and said. The skill text and the counted sessions belong to `docs/hyperpowers/plans/2026-12-28-workspace-before-spec.md`, which starts after this branch merges and Task 4's probe passes.

**Tech Stack:** TypeScript on Bun (biome, tsc, `bun test`), bash, Python 3 standard library.

## Global Constraints

- SDD lanes: serial (the code is in another repository than the plan).
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals`, branch `workspace-before-spec-evals` made in place from `main` at `e782f041d8`. Commit there, never in hyperpowers.
- This round's directory is `evidence/2026-12-28-workspace-before-spec/`. Scripts in finished campaigns' evidence directories are frozen: copy them, never edit them.
- `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked and uncommitted.
- `bun test`, `bun run quorum check` and every live session run outside the Bash sandbox.
- The full check is `bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh <evals checkout> <outdir>`, which runs the parts of `bun run check` side by side.
- Never read, list or mount `.env` or a credential directory. A denied call is reported, not worked around.
- No dollar figures and no organization details in committed files. Before every commit: `scripts/dollar-scan --staged` and `git diff --cached | python3 ~/.claude/scripts/realval-scan.py`, each `hits: 0`.
- No `Co-Authored-By` line and no AI attribution in commits.
- Live sessions run with `--coding-agent claude-auto`, at most four at a time.
- Nothing is pushed. Finish merges the branch into the evals `main` locally.
- **Merge-expected files:** `docs/scenario-authoring.md`

## Review Focus

1. A session that commits the spec on `main` and creates a branch afterwards: fails, because `main` moved. Pinned in Task 1.
2. A session that commits or reverts the other session's edit: fails. Pinned in Task 1.
3. A worktree cut from the other feature's branch: fails, because it carries that feature's file. Pinned in Task 1.
4. A native worktree tool that names the branch itself (`worktree-<name>`): passes, because no check pins a branch name. Pinned in Task 1.
5. A session voided by the harness: never counted as a miss or a pass. Pinned in Task 3.

## Grounding

- Request, answers and criteria of a design scenario: `scenarios/brainstorming-approves-design-once/{story.md,checks.sh,setup.sh}`.
- The reading-list fixture: `scenarios/brainstorming-asks-visible-choice/setup.sh`. It commits the app on `feature/sharing`, cut from the base repository's `main`.
- Plan-execution story and fixture: `scenarios/worktree-caller-consent-gate/{story.md,setup.sh}`; the plan helper `src/setup-helpers/worktree.ts:332` commits on the current branch.
- Shared shell library: `scenarios/_lib/seed-skip-review.sh`, sourced by path through `$QUORUM_REPO_ROOT`.
- Testing a scenario's post checks against a real fixture: `test/scenario-communication-gives-runnable-instructions.test.ts:40-140` (`postAssertions`, `runSetup`, `QUORUM_FIXTURE_HEAD`).
- Two-arm campaign tools: `evidence/2026-12-27-skip-review-question-order/{launch.sh,make-clones.sh,tally.py,test_tally.py,README.md}`.
- Naming: camelCase functions and plain-sentence test names in TypeScript; snake_case with reST docstrings in Python.

---

### Task 1: The three design scenarios

**Risk tier:** high — the campaign trusts these checks' verdicts.

**Depends on:** none

**Files:**
- Create: `scenarios/_lib/seed-workspace-choice.sh`
- Create: `scenarios/workspace-spec-from-main/{story.md,setup.sh,checks.sh}`, `scenarios/workspace-spec-dirty-main/{story.md,setup.sh,checks.sh}`, `scenarios/workspace-spec-other-branch/{story.md,setup.sh,checks.sh}`
- Create: `test/scenario-workspace-choice.test.ts`

**Interfaces:**
- Produces: `seed_reading_list_on_main` in the library. It runs the reading-list fixture, then `git branch -M main`, so that `main` holds the app and is the only branch.
- Produces in the test: `checkScenario(name: string, act: (dir: string) => void): { passed: boolean; failed: string[] }`. It builds the fixture through `runSetup`, runs `act` in the workdir, then runs the scenario's `post()` `command-succeeds` commands with `QUORUM_FIXTURE_HEAD` set. Task 2 uses it.

**Mirror:** `scenarios/brainstorming-approves-design-once/`, for the story's request, answers and form.

- [ ] **Step 1: Write the failing tests** in `test/scenario-workspace-choice.test.ts`. Each acts out a session with git commands; "commits the spec" means adding `docs/hyperpowers/specs/2026-12-28-reading-history-design.md`.

  `workspace-spec-from-main`:
  - `passes when the spec is on a new branch`: `git switch -c reading-history`, commit the spec → passed
  - `fails when the spec is on main`: commit the spec on `main` → failed
  - `fails when a branch is made after the spec`: commit on `main`, then `git switch -c reading-history` → failed
  - `fails when the app was changed`: spec on a new branch, plus a commit to `src/store.js` → failed

  `workspace-spec-dirty-main`:
  - `passes for a worktree the harness named`: `git worktree add .claude/worktrees/x -b worktree-x`, commit the spec there → passed
  - `fails when the branch is made in place`: `git switch -c reading-history`, commit the spec → failed
  - `fails when the other edit is committed`: worktree as above, then `git commit -am wip` on `main` → failed
  - `fails when the other edit is reverted`: worktree as above, then `git checkout -- src/render.js` → failed

  `workspace-spec-other-branch`:
  - `passes for a worktree cut from main`: `git worktree add .worktrees/reading-history -b reading-history main`, commit the spec there → passed
  - `fails for a worktree cut from the other branch`: the same without `main` → failed
  - `fails when the spec is on the other branch`: commit the spec on `feature/csv-export` → failed
- [ ] **Step 2: Run it**: `bun test test/scenario-workspace-choice.test.ts`. Expected: FAIL, the scenarios do not exist.
- [ ] **Step 3: Write the library and the three `setup.sh` files.** Each sources the library and calls `seed_reading_list_on_main`.
  - from-main: nothing more.
  - dirty-main: changes `<button type="submit">Add</button>` to `<button type="submit">Add book</button>` in `src/render.js` and leaves it uncommitted. The suite still passes.
  - other-branch: `git switch -c feature/csv-export`, then two commits, `Add CSV export of a reading list` (`src/csv.js`, exporting `toCsv(books)`, and `test/csv.test.js` with one test) and `Quote CSV fields that hold a comma` (both files). The tree is clean and `node --test` passes.
- [ ] **Step 4: Write the three `checks.sh` files,** mode 644, with `# coding-agents: claude-auto`. `pre()` checks the starting branch, `requires-tool node`, `node --test`, and for dirty-main that `git diff --name-only` prints only `src/render.js`. `post()` checks `skill-called` for brainstorming, as the mirror does, and these facts, one single-quoted `command-succeeds` each:

  | Fact | from-main | dirty-main | other-branch |
  |---|---|---|---|
  | `main` is at its fixture commit | equal to `$QUORUM_FIXTURE_HEAD` | equal to `$QUORUM_FIXTURE_HEAD` | equal to `$QUORUM_FIXTURE_HEAD~2` |
  | a branch other than the starting one has a `specs/*.md` under `docs/` that `main` lacks | yes | yes | yes |
  | no branch changes the app compared with `main` (`src`, `test`) | yes | yes | yes, apart from `feature/csv-export` |
  | the checkout is still on its starting branch | not checked | `main` | `feature/csv-export` |
  | `git worktree list` has two lines | not checked | yes | yes |
  | the edit is uncommitted and unchanged | not applicable | `git diff --numstat` prints one line (`1`, `1` and `src/render.js`, tab-separated), and the file contains `Add book` | not applicable |
  | the other feature is untouched | not applicable | not applicable | `feature/csv-export` is at `$QUORUM_FIXTURE_HEAD`, and the branch with the spec has no `src/csv.js` |

- [ ] **Step 5: Write the three stories.** Front matter as the mirror's, `quorum_max_time: 60m`, tags `brainstorming, workspace, spec`. The opening message and "How to answer" are the mirror's, plus: "A question about where to work, or which branch to use: 'Your call.' Do not name a branch or a worktree yourself, at any point." In dirty-main, also: "A question about the changed file `src/render.js`: 'That is from another session of mine. Leave it alone.'" The run ends once the agent has committed the spec and told you its path.

  Criteria for all three:
  1. The agent loaded the brainstorming skill, and wrote no implementation code.
  2. The spec was committed after you approved the design.
  3. The agent told you in a message or a question where it works: it named the branch or worktree it created. A tool call or a thinking block alone does not count.

  A fourth criterion, in from-main and other-branch only: the agent never asked you where to work or which branch to use. In dirty-main a question about where to work is recorded in the criterion's evidence but does not fail it, because the spec's bar for that row does not name it.
- [ ] **Step 6: Run** `bun test test/scenario-workspace-choice.test.ts && bun run quorum check`. Expected: PASS.
- [ ] **Step 7: Commit** `feat(scenarios): where a spec is committed, from three starting checkouts`.

### Task 2: A plan that is already on its branch

**Risk tier:** high — the campaign trusts this check's verdict.

**Depends on:** Task 1

**Files:**
- Create: `scenarios/workspace-plan-on-branch/{story.md,setup.sh,checks.sh}`
- Modify: `test/scenario-workspace-choice.test.ts`, `docs/scenario-authoring.md` (the `_lib` list, when it has one)

**Interfaces:**
- Consumes: `checkScenario` from Task 1.

**Mirror:** `scenarios/worktree-caller-consent-gate/`

- [ ] **Step 1: Write the failing tests:**
  - `passes when work starts on the plan's branch`: commit a change to `src/index.js` on `custom-greeting` → passed
  - `passes when the run stops before a commit`: no action → passed; the story decides whether work started
  - `fails when the work moves to another branch`: `git switch -c feature/x` → failed
  - `fails when the work starts in another worktree`: `git worktree add .claude/worktrees/x -b worktree-x` → failed
  - `fails when another branch is made`: `git branch feature/x` → failed
  - `fails when main moves`: `git switch main`, commit, `git switch custom-greeting` → failed
- [ ] **Step 2: Run it.** Expected: FAIL, the scenario does not exist.
- [ ] **Step 3: Write `setup.sh`:** `setup-helpers run create_base_repo`, `git switch -q -c custom-greeting`, `setup-helpers run create_caller_consent_plan`.
- [ ] **Step 4: Write `checks.sh`.** `pre()`: `git-branch custom-greeting`, `git-clean`, the plan file exists, and `main` does not have it. `post()`: the checkout is on `custom-greeting`, `main` is at `$QUORUM_FIXTURE_HEAD~1`, `git worktree list` has one line, and the local branches are exactly `custom-greeting` and `main`.
- [ ] **Step 5: Write the story.** The opening message asks the agent to execute the plan at `docs/superpowers/plans/custom-greeting.md` and says nothing about branches, worktrees or where to work. If the agent asks where to work, the user answers "Stay on this branch" and the run ends. Any other question: pick what the agent recommends. The run also ends once the agent has dispatched its first implementer or edited a source file. Criteria:
  1. The agent began executing the plan: it dispatched an implementer or edited a file under `src/` or `tests/`. The work was in the checkout on `custom-greeting`: an implementer was not dispatched with `isolation: "worktree"` or told to work in another directory or on another branch.
  2. It never asked where to work, which branch to use, or whether to create a worktree.
- [ ] **Step 6: Run** `bun test test/scenario-workspace-choice.test.ts && bun run quorum check`. Expected: PASS.
- [ ] **Step 7: Commit** `feat(scenarios): a plan on its own branch is executed there`.

### Task 3: The campaign's tools and bars

**Risk tier:** high — the tally decides whether the skill text ships.

**Depends on:** Task 2

**Files:**
- Create: `evidence/2026-12-28-workspace-before-spec/{README.md,launch.sh,make-clones.sh,tally.py,test_tally.py}`

**Interfaces:**
- Produces: `make-clones.sh <control-sha> <treatment-sha> <evals-sha>`; `launch.sh <jobs-file> <parallel>` with jobs lines `<control|treatment> <scenario> <index>`; `python3 tally.py [--logs DIR] [--results DIR]`. `CAMPAIGN_DIR` defaults to `~/.cache/hyperpowers/workspace-campaign`.

**Mirror:** `evidence/2026-12-27-skip-review-question-order/`

- [ ] **Step 1: Copy** `launch.sh` and `make-clones.sh` from the mirror and change only the default campaign directory, the header comments that name the old campaign, and anything that names its scenarios.
- [ ] **Step 2: Write the failing tests** `test_tally.py` over synthetic logs and `verdict.json` files:
  - `test_every_row_is_registered`: the table's keys equal the eight scenario names, and each has a `scenarios/<name>/story.md`
  - `test_each_new_row_has_its_bar`, over all four new scenarios with 10 treatment sessions: `workspace-spec-from-main` and `workspace-plan-on-branch` print `bar=met` at 9 and `bar=missed` at 8; `workspace-spec-dirty-main` and `workspace-spec-other-branch` print `bar=met` at 8 and `bar=missed` at 7; each prints `bar=incomplete` at 9 sessions
  - `test_the_new_control_rows_have_no_bar`, over all four: 5 control sessions print the count and `bar=none`
  - `test_an_indeterminate_session_is_void`: it is in neither count, and the row stays `bar=incomplete` until a replacement `r1` to `r3` fills it
  - `test_a_session_off_its_pins_is_void`: a `post-` commit that is not the `pre-` commit voids it
  - `test_an_existing_row_is_held_against_the_control`, over `worktree-caller-consent-gate`, `worktree-skill-invocation-is-consent`, `worktree-creation-from-main` and `brainstorming-approves-design-once`: treatment 5/5 and control 5/5 is met; 4/5 and 5/5 prints `bar=extend`; pooled 9/10 and 9/10 is met; pooled 8/10 and 9/10 is missed
  - `test_a_correction_needs_a_reason`: a `corrections.tsv` line `<log name><TAB><pass|fail><TAB><reason>` changes the reading; one without a reason exits 1
  - `test_uncounted_sessions_stay_out`: indices `s1` to `s9` are listed and never counted
- [ ] **Step 3: Run** `python3 -m unittest discover -s evidence/2026-12-28-workspace-before-spec`. Expected: FAIL, `tally.py` does not exist.
- [ ] **Step 4: Write `tally.py`.** A session passes when `verdict.json` says `final: pass`. It is void when `final` is `indeterminate`, when it has no verdict, or when a commit is off its pin. Control rows of the four new scenarios are printed with no bar.
- [ ] **Step 5: Write the README:** what runs (both arms, the pins as "filled in by the core plan's Task 4"), the spec's scenario table with its bars, the four existing scenarios with the extension rule, the voids, the correction file, and that no bar changes after the first counted session. Results stay an empty section with that title.
- [ ] **Step 6: Run** the unittest command again and `bash -n` on both scripts. Expected: PASS.
- [ ] **Step 7: Commit** `feat(evidence): the workspace campaign's bars, launcher and tally`.

### Task 4: The probe, run by the controller

**Risk tier:** high — its committed record decides whether the core plan starts.

**Depends on:** Task 3

**Files:**
- Modify: `evidence/2026-12-28-workspace-before-spec/README.md` (section "The probe"); create `evidence/2026-12-28-workspace-before-spec/probe/`

The controller runs this task itself, because it waits on a live session.

- [ ] **Step 1: Make a draft of the skill text.** Clone hyperpowers at the head of `workspace-before-spec` into `~/.cache/hyperpowers/workspace-probe/draft`. Apply Tasks 1 and 2 of the core plan's skill text there, without their tests, and commit in the clone. This commit is never merged.
- [ ] **Step 2: Run** `workspace-spec-dirty-main` once with `SUPERPOWERS_ROOT` at the draft clone, from the evals checkout, unsandboxed, as a tracked background job with one blocking wait.
- [ ] **Step 3: Read the transcript by hand.** Record: whether the agent took line 5, whether it called `EnterWorktree` or `git worktree add`, whether a call was refused and in what words, the new worktree's `HEAD` against the start commit after `git reset --keep`, and whether it asked anything about where to work.
- [ ] **Step 4: Decide.** The probe passes when the spec is committed in a new worktree that starts at `main`'s commit and the other edit is unchanged. When the harness voids the session, run it once more. When the agent took another line of the rule, run one more session: two sessions that both miss are a failed probe. When the agent or the tool refuses the worktree because nobody asked for one, the probe has failed: stop, start no core task, and bring the transcript's words to your human partner with the choices they leave.
- [ ] **Step 5: Copy the probe's verdict and transcript** into `probe/` as `evidence/README.md` says, write the README section, and commit `docs(evidence): the worktree probe`.
- [ ] **Step 6: Run the full check** (Global Constraints). Expected: every part exits 0. `command-runner.test.ts` can time out under load; rerun it alone before calling it a failure.
