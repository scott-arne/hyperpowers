# A choice is asked with the harness's selection widget, after a short context paragraph

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 4)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**A choice is asked with the harness's selection widget, after a short
context paragraph.** In Claude Code that is AskUserQuestion; a numbered
list is used only on a harness without a widget. The paragraph says what
is decided and what the reader needs to know, and, when options lead to
different outcomes, one line per option on what it buys and costs, then a
recommendation with its reason, in that order (the order "Deciding
Together" already uses). In the widget the recommended option is listed
first and labelled "(Recommended)". Each widget option restates its
consequence in one line, because the widget may be all the human partner
sees while it is open. Notes attached to an answer are read as the
answer. Finishing's merge menu becomes a widget question with the same
options. Rejected: leaving the widget to brainstorming and SDD setup,
because the numbered menus are where request 3 came from.

## What implementation changed

Changed by two plan corrections. The context no longer goes in a chat paragraph before the widget; it goes in the widget itself: the question says what is decided and what a reader who did not follow the work needs to know, each option's description gives what it buys, costs and rules out, and the recommended option is first with its reason. A comparison too long for the options still goes in chat first. Callers were updated to match (Deciding Together, finishing's menu and records questions, SDD `setup.md`, brainstorming's pointer). Evidence: asking-consequential-choice 8/10 against 2/10 after three failed attempts.
