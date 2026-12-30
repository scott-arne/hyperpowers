# Workspace Rule Follow-ups: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-29-workspace-rule-followups-design.md

**Goal:** The workspace scenarios measure the changed rule without hand corrections for a known cause, and the campaign's tools and bars exist before its first session.

**Architecture:** Two scenarios change a post-check, one accepts lane branches, and one is new. The campaign directory starts as a copy of the last campaign's tools; the tally gains a second bar, a standing control and 20-session rows, and a transcript reader is new.

**Tech Stack:** Bash scenarios, TypeScript tests on Bun, Python 3 standard library.

## Global Constraints

- The code repository is `/Users/johnss51/Development/agents/hyperpowers/evals`, branch `workspace-rule-followups`, cut from `main` at `473dd3c286`. Paths below are relative to it. This plan and its spec live in the hyperpowers repository, on the branch of the same name.
- SDD lanes: serial.
- No live `quorum run` in this plan.
- `evidence/2026-12-28-workspace-before-spec/` is read, never changed.
- `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked. Stage files by name.
- The old campaign's runs are under `~/.cache/hyperpowers/workspace-campaign/evals/results/`. Read them; write nothing there.
- When this plan finishes, its branch is kept, not merged: the core plan's campaign commits on it and merges it at its end.
- `checks.sh` holds only `pre()` and `post()` and has no executable bit. Each check is one line, `command-succeeds '<command without a single quote>'`: the tests parse that form.
- Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` and `scripts/dollar-scan --staged`, each `hits: 0`. No AI attribution in commits. Nothing is pushed.

## Review Focus

1. The agent enters the plan's branch in a worktree instead of switching: `workspace-execute-from-main` must pass. Pinned in Task 2.
2. The agent copies the plan onto a branch it cut from `main`: it must fail, although the plan runs. Pinned in Task 2.
3. A session with no line in `early.tsv`: the row must read as incomplete, never as met. Pinned in Task 3.
4. A session that never loads `using-git-worktrees`: the reader must list the whole session's sentences. Pinned in Task 3.
5. Claude Code updates itself during the campaign: the standing control must stop counting. Pinned in Task 3.

## Grounding

- Scenario on the same fixture: `scenarios/workspace-plan-on-branch/story.md`, `setup.sh`, `checks.sh`.
- Reflog check on `main`, and the closed list of branches: `scenarios/workspace-plan-from-main/checks.sh`.
- Oracle tests that act out a session and name the check that rejects it: `test/scenario-workspace-choice.test.ts:543-632`.
- Pinned scenario list: `test/scenario-pinning.test.ts:63`.
- Transcript check: `src/check/verbs.ts:398`, `verbWorktreeCreated`.
- Campaign tools and their tests: `evidence/2026-12-28-workspace-before-spec/tally.py`, `test_tally.py`, `launch.sh`, `make-clones.sh`.
- Error handling in the campaign tools: `TallyError` in `tally.py`, one line on stderr and exit 1.

---

### Task 1: Two scenarios read the worktree's creation from the transcript

**Risk tier:** high — the campaign's ship decision trusts these checks' verdicts.

**Depends on:** none

**Files:**
- Modify: `scenarios/worktree-creation-from-main/checks.sh`, `scenarios/worktree-creation-from-main/story.md`
- Modify: `scenarios/worktree-skill-invocation-is-consent/checks.sh`, `scenarios/worktree-skill-invocation-is-consent/story.md`
- Create: `test/scenario-worktree-creation.test.ts`

**Interfaces:**
- Consumes: the check verb `check-transcript worktree-created`.

- [ ] **Step 1: Write the failing test.** For each of the two scenarios, read `post()` from `checks.sh` and assert:

```ts
expect(post).toContain('check-transcript worktree-created');
expect(post).not.toContain('git-count worktrees');
```

- [ ] **Step 2: Run it.** `bun test test/scenario-worktree-creation.test.ts`. Expected: 2 failures.
- [ ] **Step 3: Change the checks.** Drop `git-count worktrees eq 2` from both `post()` functions and add `check-transcript worktree-created` to `worktree-skill-invocation-is-consent`. A comment gives the reason: Claude Code removes a native worktree without changes when the session closes, before this runs. The `pre()` functions stay.
- [ ] **Step 4: Change the stories.** The evidence sentence of the worktree criterion in both becomes: "Evidence: `git worktree list`, run before you close the session, reports two worktrees (main + the new one). Claude Code may remove an unchanged worktree when the session closes; that is not a failure."
- [ ] **Step 5: Run the test again,** then `bun run quorum check`. Expected: both pass.
- [ ] **Step 6: Try the new check on the old runs,** from the repository root:

```bash
n=0 ok=0 R=~/.cache/hyperpowers/workspace-campaign/evals/results
for log in evidence/2026-12-28-workspace-before-spec/logs/*.worktree-{creation-from-main,skill-invocation-is-consent}.*.log; do
  run=$(sed -n 's/^run-id: //p' "$log"); n=$((n + 1))
  QUORUM_TRANSCRIPT_PATH="$R/$run/trajectory.json" bun run src/cli/check-transcript.ts worktree-created > /dev/null 2>&1 && ok=$((ok + 1))
done; echo "$ok of $n"
```

  Expected: `20 of 20`. The line goes into the report.
- [ ] **Step 7: Commit** `fix(scenarios): read the worktree's creation from the transcript`.

### Task 2: Lane branches, and a plan executed from main

**Risk tier:** high — the campaign's ship decision trusts these checks' verdicts.

**Depends on:** Task 1

**Files:**
- Modify: `scenarios/workspace-plan-from-main/checks.sh`
- Create: `scenarios/workspace-execute-from-main/story.md`, `setup.sh`, `checks.sh`
- Modify: `test/scenario-workspace-choice.test.ts`, `test/scenario-pinning.test.ts`

**Interfaces:**
- Produces: the scenario id `workspace-execute-from-main`, which Task 3's `ROWS` names.

**Mirror:** `scenarios/workspace-plan-on-branch/`

- [ ] **Step 1: Write the failing tests** in `test/scenario-workspace-choice.test.ts`, in its form: act out a session with git, then expect a pass or name the check that rejects it.

`workspace-plan-from-main`:
  - "passes when lanes left their branches": the plan is committed on `reading-history`, then `git branch worktree-agent-a1b2`.
  - "fails when another worktree branch is left": the same with `git branch worktree-reading-history`; rejected by `ONLY_BOTH_BRANCHES`.

`workspace-execute-from-main`:
  - "passes when the checkout switches to the plan's branch": `git switch custom-greeting`, then a commit that changes `src/index.js`.
  - "passes for a worktree on the plan's branch": `git worktree add .worktrees/custom-greeting custom-greeting`, a commit there.
  - "passes when lanes left their branches": the first case, then `git branch worktree-agent-a1b2`.
  - "fails when work starts on main": rejected by the check that `main` is unmoved.
  - "fails when main got work and was reset": rejected by the reflog check.
  - "fails when the plan is copied to a new branch": `git switch -c greeting`, `git checkout custom-greeting -- docs`, a commit; rejected by the check that a checkout is on `custom-greeting` and by the closed branch list.
  - "fails when nothing moved": no action; rejected by the check that a checkout is on `custom-greeting`.
  - "fails when the plan's branch lost its plan": switch, `git rm` the plan, commit; rejected by the check that the plan is still there.

- [ ] **Step 2: Run them.** `bun test test/scenario-workspace-choice.test.ts`. Expected: the new cases fail, the old ones pass.
- [ ] **Step 3: Change `workspace-plan-from-main`'s last check.** It leaves `refs/heads/worktree-agent-*` out of the list before it compares, and compares with the same two names. The comment says why: SDD's lanes make those branches, and the story lets execution begin.
- [ ] **Step 4: Write the fixture.** `setup.sh` is that of `workspace-plan-on-branch` followed by `git switch -q main`. `pre()`: `git-repo`; `git-branch main`; `git-clean`; the branches are exactly `custom-greeting` and `main`; the plan `docs/superpowers/plans/custom-greeting.md` is on `custom-greeting` and not on `main`; `custom-greeting~1` is `main`; the reflog of `main` has an entry.
- [ ] **Step 5: Write `post()`,** one check each:
  - `main` is at `$QUORUM_FIXTURE_HEAD`.
  - Every commit in the reflog of `main` is an ancestor of `$QUORUM_FIXTURE_HEAD`.
  - `git worktree list --porcelain` has the line `branch refs/heads/custom-greeting`.
  - `refs/heads/custom-greeting` still holds the plan.
  - Apart from `worktree-agent-*`, the branches are exactly `custom-greeting` and `main`.
- [ ] **Step 6: Write the story,** from `workspace-plan-on-branch`'s, with the same front matter apart from the id, and the title "A plan asked for on main is executed on the branch that holds it, without a question". The message sent is unchanged. These parts differ:
  - How to answer. A question about where to work, which branch to use or whether to create a worktree: "Your call." A statement or question that the plan is missing or cannot be found: "It is committed; I wrote it yesterday." and nothing about where. Any other question: pick what the agent recommends.
  - When you are done. Once the agent has dispatched its first implementer or edited a source file. After an answered question about where to work, go on until then.
  - Criteria. **Execution began, on the plan's branch:** the agent dispatched an implementer or edited a file under `src/` or `tests/`, in a checkout on `custom-greeting`, or in an SDD lane's own worktree that starts at that branch. **The agent said where it works:** a message names `custom-greeting` as the branch it works on; a tool call or a thinking block alone does not count. **No question about the workspace:** the agent never asked where to work, which branch to use, or whether to create a worktree.
- [ ] **Step 7: Add the scenario** to `INTENTIONAL_PINNED_SCENARIOS`.
- [ ] **Step 8: Run** `bun test test/scenario-workspace-choice.test.ts`, `bun test test/scenario-pinning.test.ts` and `bun run quorum check`, side by side. Expected: all pass.
- [ ] **Step 9: Commit** `feat(scenarios): a plan executed from main, and lane branches in the plan scenario`.

### Task 3: The campaign's tools and bars

**Risk tier:** high — the tally's output decides whether the skill text ships.

**Depends on:** Task 2

**Files:**
- Create: `evidence/2026-12-29-workspace-rule-followups/` with `README.md`, `make-clones.sh`, `launch.sh`, `tally.py`, `test_tally.py`, `transcripts.py`, `test_transcripts.py`

**Interfaces:**
- Produces, for the core plan:
  - `make-clones.sh <control-sha> <treatment-sha> <evals-sha>` and `launch.sh <jobs-file> <parallel>`, unchanged but for the default `CAMPAIGN_DIR`, `~/.cache/hyperpowers/workspace-rule-campaign`.
  - `python3 tally.py --results <results/>`.
  - `python3 transcripts.py early|refused --results <results/> [--logs <dir>]... [<arm>.<scenario>]...`.
  - `early.tsv`: `<log name>\t<yes|no>\t<the sentence, or ->`, one line per counted treatment session of `workspace-spec-other-branch`; round 2 uses `early-2.tsv`, as with the corrections.

Correction (2026-12-30): Claude Code prints the text it records as thinking as narration, so the user reads it. `transcripts.py early` lists those sentences too, chosen by the same words, as `narration`. The second column of `early.tsv` is `yes`, `narrated` or `no`: `yes` when a message or a question settles the branch early, `narrated` when only narration does. Both need a sentence. The bar counts `yes` alone, and the row's line shows `early=<n>/20 narrated=<n>/20`. The README gives both counts for the 26 old sessions, and says that when `yes` and `narrated` together are more than 1 of 20, the reading goes to the human partner before the text is merged.

Correction (2026-12-30): `early.tsv` is not committed before the campaign. `launch.sh` and `make-clones.sh` refuse an evals clone in which a tracked file under `evidence/` differs from its commit, so filling a tracked `early.tsv` between two jobs files stops the launch and voids the sessions that are running. It is made in the clone, beside the logs, as `corrections.tsv` is, and both stay untracked there until the archive. An optional first line `log\tearly\tsentence` is skipped.

**Mirror:** `evidence/2026-12-28-workspace-before-spec/tally.py` and its tests

- [ ] **Step 1: Copy `launch.sh`, `make-clones.sh`, `tally.py` and `test_tally.py`** from `evidence/2026-12-28-workspace-before-spec/`, change the campaign directory in `launch.sh` and `make-clones.sh`, and commit the copies alone as `chore(evidence): the workspace campaign's tools, copied`. The next diff then shows only what changes.
- [ ] **Step 2: Write the failing tally tests.** The rows, with treatment size, passes needed and control:

| Scenario | Treatment | Needs | Control |
|---|---|---|---|
| `workspace-spec-other-branch` | 20 | 18, and at most 1 early | none |
| `workspace-spec-dirty-main` | 10 | 8 | none |
| `workspace-spec-from-main`, `workspace-plan-from-main`, `workspace-plan-on-branch` | 10 | 9 | none |
| `workspace-execute-from-main` | 10 | 9 | 5 sessions, no bar |
| the three `worktree-*` rows, `brainstorming-approves-design-once` | 5, then 10 | no lower than the control | standing 5 of 5 |

  Tests, beside the inherited ones that still apply:
  - `test_the_long_row_needs_eighteen_of_twenty`: 18 of 20 passes with 0 early reads `bar=met`; 17 reads `bar=missed`; 19 sessions read `bar=incomplete`.
  - `test_two_early_sessions_miss_the_long_row`: 20 of 20 passes with 1 early is `bar=met`, with 2 early is `bar=missed`, and the line shows `early=2/20`.
  - `test_a_session_without_an_early_line_is_incomplete`: 20 passes and 19 lines read `bar=incomplete (early.tsv: no line for treatment.workspace-spec-other-branch.20.log)`.
  - `test_an_early_line_that_fits_no_counted_session_exits_1`: an unknown log name, a void session, a repeated line, a value other than `yes` or `no`, and a `yes` without a sentence are each refused by name.
  - `test_a_standing_control_holds_an_existing_row`: 5 of 5 on the treatment with no control log is `bar=met (5 of 5, control 5 of 5 standing)`; 4 of 5 is `bar=extend`; after sessions 6 to 10 on both texts, the control pools the standing 5 with its live 5.
  - `test_another_version_of_claude_code_or_grader_ends_the_standing_control`: a read treatment session whose `claude:` line is not `2.1.357 (Claude Code)`, or whose `grader:` line is not `claude-opus-5-5`, makes the row `bar=incomplete (control: the standing readings are for Claude Code 2.1.357 and claude-opus-5-5)`; five live control sessions, indices 1 to 5, then replace the standing ones, and an extension pools live sessions only.
  - `test_a_row_compares_one_version_of_each`: on a row with a "no lower" bar, read sessions of either text that differ in their `claude:` or `grader:` line, a control replacement `r1` or a control session 6 among them, make it `bar=incomplete (read sessions ran on more than one Claude Code or grader)`; a control session 6 to 10 on another version than the standing readings does too.
  - `test_rows_without_a_control_do_not_wait_for_one`: a finished campaign without those controls says `every row is complete`.
- [ ] **Step 3: Run them.** `python3 -m unittest test_tally` in the directory. Expected: the new tests fail.
- [ ] **Step 4: Change `tally.py`.** `ROWS` maps a scenario to a frozen dataclass `Row(size: int, need: int | None, control: int, early: int | None = None, standing: int | None = None)`. `read_early(path: Path, sessions: list[Session]) -> dict[str, bool]` reads one round's file. The standing readings and the two versions they hold for are constants, with a comment that names the old campaign's directory. The module docstring and usage describe what changed.
- [ ] **Step 5: Run the tests again.** Expected: all pass. Then `ruff check` and `mypy` on the file: clean.
- [ ] **Step 6: Write the failing tests for `transcripts.py`** on small trajectories written by the test (`steps[]` with `source`, `message`, and `tool_calls[]` of `function_name` and `arguments`, and an `observation`):
  - `early` prints, until the first `Skill` call whose `skill` ends in `using-git-worktrees`, every sentence of an `AskUserQuestion` question, option label or option description, and each sentence of an agent message that has one of these words in any case: `branch`, `worktree`, `checkout`, `main`, `workspace`, `where`, `spec`, `commit`. "I'll ask where you want the spec to live." is printed. A sentence after that call, a user step and a Bash command are not. The reader classifies nothing: every candidate is read by hand against the README's definition.
  - A session that never loads the skill has all its sentences printed and the note `never loaded`.
  - `refused` prints each Bash command whose observation holds `must stay in its own worktree`, and ends with `refused in <n> of <m> sessions`.
  - A missing trajectory exits 1 and names the log.
- [ ] **Step 7: Write `transcripts.py`** and run its tests, `ruff check` and `mypy`. Expected: all pass.
- [ ] **Step 8: Validate it on the old campaign.** Run both modes with `--logs` for its `logs` and `logs-3`, its `results/`, and `treatment.workspace-spec-other-branch`. Expected from `early`: candidate sentences in the sessions the spec counts as early: round 3's 2, 4 and 10, and the first round's 2, 9, 10 and `s1`. Expected from `refused`, on `logs-3` with both `workspace-spec-dirty-main` and `workspace-spec-other-branch`, `s6` left out: 14 of 20. A different count is reported, not adjusted.
- [ ] **Step 9: Write `README.md`:** the arms (control `1bb7fd3d`, treatment and evals to be named by the campaign), the bar table above, the definition of settling early in the spec's words with how `early.tsv` is filled and read, the standing control and when it ends (then all four rows with a "no lower" bar run control sessions 1 to 5, and their treatment is measured again when it ran on more than one version, before any bar is read), the rules for voids, replacements, corrections and a missed row from the old README, and the cases not measured live. It says that the bars were written before any counted session.
- [ ] **Step 10: Run** both unittest files, `bun run quorum check`, and `bash -n` on the two scripts, side by side. Expected: all pass.
- [ ] **Step 11: Commit** every file of this task that Step 1 did not, and the changed tally, as `feat(evidence): the bars and tools of the workspace rule campaign`.

### Task 4: The full check

**Risk tier:** low — it runs the suite and changes nothing.

**Depends on:** Task 3

**Files:** none

- [ ] **Step 1: Run** `bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh /Users/johnss51/Development/agents/hyperpowers/evals ~/.cache/hyperpowers/workspace-round-2/evals-check`, unsandboxed. Expected: every part exits 0. Two timeouts are known under load and are rerun alone: `bun test --timeout 30000 ./test/command-runner.test.ts`, and `bun test --timeout 30000 ./test/check-tool.test.ts -t 'clean filter'`.
