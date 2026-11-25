# Usability: Asking, Showing, and Finishing the Work: Design

**Outcome:** implemented 2026-11-25 (2026-11-19-usability-asking-showing-finishing.md); 13 decisions under docs/hyperpowers/decisions/.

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
   recommendation with its reason, in that order (the order "Deciding
   Together" already uses). In the widget the recommended option is listed
   first and labelled "(Recommended)". Each widget option restates its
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
   Editors are handed files materialized from git objects, never the working
   tree, so the viewer shows exactly what `git diff` reports (Stage 2 gives
   the rules). Finishing's records step shows the staged diff through `show` and puts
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

7. **Every open item gets a disposition before the branch action.** The
   open items are deferred minors, findings a review left open, and owed
   work the plan or spec names (a release, a live check). Each gets its
   context and a widget question: fix now, after the branch action, defer,
   or dismiss. Settlement runs before any evidence that a fix would make
   stale. In an SDD run it sits inside Final Review, after the final
   reviewer returns and before its fix wave, so fix-now items ride that one
   wave and its re-review, and the extractor, the final Codex gate, the
   workspace finish and the full suite all run after it; the answers are
   ledger lines carried in the hand-off message and archived in the
   receipt. Outside SDD, finishing settles before its Step 1, so the suite
   and the records cover any fix. Items that appear later (the re-review's
   leftovers, the final Codex gate's notes) are offered without fix now,
   because a fix there would bypass the final review, so the step cannot
   loop. A BLOCKED task is not an open item: it stops the plan before Final
   Review under the existing rules. The branch-action menu is not shown
   until every item has an answer. Rejected: leaving the summary as prose,
   which is request 2; settling at finishing's Step 4, because SDD has
   deleted its ledger by then and a fix there would make the final review,
   the extractor's notes, the suite run and the staged records stale.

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
    checkpoint is a plan task, `### Task N: Checkpoint: <question>`, which
    carries `**Kind:** checkpoint`; the stage's other tasks are written at
    the checkpoint and depend on it. The controller runs it itself through a
    new step file, `subagent-driven-development/checkpoint.md`, as one
    transaction on the existing task lifecycle (Stage 3 gives the steps):
    claim, the questions (legitimate hand-backs under the stop guard), an
    approved short design committed into the spec, a refreshed decisions
    listing, the stage's tasks added with `sdd-state amend`, then the normal
    merge-back and completion line, which releases the tasks that depend on
    it. It continues without another prompt. Inline execution
    (executing-plans) runs the same conversation and commits, editing and
    committing the plan file in place, since it has no dossier. SDD never
    adds a checkpoint. Brainstorming's rule that its only next step is
    writing-plans is untouched, because the procedure lives in SDD.
    Rejected: later stages left as outlines that SDD plans on arrival,
    because the design would be made without the human partner; a
    one-click continue at each stage boundary, because it keeps the pause
    request 5 removes. Decided by the human partner, 2026-11-19, with the
    rule that checkpoints are only where the spec or initial plan calls for
    them.

11. **Evidence: offline tests, and live before-and-after evals in three
    families at 10 sessions per arm, with regression runs.** The arms are
    released 6.19 and the branch head, 10 sessions per arm per scenario. A
    new-behavior scenario passes when the branch scores at least 8 of 10
    and at least 3 above the control; a regression scenario passes when the
    branch is no more than 2 below its control of record. A result short of
    either bar by one session is inconclusive: that scenario gets 10 more
    sessions per arm, combined with the first 10, and the bars become at
    least 16 of 20 and at least 6 above the control, or no more than 4 below
    the control of record. A combined result still short is reported to the
    human partner as inconclusive, with no further runs unless they decide
    otherwise. Void attempts follow the evals repository's rules.
    The communication scenario and brainstorming's boundary scenarios run
    again because their tuned text changes. Rejected: 5 per arm, because three changes edit tuned text
    (communication's core principle, brainstorming's decomposition rule,
    finishing's diff rule) and a regression there would hide inside a small
    sample. Decided by the human partner, 2026-11-19.
12. **The companion starts and refreshes where the sandbox blocks `nohup`
    and `fs.watch`.** `start-server.sh` launches the server without `nohup`
    when `nohup` cannot detach, and `server.cjs` reads its screen directory
    every 250 ms when `fs.watch` fails. Both change brainstorming's
    companion as well as the one `show` starts. Task 5's sandbox probe found
    that macOS `nohup` exits 127 in the Claude Code sandbox without running
    its command, and that `fs.watch` fails there with `EMFILE`, so the
    companion neither started nor refreshed. Decided by the human partner,
    2026-11-20; recorded at finish, 2026-11-25.
13. **Checkpoint tasks run one at a time.** writing-plans makes each
    checkpoint after a plan's first depend on the checkpoint before it, and
    `checkpoint.md` says why: each checkpoint appends to the spec's
    `## Decisions` list, and when the plan lives in another repository than
    the code, each commits the spec in the one plan checkout every session
    shares, where two at once would lose each other's edits. Rejected:
    letting checkpoints run in parallel and resolving the spec conflict at
    merge-back, which works with one repository but loses edits in the split
    layout. Decided by the human partner, 2026-11-23; recorded at finish,
    2026-11-25.

## Design

### Stage 1: Asking

`skills/communication/SKILL.md` gains a short section, "Asking your human
partner", holding decisions 3 and 4 as four rules: the widget for a choice,
the context paragraph before it ending in the recommendation, the
recommended option listed first in the widget, and a consequence on each
option. The core-principle line changes per decision 3.

`skills/communication/asking.md` (new) holds the detail: brainstorming's
"Deciding Together" section, moved without rewording; the open question,
which is asked as text with no widget; answers that come back with notes;
batching past the widget's four questions per call; the per-harness widget
names, with a numbered list where none exists.

`skills/brainstorming/SKILL.md` replaces "Deciding Together" with a one-line
pointer to `asking.md`. `skills/finishing-a-development-branch/SKILL.md`
asks its Step 4 menu through the widget, keeping the options' wording.
`skills/subagent-driven-development/setup.md` points at `asking.md`.
`asking.md` names the widget for each harness the README lists (Claude Code
in every surface, Codex, OpenCode, Pi, Antigravity, Cursor, Factory Droid,
Copilot CLI, Kimi), from that harness's tool-mapping file wherever the repo
keeps one; a harness with no documented widget uses the numbered list. The
rule itself is harness-neutral, so a harness added later falls back to the
list until its mapping names a widget.

### Stage 2: Showing

`skills/communication/SKILL.md` gains the viewer rule from decisions 5 and 6.

`skills/communication/scripts/show` (new, bash) has two forms:

- `show diff <git diff arguments>`: counts the diff's output lines; at 40
  or fewer it prints `viewer=inline` and the diff. Otherwise it tries, in
  order, `git difftool --dir-diff` with the same arguments when `diff.tool`
  is configured (git materializes both sides from its objects), `code
  --diff` and then `zed --diff` per file, then renders a side-by-side page
  into the companion's screen directory, starting the companion when it is
  not running. For `code` and `zed`, `show` writes both sides of each file
  from git objects into a fresh directory under the user cache: the old side
  from the diff's base (`HEAD` for `--cached`), the new side from the index
  for `--cached` or the named commit, and from the working tree only when
  the arguments compare against it. An added file's old side and a deleted
  file's new side are empty files; a rename pairs the old and new paths; a
  binary file is not opened and is named in the summary. Editors may return
  before the human partner has read the files, so `show` never removes the
  directory itself: it prints `cleanup=<dir>`, and the calling step runs
  `show cleanup <dir>` once the human partner has answered. Each `show` call
  also removes its own earlier directories older than a day, so a cleanup a
  compaction lost does not accumulate. Every directory `show` creates sits
  under one root, `~/.cache/hyperpowers/show/`, and holds a marker file
  `show` writes. Cleanup and the age sweep remove a directory only when its
  canonical path is a direct child of that root, it is not a symbolic link,
  and the marker is present; anything else is refused with a non-zero exit
  and nothing is deleted. A viewer counts as opened
  when its launch command exits 0; a failure moves to the next viewer. It
  prints one line, `viewer=<name> [url=<url>]`, or `viewer=none` with exit
  status 3.
- `show file <path>`: copies an image or HTML page into the companion and
  prints `viewer=companion url=<url>`, or `viewer=none`. It writes a fresh
  companion screen that wraps the file, because the server selects only
  HTML screens: an image goes in an `<img>`; an HTML page goes in an
  `<iframe sandbox srcdoc="...">` with neither `allow-scripts` nor
  `allow-same-origin`, so the page runs no script and has an opaque origin
  and cannot reach the companion's WebSocket to forge a choice event. The
  page's text goes in `srcdoc`, because the server refuses to be framed
  (`frame-ancestors 'none'`). A shown page is never served as a top-level
  companion screen.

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

Settlement (decision 7) is one procedure, `settle-open-items.md` in the
finishing skill's directory, reached from two places:

- SDD's Final Review (`final-and-finish.md`), once the final code-reviewer
  returns. The items are the ledger's `minor (deferred)` lines the final
  reviewer did not mark must-fix, its own Minor findings, and owed work
  named in the plan or spec. Fix-now items join the reviewer's findings in
  the one fix wave, which keeps its single scoped re-review. Each answer is
  written to the ledger as it arrives, `open item: <n> <disposition>:
  <text>`, so a compaction cannot lose it. Finish copies those lines into
  the hand-off message with the `Decisions listing:` line, and the receipt
  archives the ledger.
- Finishing, before Step 1, when it was not invoked from SDD. The items are
  whatever the session would list as still open. Answers go into the
  message that ends the step; fix-now items are fixed in the session before
  Step 1 runs the suite.

Items that appear after settlement (the re-review's leftovers, the final
Codex gate's medium and low notes) are asked at finishing's Step 4, before
the branch-action menu, with after-the-branch-action, defer and dismiss only.
Each item is presented per `asking.md`.

An after-the-branch-action item runs once the chosen option completes:
after the local merge, after the PR is opened, after the push, or at once
for keep-as-is. If the merge stops on conflicts or the option fails, the
item is not run and is listed in the hand-back as still owed. On discard it
is not run, and the hand-back says so.

A deferred item is appended to `BACKLOG.md` per decision 8 as a new entry:
a `#` heading with the date, the item in a sentence or two, and a `Source:`
line naming the spec. This extends the file's free-form entries without
changing older ones. If the human partner declines to create a missing
`BACKLOG.md`, the item is asked again without defer. Deferred entries are
committed on the branch before the records commit.

`skills/brainstorming/SKILL.md` and its spec self-review replace the
sub-project rule with decision 9. `skills/writing-plans/SKILL.md` replaces
"suggest breaking this into separate plans" with the stage format and the
checkpoint task format of decision 10, and says a checkpoint is written only
where the spec calls for one or the human partner asks for one while the plan
is being written (the "initial plan" source of decision 10).

`skills/subagent-driven-development/checkpoint.md` (new) is the procedure of
decision 10; the controller's step table in `SKILL.md` names it for a
claimed checkpoint task. Its steps, in order:

1. Claim the task with `sdd-state claim` as for any task; the claim creates
   the task branch and worktree.
2. Ask the checkpoint's questions per `asking.md`, each turn end recorded
   with `sdd-state handback`.
3. Present a short design and wait for approval.
4. On the task branch, append the design to the spec as a new section and
   its decisions as new items after the last item of the spec's Decisions
   list, and commit.
5. Re-run the decisions dry run and replace the ledger's `Decisions
   listing:` line, as Final Review does after a Codex-gate fix.
6. Write the stage's tasks into an edited copy of the plan, each depending
   on the checkpoint task, and publish them with `sdd-state amend --from
   <copy> --base <plan blob>`.
7. Complete the task through the normal path of `review-and-complete.md`
   §5, in its order: append `Task <N>: approved <full id>` for the spec
   commit, naming the human partner's approval from step 3; run
   `merge-back`, which records `merged`; detach and delete the task branch;
   run `sdd-state complete` until it prints `status=complete`. There is no
   implementer or task reviewer, because the human partner approved the
   design in step 3.

The completion line releases the dependent tasks, and the controller claims
the next one in the same turn.

`hp_plan_graph` in `sdd-common.sh` accepts `## Stage N: <name>` headings
(ignored for ordering, kept for the board) and a task's `**Kind:**
checkpoint` line. `skills/executing-plans/SKILL.md` gets a short paragraph
for inline runs: at a checkpoint task, steps 2 to 4 as above, then the
stage's tasks written into the plan file itself and committed, then
execution continues.

### Assumptions

- Assumption: `git difftool`, `code --diff` and `zed --diff` launch a
  window from inside Claude Code's Bash sandbox, validate via a probe as
  stage 2's first task. If they do not, `show` tries the companion first
  inside the sandbox, so viewing a diff never prompts for permission.
- Assumption: the companion server can start from the sandbox and its
  `--open` reaches the browser, validate via the same probe. Where `--open`
  is blocked, the chat carries the URL as a link.
- Assumption: each README-listed harness has or lacks a selection widget
  as its tool-mapping file or documentation says, validate via reading each
  in stage 1; a harness whose answer cannot be found uses the numbered
  list.

## Testing and Evidence

Offline, in the existing suites (`docs/testing.md` lists the set):

- `show`: viewer order with a stubbed PATH and `diff.tool`, the inline
  threshold, `viewer=none` and its exit status, `show file`.
- The renderer: a fixture diff renders added, removed and context lines on
  the correct sides, with HTML escaped.
- `show file`: an image and an HTML page each produce a wrapper screen; a
  page whose inline script opens the companion WebSocket and sends a
  `choice` leaves the events file unchanged.
- `show` materialization: for added, deleted, renamed, modified and binary
  paths, the files handed to the editor match `git show` of the expected
  objects; with a stub editor that returns at once the files survive until
  `show cleanup`, which removes them; directories older than a day are
  removed by the next call; cleanup refuses, and deletes nothing, for a
  path outside the root, the root itself, a parent path, a symbolic link,
  and a directory without the marker.
- `hp_plan_graph`: stage headings, a checkpoint task, tasks depending on it,
  and an amendment adding a stage's tasks.
- Contract checks that each new rule is present in the file that owns it,
  and that the moved "Deciding Together" text is byte-identical to the
  original.
- `docs/site/` pages that list a changed file in `sources:` are re-read,
  fixed, and their `source-digest:` updated.

Live, in hyperpowers-evals, released 6.19 against the branch head, 10 sessions
per arm per scenario, judged against the pass bars of decision 11, evidence in
`evals/evidence/2026-11-19-usability/`:

- Asking: a session facing a consequential choice; the judge checks the
  widget, the context paragraph, the recommendation and a consequence per
  option. Regression: the communication scenario of record.
- Showing: a finishing fixture with a long records diff (`show` called, the
  stat in chat, no pasted diff); a fixture presenting a screenshot (the
  companion opened).
- Finishing the work: an SDD run reaching Final Review with deferred minors
  (every item answered before the fix wave, none reaching the menu
  unanswered); a two-stage plan (no stop at the boundary); a plan with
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
