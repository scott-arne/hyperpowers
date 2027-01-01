# Settle Open Items

Part of hyperpowers:finishing-a-development-branch. Development is not done while an item is still open: every open item gets a decision before the branch action, by the default rules below or from your human partner, and the branch-action menu is not shown until each has one. The one exception is Late Items' bound: what the one late fix leaves open, and any new finding its review raises, is listed undecided in the menu question, and your human partner's answer to that question is its decision.

## Where It Runs

- **In an SDD run:** inside Final Review (`subagent-driven-development/final-and-finish.md`), once the final code reviewer returns and before its fix wave, so fix-now items ride that one wave and its re-review, and the final Codex gate and the full suite both run after them.
- **Outside SDD:** before finishing's Step 1, so the suite run covers any fix.
- **Late items:** at finishing's Step 4, before the menu, for items that appeared after settlement: the re-review's leftovers, the Minor findings of a final-reviewer re-run after a Codex-triggered fix, and the final Codex gate's medium and low notes.

## What Is an Open Item

- each deferred minor (`Task <N>: minor (deferred): ...` in the SDD ledger) the final reviewer did not mark must-fix;
- the final reviewer's own Minor findings;
- a finding a review left open;
- a defect your human partner put off at the plan scan (`scan: deferred ...` in the SDD ledger) that still stands: no fix resolved it, and no `accepted risk` line answers it;
- owed work the plan or spec names: a release, a live check, a follow-up the spec says is owed.

Outside SDD the items are whatever you would otherwise list as still open in your closing message. A BLOCKED task is not an open item: it stops the plan before Final Review under the existing rules. A finding the final reviewer marked must-fix is not asked about: the fix wave takes it.

## Deciding by the Default Rules

Number the items 1, 2, 3 and decide each by these rules, unless your human partner's instructions say otherwise. The first rule that matches an item decides it:

1. A critical finding unrelated to the current work is asked, with a recommendation.
2. An item a later task of the running plan resolves is dismissed, naming that task.
3. A critical finding related to the current work is fixed.
4. A trivial fix (a change that alters no behaviour: a typo, a name, a comment, a docstring, a log message) is made at once and gets no extra review round.
5. An item whose recommendation is "fix" is fixed; your human partner is not asked to choose fix, defer or dismiss.
6. An item that matches the Minor rules goes to the Minors bucket without being asked.
7. Unused code or text a review catches is removed.
8. An item already resolved is dismissed.
9. A cosmetic item that is correct and affects the user is fixed; any other cosmetic item is dismissed.
10. A finding about hardening a check, catching an error, handling malformed input or general good practice is fixed when you agree with it, and asked otherwise.

An unrelated critical that a later task resolves is asked (rule 1 comes first); a trivial item that a later task resolves is dismissed (rule 2 comes first).

The Minor rules: speculative hardening with no failure reachable in the supported setup; a test gap for a path the plan did not name as a deliverable; in round two or later of a code review, a new finding in a mechanism an earlier round already fixed, unless it is reachable in the supported setup. Supported setup: one host, one controller session per plan, and the human partner's own repositories.

An item a rule fixes or removes is fix now. Rule 4's fix is made at once: in an SDD run the controller makes it as the de-minimis fix in `subagent-driven-development/fix-loop.md`, within its bounds, committed before the fix wave and left out of it (a trivial fix beyond those bounds joins the fix wave); outside SDD you make it before Step 1. A late item is decided by these rules too, under the bound in Late Items.

## Asking

Ask only the items no rule decides, and those rules 1 and 10 send to you, in their numbered order. Every question carries your recommendation, the impact of the choice and the cost of not fixing. Ask each per hyperpowers:communication's asking.md: a widget question whose text says what the item is, where it came from and what fixing it now would touch, then the impact and the cost of not fixing, with these options, your recommendation first and labelled "(Recommended)":

- **Fix now:** it joins the fix wave (SDD) or is fixed before Step 1 (outside SDD); a late item joins the one late fix (Late Items).
- **After the branch action:** done once the chosen branch option completes. Offered only for an item that changes no code on the branch (a release, a live check, a follow-up outside the repository): a code change made after the merge, push or pull request would land without the final review.
- **Defer:** appended to `BACKLOG.md` for a later cycle.
- **Dismiss:** dropped, with your human partner's reason.

Up to four items fit one widget call.

## Minors

The Minors bucket (rule 6) is settled together at this step, with one question for all of them: fix them now, or record them in `BACKLOG.md`. A standing instruction from your human partner that answers it (always fix Minors before finish, say) settles the bucket without the question. Fixed Minors are one commit per subsystem, reviewed by the task reviewer only: in an SDD run they ride the fix wave, and its scoped re-review is their review. Outside SDD their reviewer is the one Late Items names, a fresh subagent filled from `requesting-code-review/code-reviewer.md`, over the Minors fix's own diff, from the head before it to HEAD. Late fixed Minors are reviewed by the late-fix review in Late Items instead. A follow-up plan for Minors is not offered. Late Minors get the same question at Step 4, under the bound in Late Items.

## Late Items

Late items are decided by the first matching rule, like every other item, and the rest are asked as above. A late item a rule fixes (rules 3, 5 and 7, rule 9 when it affects the user, rule 10 when you agree), one your human partner answers fix now, and each late Minor when the Minors question is answered fix are fixed before the menu: all of them in one fix, reviewed by the late-fix review below. A late rule-4 fix within the de-minimis bounds (fully specified by the item, at most 3 lines in one file, no new logic) is made at once, with no review, before that fix; one beyond them joins it. The suite runs again after any late fix, a rule-4 fix included, and a failing suite stops as in Step 1: the failures are reported and the menu waits. Late Minors join the Minors question (fix them now in that one fix, or record them in `BACKLOG.md`) unless a standing instruction answers it.

The late-fix review needs no SDD workspace: SDD's Finish has already deleted it (the task briefs, reports and ledger), and a late item may belong to no task. Record the head before the late fix in your next message to your human partner, or in the hand-back, so it outlives a compaction, then dispatch one fresh reviewer subagent filled from `requesting-code-review/code-reviewer.md`, the template hyperpowers:requesting-code-review dispatches: `[DESCRIPTION]` is a one-line summary of the late fix, the requirements are the late items the fix addresses (the hand-off's `late item:` lines, or the item text outside SDD), and the change is the late fix's own diff, from that recorded head to HEAD (`[BASE_SHA]` and `[HEAD_SHA]`).

That one fix is what bounds the step: whatever it leaves open, and any new finding its review raises, is not fixed again here but listed for your human partner in the menu question, and the menu waits on their answer. Deferred late items are committed per Defer before the menu.

## Recording the Answers

In an SDD run, before you decide the first item, write the numbered list to the ledger, one line per item, so the items that exist only in the final reviewer's report survive a compaction:

```
open item listed: <n>: <the item in one line>
```

In an SDD run, append each decision to the ledger as it is made and each answer as it arrives, before your next tool call, so a compaction cannot lose it. A rule's decision carries its number; an answer to a question does not:

```
open item: <n> <fix-now|after|defer|dismiss> (rule <k>): <the item in one line>
open item: <n> <fix-now|after|defer|dismiss>: <the item in one line>[ (<their note>)]
```

A Minor's line is written once the Minors are settled, as `(rule 6)` with the bucket's disposition. After a compaction, `grep '^open item' <workspace>/progress.md` shows the list, the decisions and the answers. A decision line counts as an answer line: decide again the listed items that have neither, and ask only the listed items without an answer line. Outside SDD, the decisions and answers go in the message that ends the settlement, one line each in the same form.

## Defer

Append each deferred item to `BACKLOG.md` at the repository root as a new entry, below the existing ones. When `BACKLOG.md` does not exist, create it without asking.

```
# <YYYY-MM-DD>: <the item in a few words>

<the item in a sentence or two, enough for someone who did not see this session>

Source: [<spec path>](<spec path>), <the plan path or the task the item came from>
```

On a branch with no spec, `Source:` is the plan path; with no plan either, it is `branch <name> at <head sha7>`.

Before you append, run `git status --porcelain -- BACKLOG.md`. Any output means the file already holds uncommitted changes, which the commit below would include: ask your human partner whether they go in that commit before you make it. If they say no, leave `BACKLOG.md` as it is and ask each deferred item again without defer.

Commit the entries on the branch as soon as the settlement ends, before any fix wave, with only that file in the commit:

```bash
git add -- BACKLOG.md && git commit -m "docs: defer open items to BACKLOG.md" -- BACKLOG.md
```

In an SDD run that commit lands on the integration branch before you record the fix wave's base.

## Completed Entries

Finishing removes each `BACKLOG.md` entry the branch's work completed (the plan, the spec or the branch's commits did all it asks), in a commit on the branch with only that file in it, made at settlement before the deferred entries are appended. When the last entry goes, the file is deleted in that commit, without asking. The uncommitted-changes check in Defer runs before this commit too; if your human partner says no, the entries stay.

```bash
git add -- BACKLOG.md && git commit -m "docs: remove completed entries from BACKLOG.md" -- BACKLOG.md
```

## After the Branch Action

An after-the-branch-action item, which never changes code on the branch, runs once the chosen option completes: after the local merge and its test run, after the pull request is opened, after the push, or at once for keep-as-is. If the merge stops on conflicts or the option fails, the item is not run and the hand-back lists it as still owed. On discard it is not run, and the hand-back says so.

An item that fails, under any branch action, is appended to the base checkout's `BACKLOG.md` as an entry saying it is still owed, uncommitted, and the hand-back lists it. The base checkout is the main checkout, `git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel`; the file is created there when it does not exist. Never commit in the base checkout. An entry with the same heading already there is not appended twice, and an uncommitted change already in that file is left as it is: the entry goes below it.

```
# <YYYY-MM-DD>: <the item in a few words> (still owed)

Still owed: <the item>, after <the branch action>; it failed with <the error in one line>.

Source: <as for a deferred entry>
```

## Discard

When your human partner discards the branch, the deferred entries the branch committed to `BACKLOG.md` are appended to the base checkout's `BACKLOG.md`, uncommitted, and the hand-back names them. In this order, from the main checkout:

1. Read the entries first, as the ones this diff adds:

   ```bash
   git diff "$(git merge-base <base-branch> <feature-branch>)" <feature-branch> -- BACKLOG.md
   ```

2. Move every checkout off the branch, which deleting it requires anyway. In a normal repository (`GIT_DIR == GIT_COMMON`) the main checkout has the feature branch checked out, and its `BACKLOG.md` is the branch's. The switch carries uncommitted and untracked changes onto the base branch, so run `git status --porcelain` there first; when it prints anything, show it to your human partner and ask whether to go on, and if they say no, stop with the branch in place. Then switch it to the base branch with `git switch <base-branch>` before appending, or the switch would drop the entries. If the switch is refused, stop and show your human partner the refusal. With a worktree, clean it up (Step 6), and detach a worktree Step 6 leaves in place at the base branch.
3. Append the entries to the main checkout's `BACKLOG.md` as After the Branch Action appends an entry: no heading twice, an uncommitted change left as it is, and no commit.
4. Then force-delete the branch.

## In the Hand-back

List every item with its disposition: fixed (with the commit), done after the branch action, deferred (with the BACKLOG.md heading), or dismissed (with the reason in your human partner's words, or the rule that decided it). List each still-owed entry and each entry a discard carried to the base checkout's `BACKLOG.md`, by heading.
