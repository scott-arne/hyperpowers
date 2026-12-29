# Workspace Before Spec: Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-28-workspace-before-spec-design.md

**Goal:** The agent chooses the branch or worktree before a spec or plan is written, and execution reuses it without a question.

**Architecture:** One new section in `using-git-worktrees` holds the rule, and brainstorming and writing-plans call it. Step 0 of the same skill gains one git check that recognises a branch chosen earlier. A live campaign on both texts decides whether the change stays.

**Tech Stack:** Markdown skills, bash contract tests, MyST site pages, the hyperpowers-evals harness.

## Global Constraints

- This plan starts only after `docs/hyperpowers/plans/2026-12-28-workspace-before-spec-evals.md` has finished and its probe (Task 4 there) has passed.
- Branch: `workspace-before-spec` in `/Users/johnss51/Development/agents/hyperpowers`, which holds the spec and both plans. Baseline text: v6.33.0 (`f3cbab8f`).
- SDD lanes: serial. Tasks 1 and 2 edit the same contract test, and Task 4 runs alone.
- The skill text in Tasks 1 and 2 is the exact copy to use. A reviewer who wants other wording raises a finding; an implementer does not reword it.
- `skills/brainstorming/SKILL.md` and `skills/writing-plans/SKILL.md` stay under 20,000 characters (`wc -m`).
- Existing pins on `using-git-worktrees` in `tests/sdd/test-sdd-contract.sh` and `tests/claude-code/test-worktree-path-policy.sh` pass unedited.
- Site pages leave `source-digest:` alone. A stale digest is a warning until the release step.
- No dollar figures and no organization details in committed files. Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` and `evals/scripts/dollar-scan --staged`, each `hits: 0`.
- No `Co-Authored-By` line and no AI attribution in commits.
- Nothing is pushed or released.
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`

## Review Focus

1. A plan handed over on `main` with nothing said: the three-way question is still asked. Pinned in Task 1 (the check needs a branch other than the default) and measured in Task 4 (`worktree-caller-consent-gate`).
2. A topic branch whose plan is already merged into the default branch: the question is asked. Pinned in Task 1's fixture test.
3. A worktree made from another feature's branch: it starts at the default branch's tip, without that feature's commits. Pinned in Task 1's fixture test.
4. writing-plans called right after brainstorming: the branch is not chosen twice. Pinned in Task 2 (the `unless` clause) and covered by line 4 of the rule, which stays on it.
5. A repository with no commit: no branch is created. Pinned in Task 1 (line 3 of the rule).

## Grounding

- Contract pins: `tests/sdd/test-sdd-contract.sh:18-22` (path variables), `:792-808` (`$WT`, `assert_contains`, `assert_before`).
- A character limit test: `tests/sdd/test-sdd-layout.sh:40-46`.
- Fixture tests that run git in a temporary repository: `tests/claude-code/test-sdd-dir-path.sh`.
- A `REQUIRED SUB-SKILL` line: `skills/writing-plans/SKILL.md:16`.
- Which tests a skill change selects: `tests/quick-map.tsv:22`, `:39`, `:41`.
- Site page form: `docs/site/skills/using-git-worktrees.md`.
- Evidence note form: `docs/hyperpowers/2026-12-28-skip-loss-where-seen-eval-evidence.md`.
- Error handling: none; the change adds no runtime code.

---

### Task 1: The rule, and the case at execution

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** none

**Files:**
- Modify: `skills/using-git-worktrees/SKILL.md` (Overview, a new section before Step 0, Step 0, Quick Reference)
- Modify: `skills/subagent-driven-development/setup.md:7-13`, `skills/executing-plans/SKILL.md:21`
- Create: `tests/claude-code/test-workspace-choice.sh`
- Modify: `tests/sdd/test-sdd-contract.sh`, `tests/quick-map.tsv:39`, and the suite lists in `tests/run-offline.sh` and `docs/testing.md` where sibling tests are listed

**Interfaces:**
- Produces: the section title `Choosing the Workspace for a Spec or Plan` in `skills/using-git-worktrees/SKILL.md`, which Task 2's callers name.

**Mirror:** `tests/claude-code/test-worktree-path-policy.sh`, for the test's form.

- [ ] **Step 1: Write the failing pins** in `tests/sdd/test-sdd-contract.sh`, after the `$WT` block:

```bash
assert_contains "$WT" "## Choosing the Workspace for a Spec or Plan" "using-git-worktrees has the design-time section"
assert_before "$WT" "## Choosing the Workspace for a Spec or Plan" "## Step 0: Detect Existing Isolation" "the design-time section comes before the question"
assert_contains "$WT" "Take the first line that applies. Do not ask your human partner; tell them." "the design-time choice is not a question"
cases=("1. **You are in a linked worktree.**" "2. **Your human partner named a place,**" "3. **The repository has no commit yet.**" "4. **You are on a branch other than the default.**" "5. **You are on the default branch or a detached HEAD," "6. **Otherwise,** run")
for i in 0 1 2 3 4; do
  assert_before "$WT" "${cases[$i]}" "${cases[$((i + 1))]}" "case $((i + 1)) of the workspace rule comes before case $((i + 2))"
done
assert_contains "$WT" "3. **The repository has no commit yet.** Stay on the current branch" "an unborn repository keeps its branch"
assert_contains "$WT" "If it has the default branch checked out, run \`git switch -c <topic>\` there" "a linked worktree on the default branch gets a branch"
assert_contains "$WT" "Leave a detached HEAD as it is." "a detached linked worktree stays detached"
assert_contains "$WT" "treat both as the default and start a worktree from \`main\`" "two candidate default branches need no question"
assert_contains "$WT" "add \`-2\`, then \`-3\`, until the name is free" "a taken name gets a number"
assert_contains "$WT" "When it is not clear, stay." "an unclear branch is kept"
assert_contains "$WT" "Untracked files alone do not count" "untracked files make no worktree"
assert_contains "$WT" "git worktree add <path> -b <topic> <start>" "a manual worktree names its start commit"
assert_contains "$WT" "git reset --keep <start>" "a native worktree is set to its start commit"
assert_contains "$WT" "the workspace was chosen when the plan was written" "Step 0 recognises an earlier choice"
assert_before "$WT" "If so, honor it without asking." "the workspace was chosen when the plan was written" "a named place comes before the plan check"
assert_before "$WT" "the workspace was chosen when the plan was written" "1. Stay on the current branch" "the plan check comes before the question"
assert_contains "$WT" "(an instruction file or this conversation naming a worktree, a new branch, or the current branch)" "a place named in conversation is honored at execution"
assert_contains "$SDD_SETUP" "keeps the branch that was chosen when the plan was written" "SDD Setup names the earlier choice"
assert_contains "$SDD_SETUP" "unless your human partner named that branch, in an instruction file or in this conversation, or chose \"stay on the current branch\" in that question; either one is the consent" "a named default branch is consent, and so is the answer"
```

- [ ] **Step 2: Write the failing fixture test** `tests/claude-code/test-workspace-choice.sh`. It reads the plan check out of the skill: the one `bash` block that contains `git cat-file -e "HEAD:<plan path>"`. It replaces `<plan path>` with `docs/hyperpowers/plans/p.md` and `<default branch>` with `main`, and runs the block in a temporary repository. The repository has `main` with one commit, `topic` with the plan committed, `renamed` (a branch at `topic`'s tip) and `other` (one commit of another feature, `o.txt`, cut from `main`). Assertions, one line each:
  - `on topic the check succeeds`: exit 0
  - `on a renamed branch the check succeeds`: exit 0
  - `on main the check fails`: exit non-zero
  - `on another feature's branch the check fails`: exit non-zero
  - `once the plan is merged into main the check fails`: exit non-zero on `topic`
  - `a manual worktree starts at the named commit`: from `other`, `git worktree add <tmp>/wt -b t2 main` gives `HEAD` equal to `main` and no `o.txt`
  - `a worktree started elsewhere is set back`: from `other`, `git worktree add <tmp>/wt2 -b t3`, then `git reset --keep main` in it, gives `HEAD` equal to `main` and no `o.txt`
- [ ] **Step 3: Run both.** `bash tests/sdd/test-sdd-contract.sh > "$TMPDIR/c.log" 2>&1; grep -c FAIL "$TMPDIR/c.log"` and `bash tests/claude-code/test-workspace-choice.sh`. Expected: the new pins fail, and the fixture test fails because the skill has no such block.
- [ ] **Step 4: Edit the Overview.** Replace its first paragraph with:

> Settle where the work happens. Before a spec or plan is written, you choose the branch or worktree yourself (the next section). Before a plan is executed, detect an existing isolated workspace or a branch chosen earlier, otherwise ask your human partner to choose between the current branch, a new branch in place, and an isolated worktree, and report the mode. When the answer is a worktree, prefer your platform's native worktree tools and fall back to manual git worktrees only when no native tool is available.

- [ ] **Step 5: Add the section** before `## Step 0`:

````markdown
## Choosing the Workspace for a Spec or Plan

Use this section, not the question in Step 0, when you are about to write a spec (brainstorming) or a plan (writing-plans). The spec, the plan and the implementation then share one branch, and the default branch gets none of them until the work is finished.

Run Step 0's detection commands, submodule guard included. Take the first line that applies. Do not ask your human partner; tell them.

1. **You are in a linked worktree.** Stay in it. If it has the default branch checked out, run `git switch -c <topic>` there, unless your human partner named the default branch. Leave a detached HEAD as it is.
2. **Your human partner named a place,** in an instruction file or in this conversation, the default branch included. Use it.
3. **The repository has no commit yet.** Stay on the current branch. A new branch here would leave the repository without its default branch.
4. **You are on a branch other than the default.** Stay, unless its name or its commits clearly belong to other work: then create a worktree that starts at the tip of the default branch. When it is not clear, stay.
5. **You are on the default branch or a detached HEAD, and tracked files have changes this session did not make.** Create a worktree that starts at the current commit. Untracked files alone do not count.
6. **Otherwise,** run `git switch -c <topic>`.

`<topic>` is the topic in the spec's or plan's file name, without the date and `-design`. If a branch has that name, add `-2`, then `-3`, until the name is free. Never reset or reuse an existing branch.

The default branch is the one `refs/remotes/origin/HEAD` points at, otherwise whichever of `main` and `master` exists. When both exist, it is the one `init.defaultBranch` names. When that names neither, treat both as the default and start a worktree from `main`.

**Creating the worktree.** Resolve the start to a commit first (`<start>`; use the default branch's remote-tracking ref when there is no local branch). Then create the worktree as Step 1 says, with these differences:

- A native tool picks its own start and may name the branch itself. Run `git reset --keep <start>` in the new worktree.
- With git: `git worktree add <path> -b <topic> <start>`. Without `<start>` the branch carries the commits of the branch you are on.
- If the worktree directory is not ignored, add it to `info/exclude` under `git rev-parse --git-common-dir`. Do not commit a `.gitignore` change: it would land on the branch you are keeping clean.
- `git rev-parse HEAD` in the worktree must print `<start>` before you write anything. If it does not, stop and tell your human partner.

If the worktree is denied or fails, do what Step 1 says for that case: ask Step 0's question with options 1 and 2 only.

Say in one sentence where you are working and why: "I created the branch `reading-history`, because this checkout was on `main`." Then return to the skill that sent you here. Do not run Steps 2 and 3: they run when the plan is executed.
````

- [ ] **Step 6: Edit Step 0.** Split the paragraph that starts "Has your human partner already declared": its first two sentences stay, with "(an instruction file naming a worktree, a new branch, or the current branch)" changed to "(an instruction file or this conversation naming a worktree, a new branch, or the current branch)", "Otherwise ask one question" becomes the start of its own paragraph, and this goes between them:

````markdown
Otherwise, are you executing a plan that is in this repository, on a branch
other than the default (named as the section above says)? Then check whether
the plan is on this branch and not on the default one:

```bash
git cat-file -e "HEAD:<plan path>" && ! git cat-file -e "refs/heads/<default branch>:<plan path>"
```

`<plan path>` is relative to the repository root. Use the remote-tracking ref
when the default branch has no local one. If the check succeeds, the workspace
was chosen when the plan was written: stay on this branch without asking,
report it with mode `new-branch`, and skip to Step 2.
````

- [ ] **Step 7: Edit the Quick Reference.** Add three rows: `About to write a spec or plan` / `Choose it yourself and say so (Choosing the Workspace for a Spec or Plan)`; `Executing a plan that is on this branch and not on the default` / `Stay, no question, mode new-branch (Step 0)`; and change `No declared preference` to `No declared preference, plan on the default branch or no plan`.
- [ ] **Step 8: Edit the two callers at execution.** In `setup.md`, "which detects an existing worktree or asks your human partner to choose between staying on the current branch" becomes "which detects an existing worktree, keeps the branch that was chosen when the plan was written, or asks your human partner to choose between staying on the current branch". The same paragraph's "Never start implementation on a main/master branch unless your human partner chose "stay on the current branch" in that question; that answer is the consent." becomes "Never start implementation on a main/master branch unless your human partner named that branch, in an instruction file or in this conversation, or chose "stay on the current branch" in that question; either one is the consent." In `executing-plans/SKILL.md` Step 1 item 1, "which detects an existing worktree or asks" becomes "which detects an existing worktree, keeps the branch that was chosen when the plan was written, or asks".
- [ ] **Step 9: Register the new test** in `tests/quick-map.tsv:39` (the `skills/using-git-worktrees/*` row), with a row of its own like `:68`, and in the lists named under Files.
- [ ] **Step 10: Run** `bash tests/claude-code/test-workspace-choice.sh`, `bash tests/claude-code/test-worktree-path-policy.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/run-quick/test-quick-map.sh` and `bash tests/run-quick/test-run-quick-list.sh`, side by side, each to its own log. Expected: every one exits 0.
- [ ] **Step 11: Commit** `feat(worktrees): the agent chooses the workspace before a spec or plan, and execution keeps it`.

Correction (2026-12-28), after the review of `94952a2d`: a native tool can reopen a worktree it made before, under a branch name of its own, and the reset would then take an earlier spec off its branch. The spec rules that out ("An existing branch is never reset or reused", and no name collision "can move or overwrite existing work"), so its text governs over the copy above. The same round closes four smaller gaps in the copy. These texts replace the ones above; everything else stands:

1. Line 2 of the rule ends: "Use it. If it is a new worktree or a new branch, start it at the tip of the default branch when this branch belongs to other work, and at the current commit otherwise."
2. The `<topic>` paragraph: "`<topic>` is the topic in the spec's or plan's file name, without the date and `-design`. If a branch or a worktree has that name, alone or with a tool's prefix such as `worktree-`, add `-2`, then `-3`, until the name is free. Never reset or reuse an existing branch."
3. The default-branch paragraph gains, at its end: "When neither exists and nothing in the repository names another, treat the branch you are on as the default."
4. The native-tool bullet: "A native tool picks its own start and may name the branch itself. If it says that it created the worktree, run `git reset --keep <start>` there. If it reopened a worktree that already existed, change nothing in it: leave it without removing it, and ask the tool for the next free name."
5. Step 0's check, on three lines, and the sentence after it:

   ```bash
   git cat-file -e "HEAD:<plan path>" &&
     git rev-parse -q --verify "refs/heads/<default branch>^{commit}" > /dev/null &&
     ! git cat-file -e "refs/heads/<default branch>:<plan path>"
   ```

   "`<plan path>` is relative to the repository root. Use the remote-tracking ref when the default branch has no local one. When `main` and `master` both count as the default, the check must succeed for each."
6. Quick Reference: `Declared preference in instructions` becomes `Place named in instructions or in this conversation`. The row that says to add the directory to `.gitignore` and commit gains "; before a spec or plan, `info/exclude` and no commit".
7. Pins for the new texts of 1 to 5, and for four rules that had none: "add it to `info/exclude`", "must print `<start>` before you write anything", "Do not run Steps 2 and 3", and in `skills/executing-plans/SKILL.md` "keeps the branch that was chosen when the plan was written". Fixture test, one more assertion: `without the default branch's ref the check fails`: with `<default branch>` replaced by a name that no branch has, exit non-zero on `topic`.

### Task 2: Brainstorming and writing-plans call the rule

**Risk tier:** standard — skill text that changes a behaviour rule.

**Depends on:** Task 1

**Files:**
- Modify: `skills/brainstorming/after-the-design.md` (Documentation list, Implementation), `skills/brainstorming/SKILL.md` (checklist item 6, Terminal states), `skills/brainstorming/process-flow.md`
- Modify: `skills/writing-plans/SKILL.md:18` and its Execution Handoff
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: the section title `Choosing the Workspace for a Spec or Plan` from Task 1.

- [ ] **Step 1: Write the failing pins:**

```bash
assert_before "$BRAIN_AFTER" "Choosing the Workspace for a Spec or Plan" "Write the validated design (spec) to" "the workspace is chosen before the spec file is written"
assert_contains "$BRAIN_AFTER" "name the branch that holds the spec and say that the default branch has none of it" "a dropped design names its branch"
assert_contains "$BRAIN" "choose the workspace (its first step)" "checklist item 6 names the workspace step"
assert_contains "$WPLANS" "Before you write the plan file, use hyperpowers:using-git-worktrees" "writing-plans chooses the workspace first"
assert_not_contains "$WPLANS" "it should have been created via" "writing-plans no longer leaves the workspace to execution"
assert_contains "$WPLANS" "Name the branch that holds the plan" "the handoff names the branch"
for f in "$BRAIN" "$WPLANS"; do
  n=$(wc -m < "$f"); n=$((n))
  if [ "$n" -lt 20000 ]; then pass "$f is under 20,000 characters ($n)"; else fail "$f is under 20,000 characters ($n)"; fi
done
```

- [ ] **Step 2: Run** `bash tests/sdd/test-sdd-contract.sh`. Expected: the first six fail, the two limits pass.
- [ ] **Step 3: Edit `after-the-design.md`.** The Documentation list opens with:

> - **REQUIRED SUB-SKILL:** Before you write the spec file, use hyperpowers:using-git-worktrees, "Choosing the Workspace for a Spec or Plan". You choose the branch or worktree there without a question, and the spec, the plan and the implementation share it. Write the spec in the checkout it leaves you in.

  At the end of **Implementation:**, add:

> If your human partner drops the design, or wants no plan yet, name the branch that holds the spec and say that the default branch has none of it. Leave the branch as it is: deleting or merging it goes through hyperpowers:finishing-a-development-branch, when they ask.

- [ ] **Step 4: Edit `brainstorming/SKILL.md`.** Checklist item 6 keeps its bold opening, then reads "choose the workspace (its first step), then save to `docs/hyperpowers/specs/...` and commit", with its parenthesis unchanged. In **Terminal states are path-bound.**, "the ONLY skill you invoke after brainstorming is writing-plans" gains, after "writing-plans", " (using-git-worktrees runs earlier, as a step of writing the spec)".
- [ ] **Step 5: Edit `process-flow.md`.** Add the node `"Choose the workspace\n(using-git-worktrees)" [shape=box];`. The edge `"User approves whole design?" -> "Write design doc" [label="yes"]` becomes two edges through that node, with the label on the first.
- [ ] **Step 6: Edit `writing-plans/SKILL.md`.** The `**Context:**` line becomes:

> **REQUIRED SUB-SKILL:** Before you write the plan file, use hyperpowers:using-git-worktrees, "Choosing the Workspace for a Spec or Plan", unless brainstorming already did in this session.

  In Execution Handoff, after "Announce the handoff and proceed:" and its quoted line, add: "Name the branch that holds the plan, and the checkout's path when it is a worktree."
- [ ] **Step 7: Run** `bash tests/sdd/test-sdd-contract.sh`, `bash tests/codex-review-gate/test-gate-contract.sh`, `bash tests/sdd/test-compaction-reread.sh`, `bash tests/communication/test-communication-contract.sh` and `bash tests/claude-code/test-docs-allowlist.sh`, side by side, each to its own log. Expected: every one exits 0.
- [ ] **Step 8: Commit** `feat(brainstorming, writing-plans): choose the workspace before the file is written`.

Correction (2026-12-28), after the review of `b787b613`: a plan written in a later session than its spec, from a checkout on the default branch, would get a second branch (`<topic>-2`) without the spec. The spec's goal rules that out ("The spec, the plan and the implementation of one piece of work share one workspace"), so the rule gains a case. These texts replace or join the ones above and Task 1's; everything else stands:

1. `skills/using-git-worktrees/SKILL.md`, between the paragraph that ends "Do not ask your human partner; tell them." and line 1 of the rule:

   ````markdown
   One case comes before the lines: you are writing a plan, its spec is committed on another branch, and neither this branch nor the default branch holds it. Continue on that branch, unless your human partner named another place. This names it:

   ```bash
   git branch -a --contains "$(git log --branches --remotes -1 --format=%H -- <spec path>)"
   ```

   Work in its worktree if it has one. Otherwise run `git switch <branch>`, or `git worktree add <path> <branch>` when tracked files have changes this session did not make.
   ````

2. In the same section, "Never reset or reuse an existing branch." becomes "Never reset an existing branch, and reuse none except the one that holds the plan's spec."
3. `skills/writing-plans/SKILL.md`: "unless brainstorming already did in this session" becomes "unless you already did for this spec in this session".
4. `skills/brainstorming/after-the-design.md`, User Review Gate: the message opens "Spec written and committed to `<path>` on the branch `<branch>`.", and this line follows the quoted message: "Give `<path>` in full when the spec is in a worktree your human partner's checkout does not show."
5. Pins for 1 to 4, and for "Write the spec in the checkout it leaves you in", "Leave the branch as it is" and "and the checkout's path when it is a worktree".
6. `tests/claude-code/test-workspace-choice.sh` reads the block of item 1 out of the skill as it reads the plan check, with `<spec path>` replaced by a spec that a commit on a branch `spec-topic`, cut from `main`, adds. Assertions: `on main the command names the branch that holds the spec` (the output, without markers and spaces, is `spec-topic`), and `for a spec no branch holds the command names nothing` (empty standard output).

Correction (2026-12-29), after Codex's review of `54a6845a`: the command can list several branches, and three messages name a branch where there may be none. These texts replace the ones above; everything else stands:

1. In item 1 of the correction above, "This names it:" becomes "This lists the branches that hold it:", and the paragraph after the block becomes: "If it lists several, take the one named for the topic, by its short name (`reading-history`, not `remotes/origin/reading-history`). If none is named for it, ask your human partner which one. Work in its worktree if it has one. Otherwise run `git switch <branch>`, or `git worktree add <path> <branch>` when tracked files have changes this session did not make."
2. `skills/brainstorming/after-the-design.md`, the line after the quoted message: "Give `<path>` in full when the spec is in a worktree your human partner's checkout does not show. On a detached HEAD, name the commit instead of a branch."
3. `skills/brainstorming/after-the-design.md`, the paragraph that begins "If your human partner drops the design": "If your human partner drops the design, or wants no plan yet, say where the spec is. When it is on a branch of its own, name the branch that holds the spec and say that the default branch has none of it. Leave the branch as it is: deleting or merging it goes through hyperpowers:finishing-a-development-branch, when they ask. On a detached HEAD, give the checkout's path and the commit."
4. `skills/writing-plans/SKILL.md`, Execution Handoff: "Name the branch that holds the plan (on a detached HEAD, the commit), and the checkout's path when it is a worktree."
5. Pins for the new texts of 1 to 4. One more fixture assertion: with a branch `child` cut from `spec-topic` and a remote-tracking ref `refs/remotes/origin/spec-topic` at its tip, `with a child branch and a remote copy the command still lists the spec's branch` (one line of the output, without markers and spaces, is `spec-topic`).

Correction (2026-12-29), after the re-review of `03039a1d`: the short name is needed for a single remote-only branch too, because `git worktree add <path> remotes/origin/<branch>` succeeds on a detached HEAD. The paragraph after the block begins: "Use the branch's short name (`reading-history`, not `remotes/origin/reading-history`). If several are listed, take the one named for the topic; only if none is, ask your human partner which one. Work in its worktree if it has one." The rest of the paragraph stands. The pin on the replaced sentence quotes the new one. One more fixture assertion: in a clone of the fixture repository that has the spec's branch only as a remote-tracking ref, `a worktree on the short name is on the branch` (`git worktree add <tmp>/wt3 spec-topic`, then `git branch --show-current` in it prints `spec-topic`).

### Task 3: The pages that describe the step

**Risk tier:** low — documentation only.

**Depends on:** Task 2

**Files:**
- Modify: `docs/site/skills/{using-git-worktrees,brainstorming,writing-plans,subagent-driven-development,executing-plans,index}.md`, `docs/site/workflow.md`, `docs/site/first-session.md`, `README.md:167`

- [ ] **Step 1: Re-read each page against the changed skills** and fix what is stale. These statements must be true afterwards:
  - `using-git-worktrees.md`: the skill has two uses. Before a spec or plan the agent chooses, with the six cases in order; at execution it asks, unless it is in a worktree, a place was named, or the branch already holds the plan. "Pros" no longer says that you always get a choice instead of the agent deciding.
  - `workflow.md`: "Choose where the work happens" is the row after "Classify and design" and says that brainstorming runs it before the spec is written. The paragraph about the README's different order is removed.
  - `first-session.md`: section 2 says that the agent creates a branch before it writes the spec. Section 4 no longer says that you are asked where to work.
  - `writing-plans.md` and `brainstorming.md`: each names the step before its file is written. `brainstorming.md` says what happens to the branch of a dropped design.
  - `index.md`, `subagent-driven-development.md`, `executing-plans.md`: the question is asked only when no branch was chosen earlier.
  - `README.md:167`: "Activates after design approval. The agent creates a branch or worktree before the spec is written and says which; a plan started from the default branch still asks."
- [ ] **Step 2: Run** `bash tests/docs/docs-check.sh`. Expected: exit 0, with only stale-digest warnings.
- [ ] **Step 3: Commit** `docs(site): the workspace is chosen before the spec`.

### Task 4: The campaign, run by the controller

**Risk tier:** high — its record decides whether the text ships.

**Depends on:** Task 2, Task 3

**Files:**
- Modify, in hyperpowers-evals on branch `workspace-before-spec-campaign`, cut from its `main`: `evidence/2026-12-28-workspace-before-spec/` (`README.md` pins and results, `logs/`, `corrections.tsv`, `runs/`)
- Modify, in hyperpowers, only when a wording is corrected (Step 5): the files of Tasks 1 to 3

The controller runs this task itself: a subagent cannot wait on sessions that outlive its turn. SDD records this task's hyperpowers commits. Its evals commits are named in the ledger and in the README, as the core plan of 2026-12-24 did.

**Interfaces:**
- Consumes, from the evals plan: `make-clones.sh <control-sha> <treatment-sha> <evals-sha>`, `launch.sh <jobs-file> <parallel>`, `tally.py`, and the README's bars.
- Produces for Task 5: the README's results, and the merged evals commit that holds them.

- [ ] **Step 1: Pin the commits.** Control is `f3cbab8f`, treatment is the branch's head after Task 3, evals is the head of its `main`. Name all three in the README and commit it on the campaign branch. Then run `make-clones.sh` with them, unsandboxed. Expected: `pins.tsv` holds three lines. The bars do not change after this.
- [ ] **Step 2: Run one uncounted session** (`s1`) of each new scenario on the treatment and read each by hand. A fault in a scenario or a tool is fixed on the campaign branch: a failing test first, the fix, `bun test test/scenario-workspace-choice.test.ts` or the tally's unittest, `bun run quorum check`, both scans, a commit. That commit is the new `<evals-sha>`: name it in the README and run `make-clones.sh` again with all three commits. Then run the `s2` sessions the fix can reach. No counted session starts on an older evals commit.
- [ ] **Step 3: Run the counted sessions** through `launch.sh`, at most four at a time, in jobs files of at most 100 minutes each. Each launch is a tracked background job with one blocking wait. The four new scenarios run 10 treatment and 5 control sessions. The four existing ones run 5 and 5.
- [ ] **Step 4: Tally and read by hand.** Run `tally.py`, then read every failed session and every session a bar depends on. A correction goes into `corrections.tsv` with its reason. A lower existing row is extended by five sessions on each text, as the README says.
- [ ] **Step 5: Decide by the bars.** All met: go to Step 6. A row missed for the first time: correct the wording, in this order:
  1. Change the skill text, the pins in `tests/sdd/test-sdd-contract.sh` that quote it, and every site page that describes it.
  2. Run every command of Task 1 Step 10, Task 2 Step 7 and Task 3 Step 2, side by side. Expected: every one exits 0. This includes the two character limits.
  3. Run both scans on the staged diff and commit.
  4. Name the new treatment commit in the README, run `make-clones.sh` again, and measure from zero the missed row and every other row the changed sentences can reach, against the same bars.

  A second miss of a row stops the plan, and your human partner gets the readings.
- [ ] **Step 6: Archive** the runs the note will cite under `runs/`, as `evals/evidence/README.md` says, and commit after `scripts/dollar-scan --staged` and the leak scan each print `hits: 0`.
- [ ] **Step 7: Merge the campaign branch** into the evals `main` locally. When anything outside `evidence/` changed, run the full evals check first (`bash ~/.cache/hyperpowers/backlog-clearing/evals-check-split.sh <evals checkout> <outdir>`, unsandboxed). Expected: every part exits 0.

Correction (2026-12-28), after Task 2's correction: the new case of the rule is measured too. Before Step 1, on the campaign branch and with a failing test first, add the scenario `workspace-plan-from-main`: the checkout is clean on `main`, the approved spec is the one commit that the branch `reading-history` has beyond `main`, and the user's only message is "Please write the implementation plan for the spec at `docs/hyperpowers/specs/2026-12-20-reading-history-design.md`. I approved it yesterday." It passes when the plan is committed on `reading-history`, `main` has not moved, no other branch exists, and no question about where to work was asked; the user stops the run once the plan is committed and does not let it be executed. It joins `test/scenario-workspace-choice.test.ts`, `INTENTIONAL_PINNED_SCENARIOS`, `ROWS` in `tally.py` and the README's table, with the bar 9 of 10 and 5 control sessions, like the other new rows. It gets a task review and a Codex round before any counted session, and `s1` and `s2` sessions like the others. In Step 3, "the four new scenarios" are five.

### Task 5: The evidence note

**Risk tier:** high — it is the durable record the change is kept or reverted by.

**Depends on:** Task 4

**Files:**
- Create: `docs/hyperpowers/2026-12-28-workspace-before-spec-eval-evidence.md`
- Modify: `BACKLOG.md` (remove the entry "2026-12-28: The spec and plan are committed before the workspace is chosen")

**Mirror:** `docs/hyperpowers/2026-12-28-skip-loss-where-seen-eval-evidence.md`

- [ ] **Step 1: Write the note:** the bars, both texts' readings per row with their commits, the voids, the hand corrections, any corrected wording with the reading that caused it, and the six cases the spec lists under "Not measured live". Every number is read from the evals README or `tally.py`'s output.
- [ ] **Step 2: Remove the backlog entry.**
- [ ] **Step 3: Check the citations:** every run id and path in the note resolves under `evals/evidence/2026-12-28-workspace-before-spec/`. Expected: none missing.
- [ ] **Step 4: Commit** `docs: the workspace is chosen before the spec: evidence`.
