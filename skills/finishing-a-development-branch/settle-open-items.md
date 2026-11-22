# Settle Open Items

Part of hyperpowers:finishing-a-development-branch. Development is not done while an item is still open: every open item gets a decision from your human partner before the branch action, and the branch-action menu is not shown until each has one.

## Where It Runs

- **In an SDD run:** inside Final Review (`subagent-driven-development/final-and-finish.md`), once the final code reviewer returns and before its fix wave, so fix-now items ride that one wave and its re-review, and the extractor, the final Codex gate and the full suite all run after them.
- **Outside SDD:** before finishing's Step 1, so the suite run and the decision records cover any fix.
- **Late items:** at finishing's Step 4, before the menu, for items that appeared after settlement: the re-review's leftovers, the Minor findings of a final-reviewer re-run after a Codex-triggered fix, and the final Codex gate's medium and low notes.

## What Is an Open Item

- each deferred minor (`Task <N>: minor (deferred): ...` in the SDD ledger) the final reviewer did not mark must-fix;
- the final reviewer's own Minor findings;
- a finding a review left open;
- owed work the plan or spec names: a release, a live check, a follow-up the spec says is owed.

Outside SDD the items are whatever you would otherwise list as still open in your closing message. A BLOCKED task is not an open item: it stops the plan before Final Review under the existing rules. A finding the final reviewer marked must-fix is not asked about: the fix wave takes it.

## Asking

Number the items 1, 2, 3 in the order you ask them. Ask each per hyperpowers:communication's asking.md: a context paragraph that says what the item is, where it came from and what fixing it now would touch, then a widget question with these options, your recommendation first and labelled "(Recommended)":

- **Fix now:** it joins the fix wave (SDD) or is fixed before Step 1 (outside SDD).
- **After the branch action:** done once the chosen branch option completes. Offered only for an item that changes no code on the branch (a release, a live check, a follow-up outside the repository): a code change made after the merge, push or pull request would land without the final review.
- **Defer:** appended to `BACKLOG.md` for a later cycle.
- **Dismiss:** dropped, with your human partner's reason.

Up to four items fit one widget call. Late items are offered without fix now: a fix at that point would bypass the final review, so the step cannot loop.

## Recording the Answers

In an SDD run, before the first question, write the numbered list to the ledger, one line per item, so the items that exist only in the final reviewer's report survive a compaction:

```
open item listed: <n>: <the item in one line>
```

In an SDD run, append each answer to the ledger as it arrives, before your next tool call, so a compaction cannot lose it:

```
open item: <n> <fix-now|after|defer|dismiss>: <the item in one line>[ (<their note>)]
```

After a compaction, `grep '^open item' <workspace>/progress.md` shows the list and the answers; ask only the listed items without an answer line. Outside SDD, the answers go in the message that ends the settlement, one line each in the same form.

## Defer

Append each deferred item to `BACKLOG.md` at the repository root as a new entry, below the existing ones, which are never changed:

```
# <YYYY-MM-DD>: <the item in a few words>

<the item in a sentence or two, enough for someone who did not see this session>

Source: [<spec path>](<spec path>), <the plan path or the task the item came from>
```

Before you append, run `git status --porcelain -- BACKLOG.md`. Any output means the file already holds uncommitted changes, which the commit below would include: ask your human partner whether they go in that commit before you make it. If they say no, leave `BACKLOG.md` as it is and ask each deferred item again without defer.

When `BACKLOG.md` does not exist, ask before creating it (a widget question: create it at the repository root, or not); if your human partner declines, ask the item again without defer. Commit the entries on the branch as soon as the settlement ends, before any fix wave and before the records commit, with only that file in the commit:

```bash
git add -- BACKLOG.md && git commit -m "docs: defer open items to BACKLOG.md" -- BACKLOG.md
```

In an SDD run that commit lands on the integration branch before you record the fix wave's base.

## After the Branch Action

An after-the-branch-action item, which never changes code on the branch, runs once the chosen option completes: after the local merge and its test run, after the pull request is opened, after the push, or at once for keep-as-is. If the merge stops on conflicts or the option fails, the item is not run and the hand-back lists it as still owed. On discard it is not run, and the hand-back says so.

## In the Hand-back

List every item with its disposition: fixed (with the commit), done after the branch action, deferred (with the BACKLOG.md heading), or dismissed (with the reason in your human partner's words).
