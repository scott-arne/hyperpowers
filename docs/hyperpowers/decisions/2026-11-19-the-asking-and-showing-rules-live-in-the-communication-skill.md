# The asking and showing rules live in the communication skill: core rules in its SKILL.md, details in `asking.md` and `showing.md` beside it

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 2)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**The asking and showing rules live in the communication skill: core rules
in its SKILL.md, details in `asking.md` and `showing.md` beside it.**
Eleven skills already carry a REQUIRED SUB-SKILL line for communication,
and such lines bound in 14 of 15 eval sessions where prose pointers bound
in 0 of 15, so the four rules that matter most are written in SKILL.md
itself and the sibling files hold the detail. Each behavior has one owner
whose file name says what it does. Brainstorming and finishing get
shorter, because their question and display text moves out. Rejected: a
new interface skill, because it needs a second REQUIRED SUB-SKILL line in
eleven skills, a slot in the skill listing and its own trigger evals, and
two required presentation skills would split ownership of one rule;
rules written at each decision point with only a shared viewer script,
because the rules would repeat in four places, drift, and each copy would
owe its own evidence. Decided by the human partner, 2026-11-19, after
raising skill length and knowing where to edit as the two concerns.

## What implementation changed

Shipped as written: the communication skill owns the rules, with `asking.md`, `showing.md` and `scripts/show` beside `SKILL.md`, and the contract test `tests/communication/test-communication-contract.sh` checks that each rule is present in its owner. One plan correction (2026-11-20, extended 2026-11-21): the asking rules and the showing rules are also stated in short form in the `using-hyperpowers` bootstrap, because treatment sessions mostly never loaded communication (2 of 10 in Stage 1 attempt 3). Communication stays the owner and keeps the detail. A PreToolUse guard on AskUserQuestion was added and then removed again within the same stage; it is not in the final diff. Deciding Together is no longer byte-pinned: the contract test checks sentences, since its closing paragraph changed.
