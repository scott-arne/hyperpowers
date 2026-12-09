---
sources: skills/brainstorming/SKILL.md skills/brainstorming/after-the-design.md skills/finishing-a-development-branch skills/writing-plans/SKILL.md skills/subagent-driven-development/checkpoint.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
source-digest: 63cc651a1b7b
---
# How decision records are made

This page covers which design decisions get a record, what a record looks like, who writes and deletes it, and what happens to the plan and the spec when a branch is finished.

## Where decisions are written first

Every architectural design ends in a spec, and the brainstorming skill requires the spec to carry a `## Decisions` section. The section holds one top-level list item per decision. Each item opens with a bold title and states what was chosen, what was rejected, and why. That list is the spec's own, and nothing compiles it or copies it.

The list is append-only once a plan is running. A checkpoint task in a staged plan appends the decisions its stage's design made after the last item. A plan paragraph that changes one of the spec's decisions during execution names it as `Correction (<date>), decision <N> (<title>):`, so a later reader of the spec can find the change. The agent writes such a paragraph only after asking you and getting your agreement.

## Which decisions get a record

Most decisions stay in their spec and nowhere else. A decision gets a record only when all three of these hold:

- It is hard to reverse. Changing it back would cost real work, such as a measured campaign or the rework of many files.
- It is surprising without context. Someone reading the repository later would wonder why it is this way.
- It is the result of a real trade-off. An alternative was weighed and rejected for a stated reason.

A decision that is easy to reverse needs no record, because it can simply be reversed. One that surprises nobody needs none, because nobody will ask. One with no real alternative has nothing to say beyond what the code already shows.

## What a record looks like

A record is one file in the `decisions/` directory beside the specs directory, which is `docs/hyperpowers/decisions/` by default. Its name is the date and a slug of the title, `YYYY-MM-DD-<slug>.md`. If the name is taken, the slug gains a distinguishing word. A record is never renamed after it is committed.

The file holds a `# <title>` line, a blank line, and one paragraph that gives the context, the choice, and the reason:

```text
# The stop guard fails open with bounded refusals

The SDD stop guard refuses a turn end only when it reads the plan's state
with confidence; anything it cannot read allows the stop and logs the
reason. ...
```

The brainstorming session writes the record when the decision is made and commits it with the spec.

## How records are read

Before it designs anything, brainstorming reads every file in the decisions directory when the directory exists. Each record is a constraint on the new design. There is no index file and no status field: the directory listing is the index, and every record in it is current. A repository still in the older compiled form has a generated `README.md` index and records with a `- Status: superseded by ...` line: the index is not a record, a superseded record is history, and brainstorming reads every file in the directory except `README.md` and skips a record whose status line says it was superseded.

## Reversing a decision

A design that reverses a recorded decision is architectural work and gets a spec. The session that reverses the decision deletes the old record in the same commit, and writes a new record if the new decision passes the three tests. Git history keeps the deleted record. Nothing marks a record as superseded.

## What happens to the plan and the spec

The finishing skill removes the plan from the tree once the full test suite is green, with `git rm`, in a commit of its own on the feature branch before any merge or push. Git history keeps the plan. The spec stays in the tree and is not edited once its work has finished. The steps are on the {doc}`../skills/finishing-a-development-branch` page.

## Why it works this way

Through release 6.20.0 a script compiled one record from every item of a spec's `## Decisions` list when a branch was finished, with notes drafted by a background subagent and a generated index. An audit of five weeks of use counted 128 records, 31 of which said that nothing had changed, and found that individual records were rarely opened. The practice on this page replaced it: fewer records, each short enough to read, written by the session that made the decision. The design is in {source}`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`, Decision 3 and Part 3.
