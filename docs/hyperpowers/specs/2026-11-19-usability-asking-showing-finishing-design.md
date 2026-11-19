# Usability: Asking, Showing, and Finishing the Work: Design

Date: 2026-11-19. Status: draft for review. Six usability requests from the
human partner, designed together and built as one plan in three stages.

## Problem

The human partner reported six frictions in daily use, on 2026-11-19:

1. Diffs arrive as long unified text in the chat. In Zed's agent panel the
   decision-records diff that finishing Step 4 must show verbatim becomes a
   narrow scroll (screenshot in the session); in a plain terminal it has no
   colour.
2. A cycle ends with a "still open" summary that nothing requires anyone to
   act on. Deferred minors sit in the SDD ledger, the final reviewer triages
   them, and whatever is left reaches the human partner only as hand-back
   prose. Development is not done until each item has a decision.
3. Questions ask the human partner to type 1, 2 or 3. Only brainstorming's
   "Deciding Together" section and SDD setup name the selection widget;
   finishing's merge menu is a numbered list answered in text.
4. Questions assume the reader followed every step that led to them. The
   communication skill's core principle says to write "for one reader who
   already has the context".
5. Large work is split into separate cycles, and the human partner types
   "Proceed with the next slice" between them. No skill says "slice": the
   split comes from brainstorming ("Each sub-project gets its own spec ->
   plan -> implementation cycle") and writing-plans ("suggest breaking this
   into separate plans"). Each cycle ends at finishing's merge menu, and the
   session stops.
6. Screenshots and other browser-viewable media are described in text or
   pasted as paths, though the brainstorming visual companion can display
   them.

## Decisions

1. **One spec and one plan in three stages, run start to finish.** The stages
   are asking (requests 3 and 4), showing (1 and 6), and finishing the work
   (2 and 5), in that order, because the later stages ask questions and open
   viewers through the rules the earlier ones add. Rejected: three separate
   spec, plan and build cycles, because that is the pause request 5 removes
   and the later designs would be made without what the first teaches; one
   spec with a merge per stage, because nothing needs to ship before the
   whole set is measured. Decided by the human partner, 2026-11-19.

2. **The asking and showing rules live in the communication skill: core rules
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

3. **Communication's core principle gives the reader the context they lack.**
   "Write for one reader who already has the context" becomes, in substance,
   "Write for one reader: give them the context they lack and nothing they
   already have." The rule against restating the reader's own notes stays.
   Rejected: keeping the line, because it licenses a question that assumes
   the reader followed every step behind it, which is request 4.

4. **A choice is asked with the harness's selection widget, after a short
   context paragraph.** In Claude Code that is AskUserQuestion; a numbered
   list is used only on a harness without a widget. The paragraph says what
   is decided and what the reader needs to know, and, when options lead to
   different outcomes, one line per option on what it buys and costs, then a
   recommendation with its reason. Each widget option restates its
   consequence in one line, because the widget may be all the human partner
   sees while it is open. Notes attached to an answer are read as the
   answer. Finishing's merge menu becomes a widget question with the same
   options. Rejected: leaving the widget to brainstorming and SDD setup,
   because the numbered menus are where request 3 came from.

5. **A diff longer than 40 lines opens in a viewer and the chat carries its
   stat.** A new script, `communication/scripts/show`, chooses the viewer:
   the configured `git difftool`, then VS Code (`code` on PATH), then Zed
   (`zed` on PATH), then a side-by-side page in the browser companion. It
   prints the viewer it used or `viewer=none`, and on `viewer=none` the full
   diff goes in the chat as it does today. Smaller diffs stay in the chat.
   Finishing's records step shows the staged diff through `show` and puts
   `git diff --cached --stat` in the message. This refines how the diff is
   displayed under the 2026-10-21 decision "The serial cost is the compiler
   and one commit, after the suite; the human review rides the finishing
   menu"; that decision's rule stands, since the human partner still sees
   the complete staged diff before the commit, opened in the same turn as
   the menu message. Rejected: a viewer plus the full diff in chat, because
   the chat stays as long as today; the companion page only, because it
   ignores the human partner's editor. Decided by the human partner,
   2026-11-19.

6. **Images and rendered pages open in the companion without asking, and
   its scripts stay in `skills/brainstorming/scripts`.** `show file
   <path>` places an image or HTML page in the companion, whose server
   already serves images. Other skills reach the scripts by relative path,
   as every skill already reaches `requesting-code-review/scripts/`.
   Brainstorming keeps its rule for when a design question is visual and its
   Red Flags row; its launch instructions move to `showing.md`, and
   `visual-companion.md` stays for mockups and click-to-choose screens.
   Rejected: moving the server into the communication skill, because the
   churn buys nothing the shared rule does not and makes upstream merges
   harder.

7. **Every open item gets a disposition before the merge menu.** A new
   finishing step, before Step 4, collects deferred minors the final review
   did not fix, findings its re-review left open, BLOCKED reports, and owed
   work the plan or spec names (a release, a live check). Each gets its
   context and a widget question: fix now, do after merge, defer, or
   dismiss. Fix-now items go to one fix wave, the tests, and one scoped
   re-review; an item still open afterwards returns with defer and dismiss
   only, so the step cannot loop. The merge menu is not shown until every
   item has an answer. Rejected: leaving the summary as prose, which is
   request 2.

8. **A deferred item is appended to `BACKLOG.md` at the repository root with
   a `Source:` link to its spec; specs get no Deferred section.** A spec is
   frozen once finish writes its records, so a deferred item kept there
   could never be closed or reworded, and the next design session reads the
   decisions index, not old specs. The backlog stays editable and sits beside
   items the human partner adds. In a repository without the file, the
   first deferral asks before creating it. A choice left out on purpose
   stays a rejected option in the spec's Decisions list. Rejected: a Deferred
   section in the spec, for the reasons above; a GitHub issue per item,
   because it publishes externally, needs confirmation each time, and fails
   without a GitHub remote. Decided by the human partner, 2026-11-19.

9. **Large work is one spec in parts and one plan in stages.** Brainstorming
   decomposes a large request into parts of one spec, and writing-plans
   writes one plan with `## Stage N: <name>` headings, tasks numbered across
   the plan, and the usual `Depends on:` lines. SDD's continuous-execution
   rule already carries it across stage boundaries. Separate plans remain
   for when the human partner asks for them and for slices run in parallel
   sessions, so the 2026-10-27 decision "A slice is a separate plan under one
   spec" stands. Rejected: keeping per-sub-project cycles, which is
   request 5.

10. **A brainstorm checkpoint exists only where the spec or the initial plan
    calls for one, and SDD runs it, amends the plan, and continues.** A
    checkpoint is a plan task whose heading begins `Checkpoint:` and which
    carries `**Kind:** checkpoint`; the stage's other tasks are written at
    the checkpoint and depend on it. The controller runs it itself through a
    new step file, `subagent-driven-development/checkpoint.md`: it asks the
    checkpoint's questions (legitimate hand-backs under the stop guard),
    presents a short design for approval, appends it to the spec with its
    Decisions items, writes the stage's tasks in writing-plans format, adds
    them with `sdd-state amend`, and continues without another prompt. SDD
    never adds a checkpoint. Brainstorming's rule that its only next step is
    writing-plans is untouched, because the procedure lives in SDD.
    Rejected: later stages left as outlines that SDD plans on arrival,
    because the design would be made without the human partner; a
    one-click continue at each stage boundary, because it keeps the pause
    request 5 removes. Decided by the human partner, 2026-11-19, with the
    rule that checkpoints are only where the spec or initial plan calls for
    them.

11. **Evidence: offline tests, and live before-and-after evals in three
    families at 10 sessions per arm, with regression runs.** The arms are
    released 6.19 and the branch head. The communication scenario and
    brainstorming's boundary scenarios run again because their tuned text
    changes. Rejected: 5 per arm, because three changes edit tuned text
    (communication's core principle, brainstorming's decomposition rule,
    finishing's diff rule) and a regression there would hide inside a small
    sample. Decided by the human partner, 2026-11-19.

## Design

### Stage 1: Asking

`skills/communication/SKILL.md` gains a short section, "Asking your human
partner", holding decisions 3 and 4 as four rules: the widget for a choice,
the context paragraph before it, the recommendation first, and a consequence
on each option. The core-principle line changes per decision 3.

`skills/communication/asking.md` (new) holds the detail: brainstorming's
"Deciding Together" section, moved without rewording; the open question,
which is asked as text with no widget; answers that come back with notes;
batching past the widget's four questions per call; the per-harness widget
names, with a numbered list where none exists.

`skills/brainstorming/SKILL.md` replaces "Deciding Together" with a one-line
pointer to `asking.md`. `skills/finishing-a-development-branch/SKILL.md`
asks its Step 4 menu through the widget, keeping the options' wording.
`skills/subagent-driven-development/setup.md` points at `asking.md`. The
harness reference files under `skills/using-hyperpowers/references/` name
each harness's widget, where they do not already.

### Stage 2: Showing

`skills/communication/SKILL.md` gains the viewer rule from decisions 5 and 6.

`skills/communication/scripts/show` (new, bash) has two forms:

- `show diff <git diff arguments>`: counts the diff's output lines; at 40
  or fewer it prints `viewer=inline` and the diff. Otherwise it tries, in
  order, `git difftool --dir-diff` when `diff.tool` is configured, `code
  --diff` per file (or a directory diff), `zed --diff`, then renders a
  side-by-side page into the companion's screen directory, starting the
  companion when it is not running. It prints one line,
  `viewer=<name> [url=<url>]`, or `viewer=none` with exit status 3.
- `show file <path>`: copies an image or HTML page into the companion and
  prints `viewer=companion url=<url>`, or `viewer=none`.

The diff page renderer is a small Node script with no dependencies beside
`show`, writing a companion content fragment. `skills/communication/showing.md`
(new) documents both forms, the chat summary (`git diff --stat` output plus a
sentence on what changed), and starting the companion for display only. The
launch text in brainstorming's Visual Companion section moves there; the
per-question rule and the Red Flags row stay in brainstorming.

Finishing Step 4 replaces "the message carries that command's output itself,
verbatim" with a call to `show diff --cached -- "${paths[@]}"` and the stat in
the message, the verbatim diff remaining the `viewer=none` fallback. The
re-stage after an accepted proposal does the same.

### Stage 3: Finishing the work

Finishing gains "Settle open items" before Step 4 (decision 7). Its sources
are the SDD ledger's `minor (deferred)` lines the final review did not
resolve, the re-review's open findings, BLOCKED reports, owed work named in
the plan or spec, and outside SDD whatever the session would list as still
open. Each item is presented per `asking.md`. Answers are written as they
arrive: a ledger line `open item: <n> <disposition>: <text>` in an SDD run,
so a compaction cannot lose them; outside SDD, the message that ends the step
lists them. Do-after-merge items run once the chosen merge option completes,
in the same session. Deferred items are appended to `BACKLOG.md` per
decision 8, in its existing shape (a dated `#` heading, the item, a
`Source:` line), and committed on the branch before the records commit.

`skills/brainstorming/SKILL.md` and its spec self-review replace the
sub-project rule with decision 9. `skills/writing-plans/SKILL.md` replaces
"suggest breaking this into separate plans" with the stage format and the
checkpoint task format of decision 10, and says a checkpoint is written only
where the spec calls for one.

`skills/subagent-driven-development/checkpoint.md` (new) is the procedure of
decision 10; the controller's step table in `SKILL.md` names it for a
claimed checkpoint task. `hp_plan_graph` in `sdd-common.sh` reads
`## Stage` headings (ignored for ordering, kept for the board) and
`**Kind:** checkpoint`. `skills/executing-plans/SKILL.md` gets one sentence
pointing an inline run at the same procedure.

### Assumptions

- Assumption: `git difftool`, `code --diff` and `zed --diff` launch a
  window from inside Claude Code's Bash sandbox, validate via a probe as
  stage 2's first task. If they do not, `show` tries the companion first
  inside the sandbox, so viewing a diff never prompts for permission.
- Assumption: the companion server can start from the sandbox and its
  `--open` reaches the browser, validate via the same probe. Where `--open`
  is blocked, the chat carries the URL as a link.
- Assumption: Codex, OpenCode, Pi and Antigravity each have or lack a
  selection widget as their reference files say, validate via reading each
  reference and the harness documentation in stage 1.

## Testing and Evidence

Offline, in the existing suites (`docs/testing.md` lists the set):

- `show`: viewer order with a stubbed PATH and `diff.tool`, the inline
  threshold, `viewer=none` and its exit status, `show file`.
- The renderer: a fixture diff renders added, removed and context lines on
  the correct sides, with HTML escaped.
- `hp_plan_graph`: stage headings, a checkpoint task, tasks depending on it,
  and an amendment adding a stage's tasks.
- Contract checks that each new rule is present in the file that owns it,
  and that the moved "Deciding Together" text is byte-identical to the
  original.
- `docs/site/` pages that list a changed file in `sources:` are re-read,
  fixed, and their `source-digest:` updated.

Live, in hyperpowers-evals, released 6.19 against the branch head, 10 sessions
per arm, evidence in `evals/evidence/2026-11-19-usability/`:

- Asking: a session facing a consequential choice; the judge checks the
  widget, the context paragraph, the recommendation and a consequence per
  option. Regression: the communication scenario of record.
- Showing: a finishing fixture with a long records diff (`show` called, the
  stat in chat, no pasted diff); a fixture presenting a screenshot (the
  companion opened).
- Finishing the work: a branch with deferred minors (every item answered
  before the menu); a two-stage plan (no stop at the boundary); a plan with
  a checkpoint (stops there, amends, continues). Regression: brainstorming's
  boundary scenarios against the clean-harness controls of record.

## Out of Scope

- Moving or restyling the companion server.
- Parallel tasks under one controller and the question relay, which stay
  deferred from the parallel-development spec.
- Starting the next plan automatically when the human partner asked for
  separate plans.
- Installing a diff tool or adding the Zed CLI to PATH; `show` uses what it
  finds.
