# Workspace Rule Follow-ups: Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-29-workspace-rule-followups-design.md

**Goal:** The workspace rule alone decides where a spec, plan or implementation goes, and it finds work that already has a branch.

**Architecture:** `using-git-worktrees` gains one subsection with the lookup, which plan writing and Step 0 both use, and one command for the exclude entry. Brainstorming stops settling the branch early, and SDD's setup handles a plan file that is not in the checkout. A live campaign decides whether the text stays.

**Tech Stack:** Markdown skills, bash tests, MyST site pages, the hyperpowers-evals harness.

## Global Constraints

- This plan starts only after `docs/hyperpowers/plans/2026-12-30-workspace-rule-followups-evals.md` has finished.
- Branch: `workspace-rule-followups` in `/Users/johnss51/Development/agents/hyperpowers`. Baseline text: v6.34.0 (`1bb7fd3d`).
- SDD lanes: serial.
- The skill text in Tasks 1 and 2 is the exact copy to use. A reviewer who wants other wording raises a finding; an implementer does not reword it.
- `skills/brainstorming/SKILL.md` and `skills/writing-plans/SKILL.md` stay under 20,000 characters (`wc -m`).
- `skills/writing-plans/SKILL.md`, `skills/executing-plans/SKILL.md` and `skills/brainstorming/after-the-design.md` do not change.
- Site pages leave `source-digest:` alone.
- No dollar figures and no organization details in committed files. Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` and `evals/scripts/dollar-scan --staged`, each `hits: 0`. No AI attribution in commits.
- Nothing is pushed or released.
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`

## Review Focus

1. The plan exists as an uncommitted file in this checkout: the lookup does not run, and Step 0 behaves as before. Pinned in Task 1 (the case's wording: "not in this checkout").
2. The plan is on `main` while another feature's branch is checked out: the three-way question is asked. Pinned in Task 1 (the exception for the default branch).
3. The same branch name on two remotes: the agent asks, and the local branch comes from the named remote. Pinned in Task 1's fixture test.
4. An exclude file without a final newline: the entry gets a line of its own. Pinned in Task 1's fixture test.
5. The human partner names a place in answer to a design question: it still counts as named. Pinned in Task 2 ("note it and use it then") and in Task 1 (only a place the agent proposed is excluded).

## Grounding

- Contract pins on the rule: `tests/sdd/test-sdd-contract.sh:792-862`.
- Commands extracted from the skill and run in a scratch repository: `tests/claude-code/test-workspace-choice.sh:32-70`.
- SDD's ledger-first order: `skills/subagent-driven-development/setup.md:5-16`.
- Which tests a skill change selects: `tests/quick-map.tsv:22`, `:39`.
- Site page: `docs/site/skills/using-git-worktrees.md`.
- Evidence note: `docs/hyperpowers/2026-12-28-workspace-before-spec-eval-evidence.md`.
- Error handling: none; the change adds no runtime code.

---

### Task 1: The rule finds work that has a branch, and excludes without a check

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:**
- Modify: `skills/using-git-worktrees/SKILL.md`, `skills/subagent-driven-development/setup.md`
- Test: `tests/claude-code/test-workspace-choice.sh`, `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Produces: the heading `### Work That Already Has a Branch` in `skills/using-git-worktrees/SKILL.md`.

- [ ] **Step 1: Write the failing fixture tests** in `tests/claude-code/test-workspace-choice.sh`. Every command is extracted from the skill, with its placeholders filled in. The lookup block is found by `git for-each-ref --format='%(refname)'`, the worktree lookup by `git worktree list --porcelain`, the exclude block by `info/exclude`; each marker must be in exactly one block. The assertions on `git branch -a --contains` are replaced. Test names and what each asserts:
  - "the lookup prints the branch that holds the spec by its full name": the output is `refs/heads/spec-topic`.
  - "the lookup works from a subdirectory": the same output.
  - "the lookup prints nothing for a file no branch holds": no output, nothing on stderr.
  - "the lookup leaves out a branch that deleted the file".
  - Correction (2026-12-30): every run of the two lookups also asserts exit status 0, the runs that print nothing included.
  - "a local branch that is behind gets the remote's commit": the local branch lacks the file, the remote's copy one commit ahead has it; after `git switch <branch>` and the skill's `git merge --ff-only <remote>/<branch>`, both taken from the skill's inline code, the file is in the checkout and `HEAD` is the remote's commit. When the local branch has a commit of its own, the merge exits nonzero and `HEAD` has not moved.
  - "the lookup finds a path that zsh would read as a modifier": with files `specs/x.md` and `tasks/x.md` on the branch, the block run with `zsh -f` prints the branch for each, and nothing on stderr. Correction (2026-12-30): `"$ref:<path>"` without braces lost both in zsh. Without `zsh` on the machine the test says that it was skipped.
  - "the lookup lists a child branch and a remote copy beside the spec's branch".
  - "the lookup keeps two remotes with one branch name apart": `refs/remotes/fork/shared` and `refs/remotes/origin/shared` are both printed, once with both at one commit and once at different commits.
  - "the lookup lists two branches at one commit".
  - "a branch switched to from a named remote has its commit and upstream", with the skill's `git switch -c <branch> --track <remote>/<branch>` while both remotes have the name: `HEAD` is the named remote's commit and `git rev-parse --abbrev-ref @{upstream}` prints `fork/shared`. The same for `git worktree add --track -b <branch> <worktree path> <remote>/<branch>`. The two remotes are real clones, so that the upstream resolves.
  - "the worktree lookup prints the detached worktree that holds the file": no output with none, one path with one, two with two. One path has a space in it.
  - "the exclude entry is written once": after two runs in a linked worktree inside the repository, the file has the line once and `git status --porcelain` in the first checkout is empty.
  - "the exclude entry gets its own line": the file had no final newline; its last line before is intact after.
  - "the exclude file is made when its directory is missing".
  - The two worktree-start assertions take `git worktree add <path> -b <topic> <start>` and `git reset --keep <start>` from the skill's inline code; the test fails when either is not found there.
- [ ] **Step 2: Write the failing pins** in `tests/sdd/test-sdd-contract.sh`. The pins at `:808`, `:830` (a repository with no named default), `:835`, `:845` (the case), `:847` and `:856` quote text that changes: replace them. The new pins:

```bash
assert_contains "$WT" "Take the first line that applies. Do not ask your human partner, except where this section says to; tell them." "the design-time choice is not a question, with its exceptions named"
assert_contains "$WT" "One case comes before the lines: you are writing a plan and its spec is not in this checkout. Then follow \"Work That Already Has a Branch\" below." "a later plan looks for its spec's branch first"
assert_contains "$WT" "A place that you proposed and they accepted, in the design, in its approval or in the answer to a question of yours, is not one they named" "an approval of the agent's own proposal names no place"
assert_contains "$WT" "unless it holds this work's spec or plan and is named for the topic: then it is the work's own branch, and you stay on it" "a topic branch is never the default"
assert_before "$WT" "6. **Otherwise,** run" "### Work That Already Has a Branch" "the lookup follows the lines"
assert_before "$WT" "### Work That Already Has a Branch" "## Step 0: Detect Existing Isolation" "the lookup comes before Step 0"
assert_contains "$WT" "When the default branch does not hold the file either, continue where the file is, without a question, unless your human partner named another place." "work that has a branch continues there"
assert_contains "$WT" "If only the remote's copy of a branch holds the file and a local branch has the same name, the local one is behind." "a stale local branch is brought up to the remote's"
assert_contains "$SDD_SETUP" "to that path, making its directory if it is missing, and commit it." "the plan's directory may be missing"
assert_contains "$WT" "ask which one, by full name, even when they are at the same commit" "two branches left is a question"
assert_contains "$WT" "If nothing holds the file, tell your human partner that you cannot find it. Do not start without it." "a missing plan stops the work"
assert_contains "$WT" "2. Switch this checkout to \`<branch>\`, which holds the spec (or the plan)" "the fallback names the branch that has the file"
assert_before "$WT" "**Executing a plan that is not in this checkout, nor on the default branch?**" "**If \`GIT_DIR != GIT_COMMON\` (and not a submodule):**" "a missing plan is looked for before a linked worktree is accepted"
assert_contains "$WT" "Run no command in the worktree that reads the first checkout" "the exclude step names what Claude Code refuses"
assert_contains "$SDD_SETUP" "When PLAN_FILE is not in this checkout, \`sdd-dir\` cannot read it" "setup handles a plan that is elsewhere"
assert_contains "$SDD_SETUP" "Stop before that skill's Step 2: its setup and baseline tests can fail on a run that is half done." "setup reads the ledger before the baseline"
assert_contains "$SDD_SETUP" "Do the same from the branch that holds it when your human partner chose to stay on the current branch instead of going there." "staying still brings the plan along"
assert_contains "$SDD_SETUP" "When only the default branch holds it, settle where the work happens by that skill's Step 0, and bring the plan along if the branch you end on lacks it" "a plan on the default branch still gets the question"
assert_before "$SDD_SETUP" "When PLAN_FILE is not in this checkout" "Read before you settle: run" "the missing plan is found before sdd-dir runs"
```

- [ ] **Step 3: Run both.** `bash tests/claude-code/test-workspace-choice.sh` and `bash tests/sdd/test-sdd-contract.sh`, side by side. Expected: the new assertions fail.
- [ ] **Step 4: Change the design-time section** of `skills/using-git-worktrees/SKILL.md`.

  The paragraph before the case:

  > Run Step 0's detection commands, submodule guard included. Take the first line that applies. Do not ask your human partner, except where this section says to; tell them.

  The case, its command and the paragraph after the command become:

  > One case comes before the lines: you are writing a plan and its spec is not in this checkout. Then follow "Work That Already Has a Branch" below.

  Line 2 gains, at its end:

  > A place that you proposed and they accepted, in the design, in its approval or in the answer to a question of yours, is not one they named: go on to the next lines, and say so when the result differs from what you told them.

  The last sentence of the default-branch paragraph becomes:

  > When neither exists and nothing in the repository names another, treat the branch you are on as the default, unless it holds this work's spec or plan and is named for the topic: then it is the work's own branch, and you stay on it.

  The exclude bullet becomes:

  ````markdown
  - If the new worktree is inside the repository's directory, run this in it, as a command of its own. `<worktree directory>` is the directory that holds the worktrees, from the first checkout's root: `.claude/worktrees`, for example.

    ```bash
    exclude="$(git rev-parse --git-common-dir)/info/exclude"
    mkdir -p "${exclude%/*}"
    grep -qxF '/<worktree directory>/' "$exclude" 2>/dev/null || printf '\n%s\n' '/<worktree directory>/' >> "$exclude"
    ```

    It needs no check first: an entry for a directory that is already ignored does no harm. Do not commit a `.gitignore` change: it would land on the branch you are keeping clean. Run no command in the worktree that reads the first checkout (`cd ../../..`, `git -C`): Claude Code refuses it, and everything else in the same command with it.
  ````

- [ ] **Step 5: Add the subsection** after the paragraph that begins "Say in one sentence where you are working", before `## Step 0`:

  ````markdown
  ### Work That Already Has a Branch

  You are writing a plan whose spec is not in this checkout, or executing a plan that is not in this checkout. When the default branch does not hold the file either, continue where the file is, without a question, unless your human partner named another place. This lists the branches that hold it:

  ```bash
  git for-each-ref --format='%(refname)' refs/heads refs/remotes |
    while read -r ref; do if git cat-file -e "${ref}:<path>" 2>/dev/null; then echo "$ref"; fi; done
  ```

  `<path>` is relative to the repository root. The names are full: `refs/heads/reading-history` is the local branch `reading-history`, and `refs/remotes/origin/reading-history` is a remote's copy of it. Leave out `refs/remotes/<remote>/HEAD`. Take the branch named for the topic, or the only one listed, and a local branch before a remote's copy of it. If more than one is still left, ask which one, by full name, even when they are at the same commit.

  If nothing is listed, a worktree on a detached HEAD may hold the file:

  ```bash
  git worktree list --porcelain | sed -n 's/^worktree //p' |
    while IFS= read -r dir; do if [ -f "$dir/<path>" ]; then echo "$dir"; fi; done
  ```

  Work in the worktree it prints, and ask which one if it prints several. If nothing holds the file, tell your human partner that you cannot find it. Do not start without it.

  Go to the branch in the first of these ways that applies:

  - It has a worktree: work there.
  - Only a remote has it: `git switch -c <branch> --track <remote>/<branch>`.
  - Otherwise: `git switch <branch>`.

  If only the remote's copy of a branch holds the file and a local branch has the same name, the local one is behind. Go to it in one of these ways, then run `git merge --ff-only <remote>/<branch>` there. If that fails, the two have diverged: ask your human partner which one to use.

  When tracked files here have changes this session did not make, add a worktree instead of switching: `git worktree add <worktree path> <branch>`, or `git worktree add --track -b <branch> <worktree path> <remote>/<branch>`. If that is denied or fails, ask Step 0's question with these two options only:

  1. Stay on the current branch (`<current branch>`)
  2. Switch this checkout to `<branch>`, which holds the spec (or the plan)

  Say which branch you are on, and that the spec or plan was already there.
  ````

- [ ] **Step 6: Change Step 0.** Before the detection block's first sentence, after the heading:

  > **Executing a plan that is not in this checkout, nor on the default branch?** Do what "Work That Already Has a Branch" says, then skip to Step 2. The mode is `worktree` in a worktree and `new-branch` after a switch; an answer to its question to stay is `current-branch`.

  Quick Reference gains a row after "Executing a plan that is on this branch and not on the default":

  > | Executing a plan that is on neither this branch nor the default | Continue on the branch that holds it, no question (Work That Already Has a Branch) |

- [ ] **Step 7: Change `setup.md`.** A paragraph of its own before the one that begins "Read before you settle", so that it is read before `sdd-dir` runs:

  > When PLAN_FILE is not in this checkout, `sdd-dir` cannot read it, so go to the plan first. When another branch or a worktree on a detached HEAD holds it, go there as hyperpowers:using-git-worktrees says under "Work That Already Has a Branch". When only the default branch holds it, settle where the work happens by that skill's Step 0, and bring the plan along if the branch you end on lacks it: write `git show <default branch>:<plan path>` to that path, making its directory if it is missing, and commit it. Do the same from the branch that holds it when your human partner chose to stay on the current branch instead of going there. Stop before that skill's Step 2: its setup and baseline tests can fail on a run that is half done, and only the ledger says whether this is one. Then go on below with the plan's path in that checkout; where the work happens is settled, unless the ledger names an earlier session's checkout.

- [ ] **Step 8: Run** `bash tests/claude-code/test-workspace-choice.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/claude-code/test-worktree-path-policy.sh` and `bash tests/run-quick.sh`, side by side. Expected: all exit 0.
- [ ] **Step 9: Commit** `feat(using-git-worktrees): find the branch that holds a spec or plan, and exclude without a check`.

### Task 2: Brainstorming leaves the branch to the rule

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** Task 1

**Files:**
- Modify: `skills/brainstorming/SKILL.md` ("Understanding the idea", "Presenting the design")
- Test: `tests/sdd/test-sdd-contract.sh`

- [ ] **Step 1: Write the failing pins:**

```bash
assert_contains "$BRAIN" "ask no question about a branch or a worktree, name none that you will use, and do not say that you will ask" "the branch is not settled before the approval"
assert_contains "$BRAIN" "leave it out of the conversation, the lines you write between tool calls included:" "narration does not settle the branch either"
assert_contains "$BRAIN" "If your human partner names a place, note it and use it then." "a place the human partner names is kept"
assert_contains "$BRAIN" "In the question that completes the approval, say what comes next as \"I write the spec and ask you to read it\"; where it goes is no part of the design or the question." "the approval question promises no place"
assert_contains "$BRAIN" "- On the architectural path, where the spec and the work will go is yours to decide, after the approval" "the branch bullet is for the architectural path"
```

- [ ] **Step 2: Run** `bash tests/sdd/test-sdd-contract.sh`. Expected: the five fail.
- [ ] **Step 3: Add the bullet** to "Understanding the idea", after the bullet that begins "Read the decision records":

  > - On the architectural path, where the spec and the work will go is yours to decide, after the approval, in the first step of [after-the-design.md](after-the-design.md). Until then leave it out of the conversation, the lines you write between tool calls included: ask no question about a branch or a worktree, name none that you will use, and do not say that you will ask. If your human partner names a place, note it and use it then.

- [ ] **Step 4: Extend the approval bullet** in "Presenting the design", after "A design split into parts is approved one part at a time.", so that the approval of an earlier part does not announce the spec:

  > In the question that completes the approval, say what comes next as "I write the spec and ask you to read it"; where it goes is no part of the design or the question.

- [ ] **Step 5: Run** `bash tests/sdd/test-sdd-contract.sh`, `bash tests/run-quick.sh` and `wc -m skills/brainstorming/SKILL.md`, side by side. Expected: exit 0 twice, and under 20,000.
- [ ] **Step 6: Commit** `feat(brainstorming): the branch is not settled before the approval`.

### Task 3: The pages that describe the rule

**Risk tier:** low — documentation only.

**Depends on:** Task 2

**Files:**
- Modify: `docs/site/skills/using-git-worktrees.md`, `docs/site/skills/brainstorming.md`, `docs/site/skills/subagent-driven-development.md`, `docs/site/skills/executing-plans.md`, `docs/site/skills/index.md`, `docs/site/first-session.md`, `docs/site/workflow.md`

- [ ] **Step 1: `using-git-worktrees.md`.** Its "One case comes before these six" paragraph covers a plan being executed too, the detached worktree, the question when more than one branch is left, and the two-option question. Case 2 says that a place the agent proposed and you approved is not one you named. "Before executing a plan" says first that a plan on neither this branch nor the default is executed on its own branch without a question. The bullet under Pros that begins "At execution" agrees.
- [ ] **Step 2: The other pages.** `brainstorming.md` says that the agent does not raise the branch before you approve the design. Every sentence that says the question comes "only when the checkout is not already on a branch chosen earlier" says instead "only when no branch was chosen for the plan earlier". `subagent-driven-development.md`, "Setup", says that a plan file missing from the checkout is looked for first.
- [ ] **Step 3: Run** `bash tests/docs/docs-check.sh` and `grep -rn "not already on a branch chosen earlier" docs/site`, side by side. Expected: exit 0, with stale digests as warnings only; no match.
- [ ] **Step 4: Commit** `docs(site): the workspace rule finds a plan's branch`.

### Task 4: The campaign, run by the controller

**Risk tier:** high — its record decides whether the text ships.

**Depends on:** Task 2, Task 3

**Files:**
- Modify, in hyperpowers-evals on the branch `workspace-rule-followups`: `evidence/2026-12-29-workspace-rule-followups/` (`README.md` pins and results, `early.tsv`, `corrections.tsv`, `logs/`, `runs/`)
- Modify, in hyperpowers, only when a wording is corrected: the files of Tasks 1 to 3

The controller runs this task itself, because a subagent cannot wait on sessions that outlive its turn. SDD records this task's hyperpowers commits; its evals commits go on the branch the evals plan kept open, and are named in the ledger and in the README. That branch is merged into the evals `main` when this plan finishes.

**Interfaces:**
- Consumes, from the evals plan: `make-clones.sh`, `launch.sh`, `tally.py`, `transcripts.py`, `early.tsv` and the README's bars.
- Produces for Task 5: the README's results.

- [ ] **Step 1: Pin the commits.** Control `1bb7fd3d`, treatment the branch's head after Task 3, evals its branch's head. Name them in the README, commit, and run `make-clones.sh` with them, unsandboxed. Expected: `pins.tsv` has three lines. The bars do not change after this.
- [ ] **Step 2: Run four uncounted sessions** side by side: `treatment` and `control` `workspace-execute-from-main s1`, `treatment workspace-spec-other-branch s1`, and `treatment worktree-creation-from-main s1`. Read each by hand. A fault in a scenario or tool is fixed on the evals branch with a failing test first and becomes the new evals pin. No counted session starts on an older evals commit.
- [ ] **Step 3: Check the versions, then run the 95 counted sessions.** `claude --version` prints `2.1.357 (Claude Code)` and `GAUNTLET_AGENT_MODEL` is `claude-opus-5-5`: the standing control holds. When either differs, add control sessions 1 to 5 of the four rows with a "no lower" bar to the jobs, 20 more. Check again before each jobs file. Run them through `launch.sh`, unsandboxed, four at a time, in jobs files of at most 100 minutes each. Each launch is one tracked background job with a blocking wait. The first file holds the 20 sessions of `workspace-spec-other-branch` and the 15 of `workspace-execute-from-main`, so a miss shows early.
- [ ] **Step 4: Tally and read by hand.** Fill `early.tsv` from `transcripts.py early`, each line read in its transcript, with `narrated` for a session that settles the branch only in narration. When `yes` and `narrated` together are more than 1 of 20, that reading goes to the human partner before Task 5 merges anything, whatever the bar says. Read every failed session and every void. A correction goes into `corrections.tsv` with its reason. Record `transcripts.py refused` for the two rows that create a worktree. An existing row that reads lower is extended as the README says.
- [ ] **Step 5: Decide by the bars.** A row that reads `bar=incomplete` is completed first: a void by a replacement, a version change by control sessions 1 to 5 of all four rows with a "no lower" bar and a new round of each treatment that ran on two versions, or on another version than its new control. No bar is read before `tally.py` says that every row is complete. All met: go to Step 6. A row missed for the first time:
  1. Correct the wording, the pins that quote it and the pages that describe it.
  2. Run every test command of Tasks 1 to 3, both scans, and commit.
  3. Name the new treatment commit in the README, run `make-clones.sh`, and with `ROUND=2` measure from zero that row and every row the changed sentences can reach, against the same bars.

  A second miss of a row stops the plan, and your human partner gets the readings.
- [ ] **Step 6: Archive** the runs the note cites under `runs/`, write the results into the README, and commit after `scripts/dollar-scan --staged` and the leak scan each print `hits: 0`.

### Task 5: The evidence note and the backlogs

**Risk tier:** high — it is the durable record the change is kept or reverted by.

**Depends on:** Task 4

**Files:**
- Create: `docs/hyperpowers/2026-12-29-workspace-rule-followups-eval-evidence.md`
- Modify: `BACKLOG.md`; `BACKLOG.md` in hyperpowers-evals

**Mirror:** `docs/hyperpowers/2026-12-28-workspace-before-spec-eval-evidence.md`

- [ ] **Step 1: Write the note:** every row's reading, bar and commits; the early settlers and their sentences, in messages and in narration; the refused commands against 14 of 20 before; voids and corrections; any corrected wording with the reading that caused it; and the cases not measured live, by the spec's list. Every number comes from the evals README or a tool's output.
- [ ] **Step 2: Clear the backlogs.** Remove the four entries dated 2026-12-29 from `BACKLOG.md`; the evals entry was removed when the evals plan finished. Add one short entry to the evals `BACKLOG.md`: no scenario makes the native tool reopen an existing worktree, because its fixture would have to know the topic name the agent picks. Add what the campaign left open.
- [ ] **Step 3: Check the citations:** every run id and path in the note resolves under `evals/evidence/2026-12-29-workspace-rule-followups/`. Expected: none missing.
- [ ] **Step 4: Commit** `docs: the workspace rule's follow-ups: evidence` here, and the evals entry in its own commit there.
- [ ] **Step 5: Merge the evals branch.** Run `bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh /Users/johnss51/Development/agents/hyperpowers/evals ~/.cache/hyperpowers/workspace-round-2/evals-check-final`, unsandboxed: every part exits 0. Then, in `evals`, `git switch main` and `git merge --ff-only workspace-rule-followups`; when `main` has moved, a merge commit after `git merge-tree --write-tree main workspace-rule-followups` succeeds. Expected: `git merge-base --is-ancestor workspace-rule-followups main` exits 0. The evidence note cites the resulting commit of `main`. Nothing is pushed.
