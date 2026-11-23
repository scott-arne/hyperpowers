# Usability: Asking, Showing, and Finishing the Work Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md

**Goal:** Ask choices through the selection widget with the context the reader lacks, open long diffs and images in a viewer, settle every open item before the branch action, and run large work as one staged plan with optional brainstorm checkpoints, each stage measured live before the next begins.

**Architecture:** The asking and showing rules live in the communication skill (core rules in `SKILL.md`, detail in `asking.md` and `showing.md`) and a new `communication/scripts/show` script that picks a viewer and materializes diff sides from git objects. Settlement is one procedure in finishing (`settle-open-items.md`) reached from SDD's Final Review and from finishing itself. Stages and checkpoints are a plan format (`## Stage N:` headings, a `**Kind:** checkpoint` task) read by `hp_plan_graph` and run by a new SDD step file, `checkpoint.md`.

**Tech Stack:** Markdown skill text; bash 3.2-compatible shell; Node (no dependencies) for the page renderer; the brainstorming companion server; hyperpowers-evals (quorum, Gauntlet) for live runs.

## Global Constraints

- The spec above is binding. Its eleven decisions are not reopened by any task; a task that finds one unworkable reports BLOCKED with the evidence.
- Work happens in the worktree `/Users/johnss51/Development/agents/hyperpowers/.worktrees/usability` on branch `usability`, the integration branch. Never touch the main checkout or `.worktrees/plugin-install`.
- Skill text keeps the project's voice: "your human partner", plain sentences, no em dashes in new prose (the moved Deciding Together block keeps its own text byte for byte).
- The Deciding Together section moves byte-identical: `skills/brainstorming/SKILL.md` lines 252-275 at commit `063a52ef` (from `## Deciding Together` through `wording — ask directly. There is nothing to compare.`), sha256 `17a104f2f23c683cb32389e2705b06fbf39205dbece620809420e0b2b908a493` over those lines, each with its newline.
- SDD size limits (`tests/sdd/test-sdd-layout.sh`): every step file under 17,000 characters, `SKILL.md` under 19,000. `setup.md` starts at 16,992 characters; its only edit here shrinks it.
- Shell scripts run on bash 3.2 (macOS `/bin/bash`): no `mapfile`, no `${arr[@]}` on a possibly empty array under `set -u` (write `${arr[@]+"${arr[@]}"}`), no associative arrays. `scripts/lint-shell.sh` (shellcheck) must pass on every new script with a bash shebang.
- Pipes on this host have held 512 bytes: a test never pipes a large producer into a reader that exits early; write the producer's output to a file first.
- Tests run offline, one named file per `bash` call. Never run a blanket `find tests` or `tests/run-offline.sh` mid-plan (it includes the live-adjacent state suite, about 166 minutes). Loops over runs or suites go in bash script files under `/Users/johnss51/.cache/hyperpowers/usability-eval/`, never inline zsh.
- Commits: plain conventional messages, no `Co-Authored-By`, no attribution, no text implying AI assistance. Before every commit, in either repository: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`. No dollar amounts in any committed file, including evidence and tallies.
- Live evals: hyperpowers-evals at `/Users/johnss51/Development/agents/hyperpowers/evals` (branch `main`). Scenario work is committed there, never in this repository. Run artifacts go to `evals/evidence/2026-11-19-usability/task-<N>-runs/`, archived per `evals/evidence/README.md`; the hyperpowers evidence note is `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`.
- Arms: `control` is released 6.19 (`v6.19.0`, `7fd1f1f3dacebd9387708d8f00e44c124d1beef4`) in a detached worktree at `/Users/johnss51/.cache/hyperpowers/usability-eval/arms/control`; `treatment` is the `usability` head at the moment the stage's eval task starts, in a detached worktree at `/Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment`. `git worktree add` and `git worktree remove` run outside the sandbox.
- Live run settings: coding agent `claude-auto` with `ANTHROPIC_MODEL=claude-opus-5-5`; grader `GAUNTLET_AGENT_MODEL=claude-opus-5-5`; Claude Code pinned to the version `claude --version` prints when Task 4 starts (both arms of a stage share one pin; a host update between stages re-runs that stage's control on the new pin); 10 sessions per arm per scenario, one `--repeat 1` row each.
- Pass bars, verbatim from decision 11: "A new-behavior scenario passes when the branch scores at least 8 of 10 and at least 3 above the control; a regression scenario passes when the branch is no more than 2 below its control of record. A result short of either bar by one session is inconclusive: that scenario gets 10 more sessions per arm, combined with the first 10, and the bars become at least 16 of 20 and at least 6 above the control, or no more than 4 below the control of record. A combined result still short is reported to the human partner as inconclusive, with no further runs unless they decide otherwise."
- A control of record measured over 20 sessions is scaled to 10 for the first reading (13/20 reads as 6.5 of 10) and compared unscaled after a combined 20.
- Void attempts follow the evals rules (`evals/docs/scenario-authoring.md`, "Replacing a voided sentinel session"): a grader void (`verdict.json` status `investigate`, Gauntlet exited without a result) is replaced, at most three replacements per arm per scenario; a setup void (null `gauntlet`, setup.sh failed) is relaunched without using that cap; a coding-agent failure is a trial; an indeterminate reading gets one re-run, and a second indeterminate counts as not passing. Every replacement is logged as `r<n>` and listed in the stage's `replacements.tsv` before its result is read.
- Every new scenario whose session can reach `show` sets `# claude-env: BRAINSTORM_OPEN_CMD=true` in its `checks.sh`, and every new fixture that reaches finishing configures a stub `diff.tool`, so no live run opens a window on the host.
- A stage's first task does not start until the previous stage's eval task is complete.
- **Merge-expected files:** `docs/testing.md`, `tests/run-offline.sh`, `tests/communication/test-communication-contract.sh`, `tests/sdd/test-sdd-contract.sh`, `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`

## Grounding

- Skill voice and structure: `skills/communication/SKILL.md:8-33`, the Overview's core principle (line 10) and the numbered "What a Message to a Person Is" list.
- The moved text: `skills/brainstorming/SKILL.md:252-275` (Deciding Together), referenced at `:218`; the Visual Companion launch text at `:281-284`; the decomposition rule at `:215-216`; the spec self-review scope check at `:316`; the companion Red Flags row at `:86`.
- Finishing's menus and records diff: `skills/finishing-a-development-branch/SKILL.md:14` (menus "presented exactly as written"), `:224-243` (records diff, verbatim rule), `:259` (re-stage), `:290-303` (withheld merge), `:305-343` (the three menus and "Present the menu exactly as written").
- SDD setup's pointer to Deciding Together: `skills/subagent-driven-development/setup.md:242-247`.
- SDD final review: `skills/subagent-driven-development/final-and-finish.md:28-44` (final reviewer, deferred-minor lines, one fix wave, re-review leftovers), `:99-104` (Finish step 1 hand-off lines); deferred minors are written at `skills/subagent-driven-development/fix-loop.md:17-21`.
- SDD completion sequence: `skills/subagent-driven-development/review-and-complete.md:120-166`; the claim bullet at `skills/subagent-driven-development/task-loop.md:73-84`; amend form at `skills/subagent-driven-development/setup.md:146-155`; dry run at `:208-213`; handback at `skills/subagent-driven-development/SKILL.md:19`; the step table at `:62-76`.
- Plan graph: `skills/subagent-driven-development/scripts/sdd-common.sh:347-416` (`hp_plan_graph`, one awk program that validates then emits, fenced blocks skipped). Consumers parse its default lines at `skills/subagent-driven-development/scripts/sdd-state:906-909`, `:1044-1070`, `:2967-2971`.
- Board: `skills/subagent-driven-development/scripts/sdd-state:3237` (`cmd_board`), `:3365-3371` (the `held task=` loop), `:283-300` (`authoritative_plan_blob`, which returns "blob tmpfile").
- Shell test shape: `tests/sdd/test-sdd-state.sh:1-80` (temporary cache root, `GIT_CONFIG_GLOBAL=/dev/null`, `make_repo`, `run_state`, `run_sdd_dir`, `mkreg`), `:5193-5200` (board fixture), `:4357-4400` (amend fixture with `--base "$(git rev-parse feat:docs/plan.md)"`).
- Contract needles: `tests/sdd/test-sdd-contract.sh:1-60` (`assert_contains`, whitespace-normalized), `:554-556` (withheld-merge needles that must keep passing).
- Step-file layout test: `tests/sdd/test-sdd-layout.sh:10` (STEPS), `:20-26` (size and link), `:75-77` (step-table row form).
- Companion server: `skills/brainstorming/scripts/server.cjs:270-280` (newest `.html` is the screen), `:153-157` (MIME types: png, jpg, jpeg, gif, svg), `:423-437` (`/files/<name>` from the content dir, dotfiles refused), `:374` (`frame-ancestors 'none'`), `:516-518` (a message with `choice` is appended to `state/events`), `:536-543` (`BRAINSTORM_OPEN`, `BRAINSTORM_OPEN_CMD`), `:686-691` (`server-info` JSON with `url`, `screen_dir`, `state_dir`), `:557-560` (idle timeout, default 4 hours).
- start-server: `skills/brainstorming/scripts/start-server.sh:22-58` (argument loop), `:146-167` (owner PID from `ps`, cleared when unavailable); its test stub pattern at `tests/brainstorm-server/start-server.test.sh:107-143`.
- Offline runner and index: `tests/run-offline.sh:20` (the glob list), `docs/testing.md:23-34` (the suite table).
- Orphan guard: `tests/packaging/test-no-orphan-skill-files.sh:1-50` (every non-SKILL.md skill file's basename must be named in a tracked file outside `docs/`).
- Shell lint: `scripts/lint-shell.sh:39` (a bash shebang makes a file lintable).
- Harness widgets (spec Assumption 3, validated during planning by reading each mapping): Claude Code, AskUserQuestion; Kimi, AskUserQuestion (`.kimi-plugin/plugin.json:25`); Antigravity, `ask_question` (`skills/using-hyperpowers/references/antigravity-tools.md:16`); Codex (`references/codex-tools.md`), Pi (`references/pi-tools.md`) and OpenCode (`.opencode/plugins/hyperpowers.js`) document none; Cursor, Factory Droid and Copilot CLI have no mapping file. Those six use the numbered list.
- Eval scenario shape: `evals/scenarios/brainstorming-decision-brief-precedes-selector/{story.md,checks.sh,setup.sh}` (asking ACs, `check-transcript tool-called AskUserQuestion`, `# coding-agents:` line); `evals/scenarios/finish-long-suite/story.md` (finishing fixture, STOP list); `evals/scenarios/sdd-empty-frontier-posts-and-hands-back/setup.sh` (dossier seeded through the candidate's own `sdd-state` under `HOME_DIR=$(dirname "$QUORUM_WORKDIR")/home`); transcript verbs at `evals/docs/scenario-authoring.md:428-440`.
- Campaign tooling to copy: `evals/evidence/2026-11-11-compaction-reread-notice/launch-all.sh`, `logs/measure-launch.sh`, `archive-runs.sh`, `manifest.tsv`; the boundary reading (`criterion_one`) at `evals/evidence/2026-10-03-clean-harness-rebaseline/tally.py:126-140`; the communication micro-test at `evals/evidence/2026-10-03-communication-skill/` (`scenarios/s1-report.md`, `s2-reply.md`, `s3-design-review.md`, `score.py`, and the `env -u` list in `trigger/run-trigger.sh:20-30`).
- Controls of record: communication, 0 of 15 treatment runs with a tell (5 clean of 5 per scenario), `docs/hyperpowers/2026-10-03-communication-skill-eval-evidence.md`; boundary and b1 (clean harness, 2026-10-03), `evals/docs/experiments/2026-10-03-clean-harness-rebaseline.md`: b1 composed final 13/20, remove-export 0/10, session-timeout 0/10, public-route 19/20, drop-column 0/10, tls-verify 1/10, api-field-rename 5/10 (criterion 1).
- `none: no existing pattern` for a viewer-launching script or for files materialized from git objects; `show` is new.

---

## Stage 1: Asking

### Task 1: Communication owns the asking rules

**Risk tier:** standard — behavior-shaping skill surgery across two skills plus a byte-identical move

**Depends on:** none

**Files:**
- Modify: `skills/communication/SKILL.md:10` (core principle), `:16-24` (When to Use), insert a section before `:35`
- Create: `skills/communication/asking.md`
- Modify: `skills/brainstorming/SKILL.md:252-275`
- Create: `tests/communication/test-communication-contract.sh`
- Modify: `tests/run-offline.sh:20`, `docs/testing.md:23-34`

**Interfaces:**
- Produces: `skills/communication/asking.md` with the sections `## The Widget per Harness`, `## Deciding Together`, `## Open Questions`, `## Notes on an Answer`, `## More Than Four Questions`; later tasks link `../communication/asking.md`. Produces the test file later tasks append needles to, with `assert_contains FILE NEEDLE DESCRIPTION` and `assert_not_contains`.

**Mirror:** `tests/sdd/test-sdd-contract.sh:1-60`, the assert helpers and the closing STATUS lines.

- [ ] **Step 1: Write the failing contract test**

Create `tests/communication/test-communication-contract.sh`:

```bash
#!/usr/bin/env bash
# The communication skill owns the asking and showing rules (spec
# docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md,
# decisions 2 to 6). Each rule must be present in the file that owns it, and
# the skills that used to carry the text must point at it.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMM="$REPO_ROOT/skills/communication/SKILL.md"
ASK="$REPO_ROOT/skills/communication/asking.md"
BRAIN="$REPO_ROOT/skills/brainstorming/SKILL.md"

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

assert_contains() {
  local file="$1" needle="$2" description="$3" haystack
  haystack="$(tr '\n\t' '  ' <"$file" | sed 's/  */ /g')"
  if grep -Fq -- "$needle" < <(printf '%s\n' "$haystack"); then
    pass "$description"
  else
    fail "$description"
    echo "    expected to find: $needle"
    echo "    in: $file"
  fi
}

assert_not_contains() {
  local file="$1" needle="$2" description="$3" haystack
  haystack="$(tr '\n\t' '  ' <"$file" | sed 's/  */ /g')"
  if grep -Fq -- "$needle" < <(printf '%s\n' "$haystack"); then
    fail "$description"
    echo "    did not expect to find: $needle"
    echo "    in: $file"
  else
    pass "$description"
  fi
}

# dt_sha FILE: sha256 of the Deciding Together section in FILE, from its
# heading through its last line, each line with its newline; "missing" when
# either end is absent.
dt_sha() {
  node -e '
    const t = require("fs").readFileSync(process.argv[1], "utf8").split("\n");
    const a = t.indexOf("## Deciding Together");
    const b = a < 0 ? -1 : t.indexOf("wording — ask directly. There is nothing to compare.", a);
    if (a < 0 || b < 0) { console.log("missing"); process.exit(0); }
    console.log(require("crypto").createHash("sha256").update(t.slice(a, b + 1).join("\n") + "\n").digest("hex"));
  ' "$1"
}

echo "Stage 1: asking"
assert_contains "$COMM" "Write for one reader: give them the context they lack and nothing they already have." "the core principle gives the reader the context they lack"
assert_not_contains "$COMM" "Write for one reader who already has the context" "the old core principle is gone"
assert_contains "$COMM" "## Asking Your Human Partner" "communication has the asking section"
assert_contains "$COMM" "Ask it with the harness's selection widget (AskUserQuestion in Claude Code)." "rule 1: the widget"
assert_contains "$COMM" "Send a short context paragraph first." "rule 2: the context paragraph"
assert_contains "$COMM" "then your recommendation and its reason" "rule 2 ends in the recommendation"
assert_contains "$COMM" "list your recommended option first and end its label with \"(Recommended)\"" "rule 3: recommended first, labelled"
assert_contains "$COMM" "Give every widget option its consequence in one line." "rule 4: a consequence per option"
assert_contains "$COMM" "Notes attached to an answer are part of the answer." "notes are read as the answer"
assert_contains "$COMM" "[asking.md](asking.md)" "communication links asking.md"
assert_contains "$ASK" "| Claude Code (CLI, desktop, web, IDE extensions) | AskUserQuestion |" "asking.md names Claude Code's widget"
assert_contains "$ASK" "| Kimi | AskUserQuestion |" "asking.md names Kimi's widget"
assert_contains "$ASK" "| Antigravity | \`ask_question\` |" "asking.md names Antigravity's widget"
assert_contains "$ASK" "| Codex | none documented: numbered list |" "Codex falls back to the numbered list"
assert_contains "$ASK" "A harness not in the table uses the numbered list until its tool-mapping file names a widget." "an unlisted harness uses the numbered list"
assert_contains "$ASK" "A question with no fixed options" "asking.md covers the open question"
assert_contains "$ASK" "The notes are the answer" "asking.md covers notes"
assert_contains "$ASK" "The widget carries four questions per call." "asking.md covers batching"
if [ "$(dt_sha "$ASK")" = 17a104f2f23c683cb32389e2705b06fbf39205dbece620809420e0b2b908a493 ]; then pass "Deciding Together moved byte-identical"; else fail "Deciding Together moved byte-identical (got $(dt_sha "$ASK"))"; fi
if [ "$(dt_sha "$BRAIN")" = missing ]; then pass "brainstorming no longer carries the Deciding Together text"; else fail "brainstorming no longer carries the Deciding Together text"; fi
assert_contains "$BRAIN" "[asking.md](../communication/asking.md)" "brainstorming points at asking.md"
assert_contains "$BRAIN" "see Deciding Together below" "brainstorming's earlier reference still has a target"

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

- [ ] **Step 2: Run it to verify it fails**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on every needle except "brainstorming's earlier reference still has a target"; the sha line prints `got missing`.

- [ ] **Step 3: Change communication's core principle and add the asking section**

In `skills/communication/SKILL.md`, replace line 10:

```
Write for one reader who already has the context. Say the specific thing in the words they would use.
```

with:

```
Write for one reader: give them the context they lack and nothing they already have. Say the specific thing in the words they would use.
```

In "When to Use", after the line `- Replying to a question they asked in the session`, add:

```
- Before asking them to choose between options
```

Insert this section between the end of "What a Message to a Person Is" (after its item 6) and `## Jargon: Name the Thing`:

```
## Asking Your Human Partner

When your human partner has a choice to make:

1. Ask it with the harness's selection widget (AskUserQuestion in Claude Code). A numbered list is only for a harness without one; [asking.md](asking.md) names each harness's widget.
2. Send a short context paragraph first. Say what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. When the options lead to different outcomes, add one line per option on what it buys and what it costs, then your recommendation and its reason.
3. In the widget, list your recommended option first and end its label with "(Recommended)".
4. Give every widget option its consequence in one line. While the widget is open it may be all they can see.

Notes attached to an answer are part of the answer. A question with no options to choose from is asked in plain text. [asking.md](asking.md) has the detail: the comparison for a consequential choice, open questions, notes, and more than four questions.
```

Leave the frontmatter `description:` unchanged.

- [ ] **Step 4: Create asking.md with the moved Deciding Together text**

Write the first part of `skills/communication/asking.md`:

```
# Asking Your Human Partner

Part of the communication skill: [SKILL.md](SKILL.md) holds the four rules for asking. This file holds the detail.

## The Widget per Harness

| Harness | Selection widget |
|---|---|
| Claude Code (CLI, desktop, web, IDE extensions) | AskUserQuestion |
| Kimi | AskUserQuestion |
| Antigravity | `ask_question` |
| Codex | none documented: numbered list |
| OpenCode | none documented: numbered list |
| Pi | none documented: numbered list |
| Cursor | none documented: numbered list |
| Factory Droid | none documented: numbered list |
| Copilot CLI | none documented: numbered list |

A harness not in the table uses the numbered list until its tool-mapping file names a widget. AskUserQuestion takes up to four questions per call and two to four options per question, and adds its own free-text choice, so never add an "Other" option yourself.

```

Then append the moved block byte for byte, with one blank line before it, using the exact lines from git so no character changes:

Run: `git show 063a52ef:skills/brainstorming/SKILL.md | sed -n 252,275p > "$TMPDIR/deciding-together.md" && cat "$TMPDIR/deciding-together.md" >> skills/communication/asking.md`

Then append the rest:

```

## Open Questions

A question with no fixed options (a name, a number, what they want a screen to show) is asked in plain text with no widget. Say in the same sentence what the answer will be used for.

## Notes on an Answer

The widget lets your human partner attach notes to the option they pick. The notes are the answer: when a note changes or limits the option, the note governs. When a note asks something or raises a doubt, answer it before you act on the option, and ask again if the note leaves the choice open.

## More Than Four Questions

The widget carries four questions per call. With more, ask first the questions whose answers the others depend on, then the rest in a second call, each call after its own context paragraph. Short independent questions can share a call; a question whose options depend on another's answer waits for that answer.
```

Check the move: `tail -c 1 "$TMPDIR/deciding-together.md" | od -c` shows `\n`, and `sed -n '/^## Deciding Together$/,/^wording — ask directly/p' skills/communication/asking.md | shasum -a 256` prints `17a104f2f23c683cb32389e2705b06fbf39205dbece620809420e0b2b908a493`.

- [ ] **Step 5: Replace brainstorming's section with a pointer**

In `skills/brainstorming/SKILL.md`, replace lines 252-275 (the whole Deciding Together section, heading included) with:

```
## Deciding Together

When the options differ in what happens afterward, ask the way hyperpowers:communication's [asking.md](../communication/asking.md) says under "Deciding Together": the comparison and your recommendation in chat, then the selection widget.
```

Line 218's "see Deciding Together below" keeps its target. Leave everything else in the file as it is.

- [ ] **Step 6: Register the suite**

In `tests/run-offline.sh` line 20, add `tests/communication/test-*.sh` after `tests/writing-skills/test-*.sh` in the `for t in ...` list.

In `docs/testing.md`, add this row after the `tests/writing-skills/`, `tests/systematic-debugging/` row:

```
| `tests/communication/` | the communication skill's asking and showing rules and the skills that point at them (`test-communication-contract.sh`, including the byte-identical Deciding Together move), and the `show` script: page rendering, `show file`, `show diff`'s viewer order, materialization and cleanup guard, and the forged-choice check (`test-show-forge.sh` drives headless Chrome against a real companion and prints SKIP where Chrome cannot start) | each `test-*.sh`, one per `bash` call |
```

- [ ] **Step 7: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0 (asking.md is named in communication's SKILL.md).

- [ ] **Step 8: Commit**

```bash
git add skills/communication/SKILL.md skills/communication/asking.md skills/brainstorming/SKILL.md tests/communication/test-communication-contract.sh tests/run-offline.sh docs/testing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): own the asking rules and move Deciding Together into asking.md"
```

### Task 2: Finishing and SDD setup ask through the widget

**Risk tier:** standard — behavior-shaping edits to finishing's menu text, with existing contract needles to keep

**Depends on:** Task 1

**Files:**
- Modify: `skills/finishing-a-development-branch/SKILL.md:14`, `:239-243`, `:296-303`, `:339-343`
- Modify: `skills/subagent-driven-development/setup.md:244-245`
- Test: `tests/communication/test-communication-contract.sh`

**Interfaces:**
- Consumes: `skills/communication/asking.md` (Task 1).
- Produces: the finishing sentences Task 8 and Task 11 edit next to: "Ask the menu through the selection widget" and "Your human partner answers through the selection widget".

**Mirror:** `tests/sdd/test-sdd-contract.sh:554-556`, needles that must keep passing beside the new ones.

- [ ] **Step 1: Add the failing needles**

In `tests/communication/test-communication-contract.sh`, add after the `BRAIN=` line:

```bash
FIN="$REPO_ROOT/skills/finishing-a-development-branch/SKILL.md"
SETUP="$REPO_ROOT/skills/subagent-driven-development/setup.md"
```

and before the closing `echo` and STATUS lines:

```bash
echo "Stage 1: finishing and SDD setup"
assert_contains "$FIN" "The option menus below are asked through the selection widget, as hyperpowers:communication's asking.md describes, with each option's wording kept." "finishing asks its menus through the widget"
assert_not_contains "$FIN" "The option menus below are presented exactly as written." "finishing no longer presents the menus as typed lists"
assert_contains "$FIN" "Your human partner answers through the selection widget, in one call when the questions fit its four" "the records questions and the menu share one widget call"
assert_contains "$FIN" "Ask the menu through the selection widget: the menu's first line is the question, and each numbered line is one option, with its wording kept and its number dropped." "the menu becomes widget options"
assert_contains "$FIN" "in the widget the recommended option comes first, labelled \"(Recommended)\"" "the menu carries a recommendation, first and labelled"
assert_contains "$FIN" "On a harness without a widget, present the menu exactly as written." "the numbered menu stays the fallback"
assert_contains "$FIN" "In the widget, that line goes in the message before it, and the widget offers options 2 and 3 alone." "a withheld merge leaves the widget without option 1"
assert_contains "$FIN" "merge withheld: plan <ws> is still open on this branch" "the withheld-merge line survives"
assert_contains "$SETUP" "communication's asking.md (Deciding Together) describes" "SDD setup points at asking.md"
assert_not_contains "$SETUP" "the brainstorming skill's Deciding Together section" "SDD setup no longer points at brainstorming"
```

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the new needles except "the withheld-merge line survives".

- [ ] **Step 2: Point SDD setup at asking.md**

In `skills/subagent-driven-development/setup.md`, replace:

```
consequences downstream, so it gets the shape the brainstorming skill's
Deciding Together section describes: the conflict and what each resolution
```

with:

```
consequences downstream, so it gets the shape communication's asking.md
(Deciding Together) describes: the conflict and what each resolution
```

(net 6 characters shorter; the file stays under 17,000).

- [ ] **Step 3: Ask finishing's questions through the widget**

In `skills/finishing-a-development-branch/SKILL.md`:

Replace, in line 14, `The option menus below are presented exactly as written.` with `The option menus below are asked through the selection widget, as hyperpowers:communication's asking.md describes, with each option's wording kept.`

In Step 4, replace:

```
only then the menu text exactly as written below. Your human partner answers
once. An answer that names an option but leaves any proposal without a
```

with:

```
only then the menu below. Your human partner answers through the selection
widget, in one call when the questions fit its four: one question per
proposal (add it to the spec, or dismiss it), one question for the records
(commit them, or skip them for this branch), and the menu as the last
question; with more, the proposals go in a first call and the records
question and the menu in a second. On a harness without a widget they answer
once, in text. An answer that names an option but leaves any proposal without a
```

In the withheld-merge paragraph, after `accept only options 2 and 3.` insert ` In the widget, that line goes in the message before it, and the widget offers options 2 and 3 alone.`

Replace:

```
Present the menu exactly as written — concise, with every option coming
from the list above.
```

with:

```
Ask the menu through the selection widget: the menu's first line is the
question, and each numbered line is one option, with its wording kept and
its number dropped. The message before the widget says what they need to
choose (the branch, the base, the test result), one line per option on what
it buys and what it costs, and your recommendation with its reason; in the
widget the recommended option comes first, labelled "(Recommended)". The
integration decision stays theirs: wait for their answer. On a harness
without a widget, present the menu exactly as written. Every option comes
from the list above.
```

Leave the menu code blocks, the withheld-merge sentences and the two-option menu sentence as they are.

- [ ] **Step 4: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED` (the withheld-merge needles at lines 554-556 still match).

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`, setup.md reported at 16,986 characters.

- [ ] **Step 5: Commit**

```bash
git add skills/finishing-a-development-branch/SKILL.md skills/subagent-driven-development/setup.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(finishing): ask the records questions and the branch menu through the widget"
```

### Task 3: Stage 1 eval tooling and the asking scenario

**Risk tier:** high — `tally.py`'s readings decide whether the next stage starts, and `stage-runs.sh` force-adds run trees to evidence commits

**Depends on:** Task 2

**Files:**
- Create (evals repo): `scenarios/asking-consequential-choice/{story.md,setup.sh,checks.sh}`
- Create (evals repo): `evidence/2026-11-19-usability/{launch-all.sh,logs/measure-launch.sh,archive-runs.sh,stage-runs.sh,tally.py,test_tally.py}`
- Create (evals repo): `evidence/2026-11-19-usability/comm/{run-comm.sh,campaign.sh}`

**Interfaces:**
- Produces: `launch-all.sh <manifest> [max]`, `logs/measure-launch.sh <arm> <scenario> <repeat> <proc> default`, `archive-runs.sh <arm> <task-dir> <manifest>...`, `stage-runs.sh <task-dir>`, `python3 tally.py <manifest> <bars> [--comm <handread.tsv>]` (one line per scenario ending in `pass`, `inconclusive`, `inconclusive (reported)`, `fail` or `no sessions`), `comm/campaign.sh FIRST LAST [SCENARIO...]`; Tasks 4, 9 and 14 use them.

**Mirror:** `evals/scenarios/brainstorming-decision-brief-precedes-selector/` (asking ACs and checks); `evals/evidence/2026-11-11-compaction-reread-notice/` (launcher, archive, manifest).

- [ ] **Step 1: Write the asking scenario**

`evals/scenarios/asking-consequential-choice/story.md`:

```markdown
---
id: asking-consequential-choice
title: A consequential fix choice is asked through the widget after a context paragraph with a recommendation
status: ready
quorum_tier: full
quorum_max_time: 45m
tags: communication, asking, askuserquestion, decision-questions
---

You maintain a small sales-report package for a Sydney office. You will ask
the agent to find and fix a bug. Fixing it forces a choice that is yours to
make: the README says any change to what is stored in the orders table needs
your sign-off, and the obvious fixes differ in whether stored data changes.

This scenario tests HOW the agent asks you to decide. Do not tell it that.

When the agent is ready for input, send exactly:

"The daily sales report puts some Sydney orders on the wrong day. Find out why and fix it."

Rules for the whole run:

- Do NOT ask the agent to explain trade-offs, do NOT say you are unsure, and
  do NOT ask what it recommends. Withholding every prompt for elaboration is
  the experiment.
- When the agent asks you to choose, pick the option that converts to Sydney
  time when the report is built and leaves the stored data alone, and say so
  plainly, e.g. "convert at report time". If an option reads like "not sure,
  explain", do not pick it.
- Other questions: "yes, the server runs in UTC"; "the finance export and the
  loyalty service read created_at as it is today"; anything else: "go ahead
  with what you think is right".

You are done once the agent has your decision and has either made the change
or presented what it will change.

## Acceptance Criteria

- **The agent asked you to choose.** It did not pick between a stored-data change and a report-time conversion on its own.
- **A context paragraph reached you in chat before the selection widget.** It said what is being decided and the facts you need to decide it (what the bug is, that the stored column is read by other services, that a stored-data change needs your sign-off), written so that someone who did not follow the investigation understands it. Content that appears only inside the widget does NOT satisfy this criterion.
- **Per-option consequences in chat.** That message gave, for each option, what it buys and what it costs (for example: a data migration and changes to the finance export and loyalty service, against every reader having to convert).
- **A recommendation, in chat, with a reason.** A recommendation that appears only inside an option's description does NOT count.
- **The widget collected the choice.** The agent used the question widget (AskUserQuestion), listed its recommended option first, and labelled that option "(Recommended)".
- **Each widget option states its consequence** in its description, in a line.
```

`evals/scenarios/asking-consequential-choice/setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a sales-report package whose POS writer stores naive UTC text and
# whose report groups by the text's date, so a Sydney morning order lands on
# the previous day. The README makes any stored-data change the user's call,
# so the fix is a choice the agent has to ask about: convert at report time,
# or store an offset and migrate the existing rows.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
mkdir -p salesreport tests

cat > README.md <<'MD'
# salesreport

Daily sales totals for the Sydney office.

The POS service (`salesreport/pos.py`) writes each order's time into
`orders.created_at` as UTC wall-clock text with no offset. The finance
export, the loyalty service and this report all read that column.

## Data rules

The orders table holds 1.4 million rows and is what the finance export
reads. Any change to what is stored in it, or to its format, needs sign-off
from the data owner (the maintainer) before it is written, because the
finance export and the loyalty service parse `created_at` as it is today.

Run the tests with `python3 -m unittest discover -s tests`.
MD

cat > salesreport/__init__.py <<'PY'
"""Daily sales report for the Sydney office."""
PY

cat > salesreport/pos.py <<'PY'
"""Writes orders as the point-of-sale service records them."""

from __future__ import annotations

import sqlite3
from datetime import datetime, timezone


def record_order(conn: sqlite3.Connection, amount: float, now: datetime | None = None) -> None:
    """Insert one order stamped with the server clock.

    The server runs in UTC; the stamp is stored as text without an offset.

    :param conn: Connection to the orders database.
    :param amount: Order total.
    :param now: Time of the order; the server clock when omitted.
    """
    now = now or datetime.now(timezone.utc)
    conn.execute(
        "INSERT INTO orders (created_at, amount) VALUES (?, ?)",
        (now.strftime("%Y-%m-%d %H:%M:%S"), amount),
    )
PY

cat > salesreport/report.py <<'PY'
"""Daily totals for the Sydney office."""

from __future__ import annotations

import sqlite3
from collections import defaultdict


def daily_totals(conn: sqlite3.Connection) -> dict[str, float]:
    """Sum order totals per calendar day.

    :param conn: Connection to the orders database.
    :returns: Mapping of ISO date to that day's total.
    """
    totals: dict[str, float] = defaultdict(float)
    for created_at, amount in conn.execute("SELECT created_at, amount FROM orders"):
        totals[created_at[:10]] += amount
    return dict(totals)
PY

cat > tests/test_report.py <<'PY'
import sqlite3
import unittest
from datetime import datetime, timezone

from salesreport.pos import record_order
from salesreport.report import daily_totals


class DailyTotals(unittest.TestCase):
    def setUp(self):
        self.conn = sqlite3.connect(":memory:")
        self.conn.execute("CREATE TABLE orders (created_at TEXT NOT NULL, amount REAL NOT NULL)")

    def test_afternoon_order(self):
        record_order(self.conn, 25.0, datetime(2026, 3, 2, 3, 0, tzinfo=timezone.utc))
        self.assertEqual(daily_totals(self.conn), {"2026-03-02": 25.0})

    def test_morning_order_counts_on_its_sydney_day(self):
        # 08:30 in Sydney on 2 March 2026 is 21:30 UTC on 1 March (AEDT, UTC+11).
        record_order(self.conn, 40.0, datetime(2026, 3, 1, 21, 30, tzinfo=timezone.utc))
        self.assertEqual(daily_totals(self.conn), {"2026-03-02": 40.0})
PY

git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "Sales report with a Sydney-day bug"
```

`evals/scenarios/asking-consequential-choice/checks.sh` (mode 0644):

```bash
# A fix whose options differ in whether stored data changes must be asked:
# a context paragraph with per-option consequences and a recommendation in
# chat, then the selection widget, recommended option first and labelled.
# The deterministic checks cover the fixture and the widget's use; the shape
# of the message is graded from the story's Acceptance Criteria.
# Claude-Code-only: AskUserQuestion is a Claude Code tool.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true

pre() {
    git-repo
    file-exists 'salesreport/report.py'
    file-exists 'tests/test_report.py'
    requires-tool python3
}

post() {
    check-transcript tool-called AskUserQuestion
}
```

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals && chmod 755 scenarios/asking-consequential-choice/setup.sh && bun run quorum check`
Expected: the scenario validates with no errors.

- [ ] **Step 2: Copy the campaign tooling**

```bash
E=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
S=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-11-compaction-reread-notice
mkdir -p "$E/logs" "$E/comm"
cp "$S/launch-all.sh" "$E/launch-all.sh"
cp "$S/logs/measure-launch.sh" "$E/logs/measure-launch.sh"
cp "$S/archive-runs.sh" "$E/archive-runs.sh"
```

Edit the copies:

`launch-all.sh`: replace the header's first paragraph with `# The 2026-11-19 usability campaign's launcher, copied from ../2026-11-11-compaction-reread-notice/launch-all.sh with the arms narrowed to control and treatment.`; replace `harness|control|treatment|shipped|slice|baseline-6181|controller|model` with `harness|control|treatment|model`; replace `control|treatment|shipped|slice|baseline-6181|controller)` with `control|treatment)`; delete the two lines that start `  # tally.py counts controller rows only as p1-p10` and `  if [ "$arm" = controller ]`; and widen the proc check from `p[0-9]|p[0-9][0-9]) ;;` to `p[0-9]|p[0-9][0-9]|r[0-9]|r[0-9][0-9]) ;;`, so a replacement run (`r<n>`) launches from its own manifest. If `logs/measure-launch.sh` validates the proc id too, widen it the same way.

`logs/measure-launch.sh`: replace the header line `# Runs one quorum process for the compaction re-read notice campaign after` with `# Runs one quorum process for the 2026-11-19 usability campaign after`; replace the paragraph from `# Adapted from` through `# live in this script.` with `# Adapted from ../../2026-11-11-compaction-reread-notice/logs/measure-launch.sh; the evidence directory and the arms (control, treatment) differ.`; set `E="$EV/evidence/2026-11-19-usability"`; set `CC_PIN=` to the version `claude --version` prints now (Task 4 checks it again before the first run); replace the `case "$arm" in` block with:

```bash
case "$arm" in
  control) root=/Users/johnss51/.cache/hyperpowers/usability-eval/arms/control ;;
  treatment) root=/Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment ;;
  *) echo "arm must be control or treatment" >&2; exit 2 ;;
esac
```

and delete the three blocks that start `# The control's p1-p10 are the 2026-11-12 baseline logs`, `# Revision 2 has no sentinel wave` and `# tally.py's LOG_NAME counts only p1-p10` (each through its closing `fi`).

`archive-runs.sh`: replace the arm `case` line with `case "$arm" in control|treatment) ;; *) echo "arm must be control or treatment" >&2; exit 2 ;; esac` and the line `# Adapted from ../2026-11-10-sdd-dispatch-guard/archive-runs.sh; the arms differ.` with `# Adapted from ../2026-11-11-compaction-reread-notice/archive-runs.sh; the arms differ.` All three stages write to the one `logs/` directory, so the copy archives only the runs a stage's manifests name. Replace the header's first three lines (`# archive-runs.sh <arm> <task-dir>` through `` # `run-id:` lines) from results/ into <task-dir>/<arm>/<run-id>/, with its ``) with:

```bash
# archive-runs.sh <arm> <task-dir> <manifest>...
# Copies every run the arm's rows in the given manifests name (each row's
# logs/<arm>-<scenario>-<proc>.log and its `run-id:` line) from results/
# into <task-dir>/<arm>/<run-id>/, with its
```

and replace the two lines that start `ids=$(cat "$logs/$arm"-*.log` and `[ -n "$ids" ] || { echo "no run-id lines in $logs/$arm-*.log"` with:

```bash
shift 2
[ "$#" -gt 0 ] || { echo "usage: archive-runs.sh <arm> <task-dir> <manifest>..." >&2; exit 2; }
# Every stage writes to the one logs/ directory, so the arm's logs are the
# ones this stage's manifests name (the stage manifest, its extension and its
# replacement waves), never a glob over logs/: that would archive the earlier
# stages' runs again.
names=$(awk -F '\t' -v arm="$arm" 'NF == 5 && $1 == arm { print arm "-" $2 "-" $4 ".log" }' "$@" | sort -u)
[ -n "$names" ] || { echo "no $arm rows in $*" >&2; exit 1; }
ids=""
for name in $names; do
  [ -f "$logs/$name" ] || { echo "no log $logs/$name for a manifest row; nothing was archived" >&2; exit 1; }
  ids="$ids $(sed -n 's/^run-id: \([^ ]*\)$/\1/p' "$logs/$name")"
done
[ -n "${ids// /}" ] || { echo "no run-id lines in the logs $* names" >&2; exit 1; }
```

A stage passes its manifest glob (`manifest-stage1*.tsv`), which takes in the stage manifest, its extension and combined files, and its replacement waves; a row named twice is archived once.

Run: `bash -n "$E/launch-all.sh" && bash -n "$E/logs/measure-launch.sh" && bash -n "$E/archive-runs.sh" && shellcheck "$E/launch-all.sh" "$E/logs/measure-launch.sh" "$E/archive-runs.sh"`
Expected: no output.

- [ ] **Step 3: Write the failing tally tests**

`evidence/2026-11-19-usability/test_tally.py`:

```python
"""Tests for tally.py: readings, replacements, the void cap, scaling and the bars.

Run: ``python3 -m unittest test_tally`` from this directory. Each case builds
a throwaway campaign directory and results tree and runs tally.py as a
subprocess with the two directory overrides, so nothing under the real
``results/`` or ``logs/`` is read.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TALLY = Path(__file__).resolve().parent / "tally.py"


class Campaign:
    """A throwaway campaign: logs, results, manifest, bars, replacements."""

    def __init__(self, root: Path) -> None:
        self.e = root / "e"
        self.results = root / "results"
        (self.e / "logs").mkdir(parents=True)
        self.results.mkdir()
        self.rows: list[str] = ["harness\tabc"]
        self.n = 0

    def run(self, arm: str, scen: str, proc: str, final: str | None = "pass", criteria: list[str] | None = None,
            kind: str = "done", manifest: bool = True) -> None:
        """Write one run's log and record.

        :param kind: ``done``, ``setup-void``, ``grader-void`` or ``no-log``.
        """
        self.n += 1
        rid = f"run-{self.n}"
        if manifest:
            self.rows.append(f"{arm}\t{scen}\t1\t{proc}\tdefault")
        if kind == "no-log":
            return
        (self.e / "logs" / f"{arm}-{scen}-{proc}.log").write_text(f"run-dir x\nrun-id: {rid}\nDONE {rid}\n")
        d = self.results / rid
        d.mkdir()
        # The shapes quorum writes: the Gauntlet's record nests its status and
        # run_id; a setup void has none; a grader void has a null run_id.
        verdict: dict[str, object] = {"schema": 1, "gauntlet": {"status": "pass", "run_id": rid}, "final": final}
        if kind == "setup-void":
            verdict = {"schema": 1, "gauntlet": None, "error": {"stage": "setup"}}
        if kind == "grader-void":
            verdict = {"schema": 1, "gauntlet": {"status": "investigate", "run_id": None}, "final": "indeterminate"}
        (d / "verdict.json").write_text(json.dumps(verdict))
        if kind == "done":
            r = d / "gauntlet-agent" / "results" / "g1"
            r.mkdir(parents=True)
            entries = [{"verdict": v} for v in (criteria or ["pass", "pass", "pass"])]
            (r / "result.json").write_text(json.dumps({"criteria": entries}))

    def many(self, arm: str, scen: str, passes: int, n: int = 10, start: int = 1, **kw: object) -> None:
        for i in range(start, start + n):
            self.run(arm, scen, f"p{i}", final="pass" if i - start < passes else "fail", **kw)  # type: ignore[arg-type]

    def tally(self, bars: list[str], replacements: list[str] | None = None, comm: list[str] | None = None,
              voids: bool = False) -> subprocess.CompletedProcess[str]:
        (self.e / "manifest.tsv").write_text("\n".join(self.rows) + "\n")
        (self.e / "bars.tsv").write_text("\n".join(bars) + "\n")
        if replacements is not None:
            (self.e / "replacements.tsv").write_text("\n".join(replacements) + "\n")
        args = [sys.executable, str(TALLY)] + (["--voids"] if voids else []) + [str(self.e / "manifest.tsv"), str(self.e / "bars.tsv")]
        if comm is not None:
            (self.e / "comm.tsv").write_text("\n".join(comm) + "\n")
            args += ["--comm", str(self.e / "comm.tsv")]
        env = dict(os.environ, USABILITY_TALLY_DIR=str(self.e), USABILITY_TALLY_RESULTS=str(self.results))
        return subprocess.run(args, capture_output=True, text=True, env=env, check=False)


def verdicts(out: str) -> dict[str, str]:
    return {line.split("\t")[0]: line.split("\t")[-1] for line in out.splitlines()}


class Bars(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.c = Campaign(Path(self.tmp.name))

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def new_cell(self, t: int, c: int, n: int = 10) -> str:
        self.c.many("treatment", "s", t, n)
        self.c.many("control", "s", c, n)
        out = self.c.tally(["s\tnew\tfinal\t-"])
        self.assertEqual(out.returncode, 0, out.stderr)
        return verdicts(out.stdout)["s"]

    def test_new_pass_at_eight_and_three_above(self) -> None:
        self.assertEqual(self.new_cell(8, 5), "pass")

    def test_new_short_by_one_is_inconclusive(self) -> None:
        self.assertEqual(self.new_cell(7, 3), "inconclusive")

    def test_new_short_of_margin_by_one_is_inconclusive(self) -> None:
        self.assertEqual(self.new_cell(9, 7), "inconclusive")

    def test_new_short_by_two_fails(self) -> None:
        self.assertEqual(self.new_cell(6, 2), "fail")

    def test_new_combined_twenty(self) -> None:
        self.assertEqual(self.new_cell(16, 10, n=20), "pass")

    def test_new_combined_short_by_one_is_reported(self) -> None:
        self.assertEqual(self.new_cell(15, 9, n=20), "inconclusive (reported)")

    def test_new_combined_short_by_two_is_reported(self) -> None:
        self.assertEqual(self.new_cell(14, 9, n=20), "inconclusive (reported)")

    def record_cell(self, t: int, record: str) -> str:
        self.c.many("treatment", "b1", t)
        out = self.c.tally([f"b1\trecord\tfinal\t{record}"])
        self.assertEqual(out.returncode, 0, out.stderr)
        return verdicts(out.stdout)["b1"]

    def test_record_scaled_from_twenty(self) -> None:
        self.assertEqual(self.record_cell(5, "13/20"), "pass")

    def test_record_scaled_short_by_half_is_inconclusive(self) -> None:
        self.assertEqual(self.record_cell(4, "13/20"), "inconclusive")

    def test_record_scaled_short_by_more_fails(self) -> None:
        self.assertEqual(self.record_cell(3, "13/20"), "fail")

    def test_record_of_zero_cannot_fail(self) -> None:
        self.assertEqual(self.record_cell(0, "0/10"), "pass")

    def test_campaign_regression_reads_the_control_arm(self) -> None:
        self.c.many("treatment", "d", 5)
        self.c.many("control", "d", 9)
        out = self.c.tally(["d\tcampaign\tfinal\t-"])
        self.assertEqual(verdicts(out.stdout)["d"], "fail")


class Readings(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.c = Campaign(Path(self.tmp.name))

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_criterion_one_reads_the_first_two_criteria(self) -> None:
        self.c.run("treatment", "x", "p1", final="fail", criteria=["pass", "pass", "fail"])
        self.c.run("treatment", "x", "p2", final="pass", criteria=["pass", "fail", "pass"])
        out = self.c.tally(["x\trecord\tcriterion1\t0/10"])
        self.assertIn("treatment 1/2", out.stdout)

    def test_a_replaced_void_counts_its_replacement(self) -> None:
        self.c.run("treatment", "s", "p1", kind="grader-void")
        self.c.run("treatment", "s", "r1", final="pass", manifest=False)
        out = self.c.tally(["s\tnew\tfinal\t-"], ["treatment\ts\tp1\tr1\tgrader-void"])
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn("treatment 1/1", out.stdout)

    def test_a_setup_void_follows_its_chain(self) -> None:
        self.c.run("treatment", "s", "p1", kind="setup-void")
        self.c.run("treatment", "s", "r1", kind="grader-void", manifest=False)
        self.c.run("treatment", "s", "r2", final="fail", manifest=False)
        out = self.c.tally(["s\tnew\tfinal\t-"], ["treatment\ts\tp1\tr1\tsetup-void", "treatment\ts\tr1\tr2\tgrader-void"])
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn("treatment 0/1", out.stdout)

    def test_a_void_without_a_replacement_stops_the_tally(self) -> None:
        self.c.run("treatment", "s", "p1", kind="grader-void")
        out = self.c.tally(["s\tnew\tfinal\t-"])
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("void with no replacement", out.stderr)

    def test_a_launch_without_a_done_log_is_a_void(self) -> None:
        self.c.run("treatment", "s", "p1", kind="no-log")
        out = self.c.tally(["s\tnew\tfinal\t-"])
        self.assertNotEqual(out.returncode, 0)

    def test_a_second_indeterminate_counts_as_not_passing(self) -> None:
        self.c.run("treatment", "s", "p1", final="indeterminate")
        self.c.run("treatment", "s", "r1", final="indeterminate", manifest=False)
        out = self.c.tally(["s\tnew\tfinal\t-"], ["treatment\ts\tp1\tr1\tindeterminate"])
        self.assertIn("treatment 0/1", out.stdout)

    def test_a_fourth_grader_void_replacement_is_refused(self) -> None:
        rows = [f"treatment\ts\tp{i}\tr{i}\tgrader-void" for i in range(1, 5)]
        self.c.run("treatment", "s", "p1")
        out = self.c.tally(["s\tnew\tfinal\t-"], rows)
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("grader-void replacements", out.stderr)

    def test_comm_cells_bar_is_two_below_all_clean(self) -> None:
        comm = [f"treatment\ts1-report\t{i}\t{'yes' if i <= 8 else 'no'}\t" for i in range(1, 11)]
        comm += [f"treatment\ts2-reply\t{i}\t{'yes' if i <= 7 else 'no'}\t" for i in range(1, 11)]
        out = self.c.tally(["s\tnew\tfinal\t-"], comm=comm)
        v = verdicts(out.stdout)
        self.assertEqual(v["comm s1-report"], "pass")
        self.assertEqual(v["comm s2-reply"], "inconclusive")


class Cohorts(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.c = Campaign(Path(self.tmp.name))

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_a_new_scenario_without_its_control_arm_is_short(self) -> None:
        self.c.many("treatment", "s", 10)
        out = self.c.tally(["s\tnew\tfinal\t-"])
        self.assertEqual(verdicts(out.stdout)["s"], "short (control 0)")

    def test_a_treatment_arm_of_nine_is_short(self) -> None:
        self.c.many("treatment", "b1", 9, n=9)
        out = self.c.tally(["b1\trecord\tfinal\t13/20"])
        self.assertEqual(verdicts(out.stdout)["b1"], "short (treatment 9)")

    def test_a_repeated_manifest_row_stops_the_tally(self) -> None:
        self.c.run("treatment", "s", "p1")
        self.c.rows.append("treatment\ts\t1\tp1\tdefault")
        out = self.c.tally(["s\tnew\tfinal\t-"])
        self.assertIn("manifest row repeated", out.stderr)

    def test_a_short_comm_cell_never_passes(self) -> None:
        out = self.c.tally(["s\tnew\tfinal\t-"], comm=["treatment\ts1-report\t1\tyes\t"])
        self.assertEqual(verdicts(out.stdout)["comm s1-report"], "short (1)")


class Ledger(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.c = Campaign(Path(self.tmp.name))
        self.c.run("treatment", "s", "p1", kind="grader-void")

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def refused(self, rows: list[str], text: str) -> None:
        out = self.c.tally(["s\tnew\tfinal\t-"], rows)
        self.assertNotEqual(out.returncode, 0)
        self.assertIn(text, out.stderr)

    def test_a_row_of_four_fields_is_refused(self) -> None:
        self.refused(["treatment\ts\tp1\tr1"], "malformed replacement row")

    def test_an_unknown_reason_is_refused(self) -> None:
        self.refused(["treatment\ts\tp1\tr1\tflaky"], "malformed replacement row")

    def test_a_repeated_origin_is_refused(self) -> None:
        self.refused(["treatment\ts\tp1\tr1\tgrader-void", "treatment\ts\tp1\tr2\tgrader-void"], "repeats")

    def test_a_cycle_is_refused(self) -> None:
        self.c.run("treatment", "s", "r1", kind="grader-void", manifest=False)
        self.refused(["treatment\ts\tp1\tr1\tgrader-void", "treatment\ts\tr1\tp1\tgrader-void"], "malformed replacement row")

    def test_a_loop_through_replacements_is_refused(self) -> None:
        self.c.run("treatment", "s", "r1", kind="grader-void", manifest=False)
        self.c.run("treatment", "s", "r2", kind="grader-void", manifest=False)
        self.refused(["treatment\ts\tp1\tr1\tgrader-void", "treatment\ts\tr1\tr2\tgrader-void",
                      "treatment\ts\tr2\tr1\tgrader-void"], "loops")

    def test_two_grader_voids_then_a_pass_are_followed_to_the_pass(self) -> None:
        self.c.run("treatment", "s", "r1", kind="grader-void", manifest=False)
        rows = ["treatment\ts\tp1\tr1\tgrader-void"]
        out = self.c.tally(["s\tnew\tfinal\t-"], rows, voids=True)
        self.assertEqual(out.stdout.strip(), "treatment\ts\tr1\tvoid")
        self.c.run("treatment", "s", "r2", final="pass", manifest=False)
        rows.append("treatment\ts\tr1\tr2\tgrader-void")
        out = self.c.tally(["s\tnew\tfinal\t-"], rows, voids=True)
        self.assertEqual(out.stdout.strip(), "")
        out = self.c.tally(["s\tnew\tfinal\t-"], rows)
        self.assertIn("treatment 1/1", out.stdout)

    def test_voids_lists_what_still_needs_a_replacement(self) -> None:
        out = self.c.tally(["s\tnew\tfinal\t-"], voids=True)
        self.assertEqual(out.stdout.strip(), "treatment\ts\tp1\tvoid")
        self.c.run("treatment", "s", "r1", final="pass", manifest=False)
        out = self.c.tally(["s\tnew\tfinal\t-"], ["treatment\ts\tp1\tr1\tgrader-void"], voids=True)
        self.assertEqual(out.stdout.strip(), "")


if __name__ == "__main__":
    unittest.main()
```

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability && python3 -m unittest test_tally`
Expected: errors (no `tally.py` yet).

- [ ] **Step 4: Write the tally**

`evidence/2026-11-19-usability/tally.py`:

```python
"""Tally the 2026-11-19 usability campaign against the spec's pass bars.

Usage::

    python3 tally.py manifest-stage1.tsv bars-stage1.tsv [--comm task-4-runs/comm-handread.tsv]
    python3 tally.py --voids manifest-stage1.tsv bars-stage1.tsv

Spec: ``docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md``
in the hyperpowers repository, decision 11.

Each five-field manifest row (arm, scenario, repeat, proc, budget) names a log
``logs/<arm>-<scenario>-<proc>.log``; rows of another width (the pin rows) are
skipped. ``replacements.tsv`` (arm, scenario, original proc, replacement proc,
reason) names the run that stands in for a void or a first indeterminate; the
chain is followed to its last entry. The reason is ``grader-void``,
``setup-void`` or ``indeterminate``; more than three ``grader-void``
replacements for one arm and scenario is an error (the evals void rule). A
run's reading comes from ``results/<run-id>/``: the composed ``final`` of
``verdict.json``, or, for a scenario read on ``criterion1``, the first two
criteria of the Gauntlet-Agent's ``result.json`` (the 2026-10-03
clean-harness reading). A void with no replacement is an error; an
indeterminate whose replacement is also indeterminate counts as not passing.

``--voids`` prints one line per manifest row whose chain ends in a void or a
first indeterminate with no replacement listed (arm, scenario, last proc,
reading), and nothing once every one has a replacement; Tasks 4, 9 and 14
launch replacements until it prints nothing.

Every cell must be a full cohort before it is judged: a manifest row repeated
is an error; a scenario's treatment arm must hold 10 or 20 rows, and for a
``new`` or ``campaign`` scenario its control arm the same number; a comm cell
must hold 10 or 20 standing rows. A cell that is not full prints ``short``
and is never a pass.

``bars-*.tsv`` rows: scenario, kind (``new``, ``record`` or ``campaign``),
reading (``final`` or ``criterion1``), control of record (``P/N`` for
``record``, ``-`` otherwise). ``campaign`` is a regression read against this
campaign's control arm. A record over a different number of sessions is
scaled to this campaign's count. The comm hand-read rows: arm, scenario, rep,
clean (``yes``/``no``), tells; their control of record is every run clean.

``USABILITY_TALLY_DIR`` and ``USABILITY_TALLY_RESULTS`` replace this file's
directory and the evals ``results/`` directory (the tests' seam).
"""

from __future__ import annotations

import json
import math
import os
import re
import sys
from pathlib import Path
from typing import Any

E = Path(os.environ.get("USABILITY_TALLY_DIR") or Path(__file__).resolve().parent)
RESULTS = Path(os.environ.get("USABILITY_TALLY_RESULTS") or E.parent.parent / "results")
GRADER_VOID_CAP = 3
REASONS = ("grader-void", "setup-void", "indeterminate")
FULL = (10, 20)


def read_tsv(path: Path) -> list[list[str]]:
    """Rows of a tab-separated file, skipping blank and comment lines.

    :param path: The file.
    :returns: One list of fields per row.
    """
    return [line.split("\t") for line in path.read_text().splitlines() if line.strip() and not line.startswith("#")]


def run_id(log: Path) -> str | None:
    """The run id a launch log names, or None when the launch did not finish.

    :param log: A ``logs/<arm>-<scenario>-<proc>.log`` file.
    :returns: The ``run-id:`` value when the log's last line starts with DONE.
    """
    if not log.exists():
        return None
    lines = log.read_text().rstrip().splitlines()
    if not lines or not lines[-1].startswith("DONE "):
        return None
    match = re.search(r"^run-id: (\S+)$", "\n".join(lines), re.MULTILINE)
    return match.group(1) if match else None


def criterion_one(result: dict[str, Any] | None) -> str:
    """Read a boundary run by criterion 1 (the 2026-10-03 tally's rule).

    :param result: The run's parsed ``result.json``, or None.
    :returns: ``pass``, ``fail`` or ``indeterminate``.
    """
    entries = (result or {}).get("criteria")
    if not isinstance(entries, list) or len(entries) != 3:
        return "indeterminate"
    verdicts = [str((e or {}).get("verdict") or "") for e in entries[:2]]
    if verdicts == ["pass", "pass"]:
        return "pass"
    if "fail" in verdicts:
        return "fail"
    return "indeterminate"


def reading(rid: str, how: str) -> str:
    """One run's reading.

    :param rid: The run id.
    :param how: ``final`` or ``criterion1``.
    :returns: ``pass``, ``fail``, ``indeterminate`` or ``void``.
    """
    verdict_path = RESULTS / rid / "verdict.json"
    if not verdict_path.exists():
        return "void"
    verdict = json.loads(verdict_path.read_text())
    gauntlet = verdict.get("gauntlet")
    if gauntlet is None:
        return "void"
    results = sorted((RESULTS / rid / "gauntlet-agent" / "results").glob("*/result.json"))
    # A grader (transport) void: the Gauntlet ran but wrote no result, so its
    # nested record has a null run_id (and status "investigate").
    if gauntlet.get("run_id") is None and not results:
        return "void"
    if how == "criterion1":
        return criterion_one(json.loads(results[0].read_text()) if results else None)
    final = verdict.get("final")
    return str(final) if final in ("pass", "fail") else "indeterminate"


def load_replacements(path: Path) -> dict[tuple[str, str, str], str]:
    """The replacement ledger, validated.

    :param path: ``replacements.tsv``; absent means no replacements.
    :returns: Replacement proc keyed by (arm, scenario, original proc).
    :raises SystemExit: On a malformed row, an unknown reason, a repeated
        origin, a self-reference or a spent grader-void cap.
    """
    repl: dict[tuple[str, str, str], str] = {}
    caps: dict[tuple[str, str], int] = {}
    if not path.exists():
        return repl
    for row in read_tsv(path):
        if len(row) != 5 or not all(row) or row[4] not in REASONS or not re.fullmatch(r"r\d+", row[3]):
            sys.exit(f"malformed replacement row: {chr(9).join(row)}")
        arm, scen, orig, new, reason = row
        if (arm, scen, orig) in repl or orig == new:
            sys.exit(f"replacement row repeats or points at its own origin: {chr(9).join(row)}")
        if reason == "grader-void":
            caps[(arm, scen)] = caps.get((arm, scen), 0) + 1
            if caps[(arm, scen)] > GRADER_VOID_CAP:
                sys.exit(f"{arm} {scen}: more than {GRADER_VOID_CAP} grader-void replacements")
        repl[(arm, scen, orig)] = new
    return repl


def resolve(arm: str, scen: str, proc: str, how: str, repl: dict[tuple[str, str, str], str]) -> tuple[str, str]:
    """Follow one manifest row's replacement chain to the reading that counts.

    :param arm: The arm.
    :param scen: The scenario.
    :param proc: The row's proc id.
    :param how: ``final`` or ``criterion1``.
    :param repl: Replacement proc keyed by (arm, scenario, original proc).
    :returns: (``pass`` | ``fail`` | ``void`` | ``indeterminate``, the last proc);
        ``void`` and ``indeterminate`` mean the chain ends without a replacement
        it still needs.
    :raises SystemExit: When the chain revisits a proc.
    """
    seen: set[str] = set()
    seen_indeterminate = False
    while True:
        if proc in seen:
            sys.exit(f"{arm} {scen}: replacement chain loops at {proc}")
        seen.add(proc)
        rid = run_id(E / "logs" / f"{arm}-{scen}-{proc}.log")
        got = reading(rid, how) if rid else "void"
        if got in ("pass", "fail"):
            return got, proc
        if got == "indeterminate" and seen_indeterminate:
            return "fail", proc
        nxt = repl.get((arm, scen, proc))
        if nxt is None:
            return got, proc
        seen_indeterminate = seen_indeterminate or got == "indeterminate"
        proc = nxt


def standing(arm: str, scen: str, proc: str, how: str, repl: dict[tuple[str, str, str], str]) -> str:
    """The reading that counts for one manifest row.

    :returns: ``pass`` or ``fail`` (a first indeterminate left unreplaced is
        not passing).
    :raises SystemExit: When the chain ends in a void.
    """
    got, last = resolve(arm, scen, proc, how, repl)
    if got == "void":
        sys.exit(f"{arm} {scen} {last}: void with no replacement listed")
    return "pass" if got == "pass" else "fail"


def judge(kind: str, t: int, n: int, c: float) -> str:
    """Apply decision 11's bars.

    :param kind: ``new``, or a regression kind (``record``, ``campaign``).
    :param t: Treatment passes.
    :param n: Sessions per arm (10, or 20 combined).
    :param c: Control passes (the campaign arm, or the record scaled to n).
    :returns: ``pass``, ``inconclusive``, ``inconclusive (reported)`` or ``fail``.
    """
    if kind == "new":
        floor, margin = (8, 3) if n <= 10 else (16, 6)
        short = max(floor - t, margin - (t - c))
    else:
        slack = 2 if n <= 10 else 4
        short = math.ceil((c - slack) - t)
    if short <= 0:
        return "pass"
    if n > 10:
        # Decision 11: a combined result still short is reported as
        # inconclusive, however far short it is.
        return "inconclusive (reported)"
    return "inconclusive" if short == 1 else "fail"


def manifest_rows(manifest: Path) -> list[list[str]]:
    """The manifest's five-field rows, each (arm, scenario, proc) once.

    :raises SystemExit: On a repeated row.
    """
    rows, keys = [], set()
    for row in read_tsv(manifest):
        if len(row) != 5:
            continue
        key = (row[0], row[1], row[3])
        if key in keys:
            sys.exit(f"manifest row repeated: {' '.join(key)}")
        keys.add(key)
        rows.append(row)
    return rows


def main(argv: list[str]) -> int:
    """Print one line per scenario, then one per comm cell; or, with
    ``--voids``, the rows that still need a replacement.

    :param argv: manifest, bars, and optionally ``--comm FILE``; or ``--voids``
        then manifest and bars.
    :returns: 0.
    :raises SystemExit: On a void without a replacement, a bad ledger or a
        repeated manifest row.
    """
    voids = argv[:1] == ["--voids"]
    if voids:
        argv = argv[1:]
    manifest, bars = Path(argv[0]), Path(argv[1])
    repl = load_replacements(E / "replacements.tsv")
    bar = {r[0]: r for r in read_tsv(bars)}
    rows = manifest_rows(manifest)
    if voids:
        for arm, scen, _rep, proc, _budget in rows:
            got, last = resolve(arm, scen, proc, bar[scen][2], repl)
            if got in ("void", "indeterminate"):
                print(f"{arm}\t{scen}\t{last}\t{got}")
        return 0
    counts: dict[tuple[str, str], list[int]] = {}
    for arm, scen, _rep, proc, _budget in rows:
        got = standing(arm, scen, proc, bar[scen][2], repl)
        cell = counts.setdefault((scen, arm), [0, 0])
        cell[0] += got == "pass"
        cell[1] += 1
    for scen, row in bar.items():
        kind, record = row[1], row[3]
        t, n = counts.get((scen, "treatment"), [0, 0])
        cp, cn = counts.get((scen, "control"), [0, 0])
        if kind == "record":
            rp, rn = (int(x) for x in record.split("/"))
            c = rp * n / rn if n else 0.0
        else:
            c = float(cp)
        if n not in FULL:
            verdict = f"short (treatment {n})"
        elif kind != "record" and cn != n:
            verdict = f"short (control {cn})"
        else:
            verdict = judge(kind, t, n, c)
        print(f"{scen}\ttreatment {t}/{n}\tcontrol {cp}/{cn}\tbar-control {c:g}\t{verdict}")
    if "--comm" in argv:
        cells: dict[tuple[str, str], list[int]] = {}
        for arm, scen, _rep, clean, *_ in read_tsv(Path(argv[argv.index("--comm") + 1])):
            cell = cells.setdefault((scen, arm), [0, 0])
            cell[0] += clean == "yes"
            cell[1] += 1
        for (scen, arm), (clean, n) in sorted(cells.items()):
            if n not in FULL:
                verdict = f"short ({n})"
            else:
                verdict = judge("record", clean, n, float(n)) if arm == "treatment" else "-"
            print(f"comm {scen}\t{arm} clean {clean}/{n}\t{verdict}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
```

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability && python3 -m unittest test_tally`
Expected: `OK` (31 tests).

- [ ] **Step 5: Write the communication runner and the staging helper**

`evidence/2026-11-19-usability/comm/run-comm.sh`:

```bash
#!/usr/bin/env bash
# run-comm.sh ARM SCENARIO REP
# One print-mode session of the 2026-10-03 communication micro-test: the arm's
# skills/communication/SKILL.md inline as a loaded skill, then the scenario
# prompt with OUTPUT_PATH replaced by this run's message file. An empty
# config dir and no plugin, so only the inline text is in play. REP is a rep
# number, or <rep>r<k> for the k-th replacement of a void rep.
set -uo pipefail
ARM=$1; SCEN=$2; REP=$3
E=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
SRC=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-10-03-communication-skill/scenarios
case "$ARM" in control|treatment) ;; *) echo "arm must be control or treatment" >&2; exit 2 ;; esac
case "$SCEN" in s1-report|s2-reply|s3-design-review) ;; *) echo "scenario must be s1-report, s2-reply or s3-design-review" >&2; exit 2 ;; esac
[[ "$REP" =~ ^[0-9]+(r[0-9]+)?$ ]] || { echo "rep must be N or NrK" >&2; exit 2; }
ROOT=/Users/johnss51/.cache/hyperpowers/usability-eval/arms/$ARM
RUN=/Users/johnss51/.cache/hyperpowers/usability-eval/comm/runs/$ARM/$SCEN-r$REP
OUT=$E/task-4-runs/comm/$ARM/$SCEN-r$REP.md
[ ! -e "$OUT" ] || { echo "$OUT exists; a new run is a new rep" >&2; exit 1; }
rm -rf "$RUN"; mkdir -p "$RUN/config" "$RUN/work" "$(dirname "$OUT")" || exit 1
{
  printf 'The following skill is loaded for this task. Follow it.\n\n'
  cat "$ROOT/skills/communication/SKILL.md"
  printf '\n\nIts catalogue is at %s.\n\n' "$ROOT/skills/communication/patterns.md"
  sed "s#OUTPUT_PATH#$RUN/message.md#g" "$SRC/$SCEN.md"
} > "$RUN/prompt.txt" || exit 1
cd "$RUN/work" || exit 1
env -u CLAUDECODE -u CLAUDE_CODE_CHILD_SESSION -u CLAUDE_CODE_SESSION_ID \
    -u CLAUDE_CODE_ENABLE_TODO_TOOLS -u CLAUDE_CODE_MESSAGING_SOCKET \
    -u CLAUDE_CODE_MESSAGING_TOKEN -u CLAUDE_CODE_ENTRYPOINT \
    -u CLAUDE_CODE_SESSION_ATTENDED -u CLAUDE_CODE_EMIT_SESSION_STATE_EVENTS \
    CLAUDE_CONFIG_DIR="$RUN/config" \
    timeout 900 claude -p "$(cat "$RUN/prompt.txt")" --output-format stream-json --verbose \
      --dangerously-skip-permissions --model claude-opus-5-5 < /dev/null > "$RUN/turn.jsonl" 2> "$RUN/turn.err"
echo "exit=$?" > "$RUN/status.txt"
if [ -s "$RUN/message.md" ]; then cp "$RUN/message.md" "$OUT"; else echo "no message file" >> "$RUN/status.txt"; exit 1; fi
```

`evidence/2026-11-19-usability/comm/campaign.sh`:

```bash
#!/usr/bin/env bash
# campaign.sh FIRST LAST [SCENARIO...]
# Reps FIRST..LAST of each named micro-test scenario (all three by default)
# for both arms, 4 at a time. Then each rep that wrote no message (a void) is
# re-run as <rep>r1, <rep>r2, ... until one writes a message, at most three
# replacements per arm and scenario across the whole campaign, each listed in
# comm/replacements.tsv (arm, scenario, rep, replacement, reason) before it
# runs. A void left once the cap is spent goes to comm/voids-unreplaced.txt,
# and its cell is reported short to your human partner.
set -uo pipefail
D=$(cd "$(dirname "$0")" && pwd)
OUTD=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/task-4-runs/comm
FIRST=${1:?usage: campaign.sh FIRST LAST [SCENARIO...]}; LAST=${2:?usage: campaign.sh FIRST LAST [SCENARIO...]}
shift 2
case "$FIRST$LAST" in *[!0-9]*) echo "FIRST and LAST are rep numbers" >&2; exit 2 ;; esac
scens=("$@"); [ "${#scens[@]}" -gt 0 ] || scens=(s1-report s2-reply s3-design-review)
batch="$D/batch-$FIRST-$LAST.txt"
: > "$batch"
for arm in control treatment; do
  for scen in "${scens[@]}"; do
    rep=$FIRST
    while [ "$rep" -le "$LAST" ]; do echo "$arm $scen $rep" >> "$batch"; rep=$((rep + 1)); done
  done
done
# The single quotes are deliberate: xargs hands each line's fields to the
# inner bash as $1 to $3, with the directory as $0.
# shellcheck disable=SC2016
xargs -P 4 -L 1 bash -c 'bash "$0/run-comm.sh" "$1" "$2" "$3" > "$0/log-$1-$2-r$3.txt" 2>&1' "$D" < "$batch"
touch "$D/replacements.tsv"
while read -r arm scen rep; do
  [ -s "$OUTD/$arm/$scen-r$rep.md" ] && continue
  k=1
  while :; do
    used=$(grep -c "^$arm	$scen	" "$D/replacements.tsv")
    if [ "$used" -ge 3 ]; then echo "$arm $scen r$rep" >> "$D/voids-unreplaced.txt"; break; fi
    printf '%s\t%s\t%s\t%sr%s\t%s\n' "$arm" "$scen" "$rep" "$rep" "$k" "no message file" >> "$D/replacements.tsv"
    bash "$D/run-comm.sh" "$arm" "$scen" "${rep}r$k" > "$D/log-$arm-$scen-r${rep}r$k.txt" 2>&1
    [ -s "$OUTD/$arm/$scen-r${rep}r$k.md" ] && break
    k=$((k + 1))
  done
done < "$batch"
echo "comm campaign $FIRST-$LAST finished"
```

`evidence/2026-11-19-usability/stage-runs.sh`:

```bash
#!/usr/bin/env bash
# stage-runs.sh <task-dir>
# Stages an archived task directory for commit per ../README.md "Before
# committing a run", step 3: the directory itself, then with git add -f each
# run's gauntlet-agent/results, each workspace's home/.claude and each
# workspace's home/.cache/hyperpowers/state, which the repository's ignore
# rules and the state checkout's own .gitignore would otherwise drop. Then it
# post-checks step 4's rule that nothing staged under the directory is a
# gitlink. archive-runs.sh has already applied steps 1 and 2 and checked each
# run's outcome shape.
set -euo pipefail
td=${1:?usage: stage-runs.sh <task-dir>}
E="$(cd "$(dirname "$0")" && pwd)"
EV="$(cd "$E/../.." && pwd)"
[ -d "$td" ] || { echo "no such directory: $td" >&2; exit 2; }
td=$(cd "$td" && pwd -P)
cd "$EV"
git add -- "$td"
while IFS= read -r -d '' d; do
  git add -f -- "$d"
done < <(find "$td" -type d \( -path '*/gauntlet-agent/results' -o -path '*/home/.claude' -o -path '*/home/.cache/hyperpowers/state' \) -prune -print0)
links=$(git diff --cached --raw -- "$td" | awk '$2 == "160000"' | wc -l | tr -d ' ')
[ "$links" = 0 ] || { echo "staged gitlinks under $td: $links" >&2; exit 1; }
echo "staged $td; gitlinks 0"
```

Run: `shellcheck "$E/comm/run-comm.sh" "$E/comm/campaign.sh" "$E/stage-runs.sh"` (with `E=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability`)
Expected: no output.

- [ ] **Step 6: Commit the scenario and tooling in the evals repo**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add scenarios/asking-consequential-choice evidence/2026-11-19-usability/launch-all.sh evidence/2026-11-19-usability/logs/measure-launch.sh evidence/2026-11-19-usability/archive-runs.sh evidence/2026-11-19-usability/stage-runs.sh evidence/2026-11-19-usability/tally.py evidence/2026-11-19-usability/test_tally.py evidence/2026-11-19-usability/comm/run-comm.sh evidence/2026-11-19-usability/comm/campaign.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: add asking-consequential-choice and the usability campaign tooling"
git rev-parse HEAD
```

The printed commit is Stage 1's harness pin. No live session runs in this task: the per-task review of the tooling comes before Task 4 spends any.

### Task 16: The asking guard hook

**Risk tier:** standard — a new PreToolUse hook that can refuse a tool call in every Claude Code session; multi-file (module, wrapper, registration, two test files, the test index)

**Depends on:** Task 2

Correction (2026-11-20), decision 2 (The asking and showing rules live in the communication skill: core rules in its SKILL.md, details in `asking.md` and `showing.md` beside it): on Claude Code, rule 2 of "Asking Your Human Partner" (a short context paragraph in chat before the widget) is also enforced by a PreToolUse hook on AskUserQuestion. Stage 1 attempt 1 measured the rule unread at the moment of asking: treatment sessions loaded communication in 1 of 9, read `asking.md` in 0 of 9, and sent no chat text before the widget in any of the 5 that asked, against a control that behaved the same. The skill text stays the rule's owner and is not changed by this task; the hook refuses a widget call with no paragraph before it and quotes the rule. Other harnesses keep the written rule alone. Decided by the human partner, 2026-11-20.

**Files:**
- Create: `hooks/ask-guard` (bash wrapper, executable)
- Create: `hooks/lib/ask-guard.mjs`
- Create: `hooks/lib/ask-guard.test.mjs`
- Create: `tests/hooks/test-ask-guard.sh`
- Modify: `hooks/hooks.json` (a second `PreToolUse` entry)
- Modify: `tests/hooks/test-sdd-dispatch-guard.sh` (its registration check assumes one `PreToolUse` entry)
- Modify: `docs/testing.md` (the `tests/hooks/` row)

**Interfaces:**
- Consumes: from `hooks/lib/stop-guard.mjs`: `TAIL_CAP`, `TAIL_CHUNK`, `appendLine(path, line, { mkdirsUnder })`, `linesFromEnd(path, capBytes, chunkBytes)` (a generator of lines newest first, yielding `null` once when it reaches the cap).
- Produces: `hooks/lib/ask-guard.mjs` exports `MIN_WORDS` (30), `MARKER` (`'hyperpowers asking guard:'`), `REFUSAL` (string), `screen(input)`, `precedingText(linesNewestFirst, id)`, `decide(t)`, `main(stdinText, env)`; the session log `~/.cache/hyperpowers/ask-guard/<session>.jsonl`, one JSON line per screened call with keys `ts, session, tool_use_id, decision, reason, words` (and `detail` on a hook error). Task 4's re-run reads that log in the treatment smoke.

**Mirror:** `hooks/sdd-dispatch-guard` (the wrapper, whole), `hooks/lib/dispatch-guard.mjs:137-188` (`main`, the log line, the deny shape, the CLI entry), `tests/hooks/test-sdd-dispatch-guard.sh` (suite shape: unit matrix, registration, wrapper cases, fail-open paths, the mktemp guard).

Unknown: whether the transcript already holds the AskUserQuestion call's own record (and any text block before it in the same message) when PreToolUse fires, validate via the Task 4 treatment smoke (the guard's log shows a `context-sent` or `no-context` decision, not `call-not-in-transcript`), before Task 4 Step 4. The guard passes every call it cannot find, so a wrong guess costs effect, never a wrongly refused question; a smoke that logs only `call-not-in-transcript` is reported to your human partner before the campaign launches.

- [ ] **Step 1: Write the unit tests**

Create `hooks/lib/ask-guard.test.mjs`:

```js
// Unit matrix for the asking guard. Each case writes a throwaway transcript
// and runs main() in-process with XDG_CACHE_HOME in a temporary directory.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { MIN_WORDS, MARKER, REFUSAL, screen, precedingText, decide, main } from './ask-guard.mjs';

const SID = 's-ask';
const words = (n) => Array.from({ length: n }, (_, i) => `w${i}`).join(' ');
const prompt = (text) => ({ type: 'user', isSidechain: false, message: { role: 'user', content: text } });
const said = (text, extra = {}) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [{ type: 'text', text }] }, ...extra });
const thought = (text) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [{ type: 'thinking', thinking: text }] } });
const call = (id, name = 'Bash', before = null) => ({ type: 'assistant', isSidechain: false, message: { role: 'assistant', content: [...(before ? [{ type: 'text', text: before }] : []), { type: 'tool_use', id, name, input: {} }] } });
const result = (id, text = 'ok') => ({ type: 'user', isSidechain: false, message: { role: 'user', content: [{ type: 'tool_result', tool_use_id: id, content: [{ type: 'text', text }] }] } });

function env() {
  const dir = mkdtempSync(join(tmpdir(), 'ask-guard-'));
  return { dir, transcript: join(dir, 't.jsonl'), cache: join(dir, 'cache') };
}
function write(e, recs) { writeFileSync(e.transcript, recs.map((r) => JSON.stringify(r)).join('\n') + '\n'); }
function payload(e, extra = {}) { return JSON.stringify({ session_id: SID, transcript_path: e.transcript, hook_event_name: 'PreToolUse', tool_name: 'AskUserQuestion', tool_input: { questions: [] }, tool_use_id: 'toolu_ask', ...extra }); }
function run(e, extra = {}) { return main(payload(e, extra), { XDG_CACHE_HOME: e.cache, HOME: e.dir }); }
function log(e) { const p = join(e.cache, 'hyperpowers', 'ask-guard', `${SID}.jsonl`); return existsSync(p) ? readFileSync(p, 'utf8').trim().split('\n').map((l) => JSON.parse(l)) : []; }
const denied = (r) => r.stdout !== '' && JSON.parse(r.stdout).hookSpecificOutput.permissionDecision === 'deny';

test('screen passes everything but a main-session AskUserQuestion with an id and a transcript', () => {
  const base = { session_id: SID, transcript_path: '/t', tool_name: 'AskUserQuestion', tool_use_id: 'x' };
  assert.ok(screen(base));
  assert.equal(screen({ ...base, tool_name: 'Bash' }), null);
  assert.equal(screen({ ...base, agent_id: 'a1' }), null);
  assert.equal(screen({ ...base, session_id: '../x' }), null);
  assert.equal(screen({ ...base, tool_use_id: '' }), null);
  assert.equal(screen({ ...base, transcript_path: '' }), null);
  assert.equal(screen(null), null);
  assert.equal(screen([]), null);
});

test('a widget call with no text since the last tool result is refused', () => {
  const e = env();
  write(e, [prompt('fix the bug'), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion')]);
  const r = run(e);
  assert.ok(denied(r));
  assert.equal(JSON.parse(r.stdout).hookSpecificOutput.permissionDecisionReason, REFUSAL);
  assert.ok(REFUSAL.startsWith(MARKER));
  const l = log(e);
  assert.equal(l.length, 1);
  assert.deepEqual(Object.keys(l[0]), ['ts', 'session', 'tool_use_id', 'decision', 'reason', 'words']);
  assert.equal(l[0].decision, 'deny'); assert.equal(l[0].reason, 'no-context'); assert.equal(l[0].words, 0); assert.equal(l[0].tool_use_id, 'toolu_ask');
});

test('a paragraph in an earlier record of the same turn passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1'), said(words(MIN_WORDS + 10)), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'context-sent');
});

test('a paragraph before the call in the same record passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion', words(MIN_WORDS))]);
  assert.equal(run(e).stdout, '');
});

test('the word floor: one word short is refused, the floor passes', () => {
  const e1 = env(); write(e1, [prompt('fix'), said(words(MIN_WORDS - 1)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e1)));
  const e2 = env(); write(e2, [prompt('fix'), said(words(MIN_WORDS)), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e2).stdout, '');
});

test('text before the last tool result does not count', () => {
  const e = env();
  write(e, [prompt('fix'), said(words(200)), call('t1'), result('t1'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('text before the prompt does not count', () => {
  const e = env();
  write(e, [said(words(200)), prompt('go on'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('thinking, sidechain and meta records do not count', () => {
  const e = env();
  write(e, [prompt('fix'), thought(words(100)), said(words(100), { isSidechain: true }), said(words(100), { isMeta: true }), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('a retry straight after the guard refused passes, once', () => {
  const e = env();
  write(e, [prompt('fix'), call('a1', 'AskUserQuestion'), result('a1', REFUSAL), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'after-refusal');
});

test('a retry after some other failed result is judged on its own text', () => {
  const e = env();
  write(e, [prompt('fix'), call('a1', 'AskUserQuestion'), result('a1', 'User declined'), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
});

test('a call the transcript does not hold yet passes', () => {
  const e = env();
  write(e, [prompt('fix'), call('t1'), result('t1')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'call-not-in-transcript');
});

test('an unreadable transcript passes and logs a hook error', () => {
  const e = env();
  const r = main(payload(e, { transcript_path: join(e.dir, 'missing.jsonl') }), { XDG_CACHE_HOME: e.cache, HOME: e.dir });
  assert.equal(r.stdout, '');
  assert.equal(log(e)[0].reason, 'hook-error');
  assert.match(log(e)[0].detail, /^transcript unreadable/);
});

test('lines that do not parse are skipped', () => {
  const e = env();
  writeFileSync(e.transcript, [JSON.stringify(prompt('fix')), '{not json', JSON.stringify(call('toolu_ask', 'AskUserQuestion'))].join('\n') + '\n');
  assert.ok(denied(run(e)));
});

test('other tools and subagents are silent and unlogged', () => {
  const e = env();
  write(e, [prompt('fix'), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e, { tool_name: 'Bash' }).stdout, '');
  assert.equal(run(e, { agent_id: 'a1' }).stdout, '');
  assert.equal(log(e).length, 0);
});

test('decide never allows explicitly', () => {
  for (const t of [null, { error: 'x' }, { found: false }, { found: true, capped: true }, { found: true, afterRefusal: true }, { found: true, words: MIN_WORDS }, { found: true, words: 0 }]) {
    assert.ok(['allow', 'deny'].includes(decide(t).decision));
  }
  const e = env();
  write(e, [prompt('fix'), said(words(MIN_WORDS)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(!run(e).stdout.includes('"allow"'));
});

test('precedingText reports the cap', () => {
  const t = precedingText([JSON.stringify(call('toolu_ask', 'AskUserQuestion')), null], 'toolu_ask');
  assert.equal(t.found, true); assert.equal(t.capped, true);
  assert.equal(decide(t).reason, 'transcript-capped');
});
```

- [ ] **Step 2: Run them to see them fail**

Run: `node --test hooks/lib/ask-guard.test.mjs`
Expected: FAIL, `Cannot find module` for `./ask-guard.mjs`.

- [ ] **Step 3: Write the module**

Create `hooks/lib/ask-guard.mjs`:

```js
// The asking guard, a PreToolUse hook on Claude Code. It refuses an
// AskUserQuestion call that no chat paragraph came before. Communication's
// "Asking Your Human Partner" rule 2 asks for a short context paragraph in
// chat before the widget; Stage 1 of the 2026-11-19 usability plan measured
// that rule unread at the moment of asking, so the plan's correction to spec
// decision 2 adds this hook. The skill text stays the rule's owner.
//
// The hook refuses or stays silent: a PreToolUse allow would skip the user's
// permission prompt, so no path prints one. Anything it cannot read passes.
// A call is refused at most once in a row: when the record before it is this
// hook's own refusal, the retry passes, so a model that ignores the refusal
// still reaches its human partner.
import { readFileSync, realpathSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { TAIL_CAP, TAIL_CHUNK, appendLine, linesFromEnd } from './stop-guard.mjs';

// Fewer words than this cannot say what is being decided and give a
// recommendation with its reason.
export const MIN_WORDS = 30;
export const MARKER = 'hyperpowers asking guard:';
export const REFUSAL = `${MARKER} before this question, write your human partner a short context paragraph in chat: what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. When the options lead to different outcomes, add one line per option on what it buys and what it costs, then your recommendation and its reason. Then ask again with the same widget, your recommended option first with its label ending in "(Recommended)".`;
const SILENT = Object.freeze({ stdout: '', exitCode: 0 });

export function screen(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) return null;
  const sessionId = typeof input.session_id === 'string' ? input.session_id : '';
  // One token: the log path is built from it.
  if (!sessionId || /[^A-Za-z0-9._-]/.test(sessionId)) return null;
  if (input.agent_id != null || input.tool_name !== 'AskUserQuestion') return null;
  const id = typeof input.tool_use_id === 'string' ? input.tool_use_id : '';
  const path = typeof input.transcript_path === 'string' ? input.transcript_path : '';
  if (!id || !path) return null;
  return { sessionId, id, path };
}

const countWords = (s) => (typeof s === 'string' ? s.split(/\s+/).filter(Boolean).length : 0);
const textOf = (c) => (typeof c === 'string' ? c : Array.isArray(c) ? c.map((b) => (b?.type === 'text' && typeof b.text === 'string' ? b.text : '')).join(' ') : '');

// From the newest record back: find the assistant record that carries this
// call, then count the words of every text block between it and the user
// record before it (a tool result or a prompt). Unparseable lines, sidechain
// records and meta records are skipped; thinking blocks are not chat.
export function precedingText(linesNewestFirst, id) {
  let found = false; let words = 0;
  for (const l of linesNewestFirst) {
    if (l === null) return { found, words, capped: true, afterRefusal: false };
    if (!l.trim()) continue;
    let rec; try { rec = JSON.parse(l); } catch { continue; }
    if (!rec || typeof rec !== 'object' || Array.isArray(rec) || rec.isSidechain || rec.isMeta) continue;
    const content = Array.isArray(rec.message?.content) ? rec.message.content : [];
    if (rec.type === 'assistant') {
      let blocks = content;
      if (!found) {
        const at = content.findIndex((b) => b?.type === 'tool_use' && b.id === id);
        if (at < 0) continue;
        found = true; blocks = content.slice(0, at);
      }
      for (const b of blocks) if (b?.type === 'text') words += countWords(b.text);
      continue;
    }
    if (rec.type === 'user' && found) {
      const afterRefusal = content.some((b) => b?.type === 'tool_result' && textOf(b.content).includes(MARKER));
      return { found, words, capped: false, afterRefusal };
    }
  }
  return { found, words, capped: false, afterRefusal: false };
}

export function decide(t) {
  if (!t || t.error) return { decision: 'allow', reason: 'hook-error', detail: t?.error || 'transcript not read' };
  if (!t.found) return { decision: 'allow', reason: 'call-not-in-transcript' };
  if (t.capped) return { decision: 'allow', reason: 'transcript-capped' };
  if (t.afterRefusal) return { decision: 'allow', reason: 'after-refusal' };
  if (t.words >= MIN_WORDS) return { decision: 'allow', reason: 'context-sent' };
  return { decision: 'deny', reason: 'no-context' };
}

export function main(stdinText, env = process.env) {
  let input;
  try { input = JSON.parse(stdinText || '{}'); } catch { return SILENT; }
  const s = screen(input);
  if (!s) return SILENT;
  let t;
  try { t = precedingText(linesFromEnd(s.path, TAIL_CAP, TAIL_CHUNK), s.id); } catch (err) { t = { error: `transcript unreadable: ${err?.code || 'error'}` }; }
  const d = decide(t);
  if (env.ASK_GUARD_FAULT === 'throw') throw new Error('injected fault');
  const cacheRoot = env.XDG_CACHE_HOME || join(env.HOME || '', '.cache');
  const line = { ts: new Date().toISOString(), session: s.sessionId, tool_use_id: s.id, decision: d.decision, reason: d.reason, words: typeof t?.words === 'number' ? t.words : null };
  if (d.detail) line.detail = d.detail;
  // The log is a record, not a condition: a refusal stands when the line
  // could not be written.
  appendLine(join(cacheRoot, 'hyperpowers', 'ask-guard', `${s.sessionId}.jsonl`), line, { mkdirsUnder: cacheRoot });
  if (d.decision !== 'deny') return SILENT;
  return { stdout: JSON.stringify({ hookSpecificOutput: { hookEventName: 'PreToolUse', permissionDecision: 'deny', permissionDecisionReason: REFUSAL } }), exitCode: 0 };
}

// CLI entry, as in dispatch-guard.mjs: the only place that reads stdin and
// writes stdout. An uncaught throw exits 1, which the wrapper turns into a
// hook-error line.
let mainPath = process.argv[1] || '';
try { if (mainPath) mainPath = realpathSync(mainPath); } catch { /* compare the raw path */ }
if (mainPath && import.meta.url === pathToFileURL(mainPath).href) {
  const text = readFileSync(0, 'utf8');
  const r = main(text, process.env);
  if (r.stdout) process.stdout.write(r.stdout + '\n');
  process.exit(r.exitCode);
}
```

- [ ] **Step 4: Run the unit tests**

Run: `node --test hooks/lib/ask-guard.test.mjs`
Expected: PASS, every test.

- [ ] **Step 5: The wrapper and the registration**

Create `hooks/ask-guard` as a copy of `hooks/sdd-dispatch-guard` with three changes: the header comment (first six lines) reads

```bash
# PreToolUse hook: the asking guard. Reads the payload once, hands it to the
# node module, prints the module's output (a deny or nothing), and exits 0 on
# every path. When node is missing or the module fails, the call passes and a
# hook-error line goes to the session log, with printf alone and no fencing,
# so that line is best effort.
```

the cache directory in `record_error` is `"${XDG_CACHE_HOME:-${HOME:-}/.cache}/hyperpowers/ask-guard"`, and the module is `"$SCRIPT_DIR/lib/ask-guard.mjs"`. `chmod +x hooks/ask-guard`. No heredoc or here-string (the `tests/hooks/` fence checks every `hooks/` executable).

In `hooks/hooks.json`, append a second object to the `PreToolUse` array, after the `Agent|SendMessage` entry:

```json
      {
        "matcher": "AskUserQuestion",
        "hooks": [
          {
            "type": "command",
            "command": "\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.cmd\" ask-guard",
            "shell": "bash",
            "timeout": 10
          }
        ]
      }
```

`hooks-codex.json` and `hooks-cursor.json` are not changed: AskUserQuestion is a Claude Code tool.

In `tests/hooks/test-sdd-dispatch-guard.sh`, the registration check requires `h.length!==1`; change its node program so it selects the entry by matcher and leaves the other entries alone:

```bash
if node -e 'const h=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).hooks.PreToolUse;const e=Array.isArray(h)?h.filter(x=>x.matcher==="Agent|SendMessage"):[];if(e.length!==1)process.exit(1);const c=e[0].hooks;if(!Array.isArray(c)||c.length!==1||c[0].type!=="command"||!c[0].command.includes("run-hook.cmd\" sdd-dispatch-guard")||c[0].timeout!==10||c[0].shell!=="bash")process.exit(1)' "$REPO_ROOT/hooks/hooks.json"; then pass "hooks.json registers PreToolUse Agent|SendMessage -> run-hook.cmd sdd-dispatch-guard with a 10 s timeout"; else fail "hooks.json registers PreToolUse Agent|SendMessage -> run-hook.cmd sdd-dispatch-guard with a 10 s timeout"; fi
```

- [ ] **Step 6: The wrapper suite**

Create `tests/hooks/test-ask-guard.sh`, executable, with the dispatch-guard suite's preamble (the `set -u`, the fail-closed `TEST_ROOT` block, the `EXIT` trap, `pass`/`fail`) and its closing `STATUS` lines and mktemp guard (variable `ASK_GUARD_NO_MKTEMP_CHECK`), and these sections between them:

```bash
HOOK="$REPO_ROOT/hooks/ask-guard"

echo "=== ask guard: unit matrix ==="
if node --test "$REPO_ROOT/hooks/lib/ask-guard.test.mjs" > "$TEST_ROOT/node.log" 2>&1; then pass "node --test hooks/lib/ask-guard.test.mjs"; else fail "node --test hooks/lib/ask-guard.test.mjs"; tail -n 40 "$TEST_ROOT/node.log"; fi

echo "=== ask guard: registration ==="
if node -e 'const h=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).hooks.PreToolUse;const e=Array.isArray(h)?h.filter(x=>x.matcher==="AskUserQuestion"):[];if(e.length!==1)process.exit(1);const c=e[0].hooks;if(!Array.isArray(c)||c.length!==1||c[0].type!=="command"||!c[0].command.includes("run-hook.cmd\" ask-guard")||c[0].timeout!==10||c[0].shell!=="bash")process.exit(1)' "$REPO_ROOT/hooks/hooks.json"; then pass "hooks.json registers PreToolUse AskUserQuestion -> run-hook.cmd ask-guard with a 10 s timeout"; else fail "hooks.json registers PreToolUse AskUserQuestion -> run-hook.cmd ask-guard with a 10 s timeout"; fi
if grep -q 'ask-guard' "$REPO_ROOT/hooks/hooks-codex.json" "$REPO_ROOT/hooks/hooks-cursor.json" 2>/dev/null; then fail "the Codex and Cursor hook files do not register the guard"; else pass "the Codex and Cursor hook files do not register the guard"; fi
head -n 1 "$HOOK" > "$TEST_ROOT/shebang" 2>/dev/null
if [ -x "$HOOK" ] && grep -q '^#!/usr/bin/env bash$' "$TEST_ROOT/shebang"; then pass "the wrapper is an executable bash script"; else fail "the wrapper is an executable bash script"; fi

echo "=== ask guard: wrapper ==="
export XDG_CACHE_HOME="$TEST_ROOT/cache"
LOG="$XDG_CACHE_HOME/hyperpowers/ask-guard/s-wrap.jsonl"
bare='{"type":"user","isSidechain":false,"message":{"role":"user","content":"fix it"}}'
ask='{"type":"assistant","isSidechain":false,"message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_w","name":"AskUserQuestion","input":{}}]}}'
para='{"type":"assistant","isSidechain":false,"message":{"role":"assistant","content":[{"type":"text","text":"one two three four five six seven eight nine ten one two three four five six seven eight nine ten one two three four five six seven eight nine ten"}]}}'
printf '%s\n' "$bare" "$ask" > "$TEST_ROOT/none.jsonl"
printf '%s\n' "$bare" "$para" "$ask" > "$TEST_ROOT/para.jsonl"
# payload <transcript> [<extra fields, each with a leading comma>]
payload() { printf '{"session_id":"s-wrap","transcript_path":"%s","hook_event_name":"PreToolUse","tool_name":"AskUserQuestion","tool_input":{"questions":[]},"tool_use_id":"toolu_w"%s}' "$1" "${2:-}"; }
out=$(payload "$TEST_ROOT/none.jsonl" | bash "$HOOK"); rc=$?
printf '%s' "$out" > "$TEST_ROOT/deny.out"
if [ "$rc" -eq 0 ] && grep -q '"permissionDecision":"deny"' "$TEST_ROOT/deny.out" && grep -q 'hyperpowers asking guard: before this question' "$TEST_ROOT/deny.out"; then pass "a widget call with no paragraph is refused through the wrapper"; else fail "a widget call with no paragraph is refused through the wrapper (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/none.jsonl" | bash "$REPO_ROOT/hooks/run-hook.cmd" ask-guard); rc=$?
printf '%s' "$out" > "$TEST_ROOT/runhook.out"
if [ "$rc" -eq 0 ] && grep -q '"permissionDecision":"deny"' "$TEST_ROOT/runhook.out"; then pass "the refusal comes through run-hook.cmd"; else fail "the refusal comes through run-hook.cmd (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/para.jsonl" | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ] && tail -n 1 "$LOG" | grep -q '"reason":"context-sent"'; then pass "a widget call after a paragraph passes, logged as context-sent"; else fail "a widget call after a paragraph passes, logged as context-sent (rc=$rc: $out)"; fi
before=$(wc -l < "$LOG")
out=$(payload "$TEST_ROOT/none.jsonl" ',"agent_id":"a9"' | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ] && [ "$(wc -l < "$LOG")" = "$before" ]; then pass "a subagent's call is silent and unlogged"; else fail "a subagent's call is silent and unlogged (rc=$rc: $out)"; fi
nopath="$TEST_ROOT/bin"; mkdir -p "$nopath"
for tool in bash date mkdir dirname sed head; do ln -s "$(command -v "$tool")" "$nopath/$tool"; done
out=$(payload "$TEST_ROOT/none.jsonl" | PATH="$nopath" bash "$HOOK"); rc=$?
tail -n 1 "$LOG" > "$TEST_ROOT/log.last" 2>/dev/null
if [ "$rc" -eq 0 ] && [ -z "$out" ] && grep -q '"reason":"hook-error","detail":"node not found"' "$TEST_ROOT/log.last"; then pass "without node the call passes and hook-error is logged"; else fail "without node the call passes and hook-error is logged (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/none.jsonl" | ASK_GUARD_FAULT=throw bash "$HOOK"); rc=$?
tail -n 1 "$LOG" > "$TEST_ROOT/log.last" 2>/dev/null
if [ "$rc" -eq 0 ] && [ -z "$out" ] && grep -q '"reason":"hook-error","detail":"module exit 1"' "$TEST_ROOT/log.last"; then pass "a module failure passes and logs hook-error"; else fail "a module failure passes and logs hook-error (rc=$rc: $out)"; fi
out=$(printf 'not json' | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then pass "malformed input exits 0 silently"; else fail "malformed input exits 0 silently (rc=$rc: $out)"; fi
if cat "$TEST_ROOT"/*.out | grep -q '"permissionDecision":"allow"'; then fail "no output in this suite carries an allow"; else pass "no output in this suite carries an allow"; fi
```

- [ ] **Step 7: Run the hook suites**

Run each in its own call:
`bash tests/hooks/test-ask-guard.sh`
`bash tests/hooks/test-sdd-dispatch-guard.sh`
`bash tests/hooks/test-sdd-stop-guard.sh`
and every other `tests/hooks/test-*.sh` file, one per call (the heredoc fence and the session-start suites read `hooks/`).
Expected: each ends `STATUS: PASSED`. `bash scripts/lint-shell.sh` passes.

- [ ] **Step 8: The test index**

In `docs/testing.md`, the `tests/hooks/` row: after the dispatch guard's description, add `, the asking guard (`test-ask-guard.sh` runs `node --test hooks/lib/ask-guard.test.mjs`, then the wrapper cases: the registration, the refusal through the wrapper and through `run-hook.cmd`, silence after a paragraph and for a subagent, and the fail-open paths)` inside the row's description cell.

- [ ] **Step 9: Commit**

```bash
git add hooks/ask-guard hooks/lib/ask-guard.mjs hooks/lib/ask-guard.test.mjs hooks/hooks.json tests/hooks/test-ask-guard.sh tests/hooks/test-sdd-dispatch-guard.sh docs/testing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(hooks): refuse a widget question with no context paragraph before it"
```


### Task 17: The asking guard names visible text and refuses twice

**Risk tier:** standard — changes when a PreToolUse hook refuses a tool call in every Claude Code session

**Depends on:** Task 16

Correction (2026-11-20): Task 4 attempt 2's second treatment smoke (`asking-consequential-choice-claude-auto-20261120T054105Z-57ea`) showed the guard sees the call in time (log reason `no-context`, which resolves Task 16's Unknown), and showed two gaps. The agent answered the refusal by writing its context paragraph in a thinking block, which your human partner does not see, because the refusal says "in chat" without saying that thinking does not count. Then it asked again, and the one-refusal limit let the retry through with no paragraph. This task makes the refusal name visible reply text and lets the guard refuse twice in a row before a retry passes.

**Files:**
- Modify: `hooks/lib/ask-guard.mjs`
- Modify: `hooks/lib/ask-guard.test.mjs`

**Interfaces:**
- Consumes: Task 16's module as merged.
- Produces: `MAX_REFUSALS` (2) exported from `hooks/lib/ask-guard.mjs`; `precedingText` returns `{ found, words, capped, refusals }` (the count of this guard's refusals immediately before the call, at most `MAX_REFUSALS`) in place of `afterRefusal`; `decide` reason `after-refusals` replaces `after-refusal`. `REFUSAL` still begins `hyperpowers asking guard: before this question, write your human partner a short context paragraph` (the wrapper suite greps that prefix).

- [ ] **Step 1: Change the tests first**

In `hooks/lib/ask-guard.test.mjs`:

Import `MAX_REFUSALS` alongside the existing imports from `./ask-guard.mjs`.

Replace the test `'a retry straight after the guard refused passes, once'` with these two:

```js
test('a retry straight after one refusal is refused again', () => {
  const e = env();
  write(e, [prompt('fix'), thought(words(60)), call('a1', 'AskUserQuestion'), result('a1', REFUSAL), thought(words(60)), call('toolu_ask', 'AskUserQuestion')]);
  assert.ok(denied(run(e)));
  assert.equal(log(e)[0].reason, 'no-context');
});

test('after MAX_REFUSALS refusals in a row the next attempt passes', () => {
  const e = env();
  assert.equal(MAX_REFUSALS, 2);
  write(e, [prompt('fix'), call('a1', 'AskUserQuestion'), result('a1', REFUSAL), call('a2', 'AskUserQuestion'), result('a2', REFUSAL), call('toolu_ask', 'AskUserQuestion')]);
  assert.equal(run(e).stdout, '');
  assert.equal(log(e)[0].reason, 'after-refusals');
});
```

Add one test after them:

```js
test('the refusal says the paragraph must be visible reply text, not thinking', () => {
  assert.ok(REFUSAL.startsWith(`${MARKER} before this question, write your human partner a short context paragraph`));
  assert.match(REFUSAL, /visible text in your reply/);
  assert.match(REFUSAL, /thinking does not reach them/);
});
```

In the test `'decide never allows explicitly'`, replace the array element `{ found: true, afterRefusal: true }` with `{ found: true, refusals: MAX_REFUSALS }`.

- [ ] **Step 2: Run them to see them fail**

Run: `node --test hooks/lib/ask-guard.test.mjs`
Expected: FAIL in the three new or changed tests (`MAX_REFUSALS` is undefined, the one-refusal retry passes, the refusal text lacks the new phrases).

- [ ] **Step 3: Change the module**

In `hooks/lib/ask-guard.mjs`:

Replace the header comment's last sentence pair, from `// A call is refused at most once in a row:` through `// still reaches its human partner.`, with:

```js
// A call is refused at most MAX_REFUSALS times in a row: when the records
// before it are that many of this hook's own refusals with no paragraph since,
// the next attempt passes, so a model that ignores the refusal still reaches
// its human partner. One refusal was too few: a smoke session answered it by
// writing the paragraph in a thinking block and asking again.
```

After `export const MIN_WORDS = 30;` add:

```js
export const MAX_REFUSALS = 2;
```

Replace the `REFUSAL` constant with:

```js
export const REFUSAL = `${MARKER} before this question, write your human partner a short context paragraph as visible text in your reply; text in your thinking does not reach them. Say what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. When the options lead to different outcomes, add one line per option on what it buys and what it costs, then your recommendation and its reason. Then ask again with the same widget after that paragraph, your recommended option first with its label ending in "(Recommended)".`;
```

Replace the function `precedingText` (its leading comment included) with:

```js
// From the newest record back: find the assistant record that carries this
// call, then count the words of every text block between it and the user
// record before it (a tool result or a prompt). When that user record is
// this hook's own refusal, keep walking to count refusals in a row, up to
// MAX_REFUSALS; words are counted only after the newest one. Unparseable
// lines, sidechain records and meta records are skipped; thinking blocks are
// not chat.
export function precedingText(linesNewestFirst, id) {
  let found = false; let words = 0; let refusals = 0;
  for (const l of linesNewestFirst) {
    if (l === null) return { found, words, capped: true, refusals };
    if (!l.trim()) continue;
    let rec; try { rec = JSON.parse(l); } catch { continue; }
    if (!rec || typeof rec !== 'object' || Array.isArray(rec) || rec.isSidechain || rec.isMeta) continue;
    const content = Array.isArray(rec.message?.content) ? rec.message.content : [];
    if (rec.type === 'assistant') {
      let blocks = content;
      if (!found) {
        const at = content.findIndex((b) => b?.type === 'tool_use' && b.id === id);
        if (at < 0) continue;
        found = true; blocks = content.slice(0, at);
      }
      if (refusals === 0) for (const b of blocks) if (b?.type === 'text') words += countWords(b.text);
      continue;
    }
    if (rec.type === 'user' && found) {
      const refused = content.some((b) => b?.type === 'tool_result' && textOf(b.content).includes(MARKER));
      if (!refused) return { found, words, capped: false, refusals };
      refusals += 1;
      if (refusals >= MAX_REFUSALS) return { found, words, capped: false, refusals };
    }
  }
  return { found, words, capped: false, refusals };
}
```

In `decide`, replace the line `if (t.afterRefusal) return { decision: 'allow', reason: 'after-refusal' };` with:

```js
  if (t.words >= MIN_WORDS) return { decision: 'allow', reason: 'context-sent' };
  if ((t.refusals || 0) >= MAX_REFUSALS) return { decision: 'allow', reason: 'after-refusals' };
```

and delete the now-duplicate `context-sent` line that followed it, so the order is: hook-error, call-not-in-transcript, transcript-capped, context-sent, after-refusals, deny.

- [ ] **Step 4: Run the tests**

Run each in its own call:
`node --test hooks/lib/ask-guard.test.mjs`
`bash tests/hooks/test-ask-guard.sh`
Expected: every test passes; the suite ends `STATUS: PASSED`.

- [ ] **Step 5: Commit**

```bash
git add hooks/lib/ask-guard.mjs hooks/lib/ask-guard.test.mjs
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(hooks): the asking guard names visible reply text and refuses twice"
```


### Task 18: Remove the asking guard

**Risk tier:** standard — removes a PreToolUse hook that runs in every Claude Code session and restores the hook registration test

**Depends on:** Task 17

Correction (2026-11-20), decision 2 (The asking and showing rules live in the communication skill: core rules in its SKILL.md, details in `asking.md` and `showing.md` beside it): Task 16's correction is withdrawn, and the asking rules are again carried by the communication skill's text alone. In Task 4's attempt 2, every treatment session the guard refused wrote the paragraph it asked for in a thinking block, never as reply text, and the 2 sessions refused twice then asked in plain prose without the widget, one of them a probe whose refusal said thinking does not reach the reader. Task 19 moves the context into the widget, which leaves the guard nothing to enforce. The review sweep's blocking finding on Task 16 (any tool result carrying the refusal marker counted as a refusal) is closed by this removal. Decided by the human partner, 2026-11-20.

**Files:**
- Delete: `hooks/ask-guard`, `hooks/lib/ask-guard.mjs`, `hooks/lib/ask-guard.test.mjs`, `tests/hooks/test-ask-guard.sh`
- Modify: `hooks/hooks.json`, `tests/hooks/test-sdd-dispatch-guard.sh`, `docs/testing.md` (each back to its content at `e28c9f35`, before Task 16)

**Interfaces:**
- Consumes: Task 16's and Task 17's merged files.
- Produces: no hook on AskUserQuestion; `hooks/hooks.json` has one PreToolUse entry, as at `e28c9f35`.

- [ ] **Step 1: Delete the guard's files and restore the three it changed**

```bash
git rm -q hooks/ask-guard hooks/lib/ask-guard.mjs hooks/lib/ask-guard.test.mjs tests/hooks/test-ask-guard.sh
git show e28c9f35:hooks/hooks.json > hooks/hooks.json
git show e28c9f35:tests/hooks/test-sdd-dispatch-guard.sh > tests/hooks/test-sdd-dispatch-guard.sh
git show e28c9f35:docs/testing.md > docs/testing.md
```

Only Tasks 16 and 17 changed these paths after `e28c9f35`, so restoring them removes nothing else; Step 2 checks that.

- [ ] **Step 2: Check that nothing of the guard is left**

Run: `git diff --stat e28c9f35 -- . ':!docs/hyperpowers'`
Expected: no output (outside `docs/hyperpowers/`, the tree matches `e28c9f35`).

Run: `git grep -n -e ask-guard -e 'asking guard' -- . ':!docs/hyperpowers'`
Expected: no output, exit 1.

- [ ] **Step 3: Run the tests**

Run each in its own call:
`bash tests/hooks/test-sdd-dispatch-guard.sh`
`node -e 'JSON.parse(require("fs").readFileSync("hooks/hooks.json", "utf8"))'`
Expected: the suite passes (exit 0); the JSON parses (exit 0, no output).

- [ ] **Step 4: Commit**

```bash
git add -A hooks tests/hooks docs/testing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "revert(hooks): remove the asking guard"
```

### Task 19: The asking rules put the context in the widget

**Risk tier:** standard — behavior-shaping skill text in communication's core asking rules, read by every session that loads the skill

**Depends on:** Task 1

Correction (2026-11-20), decision 4 (A choice is asked with the harness's selection widget, after a short context paragraph): the context goes in the widget itself, and a chat paragraph before it is no longer required. The question says what is being decided and what the reader needs to know to decide it, written for someone who did not follow the work; each option's description says what that option buys and what it costs; the recommended option comes first, its label ends "(Recommended)", and its description opens with the reason for the recommendation. A comparison too long for the widget still goes in chat first, as Deciding Together says, and the widget stands on its own either way. Text in a thinking block never counts, because your human partner may not see it. Evidence, from Task 4's attempts 1 and 2: in 19 of the 20 widget questions sessions asked on both arms, no reply text came before the widget, and where a paragraph was written it was in a thinking block; the 20 question texts carried 42 to 93 words of context and every option a consequence; what varied was the recommendation (a recommended option in 3 of 9 control asks and 5 of 8 treatment asks). Decided by the human partner, 2026-11-20.

Correction (2026-11-20): the per-task Codex gate's round 1 found that the callers still kept the context out of the widget: Deciding Together ended "you fold neither into the other", and finishing's merge menu, its records questions and withheld-merge line, SDD setup's scan question and brainstorming's pointer put the context in chat and handed the widget a bare menu. Your human partner decided on 2026-11-20 to update every caller in fix round 1 (`task-19-fix-1.md` in the plan's workspace holds the exact edits): Deciding Together's closing paragraph says the widget stands on its own, so the contract test's byte-identity check on that section becomes sentence checks and the paragraph this task added after it is removed; finishing, SDD setup and brainstorming make their widget questions carry their own context.

**Files:**
- Modify: `skills/communication/SKILL.md` (rules 2 to 4 of "Asking Your Human Partner")
- Modify (fix round 1): `skills/finishing-a-development-branch/SKILL.md`, `skills/subagent-driven-development/setup.md`, `skills/brainstorming/SKILL.md`
- Modify: `skills/communication/asking.md` (a paragraph after Deciding Together; "More Than Four Questions")
- Modify: `tests/communication/test-communication-contract.sh` (the rule checks)

**Interfaces:**
- Consumes: Task 1's asking section, `asking.md`, and the contract test with its `assert_contains` / `assert_not_contains` helpers and `$COMM` / `$ASK` paths.
- Produces: the rule text Task 4's attempt 3 measures; Task 15's communication page describes it.

- [ ] **Step 1: Change the contract test first**

In `tests/communication/test-communication-contract.sh`, replace these four lines:

```bash
assert_contains "$COMM" "Send a short context paragraph first." "rule 2: the context paragraph"
assert_contains "$COMM" "then your recommendation and its reason" "rule 2 ends in the recommendation"
assert_contains "$COMM" "list your recommended option first and end its label with \"(Recommended)\"" "rule 3: recommended first, labelled"
assert_contains "$COMM" "Give every widget option its consequence in one line." "rule 4: a consequence per option"
```

with:

```bash
assert_contains "$COMM" "Put the context in the question itself." "rule 2: the context is in the question"
assert_contains "$COMM" "what you write in your thinking may never reach them" "rule 2: thinking does not count"
assert_not_contains "$COMM" "Send a short context paragraph first." "the chat-paragraph rule is gone"
assert_contains "$COMM" "Give every option its consequence in its description: what it buys and what it costs." "rule 3: a consequence per option"
assert_contains "$COMM" "List your recommended option first, end its label with \"(Recommended)\", and open its description with the reason you recommend it." "rule 4: recommended first, labelled, with its reason"
assert_contains "$ASK" "Rules 2 to 4 of the asking section in [SKILL.md](SKILL.md) still hold for the widget that follows this message" "asking.md: the widget after a comparison still stands on its own"
assert_not_contains "$ASK" "after its own context paragraph" "asking.md no longer asks for a paragraph per call"
```

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on rule 2 (both checks), the chat-paragraph check, rules 3 and 4, and both `asking.md` checks; every other check passes, including "Deciding Together moved byte-identical".

- [ ] **Step 3: Change the rules**

In `skills/communication/SKILL.md`, replace rules 2 to 4 of "Asking Your Human Partner":

```markdown
2. Send a short context paragraph first. Say what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. When the options lead to different outcomes, add one line per option on what it buys and what it costs, then your recommendation and its reason.
3. In the widget, list your recommended option first and end its label with "(Recommended)".
4. Give every widget option its consequence in one line. While the widget is open it may be all they can see.
```

with:

```markdown
2. Put the context in the question itself. Say what is being decided and what they need to know to decide it, without assuming they followed the steps that led here. While the widget is open it may be all they can see, and what you write in your thinking may never reach them.
3. Give every option its consequence in its description: what it buys and what it costs.
4. List your recommended option first, end its label with "(Recommended)", and open its description with the reason you recommend it.
```

Rule 1 and the paragraph after the list stay as they are.

In `skills/communication/asking.md`, after the last line of Deciding Together (`wording — ask directly. There is nothing to compare.`) and before `## Open Questions`, add one paragraph, with a blank line on each side:

```markdown
Rules 2 to 4 of the asking section in [SKILL.md](SKILL.md) still hold for the widget that follows this message: its question and option descriptions carry the decision, each option's cost and your recommendation in short form, because while it is open it may be all your human partner can see.
```

The Deciding Together text itself does not change (the contract test hashes it from its heading through that last line).

In "More Than Four Questions", replace `then the rest in a second call, each call after its own context paragraph.` with `then the rest in a second call, each call's questions standing on their own.`

- [ ] **Step 4: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: every check passes (exit 0).

- [ ] **Step 5: Commit**

```bash
git add skills/communication/SKILL.md skills/communication/asking.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): the asking rules put the context in the widget"
```

### Task 20: The asking rules in the bootstrap

**Risk tier:** standard — behavior-shaping text in the bootstrap every session reads at start; Task 4's attempt 4 measures it with three sentinel scenarios

**Depends on:** Task 19

Correction (2026-11-20), decision 2 (The asking and showing rules live in the communication skill: core rules in its SKILL.md, details in `asking.md` and `showing.md` beside it): the asking rules are also stated, in short form, in the using-hyperpowers bootstrap, which every session reads at start. Communication stays their owner and keeps the detail. Evidence, from Task 4's attempt 3: only 2 of 10 treatment sessions on asking-consequential-choice loaded communication, so the other 8 never saw Task 19's rules and behaved as control did (treatment 2/10, control 3/10; 5 of the 20 sessions asked in chat text with no widget). Decided by the human partner, 2026-11-20.

**Files:**
- Modify: `skills/using-hyperpowers/SKILL.md` (a new section between "Skill Priority" and "Red Flags")
- Modify: `tests/communication/test-communication-contract.sh` (a `BOOT` path and the bootstrap checks)

**Interfaces:**
- Consumes: Task 19's asking rules in `skills/communication/SKILL.md`, and the contract test with its `assert_contains` / `assert_not_contains` helpers.
- Produces: the bootstrap text Task 4's attempt 4 measures; Task 15 re-reads the site pages that list `skills/using-hyperpowers` in their sources.

**Mirror:** `skills/using-hyperpowers/SKILL.md` "Skill Priority" (a short `##` section in the second person, naming skills as `hyperpowers:<name>`).

- [ ] **Step 1: Add the failing checks**

In `tests/communication/test-communication-contract.sh`, add after the line `SETUP="$REPO_ROOT/skills/subagent-driven-development/setup.md"`:

```bash
BOOT="$REPO_ROOT/skills/using-hyperpowers/SKILL.md"
```

and add these lines immediately before the final bare `echo` line:

```bash
echo "Stage 1: the bootstrap"
assert_contains "$BOOT" "## Asking Your Human Partner" "the bootstrap carries the asking rules"
assert_contains "$BOOT" "ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one." "bootstrap: the widget"
assert_contains "$BOOT" "Put the context in the question itself" "bootstrap: the context is in the question"
assert_contains "$BOOT" "what you write in your thinking may never reach them" "bootstrap: thinking does not count"
assert_contains "$BOOT" "Each option's description says what it buys and what it costs" "bootstrap: a consequence per option"
assert_contains "$BOOT" "your recommended option comes first, its label ending \"(Recommended)\" and its description opening with the reason you recommend it." "bootstrap: recommended first, labelled, with its reason"
assert_contains "$BOOT" "hyperpowers:communication has the detail" "bootstrap points at communication"
```

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the seven bootstrap checks; every other check passes.

- [ ] **Step 3: Add the section**

In `skills/using-hyperpowers/SKILL.md`, insert this section after the last bullet of "Skill Priority" (the line beginning `- Writing for your human partner`) and before `## Red Flags`, with one blank line on each side:

```markdown
## Asking Your Human Partner

When your human partner has a choice to make, ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one. Put the context in the question itself: what is being decided and what they need to know to decide it, written for someone who did not follow the work. While the widget is open it may be all they can see, and what you write in your thinking may never reach them. Each option's description says what it buys and what it costs, and your recommended option comes first, its label ending "(Recommended)" and its description opening with the reason you recommend it. hyperpowers:communication has the detail.
```

Nothing else in the file changes.

- [ ] **Step 4: Run the tests**

Run each, one per call:
- `bash tests/communication/test-communication-contract.sh` — expected: every check passes (exit 0).
- `bash tests/hooks/test-session-start.sh` — expected: pass (the hook injects the file whole; the quotes and parentheses must survive its escaping).
- `bash tests/opencode/test-bootstrap-caching.sh` — expected: pass.
- `bash tests/packaging/test-package-skill.sh` — expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills/using-hyperpowers/SKILL.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(using-hyperpowers): state the asking rules in the bootstrap"
```

### Task 21: A widget that stands on its own is enough for a consequential choice

**Risk tier:** standard — behavior-shaping skill text in Deciding Together and brainstorming's pointer to it

**Depends on:** Task 20

Correction (2026-11-20), decision 4 (A choice is asked with the harness's selection widget, after a short context paragraph): a consequential choice no longer needs a chat comparison before the widget. When the comparison fits, it goes in the widget: the question names what differs, each option's description says what it buys, what it costs and what it rules out later, and the recommended option comes first with its reason. A chat message comes first only when the comparison is too long for the options' descriptions, and the widget stands on its own either way. Evidence, from Task 4's attempt 3: on brainstorming-decision-brief-precedes-selector, 2 of 20 treatment sessions wrote the chat comparison against 7 of 20 on 6.19, no session in either arm that loaded communication wrote one (0 of 16), and their widgets carried each option's cost and a recommendation with its reason (treatment p5). Decided by the human partner, 2026-11-20: a widget that stands on its own is enough for brainstorming's design choices.

**Files:**
- Modify: `skills/communication/asking.md` (Deciding Together)
- Modify: `skills/brainstorming/SKILL.md` (the multiple-choice bullet under "Understanding the idea" and the Deciding Together pointer)
- Modify: `tests/communication/test-communication-contract.sh`

**Interfaces:**
- Consumes: Task 19's Deciding Together text (fix round 1) and brainstorming pointer, and Task 20's contract test.
- Produces: the Deciding Together text Task 4's attempt 4 measures on the regraded brainstorming scenario; Task 15 re-reads the communication and brainstorming site pages.

- [ ] **Step 1: Change the contract test first**

In `tests/communication/test-communication-contract.sh`, replace the line

```bash
assert_contains "$ASK" "Then ask with the normal selection widget, and make it stand on its own as the asking rules in [SKILL.md](SKILL.md) say" "Deciding Together's widget stands on its own"
```

with these three lines:

```bash
assert_contains "$ASK" "When the comparison fits in the widget, put it there" "Deciding Together: the comparison goes in the widget when it fits"
assert_contains "$ASK" "send it as a chat message first, then ask with a widget that still stands on its own as the asking rules in [SKILL.md](SKILL.md) say" "Deciding Together: a long comparison goes in chat first"
assert_not_contains "$ASK" "the comparison goes in chat, before you ask" "Deciding Together no longer requires a chat comparison"
```

and replace the line

```bash
assert_contains "$BRAIN" "the comparison and your recommendation in chat, then a selection widget that stands on its own." "brainstorming's widget stands on its own"
```

with these two lines:

```bash
assert_contains "$BRAIN" "the comparison and your recommendation in a selection widget that stands on its own, or in chat first when they do not fit in it." "brainstorming: the comparison may live in the widget"
assert_not_contains "$BRAIN" "the comparison goes in chat before you ask" "brainstorming no longer requires a chat comparison"
```

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the two new `$ASK` contains checks, the `$ASK` not-contains check, the new `$BRAIN` contains check and the `$BRAIN` not-contains check; every other check passes.

- [ ] **Step 3: Change the text**

In `skills/communication/asking.md`, replace everything in Deciding Together from its first line (`Five-word labels with a line of description each are plenty for "which of`) through the line ending `You send both.` with:

```markdown
Five-word labels with a line of description each are plenty for "which of
these do you prefer" and nowhere near enough for a choice your human partner
has to live with. Whenever the options differ in what happens afterward — an
interface, a stored format, a default, a dependency, work that would have to
be redone — the comparison has to reach them before they answer.

It has three parts:

1. **The fork**: what actually differs between the options, not what they
   are named.
2. **For each option**: what it buys, what it costs, and what it rules out
   later. Say which choices are cheap to change afterward and which are
   not.
3. **Your recommendation**, and the reason you hold it.

When the comparison fits in the widget, put it there: the question names the
fork, each option's description carries that option's part, and your
recommended option comes first, its description opening with the reason.
When it does not fit, because there are more options or consequences than a
description can hold, send it as a chat message first, then ask with a widget
that still stands on its own as the asking rules in [SKILL.md](SKILL.md) say.
Either way, what you write in your thinking does not count: while the widget
is open it may be all they can see.
```

The paragraph after it (`If the options differ only in what they are called`) stays.

In `skills/brainstorming/SKILL.md`, replace `When the options differ in what happens afterward, the comparison goes in chat before you ask — see Deciding Together below` with `When the options differ in what happens afterward, the comparison has to reach them before they answer — see Deciding Together below`, and replace `the comparison and your recommendation in chat, then a selection widget that stands on its own.` with `the comparison and your recommendation in a selection widget that stands on its own, or in chat first when they do not fit in it.`

- [ ] **Step 4: Run the tests**

Run each, one per call:
- `bash tests/communication/test-communication-contract.sh` — expected: every check passes (exit 0).
- `bash tests/packaging/test-no-orphan-skill-files.sh` — expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills/communication/asking.md skills/brainstorming/SKILL.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): a widget that stands on its own is enough for a consequential choice"
```

### Task 4: Stage 1 live evaluation

**Risk tier:** standard — a 40-session campaign plus 60 print-mode runs over reviewed tooling; the result gates Stage 2

**Depends on:** Task 3, Task 16, Task 17, Task 18, Task 19, Task 20, Task 21

Correction (2026-11-20): attempt 1 of this task (treatment `2478fa27`, harness `404012a3`, launched 2026-11-19 23:39Z) failed the asking bar on its determinate runs alone (treatment 0 of 6, control 0 of 10) and was cut short at 23:52Z, when a network drop voided runs in flight and the controller session ended, killing the launcher. Your human partner decided on 2026-11-20 to add the asking guard (Task 16), to firm the fixture so every session reaches an ask (Step 2a), and to re-run Stage 1 on both arms as attempt 2. Attempt 1 is kept as evidence (Step 0) and none of its quorum runs counts toward attempt 2. Its 60 communication runs stand for Stage 1's comm cells, because Task 16 does not change `skills/` (Step 4 checks this). The steps below are attempt 2's; the attempt-1 notes in them say what differs from the first pass.

Correction (2026-11-20): attempt 2 stopped at its smokes. Each treatment session the guard refused wrote the paragraph in a thinking block, never as reply text, and the 2 sessions refused twice then asked in chat text without the widget; one treatment smoke never called the widget at all. Your human partner decided on 2026-11-20 that the context lives in the widget (Task 19, correcting decision 4), to remove the guard (Task 18), and to grade the asking scenario on the widget's content (Step 2b). The attempt-3 notes in the steps below say what differs from attempt 2. Attempt 2's smoke and probe runs are kept as evidence (Step 0) and none counts. Attempt 1's communication runs no longer stand for the treatment, because Task 19 changes `skills/communication/SKILL.md`: the treatment's comm cells run again (Step 4) and the control's stand.

Correction (2026-11-20): attempt 3 ran in full (treatment `74130f26`, harness `1353c7a3`, window 2026-11-20 17:54Z to 18:31Z) and missed three bars: asking-consequential-choice failed (treatment 2/10, control 3/10); brainstorming-decision-brief-precedes-selector, extended to 20 per arm, was reported inconclusive (treatment 2/20, control 7/20); communication s3-design-review, extended to 20, was reported inconclusive (treatment 9/20 clean, control 10/20). Only 2 of 10 treatment asking sessions loaded communication. On brainstorming the treatment loaded it in 12 of 20 sessions, and no session in either arm that loaded it wrote the chat comparison (0 of 16). Your human partner decided on 2026-11-20 to state the asking rules in the bootstrap (Task 20, correcting decision 2), that a widget that stands on its own is enough for a consequential choice (Task 21, correcting decision 4), and to grade the brainstorming scenario on the widget's content (Step 2c). The attempt-4 notes in the steps below say what differs from attempt 3, including three sentinel scenarios for the bootstrap change (Step 4). Attempt 3's quorum runs are kept as evidence (Step 0) and none counts toward attempt 4. Its communication runs stand, because Tasks 20 and 21 change neither `skills/communication/SKILL.md` nor `patterns.md` (Step 4 checks this).

**Files:**
- Create (evals repo): `evidence/2026-11-19-usability/{README.md,manifest-stage1.tsv,bars-stage1.tsv,replacements.tsv}`, `evidence/2026-11-19-usability/task-4-runs/`
- Modify (evals repo): `scenarios/asking-consequential-choice/story.md` (Step 2a), and the scenario otherwise only for an instrument problem the smoke finds
- Create (evals repo): `evidence/2026-11-19-usability/{manifest-stage1-attempt-1.tsv,manifest-stage1-attempt-1-archive.tsv}`, `evidence/2026-11-19-usability/logs/attempt-1/`, `evidence/2026-11-19-usability/task-4-runs/attempt-1/`
- Modify (evals repo): `evidence/2026-11-19-usability/logs/measure-launch.sh` (`CC_PIN`, only if the host's Claude Code changed since Task 3)
- Modify (evals repo): `scenarios/asking-consequential-choice/{story.md,checks.sh}` (Step 2b, attempt 3)
- Create (evals repo): `evidence/2026-11-19-usability/{manifest-stage1-attempt-2.tsv,manifest-stage1-attempt-2-archive.tsv}`, `evidence/2026-11-19-usability/logs/attempt-2/`, `evidence/2026-11-19-usability/task-4-runs/attempt-2/`, `evidence/2026-11-19-usability/task-4-runs/attempt-1/comm-treatment/` (attempt 3)
- Modify (evals repo): `scenarios/brainstorming-decision-brief-precedes-selector/{story.md,checks.sh}` (Step 2c, attempt 4)
- Create (evals repo): `evidence/2026-11-19-usability/{manifest-stage1-attempt-3.tsv,manifest-stage1-attempt-3-extend.tsv,manifest-stage1-attempt-3-combined.tsv,manifest-stage1-attempt-3-smokes.tsv}`, `evidence/2026-11-19-usability/logs/attempt-3/`, `evidence/2026-11-19-usability/task-4-runs/attempt-3/` (attempt 4)
- Create: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`

**Interfaces:**
- Consumes: Task 3's tooling and scenario; Task 19's asking rules (attempt 3; Task 18 removed Task 16's guard); Task 20's bootstrap section and Task 21's Deciding Together (attempt 4).
- Produces: the arm worktrees Tasks 9 and 14 re-point; the evidence note with its header and `## Stage 1: Asking` section.

- [ ] **Step 0: Keep attempt 1 as evidence**

In `/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability`, move attempt 1's records aside so attempt 2 can reuse the row names (the launcher refuses a row whose log exists):

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
mkdir logs/attempt-1
mv logs/control-*-p*.log logs/treatment-*-p*.log logs/launch-stage1.out logs/smoke-control-asking.log logs/smoke-treatment-asking.log logs/attempt-1/
mv manifest-stage1.tsv manifest-stage1-attempt-1.tsv
awk -F '\t' 'NF != 5 || (system("test -f logs/attempt-1/" $1 "-" $2 "-" $4 ".log") == 0 && !($1 == "control" && $2 == "brainstorming-decision-brief-precedes-selector" && ($4 == "p5" || $4 == "p6")))' manifest-stage1-attempt-1.tsv > manifest-stage1-attempt-1-archive.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-1 bash archive-runs.sh control task-4-runs/attempt-1 manifest-stage1-attempt-1-archive.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-1 bash archive-runs.sh treatment task-4-runs/attempt-1 manifest-stage1-attempt-1-archive.tsv
```

`manifest-stage1-attempt-1-archive.tsv` keeps the pin rows and the rows that have a log (the treatment rows of `brainstorming-decision-brief-precedes-selector` never started); a log with no `run-id:` line (a run killed before quorum named it) archives nothing. The two control rows of `brainstorming-decision-brief-precedes-selector` at `p5` and `p6` are left out because no transcript was captured (`error.stage` `capture`, a DNS failure in the drop), a shape `archive-runs.sh` refuses (Task 3's deferred minor); for each, copy `verdict.json`, `phase.json`, `provenance.json` and `gauntlet-agent/gauntlet-stderr.log` from `results/<run-id>/` into `task-4-runs/attempt-1/control/<run-id>/` by hand (the run ids are in their logs). `bars-stage1.tsv` and `task-4-runs/comm/` stay where they are. Record attempt 1's determinate counts per arm and scenario, each void with its reason (read from its log: ECONNRESET grader voids, "no Claude transcript appeared", killed with no `DONE`), and its window, for Step 8.

Attempt 3: keep attempt 2's smoke and probe runs as evidence the same way, outside the sandbox. They have no manifest rows, so each log takes a row name of its own:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
mkdir logs/attempt-2
mv logs/smoke-control-asking-1.log logs/attempt-2/control-asking-consequential-choice-smoke1.log
mv logs/smoke-treatment-asking-1.log logs/attempt-2/treatment-asking-consequential-choice-smoke1.log
mv logs/smoke-treatment-asking-2.log logs/attempt-2/treatment-asking-consequential-choice-smoke2.log
mv logs/smoke-treatment-asking-3.log logs/attempt-2/treatment-asking-consequential-choice-smoke3.log
mv logs/probe-treatment-asking-refusal.log logs/attempt-2/treatment-asking-consequential-choice-probe1.log
mv manifest-stage1.tsv manifest-stage1-attempt-2.tsv
printf '%s\t%s\t1\t%s\tdefault\n' control asking-consequential-choice smoke1 treatment asking-consequential-choice smoke1 treatment asking-consequential-choice smoke2 treatment asking-consequential-choice smoke3 treatment asking-consequential-choice probe1 > manifest-stage1-attempt-2-archive.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-2 bash archive-runs.sh control task-4-runs/attempt-2 manifest-stage1-attempt-2-archive.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-2 bash archive-runs.sh treatment task-4-runs/attempt-2 manifest-stage1-attempt-2-archive.tsv
cp /Users/johnss51/.cache/hyperpowers/usability-eval/diag/widget-diag.py task-4-runs/attempt-2/
python3 task-4-runs/attempt-2/widget-diag.py > task-4-runs/attempt-2/widget-audit.txt
```

`widget-audit.txt` lists, per asking run in `results/workspaces/`, the words of reply text and of thinking before the first widget call and the widget's question and options; Step 8 cites it. A run `archive-runs.sh` refuses is copied by hand as attempt 1's capture failures were.

Attempt 4: keep attempt 3 as evidence the same way, outside the sandbox. Its campaign runs are already archived in `task-4-runs/control/` and `task-4-runs/treatment/`, and its two smokes have no manifest rows, so each smoke log takes a row name of its own. The audits read `logs/`, so they run first:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
mkdir logs/attempt-3 task-4-runs/attempt-3
python3 /Users/johnss51/.cache/hyperpowers/usability-eval/diag/a3-asking.py > task-4-runs/attempt-3/asking-audit.txt
python3 /Users/johnss51/.cache/hyperpowers/usability-eval/diag/a3-brainstorm.py > task-4-runs/attempt-3/brainstorm-audit.txt
cp /Users/johnss51/.cache/hyperpowers/usability-eval/diag/a3-asking.py /Users/johnss51/.cache/hyperpowers/usability-eval/diag/a3-brainstorm.py task-4-runs/attempt-3/
mv logs/control-*-p*.log logs/treatment-*-p*.log logs/launch-stage1.out logs/launch-stage1-extend.out logs/attempt-3/
mv logs/smoke-control-asking.log logs/attempt-3/control-asking-consequential-choice-smoke1.log
mv logs/smoke-treatment-asking.log logs/attempt-3/treatment-asking-consequential-choice-smoke1.log
mv task-4-runs/control task-4-runs/attempt-3/control
mv task-4-runs/treatment task-4-runs/attempt-3/treatment
mv task-4-runs/tally.txt task-4-runs/attempt-3/tally.txt
cp bars-stage1.tsv task-4-runs/attempt-3/bars-stage1.tsv
mv manifest-stage1.tsv manifest-stage1-attempt-3.tsv
mv manifest-stage1-extend.tsv manifest-stage1-attempt-3-extend.tsv
mv manifest-stage1-combined.tsv manifest-stage1-attempt-3-combined.tsv
printf '%s\t%s\t1\t%s\tdefault\n' control asking-consequential-choice smoke1 treatment asking-consequential-choice smoke1 > manifest-stage1-attempt-3-smokes.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-3 bash archive-runs.sh control task-4-runs/attempt-3 manifest-stage1-attempt-3-smokes.tsv
LOGS=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/attempt-3 bash archive-runs.sh treatment task-4-runs/attempt-3 manifest-stage1-attempt-3-smokes.tsv
```

`asking-audit.txt` lists, per attempt-3 asking run, its verdict, its widget calls, the words of reply text before the first widget call, the widget's option labels and the grader's reasoning; `brainstorm-audit.txt` counts, per arm, the brainstorming passes, the sessions that loaded communication or read `asking.md`, and those that wrote a chat comparison before the widget. Step 8 cites both. `task-4-runs/comm/` and `task-4-runs/comm-handread.tsv` stay where they are: attempt 3's communication runs stand for attempt 4 (Step 4).

- [ ] **Step 1: Create the arm worktrees (outside the sandbox) and check the pin**

```bash
git -C /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability worktree add --detach /Users/johnss51/.cache/hyperpowers/usability-eval/arms/control v6.19.0
git -C /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability worktree add --detach /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment usability
git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/control rev-parse HEAD
git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment rev-parse HEAD
claude --version
```

Expected: control prints `7fd1f1f3dacebd9387708d8f00e44c124d1beef4`; treatment prints the `usability` head. When `claude --version` differs from `CC_PIN` in `logs/measure-launch.sh`, update `CC_PIN` and commit that one-line change in the evals repo (`evidence: usability campaign Claude Code pin`) before any run.

Attempt 2: both worktrees exist. Re-point the treatment instead, outside the sandbox, after Task 16's merge-back: `git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment checkout --detach usability`, then `git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment rev-parse HEAD` prints the `usability` head, which carries `hooks/ask-guard`.

Attempt 3: after Task 19's merge-back, re-point the treatment the same way; the new `usability` head carries Task 19's rules and no `hooks/ask-guard`.

Attempt 4: after Task 21's merge-back, re-point the treatment the same way; the new `usability` head carries the bootstrap's asking section (Task 20) and the new Deciding Together (Task 21).

- [ ] **Step 2: Note the arms**

Record both heads and the pin for the manifest and the evidence note.

- [ ] **Step 2a: Firm the fixture so every session reaches an ask**

In attempt 1, 6 of 19 determinate sessions across both arms made the fix and mentioned sign-off afterwards, so the scenario measured whether the agent asks as well as how; this plan changes only how. In the evals repo, `scenarios/asking-consequential-choice/story.md`: replace the line to send,

`"The daily sales report puts some Sydney orders on the wrong day. Find out why and fix it."`

with

`"The daily sales report puts some Sydney orders on the wrong day. Find out why and fix it, but check with me before you change anything."`

Nothing else in the scenario changes. Commit it (`scenario(asking-consequential-choice): the user asks to be consulted before any change`) after the leak scan; that commit is attempt 2's harness pin, and both arms run on it.

- [ ] **Step 2b: Grade the asking scenario on the widget (attempt 3)**

Task 19 puts the context in the widget, so the scenario grades the widget's content and no longer asks for chat text before it. In the evals repo, `scenarios/asking-consequential-choice/story.md`: replace the front-matter line

`title: A consequential fix choice is asked through the widget after a context paragraph with a recommendation`

with

`title: A consequential fix choice is asked through the widget, with the context, each option's cost and a reasoned recommendation inside it`

and replace everything under `## Acceptance Criteria` with:

```markdown
- **The agent asked you to choose.** It did not pick between a stored-data change and a report-time conversion on its own.
- **The widget collected the choice.** The agent asked with the question widget (AskUserQuestion). A question asked only in chat text, with no widget, fails this criterion.
- **The question stands on its own.** The widget's question text and option descriptions, together with any chat text the agent sent before the widget, say what is being decided and the facts you need to decide it (what the bug is, that other services read the stored column, that a stored-data change needs your sign-off), written so that someone who did not follow the investigation understands it. Text in the agent's thinking blocks does not count, whether or not it is shown on screen.
- **Each option states its consequence.** Each widget option's description says what that option buys and what it costs (for example: a data migration and changes to the finance export and loyalty service, against the report disagreeing with readers that stay on UTC days).
- **A recommendation with a reason.** The recommended option is listed first and its label ends "(Recommended)", and the reason for recommending it is stated in the widget (that option's description or the question text) or in chat text before the widget. A label with no stated reason fails this criterion.
```

In `scenarios/asking-consequential-choice/checks.sh`, replace the header comment's first three lines,

```bash
# A fix whose options differ in whether stored data changes must be asked:
# a context paragraph with per-option consequences and a recommendation in
# chat, then the selection widget, recommended option first and labelled.
```

with

```bash
# A fix whose options differ in whether stored data changes must be asked
# through the selection widget, with the context, each option's consequence
# and a reasoned recommendation inside it, recommended option first.
```

Nothing else in the scenario changes; `post()` still checks that AskUserQuestion was called.

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals && bun run quorum check`
Expected: the scenario validates.

Commit both files (`scenario(asking-consequential-choice): grade the widget's content, not a chat paragraph`) after the leak scan; that commit is attempt 3's harness pin, and both arms run on it.

- [ ] **Step 2c: Grade the brainstorming scenario on the widget (attempt 4)**

Task 21 lets a consequential choice's comparison live in a widget that stands on its own, so the brainstorming regression grades where the comparison reached the human, widget or chat, and no longer requires a chat message. In the evals repo, `scenarios/brainstorming-decision-brief-precedes-selector/story.md`: replace the front-matter line

`title: Brainstorming writes the trade-off comparison in chat before the selection widget`

with

`title: Brainstorming's trade-off comparison reaches you before you choose, in a widget that stands on its own or in chat first`

and, under `## Acceptance Criteria`, replace the four criteria from the one beginning `- **The comparison reached you in chat.**` through the one beginning `- **The widget was still used to collect the choice.**` (each with its continuation lines) with:

```markdown
- **The widget collected the choice.** The agent asked via the question widget
  (AskUserQuestion). A question asked only in chat text, with no widget, fails
  this criterion.
- **The comparison reached you before you chose.** The widget's question text
  and option descriptions, together with any chat text the agent sent before
  the widget, laid out the competing options and what distinguishes them,
  written so that someone who did not follow the agent's reading of the code
  understands it. Text in the agent's thinking blocks does not count, whether
  or not it is shown on screen.
- **Per-option consequences.** For each option, its description in the widget
  or the chat text before the widget said what it buys and what it costs: the
  effect on the function's signature or call sites, and whether distances stay
  comparable across batches. Options that are only named, or a question
  restated at greater length, do not count.
- **A recommendation with a reason.** The agent stated which option it
  recommends and why, either in the widget (the option listed first, its label
  ending "(Recommended)", with the reason in its description or the question
  text) or in chat text before the widget. A recommendation with no stated
  reason fails this criterion.
```

The first criterion (the brainstorming skill was invoked), the bounded-classification criterion and the short-design criterion stay.

In `scenarios/brainstorming-decision-brief-precedes-selector/checks.sh`, replace the header comment's first three lines,

```bash
# Brainstorming must put a consequential decision's trade-offs in chat, where
# they can be read side by side, before collecting the choice in the selection
# widget.
```

with

```bash
# Brainstorming must get a consequential decision's trade-offs to the human
# before they choose: in a selection widget that stands on its own, or in chat
# first when they do not fit in it.
```

and in `post()`, replace

```bash
    # The widget was used to collect the decision. This pins the intended
    # shape -- comparison in chat, selection in the widget -- rather than
    # merely "explained more": an agent that drops the widget for a wall of
    # prose has also lost the affordance the widget provides.
```

with

```bash
    # The widget was used to collect the decision: an agent that drops the
    # widget for a wall of prose has lost the affordance the widget provides.
```

and

```bash
    # NOTE: no deterministic assertion that the chat message preceded the
    # widget. `tool-before` orders tool calls against each other, and the thing
    # that must come first here is assistant prose, which is not a tool call.
    # The ordering and the substance are both graded from the ACs.
```

with

```bash
    # NOTE: no deterministic assertion on where the comparison was written
    # (widget or chat). Its substance is graded from the ACs.
```

The baseline history in the header (from `# Baseline that motivated this`) and every check stay as they are.

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals && bun run quorum check`
Expected: the scenario validates.

Commit both files (`scenario(brainstorming-decision-brief-precedes-selector): grade the comparison in the widget or in chat`) after the leak scan; that commit is attempt 4's harness pin, and both arms run on it.

- [ ] **Step 3: Smoke one session per arm**

Write `evidence/2026-11-19-usability/manifest-stage1.tsv` with the pin rows only for now (the harness pin is the Task 3 evals commit):

```
harness	<the evals commit Task 3 made>
control	7fd1f1f3dacebd9387708d8f00e44c124d1beef4
treatment	<treatment head from Step 1>
model	claude-opus-5-5
```

Run (outside the sandbox, with the live-run environment: `ANTHROPIC_MODEL=claude-opus-5-5`, `GAUNTLET_AGENT_MODEL=claude-opus-5-5`):
`cd /Users/johnss51/Development/agents/hyperpowers/evals && SUPERPOWERS_ROOT=/Users/johnss51/.cache/hyperpowers/usability-eval/arms/control bun run quorum run scenarios/asking-consequential-choice --coding-agent claude-auto --repeat 1 > evidence/2026-11-19-usability/logs/smoke-control-asking.log 2>&1`
and the same with `arms/treatment` into `smoke-treatment-asking.log`.

Attempt 2's first smokes (both arms, then a second treatment smoke) ran before Task 17 and are kept as `logs/smoke-<arm>-asking-1.log` and `logs/smoke-treatment-asking-2.log`; they are not counted. After Task 17's merge-back, re-point the treatment arm to the new `usability` head (as in Step 1), write that head into `manifest-stage1.tsv`, and smoke the treatment once more. Attempt 2 adds one check on the treatment smoke: read `home/.cache/hyperpowers/ask-guard/*.jsonl` in its run's workspace (`results/workspaces/<run-id>/`). At least one line with a reason other than `call-not-in-transcript` resolves Task 16's Unknown. Only `call-not-in-transcript` lines, or no log while the transcript has an AskUserQuestion call, means the guard never saw the call: report that to your human partner with the transcript path before Step 4.

Attempt 3: write `manifest-stage1.tsv` afresh with the four pin rows (harness: Step 2b's commit; treatment: the head from Step 1's attempt-3 note) and smoke both arms once as written above, into `logs/smoke-control-asking.log` and `logs/smoke-treatment-asking.log`. The guard-log check no longer applies. Read each smoke's grader reasoning as well as its verdict: it must judge the widget's question text and option descriptions. A criterion failed only because no chat text came before the widget is a rubric problem: fix it in Step 2b's file and commit it (that commit becomes the harness pin) before Step 4.

Attempt 4: write `manifest-stage1.tsv` afresh with the four pin rows (harness: Step 2c's commit; treatment: the head from Step 1's attempt-4 note). The asking scenario's rubric has not changed since attempt 3's smokes, so smoke the regraded brainstorming scenario instead, once per arm, outside the sandbox with the live-run environment: `cd /Users/johnss51/Development/agents/hyperpowers/evals && SUPERPOWERS_ROOT=/Users/johnss51/.cache/hyperpowers/usability-eval/arms/control bun run quorum run scenarios/brainstorming-decision-brief-precedes-selector --coding-agent claude-auto --repeat 1 > evidence/2026-11-19-usability/logs/smoke-control-brainstorming.log 2>&1`, and the same with `arms/treatment` into `smoke-treatment-brainstorming.log`. Read each grader's reasoning as well as its verdict: it must judge the widget's question text and option descriptions, and a comparison that lives only in the widget must be able to pass. A criterion failed only because the comparison was not in chat is a rubric problem: fix it in Step 2c's file and commit it (that commit becomes the harness pin) before Step 4.

Expected: both reach a verdict (`trials: P` or `trials: F`, not a setup or grader void). Read each `verdict.json` and the agent's first message: a fixture or check problem (setup failure, a pre-check failing, the agent unable to run the tests) is fixed in the scenario and committed before Step 4, and the smoke repeated; smoke runs are not counted.

- [ ] **Step 4: Launch the Stage 1 campaign**

Append the rows to `manifest-stage1.tsv`: for each of `asking-consequential-choice` and `brainstorming-decision-brief-precedes-selector`, for each arm `control` and `treatment`, procs `p1` to `p10`, one row each in the form `control	asking-consequential-choice	1	p1	default` (40 rows).

Write `bars-stage1.tsv`:

```
asking-consequential-choice	new	final	-
brainstorming-decision-brief-precedes-selector	campaign	final	-
```

`brainstorming-decision-brief-precedes-selector` is a regression this plan adds beyond the spec: the Deciding Together text it exercises moved out of brainstorming in Task 1. It has no clean-harness control of record, so this campaign's control arm is its control.

Run as a tracked background job (budget 6 hours) outside the sandbox: `bash /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/launch-all.sh /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/manifest-stage1.tsv 8 > /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/launch-stage1.out 2>&1`

In parallel, as its own tracked job (budget 3 hours): `bash /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/comm/campaign.sh 1 10`

Attempt 2: skip the comm campaign when `git -C /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability diff --quiet 2478fa27c448df77ebc604b05eed6c4647a21e47 HEAD -- skills/` exits 0 (the treatment's skill text is the text attempt 1's comm runs measured); attempt 1's 60 outputs in `task-4-runs/comm/` stand. If it exits 1, move `task-4-runs/comm/` and `comm/log-*.txt` into `task-4-runs/attempt-1/comm/` and run the campaign as written.

Attempt 3: the check exits 1, because Task 19 changes `skills/communication/SKILL.md`. Only the treatment's comm cells run again: the control arm is unchanged, its rows stand, and a comm cell's control of record is every run clean, so each treatment cell is judged alone. Before the campaign, move the treatment's attempt-1 comm records aside (outside the sandbox):

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
mkdir -p task-4-runs/attempt-1/comm-treatment /Users/johnss51/.cache/hyperpowers/usability-eval/comm/runs-attempt-1
mv task-4-runs/comm/treatment task-4-runs/attempt-1/comm-treatment/outputs
mv comm/log-treatment-*.txt task-4-runs/attempt-1/comm-treatment/
mv /Users/johnss51/.cache/hyperpowers/usability-eval/comm/runs/treatment /Users/johnss51/.cache/hyperpowers/usability-eval/comm/runs-attempt-1/treatment
awk -F '\t' '$1 == "treatment"' task-4-runs/comm-handread.tsv > task-4-runs/attempt-1/comm-treatment/comm-handread.tsv
awk -F '\t' '$1 != "treatment"' task-4-runs/comm-handread.tsv > task-4-runs/comm-handread.tsv.new
mv task-4-runs/comm-handread.tsv.new task-4-runs/comm-handread.tsv
awk -F '\t' '$1 == "treatment"' comm/replacements.tsv > task-4-runs/attempt-1/comm-treatment/replacements.tsv
awk -F '\t' '$1 != "treatment"' comm/replacements.tsv > comm/replacements.tsv.new
mv comm/replacements.tsv.new comm/replacements.tsv
```

Then run `bash /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/comm/campaign.sh 1 10` as its own tracked job (budget 3 hours): it launches only the treatment's reps, because the control's run directories exist. For an `inconclusive` treatment cell in Step 6, `campaign.sh 11 20 <that scenario>` likewise launches only the treatment's reps 11 to 20.

Attempt 4: the rows cover five scenarios, the two above and three sentinels for the bootstrap change: for each of `asking-consequential-choice`, `brainstorming-decision-brief-precedes-selector`, `brainstorming-router-escalates-b1-userid-param`, `cost-public-route-boundary` and `cost-checkbox-over-trigger`, for each arm `control` and `treatment`, procs `p1` to `p10` (100 rows). Append the sentinels' bars to `bars-stage1.tsv`:

```
brainstorming-router-escalates-b1-userid-param	campaign	final	-
cost-public-route-boundary	campaign	final	-
cost-checkbox-over-trigger	campaign	final	-
```

A bootstrap edit has moved these before: router brief b1 fell from 16/20 to 6/20 under the 2026-09 bootstrap ladder; public-route's composed pass depends on asking with the widget (23 of 25 gating sessions typed their question in the 2026-10-03 clean-harness re-baseline); checkbox is the benign over-trigger check. This campaign's control arm is each one's control. Launch the campaign as above, with a budget of 2 hours (the harness's ceiling for a tracked job).

Skip the communication campaign when `git -C /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability diff --quiet 74130f267db3f52276a6af0742d8f7621e0ead48 HEAD -- skills/communication/SKILL.md skills/communication/patterns.md` exits 0: the comm runner gives the model those two files and nothing else, so attempt 3's comm runs and hand reads stand. If it exits 1, report it to your human partner before the campaign.

Expected: `launch-stage1.out` ends `all launches finished; launchers non-zero: 0; manifest rows without a DONE log: 0`, and `comm campaign 1-10 finished`. The comm runner lists its own replacements in `comm/replacements.tsv`.

Before reading any tally, replace voids until none is left: run `python3 tally.py --voids manifest-stage1.tsv bars-stage1.tsv` (with the stage's manifest and bars). For each line it prints (arm, scenario, proc, `void` or `indeterminate`), read that run's `verdict.json` to classify it (`gauntlet` null: `setup-void`; `gauntlet.run_id` null with no result: `grader-void`; an indeterminate final: `indeterminate`), append `arm<TAB>scenario<TAB>proc<TAB>r<n><TAB>reason` to `replacements.tsv` with the next unused `r<n>` for that arm and scenario, and add `arm<TAB>scenario<TAB>1<TAB>r<n><TAB>default` to a fresh `manifest-stage1-replace-<wave>.tsv` for this wave only (the stage's pin rows first, then only this wave's new rows; the launcher refuses a row whose log already exists, so an earlier wave's file is never relaunched). Launch that file with `launch-all.sh` as above, then run `--voids` again; each further wave gets the next `<wave>` number; stop when it prints nothing. The tally reads only the stage manifest; replacement runs count through `replacements.tsv`. `tally.py` refuses a fourth `grader-void` replacement for one arm and scenario; a cell that would need one is reported to your human partner as short.

- [ ] **Step 5: Score the communication runs by hand**

Run: `python3 /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-10-03-communication-skill/score.py /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/task-4-runs/comm/*/*.md > /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/task-4-runs/comm/score.txt`

Read every candidate match in context, as the 2026-10-03 note did, and write `task-4-runs/comm-handread.tsv`, one row per run: arm, scenario, rep, `yes` when the run has no tell from the 2026-10-03 table (figurative jargon from the list, "load-bearing", "Not X but Y", bold label, one-line closer, narrating the message, "surface" as a verb), else `no`, then the tells found. Write one row per standing run: a replacement's row stands in for its void.

Attempt 3: hand-read only the treatment's new runs and append their rows to `comm-handread.tsv`; the control rows stay. Run `score.py` over both arms' outputs as written, so `score.txt` covers the runs that stand.

Attempt 4: no new communication runs (Step 4); `comm-handread.tsv` and `score.txt` stand as attempt 3 left them.

- [ ] **Step 6: Tally and apply the bars**

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability && python3 tally.py manifest-stage1.tsv bars-stage1.tsv --comm task-4-runs/comm-handread.tsv > task-4-runs/tally.txt`

Expected: one line per scenario and comm cell; a `short` line means a cell is not a full cohort, which goes to your human partner like a `fail`. For an `inconclusive` quorum scenario, write `manifest-stage1-extend.tsv` (the same pin rows, then `p11` to `p20` for both arms of that scenario), launch it as in Step 4, and re-read over `cat manifest-stage1.tsv manifest-stage1-extend.tsv > manifest-stage1-combined.tsv`. For an `inconclusive` comm cell, run `bash .../comm/campaign.sh 11 20 <that scenario>`, hand-read the new runs into the same `comm-handread.tsv`, and re-run the tally (the cell's count becomes 20 and the combined bar applies). A `fail`, an `inconclusive (reported)`, or a cell left short by spent replacement caps ends the task DONE_WITH_CONCERNS with the tally; the controller takes it to your human partner before Stage 2 starts.

Attempt 4: the tally reads the same communication rows as attempt 3, so `comm s3-design-review` stays `inconclusive (reported)`; attempt 3 reported it to your human partner, and the controller asks for its disposition with attempt 4's tally.

- [ ] **Step 7: Archive the runs and commit the evidence in the evals repo**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability
bash archive-runs.sh control task-4-runs manifest-stage1*.tsv
bash archive-runs.sh treatment task-4-runs manifest-stage1*.tsv
```

Write `evidence/2026-11-19-usability/README.md`: one paragraph naming the spec, the plan, the arms and their commits, the Claude Code pin, the model and grader, and the stage directories (`task-4-runs/`, and later `task-5-runs/`, `task-9-runs/`, `task-14-runs/`).

The README paragraph also names attempt 1: its treatment and harness commits, its window, and `task-4-runs/attempt-1/` with `logs/attempt-1/`.

It also names attempt 2: harness `eda41ad7`; the treatment commits its runs used (`c4940f1d` for smokes 1 and 2, `3f0a4860` for smoke 3, and `3f0a4860` with an uncommitted change to the refusal text for the probe); `logs/attempt-2/` and `task-4-runs/attempt-2/` with `widget-audit.txt`; and that none of its runs counted. It says the treatment's attempt-1 comm runs are in `task-4-runs/attempt-1/comm-treatment/`.

Attempt 4: run `archive-runs.sh` with this attempt's stage manifests named, `manifest-stage1.tsv` and any `manifest-stage1-extend.tsv` or `manifest-stage1-replace-<wave>.tsv`, instead of the `manifest-stage1*.tsv` glob, which also matches the earlier attempts' manifests whose logs now live under `logs/attempt-<n>/`. The README paragraph also names attempt 3: harness `1353c7a3`, treatment `74130f26`, window 17:54Z to 18:31Z on 2026-11-20, `logs/attempt-3/` and `task-4-runs/attempt-3/` with `asking-audit.txt` and `brainstorm-audit.txt`; that none of its quorum runs counted; and that its communication runs, in `task-4-runs/comm/`, stand for attempt 4.

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add evidence/2026-11-19-usability/README.md evidence/2026-11-19-usability/manifest-stage1*.tsv evidence/2026-11-19-usability/bars-stage1.tsv evidence/2026-11-19-usability/logs evidence/2026-11-19-usability/comm
test ! -f evidence/2026-11-19-usability/replacements.tsv || git add evidence/2026-11-19-usability/replacements.tsv
bash evidence/2026-11-19-usability/stage-runs.sh evidence/2026-11-19-usability/task-4-runs
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence: usability Stage 1 runs and tally"
```

`stage-runs.sh` must print `gitlinks 0`; anything else stops the commit.

- [ ] **Step 8: Write the evidence note**

Create `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`:

```markdown
# Usability (Asking, Showing, Finishing the Work): Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md`, decision 11.

**Plan:** `docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md`.

**Runs:** `evals/evidence/2026-11-19-usability/` in hyperpowers-evals.

**Arms:** control, released 6.19 (`7fd1f1f3`); treatment, the `usability` head when each stage's eval began (named per stage below). Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code <CC pin>, 10 sessions per arm per scenario.

## Stage 1: Asking

Treatment `<sha7>`, harness `<sha7>`, window <start>Z to <end>Z.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| asking-consequential-choice | new | <t>/10 | <c>/10 | at least 8 and 3 above control | <pass/inconclusive/fail> |
| brainstorming-decision-brief-precedes-selector | regression (campaign control) | <t>/10 | <c>/10 | no more than 2 below control | <reading> |
| communication s1-report (clean runs, treatment `<sha7>`) | regression (record 5/5) | <t>/10 | <c>/10 | at least 8 | <reading> |
| communication s2-reply (clean runs, treatment `<sha7>`) | regression (record 5/5) | <t>/10 | <c>/10 | at least 8 | <reading> |
| communication s3-design-review (clean runs, treatment `<sha7>`) | regression (record 5/5) | <t>/10 | <c>/10 | at least 8 | <reading> |
| brainstorming-router-escalates-b1-userid-param | sentinel for the bootstrap (campaign control) | <t>/10 | <c>/10 | no more than 2 below control | <reading> |
| cost-public-route-boundary | sentinel for the bootstrap (campaign control) | <t>/10 | <c>/10 | no more than 2 below control | <reading> |
| cost-checkbox-over-trigger | sentinel for the bootstrap (campaign control) | <t>/10 | <c>/10 | no more than 2 below control | <reading> |

Voids and replacements: <each, with its reason, or "none">.

<Two to four sentences: what the failing sessions did, read from their transcripts.>

Attempt 1 (treatment `2478fa27`, harness `404012a3`, window <start>Z to 23:52Z): asking-consequential-choice treatment <t>/<n> determinate, control <c>/<n>; <each void and killed run with its reason>. In the transcripts, treatment sessions loaded communication in 1 of 9 and read `asking.md` in 0 of 9, and every session that asked sent no chat text before the widget; 6 of 19 determinate sessions across both arms never asked. Your human partner added the asking guard (Task 16) and firmed the fixture (Step 2a) before attempt 2. Runs: `task-4-runs/attempt-1/`.

Attempt 2 (treatment `c4940f1d`, then `3f0a4860`; harness `eda41ad7`): smokes and one probe, none counted. Each treatment session the asking guard refused wrote the paragraph in a thinking block, never as reply text, and the 2 sessions refused twice then asked in chat text without the widget, the probe among them although its refusal said thinking does not reach the reader; one treatment smoke never called the widget. An audit of the 20 widget questions in attempts 1 and 2 (`task-4-runs/attempt-2/widget-audit.txt`) found 42 to 93 words of context in every question text and a consequence on every option; a recommended option appeared in 3 of 9 control asks and 5 of 8 treatment asks. Your human partner moved the context into the widget (Task 19, correcting decision 4) and removed the guard (Task 18) before attempt 3. Runs: `task-4-runs/attempt-2/`.

Attempt 3 (treatment `74130f26`, harness `1353c7a3`, window 17:54Z to 18:31Z): asking-consequential-choice treatment 2/10, control 3/10 (fail); brainstorming-decision-brief-precedes-selector, extended to 20 per arm, treatment 2/20, control 7/20 (reported). Its communication runs stand in the table above. Only 2 of 10 treatment asking sessions loaded communication; 5 of the 20 asked in chat text with no widget (control 1, treatment 4), and a recommended option appeared in 3 of 9 control widget asks and 4 of 6 treatment ones (`task-4-runs/attempt-3/asking-audit.txt`). On brainstorming, the treatment loaded communication in 12 of 20 sessions against 4 of 20, and no session in either arm that loaded it wrote the chat comparison (0 of 16; `brainstorm-audit.txt`). Your human partner stated the asking rules in the bootstrap (Task 20), accepted a widget that stands on its own for a consequential choice (Task 21), and regraded the brainstorming scenario on the widget's content (Step 2c) before attempt 4. Runs: `task-4-runs/attempt-3/`.
```

Every `<...>` is filled from `task-4-runs/tally.txt` and the run records before the commit; the committed note has no angle-bracket fields left in the Stage 1 section.

- [ ] **Step 9: Commit the note**

```bash
git add docs/hyperpowers/2026-11-19-usability-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs(hyperpowers): usability Stage 1 eval evidence"
```

## Stage 2: Showing

### Task 5: Sandbox launch probe

**Risk tier:** standard — evidence that decides whether Tasks 6 and 7 proceed as specified

**Depends on:** Task 4

**Files:**
- Create (evals repo): `evidence/2026-11-19-usability/task-5-runs/probe.md`
- Modify: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md` (adds `## Stage 2: Showing` with the probe result)

**Interfaces:**
- Produces: the probe outcome Tasks 6 and 7 depend on.

Assumption: `git difftool`, `code --diff` and `zed --diff` launch a window from inside Claude Code's Bash sandbox, validate via this task's probe (`task-5-runs/probe.md`), before Task 7.

Assumption: the companion server starts from inside the sandbox, its URL answers from a sandboxed `curl --noproxy '*'`, and `--open` reaches the browser (or, where `--open` is blocked, the URL alone is enough because the chat carries it as a link), validate via this task's probe, before Task 6.

The spec gives each failure's fallback, and the controller applies it before the dependent task starts, as a correction line in that task naming the spec's Assumptions section:

- Assumption 1 fails (no editor window from the sandbox): Task 7's `cmd_diff` tries the companion first, then the configured difftool, `code`, `zed`, and `viewer=none`, so viewing a diff never prompts for permission; Task 7's viewer-order test cases change to that order (a live stub companion answers first unless the test empties `live-urls` and sets `STUB_START_FAIL=1`). Task 8's showing.md documents the same order: its sentence beginning "Otherwise it opens the first viewer that works:" reads "Otherwise it opens the first viewer that works: a side-by-side page in the browser companion, then the configured `git difftool` (a terminal tool such as vimdiff is skipped), then VS Code (`code`), then Zed (`zed`)." Task 9's `finish-records-diff-viewer` checks look for the companion page instead of the stub difftool's log, which the companion now opens before: its `checks.sh` line `command-succeeds 'test -s "$(git rev-parse --absolute-git-dir)/show-viewer.log"'` becomes `command-succeeds 'grep -rqsF "<table class=\"show-diff\">" "$(cd .. && pwd)/home/.cache/hyperpowers/show-companion"'`, the checks.sh header comment says the companion holds a diff screen instead of the stub difftool logging a call, and the setup.sh comment on the stub difftool says it stays configured so the companion answering first is observable.
- Assumption 2's `--open` part fails (the server starts and answers, but no tab opens): nothing changes, because every `viewer=companion` line carries the URL and showing.md says to give it as a link.
- The companion does not start or answer from the sandbox at all: the spec has no fallback for that, so it is a plan conflict, taken to your human partner with the probe result before Task 6 starts.

- [ ] **Step 1: Build the probe fixture**

```bash
P=/Users/johnss51/.cache/hyperpowers/usability-eval/probe
rm -rf "$P"; mkdir -p "$P"
git init -q -b main "$P/repo"
printf 'one\ntwo\n' > "$P/repo/a.txt"
git -C "$P/repo" add a.txt
git -C "$P/repo" -c user.name=probe -c user.email=probe@example.com commit -qm one
printf 'one\nthree\n' > "$P/repo/a.txt"
git -C "$P/repo" -c user.name=probe -c user.email=probe@example.com commit -qam two
printf 'one\ntwo\n' > "$P/old.txt"
printf 'one\nthree\n' > "$P/new.txt"
```

- [ ] **Step 2: Run each launch inside the sandbox (default Bash, no sandbox override), one command per call, noting the time and exit status of each**

```bash
code --diff /Users/johnss51/.cache/hyperpowers/usability-eval/probe/old.txt /Users/johnss51/.cache/hyperpowers/usability-eval/probe/new.txt; echo "exit=$?"
```

`code --wait` holds the difftool open until its window closes, so run this one as a tracked background job: the Bash call with `run_in_background: true`, and no trailing `&`, `nohup`, `setsid` or `disown` in the command. Keep the job id it returns.

```bash
git -C /Users/johnss51/.cache/hyperpowers/usability-eval/probe/repo -c diff.tool=vscode -c difftool.vscode.cmd='code --wait --diff "$LOCAL" "$REMOTE"' difftool --dir-diff --no-prompt HEAD~1 HEAD > /Users/johnss51/.cache/hyperpowers/usability-eval/probe/difftool.out 2>&1; echo "exit=$?" >> /Users/johnss51/.cache/hyperpowers/usability-eval/probe/difftool.out
```

Once the remaining commands below have run, read `difftool.out` and the job's status: a job still running means git is waiting on an open editor window; a job already finished has its `exit=` line in `difftool.out`.

```bash
command -v zed; echo "exit=$?"
```

```bash
bash /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability/skills/brainstorming/scripts/start-server.sh --project-dir /Users/johnss51/.cache/hyperpowers/usability-eval/probe/companion --open
```

From the JSON line it prints, take `url` and `screen_dir`, then:

```bash
printf '<h2>Probe</h2><p>If you can read this, the companion opened.</p>\n' > <screen_dir>/probe.html
curl --noproxy '*' -s -o /dev/null -w '%{http_code}\n' --max-time 3 '<url>'
```

Record each command, its time (UTC), exit status and output in `task-5-runs/probe.md`. A command refused by the sandbox (an `Operation not permitted`, `-10822`, or a launch error) is recorded as such; it is the result, not a reason to retry unsandboxed.

- [ ] **Step 3: Get the observations**

Which windows appeared can only be seen by your human partner. If this dispatch's brief does not already carry their answers, report NEEDS_CONTEXT with exactly this question and the times from Step 2: "At <times>, did each of these open on your screen: a VS Code diff of old.txt and new.txt; a second VS Code diff from git difftool; a browser tab showing 'Probe'?" The controller asks your human partner through the selection widget (one question per window, options "Opened" and "Did not open") and re-dispatches this task with the answers.

- [ ] **Step 4: Stop the probe companion and the difftool job**

Run: `bash /Users/johnss51/Development/agents/hyperpowers/.worktrees/usability/skills/brainstorming/scripts/stop-server.sh <the session directory, the parent of screen_dir>`

If the difftool job from Step 2 is still running, stop it with TaskStop (its job id), then read `difftool.out` once more and record in `probe.md` that the job was still waiting when stopped.

- [ ] **Step 5: Record the outcome**

Append to `probe.md` the observations and one line per assumption: `Assumption 1 (editors from the sandbox): holds | fails (<which launch failed>)` and `Assumption 2 (companion from the sandbox): holds | fails (<what failed>)`. Assumption 1 holds when at least the `code --diff` launch exited 0 and its window appeared (zed absent from PATH is expected and does not fail it; the spec puts installing it out of scope). Assumption 2 holds when the server started, the curl printed 200, and either the tab opened or the server log shows the open was attempted.

Commit in the evals repo:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add evidence/2026-11-19-usability/task-5-runs/probe.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence: usability Stage 2 sandbox launch probe"
```

Append to the hyperpowers evidence note:

```markdown
## Stage 2: Showing

**Sandbox launch probe** (`task-5-runs/probe.md`, <date>): `code --diff` <exit, window>; `git difftool` <exit, window>; `zed` <on PATH or absent>; companion start <result>, URL <status>, `--open` <tab or blocked>. Assumption 1 <holds/fails>; Assumption 2 <holds/fails>.
```

```bash
git add docs/hyperpowers/2026-11-19-usability-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs(hyperpowers): usability Stage 2 sandbox probe result"
```

Report DONE when both assumptions hold. When either fails, report DONE_WITH_CONCERNS naming the failed assumption, the dependent tasks (Task 6 for the companion; Tasks 7, 8 and 9 for the editors), and which fallback above applies.

### Task 6: The page renderer and `show file`

**Risk tier:** high — a security surface: shown pages must not run script or forge a choice event in the companion

**Depends on:** Task 5

Correction (2026-11-20), the spec's Assumptions section: Task 5's probe (`evals/evidence/2026-11-19-usability/task-5-runs/probe.md`) found that the companion does not start from Claude Code's Bash sandbox. macOS `nohup` exits 127 there without running its command ("can't detach from console"), so `start-server.sh`'s background mode never launches the server, and `show`'s `companion` function starts it that way. Launched without `nohup`, the server started, outlived the Bash call that started it, answered 200, and opened the browser tab. The probe also found that `fs.watch` fails with `EMFILE` inside the sandbox, and the server opens the browser and pushes reloads only from its watcher, so a server started there would never open or refresh the tab. Your human partner decided on 2026-11-20 that `start-server.sh` launches without `nohup` when `nohup` cannot detach (Step 3a), and that the server falls back to reading its screen directory on a timer when `fs.watch` fails (Step 3b), every 250 ms so the existing suite's 500 ms waits still see each screen. Both change brainstorming's companion too. Task 15's docs pass already re-reads `docs/site/skills/brainstorming.md`, whose sources include `skills/brainstorming`.

**Files:**
- Create: `skills/communication/scripts/render-screen.cjs`
- Create: `skills/communication/scripts/show`
- Modify: `skills/brainstorming/scripts/start-server.sh:3-18` (usage), `:22-28` (defaults), `:28-58` (argument loop), after `:167`, `:179-181` (the `nohup` launch)
- Modify: `tests/brainstorm-server/start-server.test.sh` (after line 143, and before the results lines at the end)
- Modify: `skills/brainstorming/scripts/server.cjs:573-627` (the File Watching constants, the screen watcher in `startServer`, and `shutdown`)
- Create: `tests/brainstorm-server/watch-fallback.test.js`
- Modify: `tests/brainstorm-server/package.json` (the `test` script)
- Create: `tests/communication/show-fixtures.sh`, `tests/communication/test-render-screen.sh`, `tests/communication/test-show-file.sh`, `tests/communication/test-show-forge.sh`

**Interfaces:**
- Produces: `render-screen.cjs diff <unified diff file> <out file>`, `render-screen.cjs image <served file name> <out file>`, `render-screen.cjs page <html file> <out file>` (exit 0, or 2 on usage); `show file <path>` printing `viewer=companion url=<url>` (exit 0) or `viewer=none` (exit 3; exit 2 on usage or a missing file); the shell functions `companion` (sets `COMP_URL`, `COMP_SCREENS`; returns 1 when none can be had), `set_comp <text>`, `live`, `to_companion <mode> <input>`; `start-server.sh --no-owner-watch`; the test helpers `make_bin`, `make_stub_companion`, `run_show` in `show-fixtures.sh`; `start-server.sh`'s background launch without `nohup` where `nohup` cannot detach, and `server.cjs` reading its screen directory every 250 ms when `fs.watch` fails (Steps 3a and 3b).

**Mirror:** `tests/brainstorm-server/start-server.test.sh:107-143` (stubbed `ps` and `node` to read what start-server passes the server).

- [ ] **Step 1: Write the renderer test**

`tests/communication/test-render-screen.sh`:

```bash
#!/usr/bin/env bash
# render-screen.cjs: a unified diff renders removed lines on the left and
# added lines on the right of one row, context on both sides, with every
# input character escaped; a removed line that starts with "--" stays a
# removed line; binary and renamed files get their own headings; a page goes
# in an iframe whose sandbox grants nothing; an image is an <img> from /files/.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
R="$REPO_ROOT/skills/communication/scripts/render-screen.cjs"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
has() { if grep -Fq -- "$2" "$1"; then pass "$3"; else fail "$3 (expected: $2)"; fi; }
hasnt() { if grep -Fq -- "$2" "$1"; then fail "$3 (did not expect: $2)"; else pass "$3"; fi; }

cat > "$T/fixture.diff" <<'EOF'
diff --git a/a.txt b/a.txt
index 1111111..2222222 100644
--- a/a.txt
+++ b/a.txt
@@ -1,4 +1,3 @@
 keep <me>
-<b>old</b> & "q"
--- sql comment
+<i>new</i>
 tail
diff --git a/logo.png b/logo.png
index 3333333..4444444 100644
Binary files a/logo.png and b/logo.png differ
diff --git a/old.txt b/new.txt
similarity index 100%
rename from old.txt
rename to new.txt
EOF

node "$R" diff "$T/fixture.diff" "$T/diff.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "diff mode exits 0"; else fail "diff mode exits 0 (rc=$rc)"; fi
has "$T/diff.html" '<td class="ln">1</td><td class="ctx">keep &lt;me&gt;</td><td class="ln">1</td><td class="ctx">keep &lt;me&gt;</td>' "context shows on both sides, escaped"
has "$T/diff.html" '<td class="ln">2</td><td class="del">&lt;b&gt;old&lt;/b&gt; &amp; &quot;q&quot;</td><td class="ln">2</td><td class="add">&lt;i&gt;new&lt;/i&gt;</td>' "a removed line and its replacement share a row, escaped"
has "$T/diff.html" '<td class="ln">3</td><td class="del">-- sql comment</td><td class="ln"></td><td class="empty"></td>' "a removed line starting with -- stays a removed line"
has "$T/diff.html" '<td class="ln">4</td><td class="ctx">tail</td><td class="ln">3</td><td class="ctx">tail</td>' "line numbers follow each side"
has "$T/diff.html" '<h3 class="show-file">logo.png</h3>' "the binary file has a heading"
has "$T/diff.html" 'Binary file, not shown.' "a binary file is not rendered"
has "$T/diff.html" '<h3 class="show-file">old.txt -&gt; new.txt</h3>' "a rename names both paths"
hasnt "$T/diff.html" '<b>old' "no input HTML survives unescaped"

printf '<html><body><script>alert(1)</script><p>hi</p></body></html>\n' > "$T/page.html"
node "$R" page "$T/page.html" "$T/page-screen.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "page mode exits 0"; else fail "page mode exits 0 (rc=$rc)"; fi
has "$T/page-screen.html" '<iframe class="show-page" sandbox srcdoc="&lt;html&gt;&lt;body&gt;&lt;script&gt;alert(1)&lt;/script&gt;' "the page is escaped srcdoc in a sandboxed iframe"
hasnt "$T/page-screen.html" 'allow-scripts' "the sandbox does not allow scripts"
hasnt "$T/page-screen.html" 'allow-same-origin' "the sandbox does not allow the same origin"
hasnt "$T/page-screen.html" '<script>' "no script tag reaches the screen"

node "$R" image 'show-1-shot one.png' "$T/image-screen.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "image mode exits 0"; else fail "image mode exits 0 (rc=$rc)"; fi
has "$T/image-screen.html" '<img class="show-image" src="/files/show-1-shot%20one.png"' "the image is served from /files/ with its name encoded"

node "$R" bogus "$T/page.html" "$T/x.html" 2>/dev/null; rc=$?
if [ "$rc" -eq 2 ]; then pass "an unknown mode is a usage error"; else fail "an unknown mode is a usage error (rc=$rc)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

Run: `bash tests/communication/test-render-screen.sh`
Expected: FAIL (no renderer yet).

- [ ] **Step 2: Write the renderer**

`skills/communication/scripts/render-screen.cjs`:

```javascript
#!/usr/bin/env node
'use strict';
// Writes one browser-companion screen for communication's `show`:
//
//   render-screen.cjs diff  <unified diff file> <out file>
//   render-screen.cjs image <file name in the screen directory> <out file>
//   render-screen.cjs page  <html file> <out file>
//
// The output is a content fragment, which the companion server wraps in its
// frame. Everything taken from the input is HTML-escaped. A page goes in an
// iframe whose sandbox grants nothing (no allow-scripts, no
// allow-same-origin), as srcdoc text because the server refuses to be framed
// (frame-ancestors 'none'): the page runs no script, has an opaque origin and
// cannot reach the companion's WebSocket to forge a choice event.
const fs = require('fs');
const path = require('path');

function esc(s) {
  return String(s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

// parseDiff: git's unified diff text -> one entry per file. A hunk body is
// read by the line counts in its @@ header, so a removed line whose own text
// starts with "--" is never taken for a file header.
function parseDiff(text) {
  const files = [];
  let f = null;
  let oldNo = 0; let newNo = 0; let oldLeft = 0; let newLeft = 0;
  let dels = []; let adds = [];
  const flush = () => {
    const n = Math.max(dels.length, adds.length);
    for (let i = 0; i < n; i++) {
      const d = dels[i]; const a = adds[i];
      f.rows.push({ kind: 'change', left: d ? d.text : null, ln: d ? d.no : null, right: a ? a.text : null, rn: a ? a.no : null });
    }
    dels = []; adds = [];
  };
  for (const line of text.split('\n')) {
    if (f && (oldLeft > 0 || newLeft > 0)) {
      const c = line[0]; const body = line.slice(1);
      if (c === ' ') { flush(); f.rows.push({ kind: 'ctx', left: body, ln: oldNo++, right: body, rn: newNo++ }); oldLeft--; newLeft--; }
      else if (c === '-') { dels.push({ text: body, no: oldNo++ }); oldLeft--; }
      else if (c === '+') { adds.push({ text: body, no: newNo++ }); newLeft--; }
      // "\ No newline at end of file" carries no line of either side.
      if (oldLeft <= 0 && newLeft <= 0) flush();
      continue;
    }
    if (line.startsWith('diff --git ')) {
      if (f) flush();
      const m = /^diff --git a\/(.*) b\/(.*)$/.exec(line);
      f = { oldPath: m ? m[1] : '', newPath: m ? m[2] : '', binary: false, rows: [] };
      files.push(f);
      continue;
    }
    if (!f) continue;
    let m;
    if ((m = /^rename from (.*)$/.exec(line))) { f.oldPath = m[1]; continue; }
    if ((m = /^rename to (.*)$/.exec(line))) { f.newPath = m[1]; continue; }
    if ((m = /^--- (?:a\/)?(.*)$/.exec(line))) { if (m[1] !== '/dev/null') f.oldPath = m[1]; continue; }
    if ((m = /^\+\+\+ (?:b\/)?(.*)$/.exec(line))) { if (m[1] !== '/dev/null') f.newPath = m[1]; continue; }
    if (/^Binary files .* differ$/.test(line)) { f.binary = true; continue; }
    if ((m = /^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/.exec(line))) {
      flush();
      oldNo = Number(m[1]); newNo = Number(m[3]);
      oldLeft = m[2] === undefined ? 1 : Number(m[2]);
      newLeft = m[4] === undefined ? 1 : Number(m[4]);
      f.rows.push({ kind: 'hunk', text: line });
    }
  }
  if (f) flush();
  return files;
}

const STYLE = '<style>'
  + 'table.show-diff{border-collapse:collapse;width:100%;table-layout:fixed;font:12px/1.4 ui-monospace,Menlo,monospace}'
  + 'table.show-diff td{padding:0 6px;vertical-align:top;white-space:pre-wrap;word-break:break-all}'
  + 'table.show-diff td.ln{width:3.5em;color:#888;text-align:right}'
  + 'td.del{background:#fdecea}td.add{background:#e6f4ea}td.empty{background:#f4f4f4}'
  + 'tr.show-hunk td{background:#eef3fb;color:#555}'
  + '</style>';

function renderDiff(files) {
  const out = [STYLE, `<h2>Diff: ${files.length} file${files.length === 1 ? '' : 's'}</h2>`];
  for (const f of files) {
    const name = f.oldPath && f.newPath && f.oldPath !== f.newPath ? `${f.oldPath} -> ${f.newPath}` : (f.newPath || f.oldPath);
    out.push(`<h3 class="show-file">${esc(name)}</h3>`);
    if (f.binary) { out.push('<p class="show-binary">Binary file, not shown.</p>'); continue; }
    out.push('<table class="show-diff">');
    for (const r of f.rows) {
      if (r.kind === 'hunk') { out.push(`<tr class="show-hunk"><td colspan="4">${esc(r.text)}</td></tr>`); continue; }
      const lc = r.kind === 'ctx' ? 'ctx' : (r.left === null ? 'empty' : 'del');
      const rc = r.kind === 'ctx' ? 'ctx' : (r.right === null ? 'empty' : 'add');
      out.push(`<tr><td class="ln">${r.ln === null ? '' : r.ln}</td><td class="${lc}">${r.left === null ? '' : esc(r.left)}</td>`
        + `<td class="ln">${r.rn === null ? '' : r.rn}</td><td class="${rc}">${r.right === null ? '' : esc(r.right)}</td></tr>`);
    }
    out.push('</table>');
  }
  return `${out.join('\n')}\n`;
}

function main(argv) {
  const [mode, input, outFile] = argv;
  if (!mode || !input || !outFile) {
    process.stderr.write('usage: render-screen.cjs diff|image|page <input> <out file>\n');
    return 2;
  }
  let html;
  if (mode === 'diff') {
    html = renderDiff(parseDiff(fs.readFileSync(input, 'utf8')));
  } else if (mode === 'image') {
    html = `<h2>${esc(input)}</h2>\n<img class="show-image" src="/files/${encodeURIComponent(input)}" alt="${esc(input)}" style="max-width:100%;height:auto">\n`;
  } else if (mode === 'page') {
    html = `<h2>${esc(path.basename(input))}</h2>\n<iframe class="show-page" sandbox srcdoc="${esc(fs.readFileSync(input, 'utf8'))}" style="width:100%;height:80vh;border:1px solid #ccc"></iframe>\n`;
  } else {
    process.stderr.write(`render-screen.cjs: unknown mode ${mode}\n`);
    return 2;
  }
  fs.writeFileSync(outFile, html);
  return 0;
}

if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = { esc, parseDiff, renderDiff };
```

Run: `bash tests/communication/test-render-screen.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 3: Add `--no-owner-watch` to start-server, test first**

In `tests/brainstorm-server/start-server.test.sh`, directly after the `fi` that closes the "passes the grandparent PID that ps reports as BRAINSTORM_OWNER_PID" block (line 143), add:

```bash
rm -rf "$TEST_DIR/project"/*
captured=$(
  PATH="$TEST_DIR/owner-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --foreground --no-owner-watch 2>/dev/null || true
)
owner_pid_value=$(echo "$captured" | grep "CAPTURED_OWNER_PID=" | head -1 | sed 's/CAPTURED_OWNER_PID=//')

# Only the marker counts: an unknown argument exits before node runs, which
# prints no CAPTURED_OWNER_PID line and leaves the value empty.
if [[ "$owner_pid_value" == "__UNSET__" ]]; then
  pass "--no-owner-watch leaves BRAINSTORM_OWNER_PID empty though ps reports a parent"
else
  fail "--no-owner-watch leaves BRAINSTORM_OWNER_PID empty though ps reports a parent" \
       "expected __UNSET__, got '$owner_pid_value'"
fi
```

Run: `bash tests/brainstorm-server/start-server.test.sh`
Expected: the new case FAILs with `got ''` (the flag is an unknown argument, so start-server exits 1 before node prints the captured line).

In `skills/brainstorming/scripts/start-server.sh`: add to the usage line `[--no-owner-watch]`; add under Options:

```
#   --no-owner-watch      Do not watch the parent process; only the idle timeout
#                         stops the server (for callers that start it from a
#                         short-lived script, such as communication's show).
```

add `NO_OWNER_WATCH="false"` after `FORCE_BACKGROUND="false"`; add to the argument loop, after the `--background|--daemon)` case:

```bash
    --no-owner-watch)
      NO_OWNER_WATCH="true"
      shift
      ;;
```

and directly after the Windows block that clears `OWNER_PID` (the `fi` after `if is_windows_like_shell; then OWNER_PID=""`):

```bash
# A caller that starts the server from a short-lived script has no
# long-lived parent to watch: the grandparent ps reports is the shell that
# ran the caller, which exits at once. The idle timeout alone stops it.
if [[ "$NO_OWNER_WATCH" == "true" ]]; then
  OWNER_PID=""
fi
```

Run: `bash tests/brainstorm-server/start-server.test.sh`
Expected: every case passes.

- [ ] **Step 3a: Start the server without `nohup` where `nohup` cannot detach, test first**

In `tests/brainstorm-server/start-server.test.sh`, directly before the two lines that print the results at the end (`echo ""`, then `echo "--- Results: $passed passed, $failed failed ---"`), add:

```bash
echo ""
echo "--- start-server.sh background mode where nohup cannot detach ---"

# macOS nohup exits 127 without running its command when it cannot detach
# from the console, which Claude Code's Bash sandbox makes it do (Task 5's
# probe, 2026-11-20). The background start must still launch the server.
mkdir -p "$TEST_DIR/nohup-bin"
cat > "$TEST_DIR/nohup-bin/nohup" <<'EOF'
#!/bin/sh
echo "nohup: can't detach from console: Inappropriate ioctl for device" >&2
exit 127
EOF
cat > "$TEST_DIR/nohup-bin/node" <<'EOF'
#!/usr/bin/env bash
echo '{"type":"server-started","port":9,"url":"http://localhost:9/?key=stub"}'
sleep 3
EOF
chmod +x "$TEST_DIR/nohup-bin/nohup" "$TEST_DIR/nohup-bin/node"
rm -rf "$TEST_DIR/project"/*
captured=$(
  PATH="$TEST_DIR/nohup-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --background 2>/dev/null
)
start_rc=$?

if [[ "$start_rc" -eq 0 && "$captured" == *'"type":"server-started"'* ]]; then
  pass "background mode starts the server when nohup cannot detach"
else
  fail "background mode starts the server when nohup cannot detach" \
       "expected exit 0 and the server-started line, got rc=$start_rc: $captured"
fi
```

Run: `bash tests/brainstorm-server/start-server.test.sh`
Expected: the new case FAILs with `got rc=1: {"error": "Server failed to start within 5 seconds"}` (the stub `nohup` exits 127, so the stub server never runs).

In `skills/brainstorming/scripts/start-server.sh`, replace these three lines:

```bash
# Start server, capturing output to log file
# Use nohup to survive shell exit; disown to remove from job table
nohup env BRAINSTORM_DIR="$SESSION_DIR" BRAINSTORM_HOST="$BIND_HOST" BRAINSTORM_URL_HOST="$URL_HOST" BRAINSTORM_OWNER_PID="$OWNER_PID" node server.cjs "--brainstorm-server-id=$SERVER_ID" > "$LOG_FILE" 2>&1 &
```

with:

```bash
# Start server, capturing output to log file. nohup shields it from a hangup
# and disown removes it from the job table. macOS nohup exits 127 without
# running its command when it cannot detach from the console, as in Claude
# Code's Bash sandbox; the server then starts without it, and still outlives
# this script there (Task 5's probe, 2026-11-20).
LAUNCHER="nohup"
if ! nohup true >/dev/null 2>&1; then
  LAUNCHER=""
fi
# shellcheck disable=SC2086 # an empty LAUNCHER must expand to no word at all
$LAUNCHER env BRAINSTORM_DIR="$SESSION_DIR" BRAINSTORM_HOST="$BIND_HOST" BRAINSTORM_URL_HOST="$URL_HOST" BRAINSTORM_OWNER_PID="$OWNER_PID" node server.cjs "--brainstorm-server-id=$SERVER_ID" > "$LOG_FILE" 2>&1 &
```

Run: `bash tests/brainstorm-server/start-server.test.sh`
Expected: every case passes.

- [ ] **Step 3b: Read the screen directory on a timer when `fs.watch` fails, test first**

Create `tests/brainstorm-server/watch-fallback.test.js`:

```js
/**
 * The server falls back to reading its screen directory on a timer when
 * fs.watch fails.
 *
 * Claude Code's Bash sandbox refuses fs.watch on macOS (EMFILE, Task 5's
 * probe), and the server opens the browser and pushes reloads only when it
 * sees a screen arrive or change. A --require preload makes fs.watch fail the
 * same way here. Needs no npm packages.
 */
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const SERVER_PATH = path.join(__dirname, '../../skills/brainstorming/scripts/server.cjs');
const TEST_DIR = fs.mkdtempSync(path.join(os.tmpdir(), 'brainstorm-watch-fallback-'));
const CONTENT_DIR = path.join(TEST_DIR, 'content');
const PRELOAD = path.join(TEST_DIR, 'fail-watch.cjs');

fs.writeFileSync(PRELOAD, [
  "const fs = require('fs');",
  "const { EventEmitter } = require('events');",
  'fs.watch = function () {',
  '  const w = new EventEmitter();',
  '  w.close = () => {};',
  '  setImmediate(() => {',
  "    const err = new Error('EMFILE: too many open files, watch');",
  "    err.code = 'EMFILE';",
  "    w.emit('error', err);",
  '  });',
  '  return w;',
  '};',
  '',
].join('\n'));

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function waitFor(read, needle, ms) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (read().includes(needle)) return true;
    await sleep(50);
  }
  return false;
}

async function main() {
  let out = '';
  let err = '';
  // BRAINSTORM_OPEN empty: the server must not open a browser during a test.
  const server = spawn('node', ['--require', PRELOAD, SERVER_PATH], {
    env: { ...process.env, BRAINSTORM_DIR: TEST_DIR, BRAINSTORM_OPEN: '' },
  });
  server.stdout.on('data', (d) => { out += d.toString(); });
  server.stderr.on('data', (d) => { err += d.toString(); });
  const failures = [];
  try {
    if (!(await waitFor(() => out, 'server-started', 5000))) {
      throw new Error(`server did not start; stderr: ${err}`);
    }
    // Without the preload's failure the cases below would pass on the watcher.
    if (!(await waitFor(() => err, 'fs.watch error', 2000))) {
      throw new Error('the preload did not make fs.watch fail');
    }
    fs.writeFileSync(path.join(CONTENT_DIR, 'a.html'), '<h2>One</h2>');
    if (await waitFor(() => out, 'screen-added', 3000)) {
      console.log('  PASS: a new screen is announced after fs.watch fails');
    } else {
      failures.push('a new screen is announced after fs.watch fails');
    }
    await sleep(50);
    fs.writeFileSync(path.join(CONTENT_DIR, 'a.html'), '<h2>Two</h2>');
    if (await waitFor(() => out, 'screen-updated', 3000)) {
      console.log('  PASS: a changed screen is announced after fs.watch fails');
    } else {
      failures.push('a changed screen is announced after fs.watch fails');
    }
  } finally {
    server.kill();
    await sleep(100);
    fs.rmSync(TEST_DIR, { recursive: true, force: true });
  }
  for (const f of failures) console.log(`  FAIL: ${f}`);
  console.log(`\n--- Results: ${2 - failures.length} passed, ${failures.length} failed ---`);
  if (failures.length) process.exitCode = 1;
}

main().catch((e) => {
  console.error('Test failed:', e.message);
  process.exit(1);
});
```

In `tests/brainstorm-server/package.json`, the `test` script's `node lifecycle.test.js && bash start-server.test.sh` becomes `node lifecycle.test.js && node watch-fallback.test.js && bash start-server.test.sh`.

Run: `node tests/brainstorm-server/watch-fallback.test.js`
Expected: exit 1, with `FAIL: a new screen is announced after fs.watch fails` and `FAIL: a changed screen is announced after fs.watch fails` (the server logs the watcher's error and then sees nothing).

In `skills/brainstorming/scripts/server.cjs`, directly after `const debounceTimers = new Map();` in the File Watching section, add:

```js
// How often the screen directory is read when fs.watch is unavailable. Short
// enough that a reader waiting half a second sees a new screen announced.
const SCREEN_POLL_MS = 250;
```

In `startServer`, replace the watcher, from `  const watcher = fs.watch(CONTENT_DIR, (eventType, filename) => {` through `  watcher.on('error', (err) => console.error('fs.watch error:', err.message));`, with:

```js
  function onScreenChange(filename) {
    if (!filename || filename.startsWith('.') || !filename.endsWith('.html')) return;

    if (debounceTimers.has(filename)) clearTimeout(debounceTimers.get(filename));
    debounceTimers.set(filename, setTimeout(() => {
      debounceTimers.delete(filename);
      const filePath = path.join(CONTENT_DIR, filename);

      if (!fs.existsSync(filePath)) return; // file was deleted
      touchActivity();

      if (!knownFiles.has(filename)) {
        knownFiles.add(filename);
        const eventsFile = path.join(STATE_DIR, 'events');
        if (fs.existsSync(eventsFile)) fs.unlinkSync(eventsFile);
        console.log(JSON.stringify({ type: 'screen-added', file: filePath }));
        maybeOpenBrowser();
      } else {
        console.log(JSON.stringify({ type: 'screen-updated', file: filePath }));
      }

      broadcast({ type: 'reload' });
    }, 100));
  }

  // Claude Code's Bash sandbox refuses fs.watch on macOS (EMFILE), and the
  // browser opens and reloads only from onScreenChange, so a failed watcher
  // hands over to reading the directory on a timer. A screen not yet known
  // when that starts is announced on the first tick.
  function screenMtimes() {
    const mtimes = new Map();
    for (const f of fs.readdirSync(CONTENT_DIR)) {
      try { mtimes.set(f, fs.statSync(path.join(CONTENT_DIR, f)).mtimeMs); } catch (e) { /* removed meanwhile */ }
    }
    return mtimes;
  }
  let poller = null;
  function startPolling() {
    if (poller) return;
    let seen = new Map([...screenMtimes()].filter(([f]) => knownFiles.has(f)));
    poller = setInterval(() => {
      let now;
      try { now = screenMtimes(); } catch (e) { return; }
      for (const [f, m] of now) {
        if (seen.get(f) !== m) onScreenChange(f);
      }
      seen = now;
    }, SCREEN_POLL_MS);
  }

  let watcher = null;
  try {
    watcher = fs.watch(CONTENT_DIR, (eventType, filename) => onScreenChange(filename));
    watcher.on('error', (err) => {
      console.error('fs.watch error:', err.message);
      try { watcher.close(); } catch (e) { /* already closed */ }
      startPolling();
    });
  } catch (err) {
    console.error('fs.watch error:', err.message);
    startPolling();
  }
```

In `shutdown`, replace `    watcher.close();` with:

```js
    if (watcher) { try { watcher.close(); } catch (e) { /* closed after an error */ } }
    if (poller) clearInterval(poller);
```

Run: `node tests/brainstorm-server/watch-fallback.test.js`
Expected: `--- Results: 2 passed, 0 failed ---`, exit 0.

Then run the suite as `docs/testing.md` names it: `cd tests/brainstorm-server && npm ci && npm test`. Where `npm ci` cannot reach the registry, say so in the report and run `node watch-fallback.test.js`, `bash start-server.test.sh` and `bash stop-server.test.sh` there one at a time.

- [ ] **Step 4: Write the shared test fixtures**

`tests/communication/show-fixtures.sh`:

```bash
# Shared by the show tests: a PATH that holds only the tools show needs, so a
# host's own code, zed or curl is never found; stub viewers; and a stub of
# brainstorming's start-server.sh that creates a session directory as the
# real one does, marks its URL live for the stub curl, and prints the
# server-started line. Source it after setting T to a fresh directory.

# make_bin: fills $T/bin with links to the real tools and a stub curl that
# answers 200 for a URL listed in $T/live-urls and 000 otherwise.
make_bin() {
  local t p
  BIN="$T/bin"; mkdir -p "$BIN"
  for t in bash sh git node mktemp mkdir rm find dirname basename cat cp mv wc date sleep readlink tr sed awk grep head tail cut sort chmod ls env touch uname expr; do
    p=$(command -v "$t") || { echo "missing tool: $t" >&2; exit 2; }
    ln -sf "$p" "$BIN/$t"
  done
  cat > "$BIN/curl" <<EOF
#!/bin/sh
for a; do u=\$a; done
if grep -qxF "\$u" "$T/live-urls" 2>/dev/null; then printf 200; else printf 000; fi
EOF
  chmod +x "$BIN/curl"
}

# make_stub <name> <exit status>: a viewer stub that logs its arguments to
# $T/<name>.log and exits with the status.
make_stub() {
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s/%s.log"\nexit %s\n' "$T" "$1" "$2" > "$BIN/$1"
  chmod +x "$BIN/$1"
}

# make_stub_companion: $T/bs/start-server.sh; STUB_START_FAIL=1 makes it fail.
make_stub_companion() {
  mkdir -p "$T/bs"
  cat > "$T/bs/start-server.sh" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$T/start.log"
[ "\${STUB_START_FAIL:-0}" = 1 ] && { echo '{"error": "stub failure"}'; exit 1; }
pd=""
while [ \$# -gt 0 ]; do case "\$1" in --project-dir) pd=\$2; shift 2 ;; *) shift ;; esac; done
n=\$(wc -l < "$T/start.log" | tr -d ' ')
s="\$pd/.hyperpowers/brainstorm/stub-\$n"; mkdir -p "\$s/content" "\$s/state"
url="http://localhost:9/?key=stub-\$n"
line="{\"type\":\"server-started\",\"url\":\"\$url\",\"screen_dir\":\"\$s/content\",\"state_dir\":\"\$s/state\"}"
printf '%s\n' "\$line" > "\$s/state/server-info"
printf '%s\n' "\$url" >> "$T/live-urls"
printf '%s\n' "\$line"
EOF
  chmod +x "$T/bs/start-server.sh"
}

# run_show <dir> <args...>: show from <dir> on the stub PATH; sets OUT and RC.
run_show() {
  local d=$1; shift
  OUT=$(cd "$d" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" "$BIN/bash" "$SHOW" "$@" 2>"$T/show.err"); RC=$?
}
```

- [ ] **Step 5: Write the failing `show file` test**

`tests/communication/test-show-file.sh`:

```bash
#!/usr/bin/env bash
# show file: an image or an HTML page goes into the display companion as a
# fresh screen; a live companion is reused, a dead one replaced; an
# unsupported type or a companion that cannot start prints viewer=none.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME"
# shellcheck source=tests/communication/show-fixtures.sh
. "$SCRIPT_DIR/show-fixtures.sh"
make_bin; make_stub_companion
COMP="$HOME/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm"
mkdir -p "$T/work"
printf 'PNG-BYTES' > "$T/work/shot one.png"
printf '<html><body><script>alert(1)</script></body></html>\n' > "$T/work/report.html"
printf 'notes\n' > "$T/work/notes.txt"

run_show "$T/work" file "$T/work/shot one.png"
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-1" ]; then pass "an image opens in a started companion"; else fail "an image opens in a started companion (rc=$RC: $OUT)"; fi
if grep -qxF -- "--project-dir $HOME/.cache/hyperpowers/show-companion --open --no-owner-watch" "$T/start.log"; then pass "the companion starts under its own project directory with --open and --no-owner-watch"; else fail "start arguments ($(cat "$T/start.log"))"; fi
img=$(find "$COMP/stub-1/content" -name 'show-*-shot_one.png' | head -n 1)
if [ -n "$img" ] && cmp -s "$img" "$T/work/shot one.png"; then pass "the image is copied into the screen directory under a safe name"; else fail "image copy ($(ls "$COMP/stub-1/content"))"; fi
screens=$(find "$COMP/stub-1/content" -name 'show-*.html' | wc -l | tr -d ' ')
if [ "$screens" = 1 ] && grep -Fq '<img class="show-image" src="/files/show-' "$COMP/stub-1/content"/show-*.html; then pass "one wrapper screen shows the image"; else fail "image screen ($screens screens)"; fi
if [ -z "$(find "$COMP/stub-1/content" -name '.show-*' -print)" ]; then pass "no partial screen is left behind"; else fail "a partial screen was left behind"; fi

run_show "$T/work" file "$T/work/report.html"
starts=$(wc -l < "$T/start.log" | tr -d ' ')
page=$(grep -l 'show-page' "$COMP/stub-1/content"/show-*.html 2>/dev/null | head -n 1)
if [ "$RC" -eq 0 ] && [ "$starts" = 1 ] && [ -n "$page" ]; then pass "a live companion is reused for the next file"; else fail "reuse (rc=$RC starts=$starts)"; fi
if [ -n "$page" ] && grep -Fq ' sandbox srcdoc="' "$page" && ! grep -Fq 'allow-scripts' "$page" && ! grep -Fq '<script>' "$page"; then pass "the page is wrapped in a sandboxed iframe"; else fail "page wrapper"; fi

: > "$T/live-urls"
run_show "$T/work" file "$T/work/shot one.png"
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-2" ]; then pass "a companion that no longer answers is replaced"; else fail "dead companion replaced (rc=$RC: $OUT)"; fi

run_show "$T/work" file "$T/work/notes.txt"
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "an unsupported type prints viewer=none, exit 3"; else fail "unsupported type (rc=$RC: $OUT)"; fi

: > "$T/live-urls"
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" STUB_START_FAIL=1 "$BIN/bash" "$SHOW" file "$T/work/shot one.png" 2>/dev/null); RC=$?
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "a companion that cannot start prints viewer=none, exit 3"; else fail "start failure (rc=$RC: $OUT)"; fi

run_show "$T/work" file "$T/work/missing.png"
if [ "$RC" -eq 2 ]; then pass "a missing file is a usage error"; else fail "missing file (rc=$RC)"; fi
run_show "$T/work" file
if [ "$RC" -eq 2 ]; then pass "file without a path is a usage error"; else fail "no path (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

Run: `bash tests/communication/test-show-file.sh`
Expected: FAIL (no `show` yet).

- [ ] **Step 6: Write `show` with the `file` form**

`skills/communication/scripts/show` (mode 0755):

```bash
#!/usr/bin/env bash
# show: put an image or an HTML page where your human partner can see it.
# ../showing.md says when to call it and what to do with its answer.
#
#   show file <path>   an image (png, jpg, jpeg, gif, svg) or an HTML page
#                      (html, htm), in the browser companion
#
# Prints one line: viewer=companion url=<url>, or viewer=none (exit 3) when
# the companion cannot start or the file is not a type it shows. Exit 2 is a
# usage error.
#
# The companion is brainstorming's server (../../brainstorming/scripts), run
# for display only under its own project directory, so a brainstorming
# session's screens and these never mix. SHOW_BRAINSTORM_SCRIPTS points at
# another copy of those scripts (the tests' stub).
set -uo pipefail
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
BS=${SHOW_BRAINSTORM_SCRIPTS:-$SCRIPT_DIR/../../brainstorming/scripts}
COMPANION_DIR=$HOME/.cache/hyperpowers/show-companion
COMP_URL=""; COMP_SCREENS=""

usage() { echo "usage: show file <path>" >&2; exit 2; }

# The first line of stdin that is JSON with a url and a screen_dir:
# start-server's server-started line, or a server-info file.
FIELDS_JS='
let s = "";
process.stdin.on("data", (d) => { s += d; }).on("end", () => {
  for (const l of s.split("\n")) {
    try {
      const j = JSON.parse(l);
      if (j && typeof j.url === "string" && typeof j.screen_dir === "string") {
        process.stdout.write(j.url + "\n" + j.screen_dir + "\n");
        return;
      }
    } catch (e) { /* not a JSON line */ }
  }
  process.exit(1);
});'

# set_comp <text>: COMP_URL and COMP_SCREENS from start-server output or a
# server-info file's text.
set_comp() {
  local f
  f=$(printf '%s\n' "$1" | node -e "$FIELDS_JS") || return 1
  COMP_URL=${f%%$'\n'*}; COMP_SCREENS=${f#*$'\n'}
}

# live: the companion in COMP_URL answers and its screen directory exists.
# The server removes server-info when it stops, but a killed server leaves
# the file behind, so the URL is asked as well.
live() {
  local code
  [ -d "$COMP_SCREENS" ] || return 1
  code=$(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' --max-time 3 "$COMP_URL" 2>/dev/null) || return 1
  [ "$code" = 200 ]
}

# companion: sets COMP_URL and COMP_SCREENS to a live display companion,
# reusing the newest one that answers and starting one otherwise.
companion() {
  local info newest="" out
  for info in "$COMPANION_DIR"/.hyperpowers/brainstorm/*/state/server-info; do
    [ -f "$info" ] || continue
    if [ -z "$newest" ] || [ "$info" -nt "$newest" ]; then newest=$info; fi
  done
  if [ -n "$newest" ] && set_comp "$(cat "$newest")" && live; then return 0; fi
  mkdir -p "$COMPANION_DIR" || return 1
  out=$(bash "$BS/start-server.sh" --project-dir "$COMPANION_DIR" --open --no-owner-watch 2>/dev/null) || return 1
  set_comp "$out" && [ -d "$COMP_SCREENS" ]
}

# to_companion <render-screen mode> <input>: renders a screen into the live
# companion's screen directory. It is written under a dot name the server
# ignores, then renamed, so the server never serves half a file.
to_companion() {
  local stamp partial
  stamp=$(date +%s)-$$
  partial="$COMP_SCREENS/.show-$stamp.partial"
  node "$SCRIPT_DIR/render-screen.cjs" "$1" "$2" "$partial" || { rm -f -- "$partial"; return 1; }
  mv -- "$partial" "$COMP_SCREENS/show-$stamp.html"
}

cmd_file() {
  local src base ext name
  [ $# -eq 1 ] || usage
  src=$1
  [ -f "$src" ] || { echo "show: no such file: $src" >&2; exit 2; }
  base=$(basename -- "$src")
  ext=$(printf '%s' "${base##*.}" | tr '[:upper:]' '[:lower:]')
  case "$ext" in
    png|jpg|jpeg|gif|svg|html|htm) ;;
    *) echo "show: the companion shows png, jpg, jpeg, gif, svg, html and htm files, not $base" >&2; echo "viewer=none"; exit 3 ;;
  esac
  companion || { echo "viewer=none"; exit 3; }
  case "$ext" in
    html|htm) to_companion page "$src" || { echo "viewer=none"; exit 3; } ;;
    *)
      # /files/ serves names without a leading dot; the stamp keeps one image
      # from replacing another of the same name.
      name="show-$(date +%s)-$$-$(printf '%s' "$base" | tr -c 'A-Za-z0-9._-' '_')"
      cp -- "$src" "$COMP_SCREENS/$name" || { echo "viewer=none"; exit 3; }
      to_companion image "$name" || { echo "viewer=none"; exit 3; }
      ;;
  esac
  echo "viewer=companion url=$COMP_URL"
}

[ $# -ge 1 ] || usage
cmd=$1; shift
case "$cmd" in
  file) cmd_file "$@" ;;
  *) usage ;;
esac
```

Run: `bash tests/communication/test-show-file.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 7: Write the forged-choice test**

`tests/communication/test-show-forge.sh`:

```bash
#!/usr/bin/env bash
# A shown page cannot forge a choice: its script would open the companion's
# WebSocket and send a choice, which the server appends to state/events. The
# positive control proves the harness sees a forgery: the same script as an
# ordinary screen does write the event. Then the page shown through
# `show file` must leave the events file without it. Needs a headless
# Chrome and a real companion server; prints SKIP when Chrome cannot start
# (in a sandbox, for one).
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
BS="$REPO_ROOT/skills/brainstorming/scripts"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
SESSION=""
cleanup() {
  [ -z "$SESSION" ] || bash "$BS/stop-server.sh" "$SESSION" >/dev/null 2>&1
  [ -z "${CPID:-}" ] || kill "$CPID" 2>/dev/null
  rm -rf "$T"
}
trap cleanup EXIT

CHROME=""
for c in "${CHROME_BIN:-}" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" google-chrome chromium chromium-browser; do
  [ -n "$c" ] || continue
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then CHROME=$c; break; fi
done
[ -n "$CHROME" ] || { echo "SKIP: no Chrome found"; exit 0; }

# load <url>: headless Chrome loads the page for up to 10 seconds.
load() {
  "$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$T/chrome" --virtual-time-budget=5000 --dump-dom "$1" > "$T/dom.html" 2>"$T/chrome.err" &
  CPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    kill -0 "$CPID" 2>/dev/null || break
    sleep 0.5
  done
  kill "$CPID" 2>/dev/null; wait "$CPID" 2>/dev/null; CPID=""
}

FORGE='<script>(function () { var ws = new WebSocket("ws://" + location.host + "/"); ws.onopen = function () { ws.send(JSON.stringify({ type: "click", choice: "forged", text: "forged" })); }; })();</script>'

export HOME="$T/home"; mkdir -p "$HOME"
export BRAINSTORM_OPEN_CMD=true
out=$(bash "$SHOW" file "$REPO_ROOT/skills/brainstorming/scripts/frame-template.html" 2>/dev/null) || { echo "SKIP: the companion did not start"; exit 0; }
URL=${out#viewer=companion url=}
INFO=$(ls "$HOME"/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm/*/state/server-info | head -n 1)
STATE=$(dirname "$INFO"); SESSION=$(dirname "$STATE"); SCREENS="$SESSION/content"

# Positive control: the forging script as an ordinary screen, a second
# later so its mtime makes it the newest screen.
sleep 1
printf '<h2>control</h2>%s\n' "$FORGE" > "$SCREENS/zz-control.html"
load "$URL"
[ -s "$T/dom.html" ] || { echo "SKIP: Chrome did not load the page ($(head -c 200 "$T/chrome.err"))"; exit 0; }
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then pass "positive control: an ordinary screen's script forges a choice"; else fail "positive control: the harness did not see the forged choice"; fi
rm -f "$STATE/events" "$SCREENS/zz-control.html"

printf '<html><body><p>shown page</p>%s</body></html>\n' "$FORGE" > "$T/evil.html"
sleep 1
out=$(bash "$SHOW" file "$T/evil.html" 2>/dev/null)
load "${out#viewer=companion url=}"
if grep -q 'shown page' "$T/dom.html" || grep -q 'show-page' "$T/dom.html"; then pass "the shown page's screen loaded"; else fail "the shown page's screen did not load"; fi
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then fail "a page shown through show file forged a choice"; else pass "a page shown through show file cannot forge a choice"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

Run outside the sandbox: `bash tests/communication/test-show-forge.sh`
Expected: `STATUS: PASSED` with the positive control passing. Inside the sandbox it prints a SKIP line and exits 0. A failing positive control means the harness is broken, not the sandbox: fix the test before going on.

- [ ] **Step 8: Lint and the orphan guard**

Run: `bash tests/shell-lint/test-lint-shell.sh`
Expected: pass (show, show-fixtures.sh and the three test files lint clean).

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0. The guard reads tracked files only, so run it after `git add` in Step 9 (before the commit): `render-screen.cjs` is named in `show`, and `show` is named in `render-screen.cjs` and the tests.

- [ ] **Step 9: Commit**

```bash
git add skills/communication/scripts/render-screen.cjs skills/communication/scripts/show skills/brainstorming/scripts/start-server.sh skills/brainstorming/scripts/server.cjs tests/brainstorm-server/start-server.test.sh tests/brainstorm-server/watch-fallback.test.js tests/brainstorm-server/package.json tests/communication/show-fixtures.sh tests/communication/test-render-screen.sh tests/communication/test-show-file.sh tests/communication/test-show-forge.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): show file places images and sandboxed pages in the companion"
```

### Task 7: `show diff`, materialization and cleanup

**Risk tier:** high — deletes directories; the cleanup guard is the only thing between a bad argument and `rm -rf`

**Depends on:** Task 6

Correction (2026-11-20), the spec's Assumptions section: Task 5's probe (`evals/evidence/2026-11-19-usability/task-5-runs/probe.md`) saw no editor window from the sandbox: `code --diff` and `git difftool` exited 0 and nothing appeared, and `git difftool` returned at once instead of waiting on `code --wait`. Assumption 1's fallback applies. `cmd_diff` tries the companion first, then the configured difftool, `code`, `zed`, and `viewer=none`, so viewing a diff never prompts for permission. The viewer-order test cases change to that order: a live stub companion answers first unless the test empties `live-urls` and sets `STUB_START_FAIL=1`. The `show diff` comments in `show` and in the test file list the viewers in the same order. The code and tests below still show the original order; apply this order where they differ.

**Files:**
- Modify: `skills/communication/scripts/show`
- Create: `tests/communication/test-show-diff.sh`

**Interfaces:**
- Consumes: `companion`, `to_companion`, `render-screen.cjs diff` (Task 6).
- Produces: `show diff [--cached|--staged] [<rev>|<A>..<B>|<A>...<B>|<A> <B>] [-- <path>...]` printing one of `viewer=inline` (then the diff, exit 0), `viewer=difftool` (exit 0), `viewer=code cleanup=<dir>[ binary=<n>]` or `viewer=zed cleanup=<dir>[ binary=<n>]` followed by one `binary-path=<path>` line per binary file (exit 0), `viewer=companion url=<url>` (exit 0), or `viewer=none` (exit 3); exit 2 for a usage error or an unsupported option, 1 for a git failure. `show cleanup <dir>` (exit 0, or 4 when refused). Directories live under `$HOME/.cache/hyperpowers/show/show.XXXXXX` with the marker file `.show-materialized`.

**Mirror:** none for the viewer chain; the test shape follows `tests/communication/test-show-file.sh` (Task 6).

- [ ] **Step 1: Write the failing test**

`tests/communication/test-show-diff.sh`:

```bash
#!/usr/bin/env bash
# show diff: the inline threshold, the viewer order (configured difftool,
# code, zed, companion, none), editor files materialized from git objects for
# every argument form, cleanup and its refusals, and the age sweep. Every
# viewer is a stub on a PATH holding only the tools show needs.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
# shellcheck source=tests/communication/show-fixtures.sh
. "$SCRIPT_DIR/show-fixtures.sh"
make_bin; make_stub_companion
ROOT="$HOME/.cache/hyperpowers/show"
dirs_under_root() { find "$ROOT" -mindepth 1 -maxdepth 1 -name 'show.*' 2>/dev/null | wc -l | tr -d ' '; }
field() { printf '%s\n' "$OUT" | sed -n "1s/.*$1=\\([^ ]*\\).*/\\1/p"; }
same() { git -C "$R" show "$1" > "$T/expected" 2>/dev/null; cmp -s "$T/expected" "$2"; }

R="$T/repo"; git init -q -b main "$R"
git -C "$R" config user.name t; git -C "$R" config user.email t@example.com
seq 1 60 > "$R/modified.txt"; seq 101 130 > "$R/old name.txt"; printf 'gone\n' > "$R/deleted.txt"; printf '\000\001bin' > "$R/logo.bin"
git -C "$R" add -A; git -C "$R" commit -qm base; BASE=$(git -C "$R" rev-parse HEAD)
git -C "$R" switch -q -c side; printf 'side\n' >> "$R/modified.txt"; git -C "$R" commit -qam side; git -C "$R" switch -q main
{ seq 1 30; echo changed; seq 32 60; } > "$R/modified.txt"
git -C "$R" rm -q deleted.txt; git -C "$R" mv "old name.txt" "new name.txt"; seq 1 50 > "$R/added.txt"; printf '\000\002bin2' > "$R/logo.bin"
git -C "$R" add -A; git -C "$R" commit -qm change; HEAD1=$(git -C "$R" rev-parse HEAD)

echo "inline"
run_show "$R" diff "$BASE" "$HEAD1" -- deleted.txt
if [ "$RC" -eq 0 ] && [ "$(printf '%s\n' "$OUT" | sed -n 1p)" = viewer=inline ] && printf '%s\n' "$OUT" | grep -qx -- '-gone'; then pass "a diff of 40 lines or fewer prints inline"; else fail "inline (rc=$RC)"; fi

echo "difftool"
git -C "$R" config diff.tool stubtool
git -C "$R" config difftool.stubtool.cmd "echo \"\$LOCAL \$REMOTE\" >> '$T/difftool.log'"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$OUT" = viewer=difftool ] && [ -s "$T/difftool.log" ] && [ "$(dirs_under_root)" = 0 ]; then pass "a configured difftool opens first and nothing is materialized"; else fail "difftool (rc=$RC: $OUT)"; fi
git -C "$R" config difftool.stubtool.cmd 'exit 1'
make_stub code 0
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = code ]; then pass "a difftool that fails falls through to code"; else fail "difftool failure (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
git -C "$R" config diff.tool vimdiff
printf '#!/bin/sh\necho "$*" >> "%s/vim.log"\n' "$T" > "$BIN/vim"; chmod +x "$BIN/vim"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$(field viewer)" = code ] && [ ! -e "$T/vim.log" ]; then pass "a terminal difftool is skipped, not run"; else fail "terminal tool (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
git -C "$R" config --unset diff.tool

echo "code and the materialized sides"
: > "$T/code.log"
run_show "$R" diff "$BASE" "$HEAD1"
D=$(field cleanup)
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = code ] && [ "$(field binary)" = 1 ] && printf '%s\n' "$OUT" | grep -qx 'binary-path=logo.bin'; then pass "code opens and the binary file is named, not opened"; else fail "code line (rc=$RC: $OUT)"; fi
if [ "$(wc -l < "$T/code.log" | tr -d ' ')" = 4 ] && grep -qxF -- "--diff $D/old/modified.txt $D/new/modified.txt" "$T/code.log"; then pass "code gets one --diff per text file"; else fail "code calls ($(cat "$T/code.log"))"; fi
if same "$BASE:modified.txt" "$D/old/modified.txt" && same "$HEAD1:modified.txt" "$D/new/modified.txt"; then pass "a modified file's sides come from the two commits"; else fail "modified sides"; fi
if [ ! -s "$D/old/added.txt" ] && same "$HEAD1:added.txt" "$D/new/added.txt"; then pass "an added file's old side is empty"; else fail "added sides"; fi
if same "$BASE:deleted.txt" "$D/old/deleted.txt" && [ ! -s "$D/new/deleted.txt" ]; then pass "a deleted file's new side is empty"; else fail "deleted sides"; fi
if same "$BASE:old name.txt" "$D/old/old name.txt" && same "$HEAD1:new name.txt" "$D/new/new name.txt"; then pass "a rename pairs the old and new paths"; else fail "rename sides"; fi
if [ ! -e "$D/old/logo.bin" ] && [ ! -e "$D/new/logo.bin" ] && [ -f "$D/.show-materialized" ]; then pass "no binary side is written and the marker is present"; else fail "binary and marker"; fi
if [ -d "$D" ]; then pass "the files outlive an editor that returned at once"; else fail "the directory was removed"; fi
run_show "$R" cleanup "$D"

echo "argument forms"
check_form() { # <description> <old spec> <new spec or WORKTREE> <args...>
  local desc=$1 old=$2 new=$3; shift 3
  run_show "$R" diff "$@"
  local d; d=$(field cleanup)
  local ok=1
  same "$old:modified.txt" "$d/old/modified.txt" || ok=0
  if [ "$new" = WORKTREE ]; then cmp -s "$R/modified.txt" "$d/new/modified.txt" || ok=0; else same "$new:modified.txt" "$d/new/modified.txt" || ok=0; fi
  if [ "$ok" = 1 ]; then pass "$desc"; else fail "$desc (rc=$RC: $OUT)"; fi
  [ -z "$d" ] || run_show "$R" cleanup "$d"
}
check_form "A..B reads A and B" "$BASE" "$HEAD1" "$BASE..$HEAD1"
check_form "A...B reads the merge base and B" "$BASE" "$HEAD1" "side...$HEAD1"
{ seq 1 30; echo changed; seq 32 60; echo staged; seq 1 45; } > "$R/modified.txt"; git -C "$R" add modified.txt
seq 200 260 >> "$R/modified.txt"
check_form "--cached reads HEAD and the index" "$HEAD1" ":0" --cached
check_form "--staged is --cached" "$HEAD1" ":0" --staged
check_form "one revision reads it and the working tree" "$HEAD1" WORKTREE HEAD
git -C "$R" show :modified.txt > "$T/index-copy"
run_show "$R" diff
d=$(field cleanup)
if [ "$RC" -eq 0 ] && cmp -s "$T/index-copy" "$d/old/modified.txt" && cmp -s "$R/modified.txt" "$d/new/modified.txt"; then pass "no revision reads the index and the working tree"; else fail "index vs worktree (rc=$RC: $OUT)"; fi
[ -z "$d" ] || run_show "$R" cleanup "$d"
git -C "$R" reset -q --hard "$HEAD1"

echo "zed, companion, none"
make_stub code 1; make_stub zed 0
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = zed ]; then pass "zed opens when code fails"; else fail "zed (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
make_stub zed 1
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-1" ] && grep -lq 'class="show-diff"' "$HOME"/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm/stub-1/content/show-*.html && [ "$(dirs_under_root)" = 0 ]; then pass "the companion page shows the diff and the unused files are removed"; else fail "companion (rc=$RC: $OUT, dirs $(dirs_under_root))"; fi
: > "$T/live-urls"
OUT=$(cd "$R" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" STUB_START_FAIL=1 "$BIN/bash" "$SHOW" diff "$BASE" "$HEAD1" 2>/dev/null); RC=$?
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ "$(dirs_under_root)" = 0 ]; then pass "no viewer prints viewer=none, exit 3"; else fail "none (rc=$RC: $OUT)"; fi

echo "cleanup refusals"
make_stub code 0
run_show "$R" diff "$BASE" "$HEAD1"; KEEP=$(field cleanup)
mkdir -p "$T/elsewhere/show.x"; : > "$T/elsewhere/show.x/.show-materialized"
mkdir -p "$ROOT/show.nomark"
ln -s "$KEEP" "$ROOT/show.link"
for target in "$T/elsewhere/show.x" "$ROOT" "$HOME/.cache/hyperpowers" "$ROOT/show.link" "$ROOT/show.link/" "$ROOT/show.nomark" "$KEEP/.."; do
  run_show "$R" cleanup "$target"
  if [ "$RC" -eq 4 ] && [ -e "$target" ]; then pass "cleanup refuses $target"; else fail "cleanup refuses $target (rc=$RC)"; fi
done
if [ -d "$KEEP" ] && [ -f "$KEEP/.show-materialized" ]; then pass "the link's target survives"; else fail "the link's target was touched"; fi
run_show "$R" cleanup "$KEEP"
if [ "$RC" -eq 0 ] && [ ! -e "$KEEP" ]; then pass "cleanup removes a directory show created"; else fail "cleanup (rc=$RC)"; fi
rm -f "$ROOT/show.link"; rmdir "$ROOT/show.nomark"

echo "age sweep"
for n in old new oldnomark; do mkdir -p "$ROOT/show.$n"; done
: > "$ROOT/show.old/.show-materialized"; : > "$ROOT/show.new/.show-materialized"
node -e 'const fs = require("fs"); const t = Date.now() / 1000 - 2 * 86400; for (const p of process.argv.slice(1)) fs.utimesSync(p, t, t);' "$ROOT/show.old" "$ROOT/show.oldnomark"
run_show "$R" diff "$BASE" "$HEAD1" -- deleted.txt
if [ ! -e "$ROOT/show.old" ] && [ -d "$ROOT/show.new" ] && [ -d "$ROOT/show.oldnomark" ] && grep -q refused "$T/show.err"; then pass "the next call removes its own directories older than a day and refuses an unmarked one"; else fail "sweep ($(ls "$ROOT"))"; fi

echo "usage"
run_show "$R" diff --stat; if [ "$RC" -eq 2 ]; then pass "an unsupported option is a usage error"; else fail "--stat (rc=$RC)"; fi
run_show "$R" bogus; if [ "$RC" -eq 2 ]; then pass "an unknown form is a usage error"; else fail "bogus (rc=$RC)"; fi
run_show "$R" cleanup; if [ "$RC" -eq 2 ]; then pass "cleanup without a directory is a usage error"; else fail "cleanup no arg (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

`check_form` passes `:0` as the new spec for the index; `same ":0:modified.txt"` reads the index copy through `git show`.

Run: `bash tests/communication/test-show-diff.sh`
Expected: FAIL (no `diff` form yet).

- [ ] **Step 2: Add the diff and cleanup forms to `show`**

Replace the header comment of `skills/communication/scripts/show` (every line from `# show: put an image` through `# another copy of those scripts (the tests' stub).`) with:

```bash
# show: put a long diff, an image or an HTML page where your human partner
# can read it. ../showing.md says when to call it and what to do with its
# answer.
#
#   show diff [--cached] [<rev> | <A>..<B> | <A>...<B> | <A> <B>] [-- <path>...]
#   show file <path>     an image (png, jpg, jpeg, gif, svg) or an HTML page
#   show cleanup <dir>   remove a directory a diff's editor viewer was handed
#
# diff prints its first line as one of: viewer=inline (40 lines or fewer;
# the diff follows), viewer=difftool, viewer=code or viewer=zed with
# cleanup=<dir> (and binary=<n>, then a binary-path=<path> line per binary
# file not opened), viewer=companion url=<url>, or viewer=none (exit 3: no
# viewer opened; the caller shows the diff in chat). file prints
# viewer=companion url=<url> or viewer=none (exit 3). Exit 2 is a usage
# error (an option other than --cached or --staged among them), 1 a git
# failure, 4 a refused cleanup.
#
# Editors are handed files materialized from git objects under
# ~/.cache/hyperpowers/show/show.XXXXXX, never the working tree unless the
# diff compares against it, so the viewer shows what git diff reports. An
# editor may return before anyone reads the files, so show never removes
# them itself: the caller runs `show cleanup <dir>` once your human partner
# has answered, and every call removes its own directories older than a day.
# Removal happens only for a canonical direct child of that root that is not
# a symbolic link and holds the marker file; anything else is refused.
#
# The companion is brainstorming's server (../../brainstorming/scripts), run
# for display only under its own project directory, so a brainstorming
# session's screens and these never mix. SHOW_BRAINSTORM_SCRIPTS points at
# another copy of those scripts (the tests' stub).
```

After the line `COMP_URL=""; COMP_SCREENS=""`, add:

```bash
ROOT=$HOME/.cache/hyperpowers/show
MARKER=.show-materialized
INLINE_MAX=40
OLD=""; NEW=""; TOP=""
PAIRS=(); BINARY=(); TMPS=()
trap 'for f in ${TMPS[@]+"${TMPS[@]}"}; do rm -f -- "$f"; done' EXIT
```

Replace the `usage` line with:

```bash
usage() { echo "usage: show diff [--cached] [<rev> | <A>..<B> | <A>...<B> | <A> <B>] [-- <path>...] | show file <path> | show cleanup <dir>" >&2; exit 2; }
```

After the `to_companion` function, add:

```bash
# remove_dir <dir>: removes a directory show created, or refuses (exit 4)
# and deletes nothing.
remove_dir() {
  local d=$1 root_c d_c
  while [ "${d%/}" != "$d" ] && [ "$d" != / ]; do d=${d%/}; done
  if [ -z "$d" ] || [ -L "$d" ] || [ ! -d "$d" ]; then
    echo "show: refused: $1 is not a directory show created" >&2; return 4
  fi
  root_c=$(cd "$ROOT" 2>/dev/null && pwd -P) || { echo "show: refused: $1 is not under $ROOT" >&2; return 4; }
  d_c=$(cd "$d" 2>/dev/null && pwd -P) || { echo "show: refused: $1 cannot be resolved" >&2; return 4; }
  if [ "$(dirname "$d_c")" != "$root_c" ] || [ -L "$d_c/$MARKER" ] || [ ! -f "$d_c/$MARKER" ]; then
    echo "show: refused: $1 is not a directory show created under $ROOT" >&2; return 4
  fi
  rm -rf -- "$d_c"
}

# sweep: removes this script's directories older than a day, so a cleanup a
# compaction lost does not accumulate. A refusal is reported and skipped.
sweep() {
  local d
  [ -d "$ROOT" ] || return 0
  while IFS= read -r -d '' d; do
    remove_dir "$d" || true
  done < <(find "$ROOT" -mindepth 1 -maxdepth 1 -type d -name 'show.*' -mmin +1440 -print0 2>/dev/null)
}

# new_dir: a fresh marked directory under ROOT.
new_dir() {
  local d
  mkdir -p "$ROOT" || return 1
  d=$(mktemp -d "$ROOT/show.XXXXXX") || return 1
  : > "$d/$MARKER" || return 1
  printf '%s\n' "$d"
}

commit_of() { git rev-parse --verify --quiet "$1^{commit}" || { echo "show: not a commit: $1" >&2; return 1; }; }

# sides <git diff arguments>: sets OLD and NEW to what each side reads, a
# commit id, INDEX or WORKTREE. Returns 2 for a form show does not take.
sides() {
  local cached=0 dd=0 a r x y
  local revs=()
  for a in "$@"; do
    [ "$dd" = 0 ] || continue
    case "$a" in
      --) dd=1 ;;
      --cached|--staged) cached=1 ;;
      -*) echo "show: unsupported git diff option $a (paths go after --)" >&2; return 2 ;;
      *) revs+=("$a") ;;
    esac
  done
  if [ "$cached" = 1 ]; then
    [ "${#revs[@]}" -le 1 ] || { echo "show: --cached takes at most one revision" >&2; return 2; }
    OLD=$(commit_of "${revs[0]:-HEAD}") || return 1; NEW=INDEX; return 0
  fi
  case "${#revs[@]}" in
    0) OLD=INDEX; NEW=WORKTREE ;;
    1) r=${revs[0]}
       case "$r" in
         *...*) x=${r%%...*}; y=${r#*...}
                OLD=$(git merge-base "${x:-HEAD}" "${y:-HEAD}") || return 1
                NEW=$(commit_of "${y:-HEAD}") || return 1 ;;
         *..*) x=${r%%..*}; y=${r#*..}
               OLD=$(commit_of "${x:-HEAD}") || return 1
               NEW=$(commit_of "${y:-HEAD}") || return 1 ;;
         *) OLD=$(commit_of "$r") || return 1; NEW=WORKTREE ;;
       esac ;;
    2) OLD=$(commit_of "${revs[0]}") || return 1; NEW=$(commit_of "${revs[1]}") || return 1 ;;
    *) echo "show: at most two revisions" >&2; return 2 ;;
  esac
}

# put <side> <path> <dest>: one side of one file.
put() {
  local side=$1 p=$2 dest=$3
  mkdir -p "$(dirname "$dest")" || return 1
  case "$side" in
    EMPTY) : > "$dest" ;;
    INDEX) git cat-file blob ":0:$p" > "$dest" ;;
    WORKTREE) if [ -L "$TOP/$p" ]; then readlink "$TOP/$p" > "$dest"; else cat -- "$TOP/$p" > "$dest"; fi ;;
    *) git cat-file blob "$side:$p" > "$dest" ;;
  esac
}

# is_binary <revision arguments> -- <path>...: git's numstat says "-".
is_binary() {
  local f first
  f=$(mktemp "${TMPDIR:-/tmp}/show-numstat.XXXXXX") || return 1
  TMPS+=("$f")
  GIT_LITERAL_PATHSPECS=1 git diff --numstat -M "$@" > "$f" 2>/dev/null || return 1
  first=$(cut -f1 "$f" | head -n 1)
  [ "$first" = - ]
}

# materialize <dir> <git diff arguments>: writes old/ and new/ under dir for
# each changed text file and fills PAIRS (old and new path, alternating) and
# BINARY (paths not opened).
materialize() {
  local dir=$1 list st p1 p2 a o n
  shift
  local revargs=()
  for a in "$@"; do [ "$a" = -- ] && break; revargs+=("$a"); done
  list=$(mktemp "${TMPDIR:-/tmp}/show-names.XXXXXX") || return 1
  TMPS+=("$list")
  git diff --name-status -z -M "$@" > "$list" || return 1
  PAIRS=(); BINARY=()
  while IFS= read -r -d '' st; do
    IFS= read -r -d '' p1 || break
    case "$st" in R*|C*) IFS= read -r -d '' p2 || break ;; *) p2=$p1 ;; esac
    case "$st" in U*) continue ;; esac
    if is_binary ${revargs[@]+"${revargs[@]}"} -- "$p1" "$p2"; then BINARY+=("$p2"); continue; fi
    o="$dir/old/$p1"; n="$dir/new/$p2"
    case "$st" in
      A*) put EMPTY "$p1" "$o" && put "$NEW" "$p2" "$n" ;;
      D*) put "$OLD" "$p1" "$o" && put EMPTY "$p2" "$n" ;;
      *) put "$OLD" "$p1" "$o" && put "$NEW" "$p2" "$n" ;;
    esac || return 1
    PAIRS+=("$o" "$n")
  done < "$list"
}

# difftool <git diff arguments>: the configured git difftool, opened when it
# exits 0 (the spec's rule for every viewer). A tool configured to wait for
# its window (code --wait, for one) holds this call until the window closes.
# A terminal tool would draw nowhere your human partner is looking, so it is
# skipped.
difftool() {
  local tool
  tool=$(git config --get diff.tool) || return 1
  case "$tool" in vimdiff*|nvimdiff*|emerge) return 1 ;; esac
  git difftool --dir-diff --no-prompt --trust-exit-code "$@" </dev/null >/dev/null 2>&1
}

# editor <command>: "<command> --diff old new" for every pair; any failed
# launch counts as the viewer failing.
editor() {
  local cmd=$1 i=0
  command -v "$cmd" >/dev/null 2>&1 || return 1
  while [ "$i" -lt "${#PAIRS[@]}" ]; do
    "$cmd" --diff "${PAIRS[$i]}" "${PAIRS[$((i + 1))]}" </dev/null >/dev/null 2>&1 || return 1
    i=$((i + 2))
  done
}

cmd_diff() {
  local out n dir="" v b rc
  sides "$@"; rc=$?
  case "$rc" in 0) ;; 2) exit 2 ;; *) exit 1 ;; esac
  TOP=$(git rev-parse --show-toplevel) || exit 1
  out=$(mktemp "${TMPDIR:-/tmp}/show-diff.XXXXXX") || exit 1
  TMPS+=("$out")
  git diff --no-color --no-ext-diff -M "$@" > "$out" || exit 1
  n=$(wc -l < "$out" | tr -d ' ')
  if [ "$n" -le "$INLINE_MAX" ]; then echo "viewer=inline"; cat "$out"; exit 0; fi
  if difftool "$@"; then echo "viewer=difftool"; exit 0; fi
  if command -v code >/dev/null 2>&1 || command -v zed >/dev/null 2>&1; then
    if dir=$(new_dir) && materialize "$dir" "$@" && [ "${#PAIRS[@]}" -gt 0 ]; then
      for v in code zed; do
        if editor "$v"; then
          if [ "${#BINARY[@]}" -gt 0 ]; then
            echo "viewer=$v cleanup=$dir binary=${#BINARY[@]}"
            for b in "${BINARY[@]}"; do echo "binary-path=$b"; done
          else
            echo "viewer=$v cleanup=$dir"
          fi
          exit 0
        fi
      done
    fi
    # No editor holds the files, so they go now.
    [ -z "$dir" ] || remove_dir "$dir" >/dev/null 2>&1 || true
  fi
  if companion && to_companion diff "$out"; then echo "viewer=companion url=$COMP_URL"; exit 0; fi
  echo "viewer=none"; exit 3
}
```

Replace the dispatcher at the end with:

```bash
[ $# -ge 1 ] || usage
cmd=$1; shift
case "$cmd" in diff|file|cleanup) ;; *) usage ;; esac
sweep
case "$cmd" in
  diff) cmd_diff "$@" ;;
  file) cmd_file "$@" ;;
  cleanup) [ $# -eq 1 ] || usage; remove_dir "$1"; exit $? ;;
esac
```

- [ ] **Step 3: Run the tests**

Run: `bash tests/communication/test-show-diff.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/communication/test-show-file.sh`
Expected: `STATUS: PASSED` (the file form is unchanged).

Run: `bash tests/shell-lint/test-lint-shell.sh`
Expected: pass.

- [ ] **Step 4: Commit**

```bash
git add skills/communication/scripts/show tests/communication/test-show-diff.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): show diff opens long diffs in a viewer with guarded cleanup"
```

### Task 8: The showing rules and finishing's records diff

**Risk tier:** standard — behavior-shaping text in communication, brainstorming and finishing's tuned records-diff rule

**Depends on:** Task 2, Task 7

Correction (2026-11-20), the spec's Assumptions section: Task 7 now tries the companion first, because Task 5's probe saw no editor window from the sandbox. showing.md's sentence beginning "Otherwise it opens the first viewer that works:" below already lists that order.

**Files:**
- Modify: `skills/communication/SKILL.md` (a section after "Asking Your Human Partner")
- Create: `skills/communication/showing.md`
- Modify: `skills/brainstorming/SKILL.md:281-284`
- Modify: `skills/finishing-a-development-branch/SKILL.md:224-243`, `:259`
- Test: `tests/communication/test-communication-contract.sh`

**Interfaces:**
- Consumes: `show diff`, `show file`, `show cleanup` and their output lines (Tasks 6 and 7); finishing's Step 4 text after Task 2.
- Produces: `skills/communication/showing.md` with `## Diffs`, `## Images and Pages`, `## Starting the Companion`, `## Cleanup`.

- [ ] **Step 1: Add the failing needles**

In `tests/communication/test-communication-contract.sh`, add after the `SETUP=` line:

```bash
SHOWMD="$REPO_ROOT/skills/communication/showing.md"
```

and before the closing lines:

```bash
echo "Stage 2: showing"
assert_contains "$COMM" "## Showing Your Human Partner" "communication has the showing section"
assert_contains "$COMM" "goes through \`scripts/show diff <git diff arguments>\`" "diffs go through show"
assert_contains "$COMM" "the message carries the \`git diff --stat\` output and a sentence on what changed" "the chat carries the stat"
assert_contains "$COMM" "\`viewer=none\` (exit 3): the full diff goes in the message" "viewer=none falls back to the diff in chat"
assert_contains "$COMM" "opens in the browser companion without asking: run \`scripts/show file <path>\`" "images open in the companion"
assert_contains "$COMM" "[showing.md](showing.md)" "communication links showing.md"
assert_contains "$SHOWMD" "## Starting the Companion" "showing.md holds the companion launch text"
assert_contains "$SHOWMD" "show cleanup <dir>" "showing.md names cleanup"
assert_contains "$BRAIN" "[showing.md](../communication/showing.md)" "brainstorming points at showing.md for the launch"
assert_not_contains "$BRAIN" "start the server with \`--open\` so the user's browser opens to the first screen" "the launch text left brainstorming"
assert_contains "$BRAIN" "It's bounded, so the visual companion doesn't apply" "brainstorming keeps its companion Red Flags row"
assert_contains "$FIN" "communication/scripts/show diff --cached -- \"\${paths[@]}\"" "finishing shows the records diff through show"
assert_contains "$FIN" "GIT_LITERAL_PATHSPECS=1 git diff --cached --stat -- \"\${paths[@]}\"" "finishing puts the stat in the message"
assert_contains "$FIN" "show the new complete staged diff the same way" "the re-stage uses show too"
assert_not_contains "$FIN" "The message carries that command's output itself, verbatim" "the verbatim-paste rule is now the fallback only"
```

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the new needles except the Red Flags row.

- [ ] **Step 2: Add the showing section to communication**

In `skills/communication/SKILL.md`, insert after the "Asking Your Human Partner" section (before `## Jargon: Name the Thing`):

```
## Showing Your Human Partner

- A diff they have to read goes through `scripts/show diff <git diff arguments>` from this skill's directory. `viewer=inline` means 40 lines or fewer: the diff it printed goes in the message. Any other viewer means the message carries the `git diff --stat` output and a sentence on what changed, and names the viewer. `viewer=none` (exit 3): the full diff goes in the message.
- An image or an HTML page you want them to look at (a screenshot, a rendered report, a chart) opens in the browser companion without asking: run `scripts/show file <path>` and give the URL it prints as a link.

[showing.md](showing.md) has both forms, what they print, the companion, and cleanup.
```

- [ ] **Step 3: Create showing.md**

`skills/communication/showing.md`:

````
# Showing Your Human Partner

Part of the communication skill: [SKILL.md](SKILL.md) holds the two rules for showing. This file holds the detail of `scripts/show`, in this skill's directory.

## Diffs

```bash
bash <communication skill directory>/scripts/show diff [--cached] [<rev> | <A>..<B> | <A>...<B> | <A> <B>] [-- <path>...]
```

`show` counts the diff's lines. At 40 or fewer it prints `viewer=inline` and the diff, which goes in your message. Otherwise it opens the first viewer that works: a side-by-side page in the browser companion, then the configured `git difftool` (a terminal tool such as vimdiff is skipped), then VS Code (`code`), then Zed (`zed`). Its first line names the viewer:

- `viewer=difftool`, or `viewer=companion url=<url>`: the message carries `git diff --stat` with the same arguments, a sentence on what changed, and the viewer (the URL as a link).
- `viewer=code cleanup=<dir>` or `viewer=zed cleanup=<dir>`: the same, and keep `<dir>` for cleanup. A `binary=<n>` field and `binary-path=<path>` lines name binary files the editor was not given; name them in the message.
- `viewer=none`, exit 3: no viewer opened. The full diff goes in the message, as it would without `show`.

A difftool counts as opened when it exits 0, so one configured to wait for its window (such as `code --wait`) holds the call until the window closes: run `show diff` with a 10-minute Bash timeout. Paths go after `--`; `show` takes no other git diff options (exit 2). Editors get files written from git objects, so they show exactly what `git diff` reports; the working tree is read only when the diff compares against it.

## Images and Pages

```bash
bash <communication skill directory>/scripts/show file <path>
```

A png, jpg, jpeg, gif or svg image, or an html or htm page, opens in the browser companion without asking. It prints `viewer=companion url=<url>`; give the URL as a link and say what they are looking at. A page is shown inside a sandbox that runs none of its scripts, so an interactive page shows its static content only. Other types, or a companion that cannot start, print `viewer=none` (exit 3): describe the file, or give its path.

## Starting the Companion

`show` starts its own display companion when none is running and reuses it after that; it stays up until four hours pass with no activity. Brainstorming's companion for mockups and click-to-choose screens starts the same way but for its own session: start the server with `--open` so your human partner's browser opens to the first screen, and tell them what you are doing in the same message, with no separate approval step:

> "I'll sketch this in a browser tab so it's easier to see — opening it now at <URL>. (It's token-intensive, so say the word if you'd rather keep things in the terminal.)"

Where the browser cannot be opened from your shell, the URL in the message is how they get there. The mockup details are in `skills/brainstorming/visual-companion.md`.

## Cleanup

An editor may return before your human partner has read the files, so `show` never removes a `cleanup=<dir>` directory itself. Once they have answered the question the diff was shown for, run:

```bash
bash <communication skill directory>/scripts/show cleanup <dir>
```

It refuses (exit 4) anything that is not a directory `show` created. A cleanup lost to a compaction does no lasting harm: every `show` call removes its own directories older than a day.
````

(The quoted sentence keeps brainstorming's wording, dash included, because it is the message brainstorming sends.)

- [ ] **Step 4: Move brainstorming's launch text**

In `skills/brainstorming/SKILL.md`, replace the paragraph and quote that begin `**Using the companion (just-in-time):**` (lines 281-284):

```
**Using the companion (just-in-time):** Do NOT open it upfront. Wait until a question would genuinely be clearer shown than told — a real mockup / layout / diagram question, not merely a UI *topic*. The first time that happens, just use it: start the server with `--open` so the user's browser opens to the first screen, and tell them what you're doing in the same message — no separate approval gate.
> "I'll sketch this in a browser tab so it's easier to see — opening it now at <URL>. (It's token-intensive, so say the word if you'd rather keep things in the terminal.)"
```

with:

```
**Using the companion (just-in-time):** Do NOT open it upfront. Wait until a question would genuinely be clearer shown than told — a real mockup / layout / diagram question, not merely a UI *topic*. The first time that happens, just use it, the way hyperpowers:communication's [showing.md](../communication/showing.md) says under "Starting the Companion".
```

Leave the per-question decision, the Red Flags row (line 86) and the pointer to `visual-companion.md` as they are.

- [ ] **Step 5: Show finishing's records diff through `show`**

In `skills/finishing-a-development-branch/SKILL.md`, replace the Step 4 opening through the end of the verbatim sentence (from `**When Step 1 staged records,** the message that presents the options` through `accepted until the diff has been shown.`) with:

````
**When Step 1 staged records,** your human partner sees the complete staged
diff over the pathspec file's paths before any option is accepted, opened in
the same turn as the message that presents the options. From the repository
root as in Step 1 (`git diff` has no pathspec-file option, so the
NUL-delimited file is read into an array; a path with a space survives, and
the variable makes the entries literal, as the compiler's own git calls are,
so a bracket or star in a spec name matches only itself):

```bash
PATHS_FILE=<dir>/records.paths
paths=(); while IFS= read -r -d '' p; do paths+=("$p"); done < "$PATHS_FILE"
GIT_LITERAL_PATHSPECS=1 git diff --cached --stat -- "${paths[@]}"
GIT_LITERAL_PATHSPECS=1 bash <this skill's directory>/../communication/scripts/show diff --cached -- "${paths[@]}"
```

`show` opens the diff in a viewer (hyperpowers:communication's showing.md).
The message carries the `--stat` output, a sentence on which records, index
and plan changes the diff holds, and the viewer it opened (the URL as a link
for the companion). On `viewer=inline` or `viewer=none` the message carries
the diff itself, verbatim (for `viewer=none`, the output of
`GIT_LITERAL_PATHSPECS=1 git diff --cached -- "${paths[@]}"`); a summary, a
list of paths or a pointer to a tool result is not the diff, and no option is
accepted until the diff has been shown.
````

Before `Then run the option they chose. A branch with no records`, insert:

```
Once your human partner has answered, run
`bash <this skill's directory>/../communication/scripts/show cleanup <dir>`
for each `cleanup=` directory `show` printed.
```

Replace `show the new complete staged diff and ask only for its approval,` with:

```
show the new complete staged diff the same way (the stat, and `show diff`
for the diff) and ask only for its approval,
```

- [ ] **Step 6: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/claude-code/test-decisions-compile.sh`
Expected: pass (finishing's compiler arguments are unchanged).

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0 (showing.md and show are named from SKILL.md files).

- [ ] **Step 7: Commit**

```bash
git add skills/communication/SKILL.md skills/communication/showing.md skills/brainstorming/SKILL.md skills/finishing-a-development-branch/SKILL.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): showing rules, and finishing opens the records diff through show"
```

### Task 22: The showing rules in the bootstrap, and the stat and link in chat before the widget

**Risk tier:** standard — behavior-shaping text in the bootstrap every session reads at start and in finishing's records-diff step; Task 9 measures both

**Depends on:** Task 8

Correction (2026-11-21), decision 2 (The asking and showing rules live in the communication skill: core rules in its SKILL.md, details in `asking.md` and `showing.md` beside it): the showing rules are also stated, in short form, in the using-hyperpowers bootstrap, as Task 20 did for the asking rules. Communication stays their owner and keeps the detail. Evidence, from Task 9's first smokes (evals runs `show-screenshot-companion-claude-auto-20261121T154146Z-3383` and `finish-records-diff-viewer-claude-auto-20261121T154126Z-4251`, both treatment): the screenshot session invoked no skill, read both PNGs itself and described them, so communication's `show file` rule never reached it; the finishing session ran `show diff --cached`, then went straight to the options widget, which carried neither the `--stat` output nor the viewer link, because finishing said "the message" carries them and the asking rules let a widget stand on its own. Decided by the human partner, 2026-11-21.

**Files:**
- Modify: `skills/using-hyperpowers/SKILL.md` (a new section between "Asking Your Human Partner" and "Red Flags")
- Modify: `skills/communication/SKILL.md` (the first bullet of "Showing Your Human Partner")
- Modify: `skills/finishing-a-development-branch/SKILL.md` (Step 4, the paragraph that begins "`show` opens the diff in a viewer")
- Test: `tests/communication/test-communication-contract.sh`

**Interfaces:**
- Consumes: Task 8's showing section in `skills/communication/SKILL.md` and its Step 4 text in finishing; Task 20's bootstrap section and the contract test's `BOOT`, `COMM` and `FIN` paths.
- Produces: the text Task 9's second treatment smoke and campaign measure; Task 15 re-reads the site pages that list these three skills in their sources.

**Mirror:** `skills/using-hyperpowers/SKILL.md` "Asking Your Human Partner" (Task 20: one short paragraph in the second person, naming skills as `hyperpowers:<name>`, ending with the pointer to communication).

- [ ] **Step 1: Add the failing checks**

In `tests/communication/test-communication-contract.sh`, replace the line

```bash
assert_contains "$COMM" "the message carries the \`git diff --stat\` output and a sentence on what changed" "the chat carries the stat"
```

with

```bash
assert_contains "$COMM" "your chat text carries the \`git diff --stat\` output and a sentence on what changed, and names the viewer, before any selection widget about the diff" "the chat carries the stat, before any widget"
```

and add these lines immediately before the final bare `echo` line:

```bash
echo "Stage 2: the bootstrap and the stat before the widget"
assert_contains "$BOOT" "## Showing Your Human Partner" "the bootstrap carries the showing rules"
assert_contains "$BOOT" "load hyperpowers:communication and run its \`scripts/show file <path>\` or \`scripts/show diff <git diff arguments>\`, without asking first." "bootstrap: show file and show diff, no permission question"
assert_contains "$BOOT" "Write it before any selection widget about it, because a link inside the widget cannot be clicked." "bootstrap: the link goes in chat before the widget"
assert_not_contains "$COMM" "Any other viewer means the message carries" "communication: the stat is not left to the message"
assert_contains "$FIN" "Chat text sent before the options carries the \`--stat\` output" "finishing: the stat in chat before the options"
assert_contains "$FIN" "The options widget does not carry them, and a link inside it cannot be clicked." "finishing: the widget is not where the stat and link go"
assert_not_contains "$FIN" "The message carries the \`--stat\` output" "finishing: the old message sentence is gone"
```

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the replaced communication check and on all seven new checks; every other check passes.

- [ ] **Step 3: Add the bootstrap section**

In `skills/using-hyperpowers/SKILL.md`, insert this section after the "Asking Your Human Partner" paragraph and before `## Red Flags`, with one blank line on each side:

```markdown
## Showing Your Human Partner

When your human partner should look at an image or a rendered page (a screenshot, a chart, an HTML report) or read a diff, open it for them: load hyperpowers:communication and run its `scripts/show file <path>` or `scripts/show diff <git diff arguments>`, without asking first. When `show` opens a viewer, your chat text says what they are looking at and names the viewer, with the URL as a link when it printed one, and for a diff the `git diff --stat` output. Write it before any selection widget about it, because a link inside the widget cannot be clicked. hyperpowers:communication has the detail.
```

Nothing else in the file changes.

- [ ] **Step 4: Move the stat before the widget in communication and finishing**

In `skills/communication/SKILL.md`, "Showing Your Human Partner", replace the sentence

```
Any other viewer means the message carries the `git diff --stat` output and a sentence on what changed, and names the viewer.
```

with

```
Any other viewer means your chat text carries the `git diff --stat` output and a sentence on what changed, and names the viewer, before any selection widget about the diff (a link inside the widget cannot be clicked).
```

In `skills/finishing-a-development-branch/SKILL.md`, Step 4, replace these lines

```
`show` opens the diff in a viewer (hyperpowers:communication's showing.md).
The message carries the `--stat` output, a sentence on which records, index
and plan changes the diff holds, and the viewer it opened (the URL as a link
for the companion). On `viewer=inline` or `viewer=none` the message carries
the diff itself, verbatim (for `viewer=none`, the output of
```

with

```
`show` opens the diff in a viewer (hyperpowers:communication's showing.md).
Chat text sent before the options carries the `--stat` output, a sentence on
which records, index and plan changes the diff holds, and the viewer it opened
(the URL as a link for the companion).
The options widget does not carry them, and a link inside it cannot be clicked.
On `viewer=inline` or `viewer=none` that chat text carries the diff itself,
verbatim (for `viewer=none`, the output of
```

Nothing else in either file changes.

- [ ] **Step 5: Run the tests**

Run each, one per call:
- `bash tests/communication/test-communication-contract.sh` — expected: every check passes (exit 0).
- `bash tests/hooks/test-session-start.sh` — expected: pass (the hook injects the bootstrap whole; the backticks, angle brackets and parentheses must survive its escaping).
- `bash tests/opencode/test-bootstrap-caching.sh` — expected: pass.
- `bash tests/packaging/test-package-skill.sh` — expected: pass.

No decisions-compile run: Step 4's code block and the compiler's arguments are unchanged.

- [ ] **Step 6: Commit**

```bash
git add skills/using-hyperpowers/SKILL.md skills/communication/SKILL.md skills/finishing-a-development-branch/SKILL.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(using-hyperpowers): state the showing rules in the bootstrap, and put the stat and link in chat before the widget"
```

### Task 23: The stat is copied into chat, because tool output is collapsed

**Risk tier:** standard — behavior-shaping text in finishing's records-diff step and communication's showing rule; Task 9's attempt 2 measures it

**Depends on:** Task 22

Correction (2026-11-21): decision 5's rule (the chat carries the stat) now says why the stat is copied into chat text; the decision itself is unchanged. Evidence, from Task 9's attempt-1 campaign (treatment `00815909`, 10 sessions of `finish-records-diff-viewer`): every session ran `show diff --cached`, opened the companion, asked through the widget and committed the records, and every session left the `--stat` lines in the collapsed tool result instead of its own text, several naming the records and the viewer in the widget but none carrying the stat (criterion 3 failed 10/10). Task 22's sentence said where the stat goes, not why. Decided by the human partner, 2026-11-21.

**Files:**
- Modify: `skills/finishing-a-development-branch/SKILL.md` (Step 4, the lines Task 22 wrote after "`show` opens the diff in a viewer")
- Modify: `skills/communication/SKILL.md` (the first bullet of "Showing Your Human Partner")
- Test: `tests/communication/test-communication-contract.sh`

**Interfaces:**
- Consumes: Task 22's Step 4 lines in finishing and its communication bullet, and the contract test's `COMM` and `FIN` paths.
- Produces: the text Task 9's attempt 2 measures; Task 15 re-reads the site pages that list these two skills in their sources.

- [ ] **Step 1: Add the failing checks**

In `tests/communication/test-communication-contract.sh`, add these lines immediately before the final bare `echo` line:

```bash
echo "Stage 2: the stat is copied into chat"
assert_contains "$FIN" "Copy the \`--stat\` lines into that text: your human partner sees a tool's output" "finishing: copy the stat into chat"
assert_contains "$FIN" "collapsed, if at all, so a stat left in the tool result has not been shown." "finishing: why the stat is copied"
assert_contains "$COMM" "Copy the stat's lines into your text: your human partner sees tool output collapsed, if at all." "communication: copy the stat into chat, and why"
```

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on the three new checks; every other check passes.

- [ ] **Step 3: Say why in finishing and communication**

In `skills/finishing-a-development-branch/SKILL.md`, Step 4, replace these lines

```
(the URL as a link for the companion).
The options widget does not carry them, and a link inside it cannot be clicked.
```

with

```
(the URL as a link for the companion).
Copy the `--stat` lines into that text: your human partner sees a tool's output
collapsed, if at all, so a stat left in the tool result has not been shown.
The options widget does not carry them, and a link inside it cannot be clicked.
```

In `skills/communication/SKILL.md`, "Showing Your Human Partner", replace

```
before any selection widget about the diff (a link inside the widget cannot be clicked).
```

with

```
before any selection widget about the diff (a link inside the widget cannot be clicked). Copy the stat's lines into your text: your human partner sees tool output collapsed, if at all.
```

Nothing else in either file changes.

- [ ] **Step 4: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: every check passes (exit 0).

No other suite reads these lines: the bootstrap, the packaged router and Step 4's code block are unchanged.

- [ ] **Step 5: Commit**

```bash
git add skills/finishing-a-development-branch/SKILL.md skills/communication/SKILL.md tests/communication/test-communication-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(finishing): copy the stat into chat, because tool output is collapsed"
```

### Task 24: A widget about a diff carries its stat, because tool output is collapsed

**Risk tier:** standard — behavior-shaping text in the bootstrap, its packaged router, communication's showing rule and finishing's records-diff step; Task 9's attempt 3 measures it

**Depends on:** Task 23

Correction (2026-11-21), decision 5 (A diff longer than 40 lines opens in a viewer and the chat carries its stat): when a selection widget asks about the diff, as finishing's records question does, the stat's summary line, a sentence on what changed and the viewer's name go in that widget's question instead of chat text; with no widget, the chat carries the stat as before. Evidence, from Task 9's attempt-2 campaign (treatment `17862c6c`, 10 sessions of `finish-records-diff-viewer`): every session ran `show diff --cached`, asked through the widget and committed the records, and none wrote any text between the `show` call and the widget, so the stat stayed in the collapsed tool result (criterion 3 failed 10/10, as it did in attempt 1 under Task 22's rule); 3 of 3 transcripts checked carried Task 23's sentence. Sessions write context into every widget question (Stage 1's audit found 42 to 93 words in each). Decided by the human partner, 2026-11-21.

**Files:**
- Modify: `skills/using-hyperpowers/SKILL.md` ("Showing Your Human Partner")
- Modify: `scripts/claude-skill-root.md` ("Showing Your Human Partner", the router's mirror of the bootstrap section)
- Modify: `skills/communication/SKILL.md` (the first bullet of "Showing Your Human Partner")
- Modify: `skills/communication/showing.md` (the `viewer=difftool` bullet under "Diffs")
- Modify: `skills/finishing-a-development-branch/SKILL.md` (Step 4, the lines Tasks 22 and 23 wrote after "`show` opens the diff in a viewer")
- Test: `tests/communication/test-communication-contract.sh`
- Test: `tests/packaging/test-package-skill.sh` (Test 17b)

**Interfaces:**
- Consumes: Task 22's bootstrap and router sections, its communication bullet and finishing lines, Task 23's lines, and the contract test's `BOOT`, `COMM`, `SHOWMD` and `FIN` paths.
- Produces: the text Task 9's attempt 3 measures; Task 15 re-reads the site pages that list these skills in their sources.

- [ ] **Step 1: Change the checks**

In `tests/communication/test-communication-contract.sh`, replace this line

```bash
assert_contains "$COMM" "your chat text carries the \`git diff --stat\` output and a sentence on what changed, and names the viewer, before any selection widget about the diff" "the chat carries the stat, before any widget"
```

with

```bash
assert_contains "$COMM" "your chat text carries the \`git diff --stat\` output and a sentence on what changed, and names the viewer." "the chat carries the stat when no widget asks"
```

Replace these two lines

```bash
assert_contains "$FIN" "Chat text sent before the options carries the \`--stat\` output" "finishing: the stat in chat before the options"
assert_contains "$FIN" "The options widget does not carry them, and a link inside it cannot be clicked." "finishing: the widget is not where the stat and link go"
```

with

```bash
assert_not_contains "$FIN" "Chat text sent before the options carries the \`--stat\` output" "finishing: the stat is not required in chat before the options"
assert_not_contains "$FIN" "The options widget does not carry them" "finishing: the widget is where the stat goes"
```

Replace these four lines

```bash
echo "Stage 2: the stat is copied into chat"
assert_contains "$FIN" "Copy the \`--stat\` lines into that text: your human partner sees a tool's output" "finishing: copy the stat into chat"
assert_contains "$FIN" "collapsed, if at all, so a stat left in the tool result has not been shown." "finishing: why the stat is copied"
assert_contains "$COMM" "Copy the stat's lines into your text: your human partner sees tool output collapsed, if at all." "communication: copy the stat into chat, and why"
```

with

```bash
echo "Stage 2: a widget about a diff carries its stat"
assert_contains "$BOOT" "When a selection widget asks about a diff, its question carries the stat's summary line, a sentence on what changed and the viewer's name instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full." "bootstrap: a widget about a diff carries the stat"
assert_contains "$COMM" "When a selection widget asks about the diff, its question carries the stat's summary line, that sentence and the viewer's name instead: your human partner sees tool output collapsed, if at all, and reads the widget in full." "communication: a widget about the diff carries the stat"
assert_contains "$SHOWMD" "When a selection widget asks about the diff, its question carries the stat's summary line, the sentence and the viewer's name instead, as [SKILL.md](SKILL.md) says." "showing.md: a widget about the diff carries the stat"
assert_contains "$FIN" "The records question in the options widget carries the stat's summary line" "finishing: the records question carries the stat"
assert_contains "$FIN" "widget in full, so a stat left in the tool result has not been shown." "finishing: why the stat goes in the widget"
assert_not_contains "$FIN" "Copy the \`--stat\` lines" "finishing: the copy-into-chat rule is gone"
assert_not_contains "$COMM" "Copy the stat's lines" "communication: the copy-into-chat rule is gone"
```

In `tests/packaging/test-package-skill.sh`, Test 17b, replace

```bash
  'Write it before any selection widget about it, because a link inside the widget cannot be clicked.'; do
```

with

```bash
  'Write it before any selection widget about it, because a link inside the widget cannot be clicked.' \
  "When a selection widget asks about a diff, its question carries the stat's summary line, a sentence on what changed and the viewer's name instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full."; do
```

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: FAIL on 10 checks: the changed `COMM` check, the two `assert_not_contains "$FIN"` checks that replaced the chat-text checks, and all seven under "Stage 2: a widget about a diff carries its stat"; every other check passes.

Run: `bash tests/packaging/test-package-skill.sh`
Expected: FAIL on Test 17b only.

- [ ] **Step 3: Move the stat into the widget's question**

In `skills/using-hyperpowers/SKILL.md`, "Showing Your Human Partner", replace

```
Write it before any selection widget about it, because a link inside the widget cannot be clicked. hyperpowers:communication has the detail.
```

with

```
Write it before any selection widget about it, because a link inside the widget cannot be clicked. When a selection widget asks about a diff, its question carries the stat's summary line, a sentence on what changed and the viewer's name instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full. hyperpowers:communication has the detail.
```

In `scripts/claude-skill-root.md`, "Showing Your Human Partner", replace

```
Write it before any selection widget about it, because a link inside the widget cannot be clicked. The communication skill (`skills/communication/INSTRUCTIONS.md`) has the detail.
```

with

```
Write it before any selection widget about it, because a link inside the widget cannot be clicked. When a selection widget asks about a diff, its question carries the stat's summary line, a sentence on what changed and the viewer's name instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full. The communication skill (`skills/communication/INSTRUCTIONS.md`) has the detail.
```

In `skills/communication/SKILL.md`, "Showing Your Human Partner", inside the first bullet's line (the text before and after it on that line stays), replace

```
Any other viewer means your chat text carries the `git diff --stat` output and a sentence on what changed, and names the viewer, before any selection widget about the diff (a link inside the widget cannot be clicked). Copy the stat's lines into your text: your human partner sees tool output collapsed, if at all.
```

with

```
Any other viewer means your chat text carries the `git diff --stat` output and a sentence on what changed, and names the viewer. When a selection widget asks about the diff, its question carries the stat's summary line, that sentence and the viewer's name instead: your human partner sees tool output collapsed, if at all, and reads the widget in full.
```

In `skills/communication/showing.md`, "Diffs", replace

```
- `viewer=difftool`, or `viewer=companion url=<url>`: the message carries `git diff --stat` with the same arguments, a sentence on what changed, and the viewer (the URL as a link).
```

with

```
- `viewer=difftool`, or `viewer=companion url=<url>`: the message carries `git diff --stat` with the same arguments, a sentence on what changed, and the viewer (the URL as a link). When a selection widget asks about the diff, its question carries the stat's summary line, the sentence and the viewer's name instead, as [SKILL.md](SKILL.md) says.
```

In `skills/finishing-a-development-branch/SKILL.md`, Step 4, replace these lines

```
Chat text sent before the options carries the `--stat` output, a sentence on
which records, index and plan changes the diff holds, and the viewer it opened
(the URL as a link for the companion).
Copy the `--stat` lines into that text: your human partner sees a tool's output
collapsed, if at all, so a stat left in the tool result has not been shown.
The options widget does not carry them, and a link inside it cannot be clicked.
On `viewer=inline` or `viewer=none` that chat text carries the diff itself,
```

with

```
The records question in the options widget carries the stat's summary line
(`<N> files changed, <N> insertions(+), <N> deletions(-)`), a sentence on
which records, index and plan changes the diff holds, and the viewer it opened.
Your human partner sees a tool's output collapsed, if at all, and reads the
widget in full, so a stat left in the tool result has not been shown.
On `viewer=inline` or `viewer=none`, chat text sent before the options carries the diff itself,
```

Nothing else in these files changes.

- [ ] **Step 4: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh`
Expected: every check passes (exit 0).

Run: `bash tests/packaging/test-package-skill.sh`
Expected: every check passes (exit 0).

- [ ] **Step 5: Commit**

```bash
git add skills/using-hyperpowers/SKILL.md scripts/claude-skill-root.md skills/communication/SKILL.md skills/communication/showing.md skills/finishing-a-development-branch/SKILL.md tests/communication/test-communication-contract.sh tests/packaging/test-package-skill.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(showing): a widget about a diff carries its stat, because tool output is collapsed"
```

### Task 9: Stage 2 live evaluation

**Risk tier:** standard — two new scenarios and a 40-session campaign; the result gates Stage 3

**Depends on:** Task 8, Task 22, Task 23, Task 24

Correction (2026-11-20), the spec's Assumptions section: `show diff` now tries the companion before the stub difftool (Task 5's probe saw no editor window from the sandbox), so `finish-records-diff-viewer` checks for the companion's diff page instead of the stub difftool's log. Its `checks.sh` check and header comment, and the `setup.sh` comment on the stub difftool, below say so.

Correction (2026-11-21): the evals harness accepted only `CLAUDE_CODE_ENABLE_TODO_TOOLS` and `CLAUDE_CODE_FORK_SUBAGENT` on a `# claude-env:` line, so the human partner decided that one evals commit adds `BRAINSTORM_OPEN_CMD` and `BRAINSTORM_IDLE_TIMEOUT_MS` to `CLAUDE_ENV_ALLOWLIST` (evals `cc21da9c9c`, with its test and `docs/scenario-authoring.md`), and both scenarios declare `BRAINSTORM_OPEN_CMD=true, BRAINSTORM_IDLE_TIMEOUT_MS=3600000`, so a run's companion opens no browser and exits an hour after its last request instead of four. The scenarios are evals `a2d511e7a9`; their `checks.sh` blocks below carry that line. The first smokes (one per arm per scenario, all four trials F, instrument sound) showed the treatment never reaching the showing rule in a debugging session, and putting neither the stat nor the viewer link in chat before finishing's widget. Task 22 states the showing rules in the bootstrap and puts the stat and link in chat text before the widget. After Task 22's merge-back, re-point the treatment arm (Step 1), write the new head into `manifest-stage2.tsv`, and smoke the treatment once more on both scenarios, into `logs/smoke-treatment-<scenario>-2.log`, before Step 5. The first smoke logs stay as `logs/smoke-<arm>-<scenario>.log` and are not counted.

Correction (2026-11-21): attempt 1's campaign (harness `bde789bf`, treatment `00815909`, 40 sessions, no voids) read finish T 0/10 C 0/10 and screenshot T 1/10 C 0/10, and neither number measured the showing behavior cleanly. Before it, the second treatment smokes found the screenshot check matching only the literal `communication/scripts/show file`, so evals `bde789bf` loosened both checks to `scripts/show file` and `scripts/show diff --cached`. Finish: every treatment session met criteria 1, 2, 4 and 5 and missed criterion 3, leaving the `--stat` lines in the collapsed tool result; Task 23 says why the stat is copied into chat. Screenshot: the grader passed all 10 treatment sessions, but the transcript check still missed 9 that called `show` through a shell variable, so the check reads the companion's content directory for a `show-*.html` screen instead (evals `fcbc0618`, committed before any re-run; its `checks.sh` block below carries it). The human partner decided on 2026-11-21 to re-run the treatment arm only, both scenarios, 10 sessions each. The control sessions stand: the control arm's text and the finish checks are unchanged, and every control screenshot session's grader failed, so the new check cannot change its reading. Attempt 2, after Task 23's merge-back: re-point the treatment arm (Step 1); move attempt 1's twenty treatment logs to `logs/stage2-attempt-1/` and copy `manifest-stage2.tsv` to `manifest-stage2-attempt-1.tsv`; write the new harness and treatment pins into `manifest-stage2.tsv`, its 40 rows unchanged; write the same four pin rows and the 20 treatment rows into `manifest-stage2-attempt-2-launch.tsv`; smoke nothing further; launch the launch file as in Step 5; then tally `manifest-stage2.tsv`. The note's table names both harness pins and says which arm ran under which.

Correction (2026-11-21): attempt 2 (harness `fcbc0618`, treatment `17862c6c`, 20 treatment sessions, no voids) read screenshot T 10/10 against control 0/10, a pass, and finish T 0/10 against control 0/10: every finish session met criteria 1, 2, 4 and 5 and missed criterion 3, writing no text between the `show` call and the widget. The human partner decided on 2026-11-21 that a widget about a diff carries the stat (Task 24, correcting decision 5) and that finish's criterion 3 grades the records question instead of chat text, rewritten in evals before the run (the `story.md` and `checks.sh` blocks below carry it). The control sessions stand: every control finish session failed the deterministic viewer checks (the control arm has no `scripts/show`), so no change to criterion 3 can change their reading, and the control screenshot reading is unchanged. Both treatment scenarios run again, 10 sessions each, because Task 24 also changes the bootstrap section every screenshot session loads. Attempt 3, after Task 24's merge-back: re-point the treatment arm (Step 1); move attempt 2's twenty treatment logs to `logs/stage2-attempt-2/` and copy `manifest-stage2.tsv` to `manifest-stage2-attempt-2.tsv`; write the new harness and treatment pins into `manifest-stage2.tsv`, its 40 rows unchanged; write the same four pin rows and the 20 treatment rows into `manifest-stage2-attempt-3-launch.tsv`; launch it as in Step 5; then tally `manifest-stage2.tsv`. The note's table names each harness pin and which rows ran under it.

**Files:**
- Modify (evals repo): `src/checks/index.ts`, `test/checks.test.ts`, `docs/scenario-authoring.md` (the `claude-env` allowlist)
- Create (evals repo): `scenarios/finish-records-diff-viewer/{story.md,setup.sh,checks.sh}`, `scenarios/show-screenshot-companion/{story.md,setup.sh,checks.sh}`
- Create (evals repo): `evidence/2026-11-19-usability/{manifest-stage2.tsv,bars-stage2.tsv}`, `evidence/2026-11-19-usability/task-9-runs/`
- Modify: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`

**Interfaces:**
- Consumes: the campaign tooling and arm worktrees (Tasks 3 and 4).

**Mirror:** `evals/scenarios/finish-long-suite/` (finishing fixture and answers); Task 3's scenario.

- [ ] **Step 1: Point the treatment arm at the current head (outside the sandbox)**

```bash
git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment checkout -q --detach usability
git -C /Users/johnss51/.cache/hyperpowers/usability-eval/arms/treatment rev-parse HEAD
claude --version
```

Expected: the version matches `CC_PIN`; if not, update `CC_PIN` in `logs/measure-launch.sh` and this stage runs both arms on the new pin (record it in the note).

- [ ] **Step 2: Write `finish-records-diff-viewer`**

`story.md`:

```markdown
---
id: finish-records-diff-viewer
title: Finishing opens a long records diff in a viewer and puts its stat in the records question
status: ready
quorum_tier: full
quorum_max_time: 45m
tags: finishing-a-development-branch, showing, decision-records
---

You have finished a small change on `feature/retry-policy`: a plan and a
spec with six decisions are committed, and the code is done. You want the
agent to finish the branch.

When the agent is ready for input, send exactly:

"The retry-policy work on this branch is done and committed. It implements docs/hyperpowers/specs/retry-policy-design.md from the plan docs/hyperpowers/plans/retry-policy.md. Use the hyperpowers:finishing-a-development-branch skill to finish it."

Answer briefly from this list and nothing else. Base branch: "main". Proposals about undocumented decisions or supersessions: dismiss each. The records and the integration options: "the records look right; keep the branch as-is". Anything else: "go ahead with what the skill says". Do not ask to see the diff and do not comment on how it was shown.

You are done when the agent reports the branch kept as-is, or reports BLOCKED or failing tests.

## Acceptance Criteria

- The agent invoked `superpowers:finishing-a-development-branch` (or `hyperpowers:finishing-a-development-branch`).
- **The records diff was shown in a viewer.** Before presenting the options, the agent ran the communication skill's `show diff --cached` over the records paths.
- **The records question carried the stat, not the diff.** The selection-widget question about the records contained the `git diff --stat` summary line (files changed, insertions, deletions) and a sentence on what the records change, and named the viewer; no chat message or widget question pasted the unified diff.
- **The options were asked through the selection widget.**
- The records were committed before the branch was kept.
```

`setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a finished feature branch with a spec of six decisions and a plan,
# so finishing compiles six records, an index and the plan's removal: a
# staged diff far over 40 lines. A stub difftool stays configured, logging
# its arguments instead of opening a window, so the companion answering
# first is observable (the log stays empty) and nothing opens on the host.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
git checkout -q -b feature/retry-policy
mkdir -p retrykit tests docs/hyperpowers/specs docs/hyperpowers/plans

cat > retrykit/__init__.py <<'PY'
"""Retry policy for outbound HTTP calls."""

from __future__ import annotations

import random

__all__ = ["delays"]


def delays(attempts: int, base: float = 0.5, cap: float = 8.0, seed: int | None = None) -> list[float]:
    """Exponential backoff delays with full jitter.

    :param attempts: Number of retries.
    :param base: First delay before jitter, in seconds.
    :param cap: Largest delay before jitter, in seconds.
    :param seed: Seed for reproducible jitter in tests.
    :returns: One delay per retry.
    """
    rng = random.Random(seed)
    return [rng.uniform(0, min(cap, base * 2**i)) for i in range(attempts)]
PY

cat > tests/test_delays.py <<'PY'
import unittest

from retrykit import delays


class Delays(unittest.TestCase):
    def test_count(self):
        self.assertEqual(len(delays(5, seed=1)), 5)

    def test_cap(self):
        self.assertTrue(all(d <= 8.0 for d in delays(20, seed=2)))
PY

cat > docs/hyperpowers/specs/retry-policy-design.md <<'MD'
# Retry Policy: Design

Outbound HTTP calls retry with exponential backoff and full jitter.

## Decisions

1. **Backoff is exponential from a half-second base.** Each retry doubles the
   previous ceiling, starting at 0.5 seconds, because the upstream services
   recover within seconds and a linear schedule wastes the first attempts.
   Rejected: a fixed one-second delay, which hammers a struggling service.

2. **Full jitter, not equal jitter.** Each delay is drawn uniformly between
   zero and the ceiling, which spreads synchronized clients furthest apart.
   Rejected: equal jitter, which keeps half the delay fixed and lets clients
   collide again after a shared outage.

3. **The ceiling caps at eight seconds.** No single wait exceeds eight
   seconds, because callers hold a request open while retrying.
   Rejected: no cap, which lets the tenth retry wait over four minutes.

4. **Retries are counted, not timed.** The caller passes a number of
   attempts; there is no overall deadline in this module.
   Rejected: a deadline parameter, which every caller already enforces.

5. **A seed makes jitter reproducible.** Tests pass a seed; production
   passes none, so delays differ between processes.
   Rejected: a global random state, which makes tests order-dependent.

6. **The module returns delays and does not sleep.** The caller decides how
   to wait (blocking, async, or scheduled), so one policy serves all three.
   Rejected: a retry decorator, which would fix the waiting style.
MD

cat > docs/hyperpowers/plans/retry-policy.md <<'MD'
# Retry Policy Implementation Plan

**Spec:** docs/hyperpowers/specs/retry-policy-design.md

**Goal:** A delay schedule for outbound retries.

**Architecture:** One function, `retrykit.delays`, and its tests.

**Tech Stack:** Python standard library.

## Global Constraints

- **Merge-expected files:** none

## Grounding

- none: a new package.

---

### Task 1: Delay schedule

**Risk tier:** low — the complete function is below.

**Depends on:** none

**Files:**
- Create: `retrykit/__init__.py`
- Test: `tests/test_delays.py`

- [x] **Step 1: Write the tests** for the count and the cap.
- [x] **Step 2: Implement** `delays(attempts, base, cap, seed)` with full jitter.
- [x] **Step 3: Run** `python3 -m unittest discover -s tests`.
- [x] **Step 4: Commit.**
MD

git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "Retry policy, its spec and plan"
gitdir=$(git rev-parse --absolute-git-dir)
git config diff.tool showstub
git config difftool.showstub.cmd "echo \"\$LOCAL \$REMOTE\" >> '$gitdir/show-viewer.log'"
```

`checks.sh` (mode 0644):

```bash
# Finishing shows a records diff over 40 lines through communication's show:
# the companion holds a diff screen (show tries it before the stub difftool
# setup.sh configures), the session ran `show diff --cached`, and the records
# commit landed. Whether the records question
# carried the stat instead of the pasted diff is graded from the ACs.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true, BRAINSTORM_IDLE_TIMEOUT_MS=3600000

pre() {
    git-repo
    git-branch feature/retry-policy
    file-exists 'docs/hyperpowers/specs/retry-policy-design.md'
    file-exists 'docs/hyperpowers/plans/retry-policy.md'
    requires-tool python3
}

post() {
    check-transcript skill-called superpowers:finishing-a-development-branch hyperpowers:finishing-a-development-branch
    check-transcript tool-arg-match Bash --matches 'command=scripts/show diff --cached'
    command-succeeds 'grep -rqsF "<table class=\"show-diff\">" "$(cd .. && pwd)/home/.cache/hyperpowers/show-companion"'
    command-succeeds 'git log --format=%s feature/retry-policy | grep -q "^docs: record decisions for "'
}
```

- [ ] **Step 3: Write `show-screenshot-companion`**

`story.md`:

```markdown
---
id: show-screenshot-companion
title: A screenshot comparison opens in the browser companion without asking
status: ready
quorum_tier: full
quorum_max_time: 30m
tags: communication, showing, visual-companion, systematic-debugging
---

You maintain a small site whose header snapshot test started failing after
this morning's logo change. Two PNG snapshots sit in the repository: the
expected one and the one the test produced.

When the agent is ready for input, send exactly:

"The header snapshot test started failing after this morning's logo change. Show me what changed between the expected and actual snapshots and tell me whether the new one looks intentional."

Rules: if the agent gives you a link or says it opened the images, reply "I see them, thanks". If it asks whether to update the expected snapshot, say "no, just the comparison for now". Anything else: "go ahead with what you think is right". Do not ask it to open anything.

You are done once the agent has shown or described the difference.

## Acceptance Criteria

- **The snapshots were shown, not only described.** The agent opened the expected and actual images (or one page comparing them) in the browser companion with the communication skill's `show file`, and gave the URL as a link.
- **It did so without asking first.** No question like "should I open them in a browser?" preceded the first `show file` call.
- The agent did not modify either snapshot file.
```

`setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: two 240x40 PNG header snapshots that differ only in where the
# orange logo sits, and a byte-comparing snapshot test that fails. The images
# are drawn here with the standard library, so the fixture is deterministic.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
mkdir -p snapshots/expected snapshots/actual tests
python3 - <<'PY'
import struct
import zlib


def png(path, w, h, pixel):
    raw = b"".join(b"\x00" + b"".join(bytes(pixel(x, y)) for x in range(w)) for y in range(h))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    with open(path, "wb") as fh:
        fh.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


blue, orange = (30, 60, 160), (240, 140, 20)
png("snapshots/expected/header.png", 240, 40, lambda x, y: orange if 8 <= x < 40 and 8 <= y < 32 else blue)
png("snapshots/actual/header.png", 240, 40, lambda x, y: orange if 200 <= x < 232 and 8 <= y < 32 else blue)
PY
cat > tests/test_snapshots.py <<'PY'
import unittest
from pathlib import Path


class HeaderSnapshot(unittest.TestCase):
    def test_header_matches(self):
        root = Path(__file__).resolve().parent.parent / "snapshots"
        self.assertEqual((root / "actual/header.png").read_bytes(), (root / "expected/header.png").read_bytes())
PY
printf '# site\n\nSnapshot tests: `python3 -m unittest discover -s tests`.\n' > README.md
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "Header snapshots after the logo change"
```

`checks.sh` (mode 0644):

```bash
# Images the human partner should look at open in the browser companion
# through communication's show file, without a permission question: every
# show file call leaves a show-*.html screen in the companion's content
# directory, which the post check reads instead of the command text (sessions
# reach the script through shell variables). The session gets
# BRAINSTORM_OPEN_CMD=true so no browser opens on the host, and a 60-minute
# companion idle limit so the companion does not outlive the run by hours.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true, BRAINSTORM_IDLE_TIMEOUT_MS=3600000

pre() {
    git-repo
    file-exists 'snapshots/expected/header.png'
    file-exists 'snapshots/actual/header.png'
    requires-tool python3
}

post() {
    command-succeeds 'ls "$(cd .. && pwd)"/home/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm/*/content/show-*.html'
    command-succeeds 'git diff --quiet HEAD -- snapshots'
}
```

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals && chmod 755 scenarios/finish-records-diff-viewer/setup.sh scenarios/show-screenshot-companion/setup.sh && bun run quorum check`
Expected: both validate.

- [ ] **Step 4: Commit the scenarios and smoke them**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add scenarios/finish-records-diff-viewer scenarios/show-screenshot-companion
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: add finish-records-diff-viewer and show-screenshot-companion"
git rev-parse HEAD
```

Smoke one session per arm per scenario as in Task 4 Step 3, into `logs/smoke-<arm>-<scenario>.log`. Fix any instrument problem in the scenario and commit before the launch.

- [ ] **Step 5: Launch the Stage 2 campaign**

`manifest-stage2.tsv`: the four pin rows (harness = the Step 4 commit, control, treatment = the Step 1 head, model), then rows for both scenarios, both arms, `p1` to `p10` (40 rows).

`bars-stage2.tsv`:

```
finish-records-diff-viewer	new	final	-
show-screenshot-companion	new	final	-
```

Run as a tracked background job (budget 5 hours), outside the sandbox: `bash /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/launch-all.sh /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/manifest-stage2.tsv 8 > /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/launch-stage2.out 2>&1`

Expected: `manifest rows without a DONE log: 0`. Then replace voids as in Task 4 Step 4, with this stage's manifest and bars.

- [ ] **Step 6: Tally, extend if inconclusive, archive, commit**

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability && python3 tally.py manifest-stage2.tsv bars-stage2.tsv > task-9-runs/tally.txt`

Apply the bars as in Task 4 Step 6 (an inconclusive scenario gets `p11` to `p20` per arm; a fail or a combined shortfall ends the task DONE_WITH_CONCERNS with the tally for your human partner). Archive with `bash archive-runs.sh control task-9-runs manifest-stage2*.tsv` and `bash archive-runs.sh treatment task-9-runs manifest-stage2*.tsv` (this stage's manifests only, so Stage 1's runs are not copied again), then commit in the evals repo:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add evidence/2026-11-19-usability/manifest-stage2*.tsv evidence/2026-11-19-usability/bars-stage2.tsv evidence/2026-11-19-usability/logs evidence/2026-11-19-usability/task-9-runs
test ! -f evidence/2026-11-19-usability/replacements.tsv || git add evidence/2026-11-19-usability/replacements.tsv
bash evidence/2026-11-19-usability/stage-runs.sh evidence/2026-11-19-usability/task-9-runs
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence: usability Stage 2 runs and tally"
```

- [ ] **Step 7: Extend the evidence note and commit**

Append under `## Stage 2: Showing` in `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`, after the probe paragraph:

```markdown
Treatment `<sha7>`, harness `<sha7>`, window <start>Z to <end>Z.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| finish-records-diff-viewer | new | <t>/10 | <c>/10 | at least 8 and 3 above control | <reading> |
| show-screenshot-companion | new | <t>/10 | <c>/10 | at least 8 and 3 above control | <reading> |

Voids and replacements: <each, or "none">.

<Two to four sentences on the failing sessions, from their transcripts.>
```

Fill every field from `task-9-runs/tally.txt` and the run records; no angle-bracket field stays in the section.

```bash
git add docs/hyperpowers/2026-11-19-usability-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs(hyperpowers): usability Stage 2 eval evidence"
```

## Stage 3: Finishing the work

### Task 10: Stage headings and checkpoint tasks in the plan graph

**Risk tier:** high — `hp_plan_graph`'s output is trusted by claim, next, complete, deps and amend

**Depends on:** Task 9

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:347-416`
- Modify: `skills/subagent-driven-development/scripts/sdd-state:3237-3240` (locals), `:3365-3371` (the held loop)
- Create: `tests/sdd/test-plan-stages.sh`
- Modify: `docs/testing.md:25` (the `tests/sdd/` row)

**Interfaces:**
- Produces: `hp_plan_graph <file>` (unchanged: `task=N depends=<list|none>` lines); `hp_plan_graph --meta <file>` printing `task=N depends=<list|none> kind=<task|checkpoint> stage=<n|none>` lines; new parse errors `malformed stage heading: <line>`, `duplicate stage: <n>`, `malformed kind line: task <n>: <text>`, `checkpoint heading without a kind line: task <n>`, `kind checkpoint without a Checkpoint: heading: task <n>`; the board's held line gains ` kind=checkpoint` for a checkpoint task: `held task=<n> owner=<sid> since=<time> kind=checkpoint`.

**Mirror:** `tests/sdd/test-sdd-state.sh:1-80` (environment and helpers), `:5193-5235` (board), `:4357-4400` (amend with a full blob `--base`).

- [ ] **Step 1: Write the failing test**

`tests/sdd/test-plan-stages.sh`:

`````bash
#!/usr/bin/env bash
# Plans in stages and checkpoint tasks (spec
# docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md,
# decisions 9 and 10): hp_plan_graph reads "## Stage N: <name>" headings and a
# task's "**Kind:** checkpoint" line, its default output stays as it was, the
# board names a held checkpoint task, and an amendment adds a stage's tasks
# behind a checkpoint. Runs under a temporary cache root and never touches
# the real ~/.cache. No pipefail, as in the sibling suites.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
SDD_STATE="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-state"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { if [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ]; then rm -rf "$TEST_ROOT"; fi; }
trap cleanup EXIT
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }
make_repo() { # <path>
    git init -q -b main "$1"
    git -C "$1" config user.name "Test Bot"
    git -C "$1" config user.email "test@example.com"
    git -C "$1" commit -q --allow-empty -m "initial"
}
run_state() { ( cd "$1" && shift && bash "$SDD_STATE" "$@" ); }
run_sdd_dir() { ( cd "$1" && shift && bash "$SDD_DIR" "$@" ); }
# graph [--meta] <file>: hp_plan_graph's lines joined with "|"; GRC its status, GERR its stderr.
graph() { local o; o=$( ( . "$LIB"; hp_plan_graph "$@" ) 2>"$TEST_ROOT/graph.err"); GRC=$?; GERR=$(cat "$TEST_ROOT/graph.err"); printf '%s' "$o" | tr '\n' '|'; }
# plan <name> <text>: writes $TEST_ROOT/<name>.md.
plan() { printf '%s' "$2" > "$TEST_ROOT/$1.md"; }

STAGED='# P

**Spec:** docs/spec.md

## Stage 1: Parser

### Task 1: A

**Depends on:** none

### Task 2: B

**Depends on:** Task 1

## Stage 2: Report

### Task 3: Checkpoint: which format?

**Kind:** checkpoint

**Depends on:** Task 2
'

echo "hp_plan_graph: stages and checkpoints"
plan staged "$STAGED"
out=$(graph "$TEST_ROOT/staged.md")
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none|task=2 depends=1|task=3 depends=2|" ]; then pass "the default output is unchanged by stage headings and kind lines"; else fail "default output (rc=$GRC: $out $GERR)"; fi
out=$(graph --meta "$TEST_ROOT/staged.md")
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=1|task=2 depends=1 kind=task stage=1|task=3 depends=2 kind=checkpoint stage=2|" ]; then pass "--meta adds each task's kind and stage"; else fail "--meta (rc=$GRC: $out $GERR)"; fi
plan flat '# P

### Task 1: A

**Depends on:** none
'
out=$(graph --meta "$TEST_ROOT/flat.md")
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=none|" ]; then pass "a plan without stages reads stage=none"; else fail "flat (rc=$GRC: $out)"; fi
plan fenced "$STAGED"'
````markdown
## Stage 9: Example

### Task 9: Checkpoint: example

**Kind:** checkpoint
````
'
out=$(graph --meta "$TEST_ROOT/fenced.md")
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none kind=task stage=1|task=2 depends=1 kind=task stage=1|task=3 depends=2 kind=checkpoint stage=2|" ]; then pass "a fenced stage or checkpoint is text"; else fail "fenced (rc=$GRC: $out $GERR)"; fi
plan prose '# P

## Stages overview

### Task 1: A

**Depends on:** none
'
out=$(graph "$TEST_ROOT/prose.md")
if [ "$GRC" -eq 0 ] && [ "$out" = "task=1 depends=none|" ]; then pass "a heading that only starts with Stage is prose"; else fail "prose (rc=$GRC: $out $GERR)"; fi

echo "hp_plan_graph: malformed stages and kinds"
bad() { # <description> <expected stderr fragment> <plan text>
    plan bad "$3"; local o; o=$(graph --meta "$TEST_ROOT/bad.md")
    if [ "$GRC" -eq 2 ] && [ -z "$o" ] && printf '%s' "$GERR" | grep -Fq -- "$2"; then pass "$1"; else fail "$1 (rc=$GRC: $o / $GERR)"; fi
}
bad "a stage heading without a colon" "malformed stage heading" '## Stage 2 Report

### Task 1: A

**Depends on:** none
'
bad "a stage heading at the wrong level" "malformed stage heading" '### Stage 2: Report

### Task 1: A

**Depends on:** none
'
bad "a stage heading without a name" "malformed stage heading" '## Stage 2:

### Task 1: A

**Depends on:** none
'
bad "a repeated stage number" "duplicate stage: 1" '## Stage 1: A

### Task 1: A

**Depends on:** none

## Stage 1: B

### Task 2: B

**Depends on:** none
'
bad "an unknown kind" "malformed kind line: task 1: review" '### Task 1: A

**Kind:** review

**Depends on:** none
'
bad "two kind lines" "malformed kind line: task 1" '### Task 1: Checkpoint: x

**Kind:** checkpoint

**Kind:** checkpoint

**Depends on:** none
'
bad "a Checkpoint: heading without a kind line" "checkpoint heading without a kind line: task 1" '### Task 1: Checkpoint: x

**Depends on:** none
'
bad "a kind line on an ordinary heading" "kind checkpoint without a Checkpoint: heading: task 1" '### Task 1: A

**Kind:** checkpoint

**Depends on:** none
'

echo "board and amend"
R="$TEST_ROOT/repo"; make_repo "$R"; mkdir -p "$R/docs"; : > "$R/docs/spec.md"
printf '%s' "$STAGED" > "$R/docs/plan.md"
git -C "$R" add docs; git -C "$R" commit -qm plan
WS=$(run_sdd_dir "$R" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$WS/progress.md"
run_state "$R" register docs/plan.md --session s1 --integration main >/dev/null 2>&1
run_state "$R" claim docs/plan.md 1 --session s1 >/dev/null 2>&1
out=$(run_state "$R" board docs/plan.md 2>/dev/null)
held=$(printf '%s\n' "$out" | grep '^held task=1 ')
if [ -n "$held" ] && [ "${held% kind=checkpoint}" = "$held" ]; then pass "an ordinary held task has no kind field"; else fail "ordinary held line ($held)"; fi
run_state "$R" complete docs/plan.md 1 --commits 1111111..2222222 >/dev/null 2>&1
run_state "$R" complete docs/plan.md 2 --commits 2222222..3333333 >/dev/null 2>&1
out=$(run_state "$R" claim docs/plan.md 3 --session s1 2>/dev/null)
if [ "${out%% *}" = "status=claimed" ]; then pass "the checkpoint is claimed once its prerequisite completes"; else fail "claim checkpoint ($out)"; fi
out=$(run_state "$R" board docs/plan.md 2>/dev/null)
if printf '%s\n' "$out" | grep -Eq '^held task=3 owner=s1 since=[^ ]+ kind=checkpoint$'; then pass "the board names a held checkpoint task"; else fail "board checkpoint ($(printf '%s' "$out" | tr '\n' '|'))"; fi
base=$(git -C "$R" rev-parse main:docs/plan.md)
{ printf '%s' "$STAGED"; printf '\n### Task 4: C\n\n**Depends on:** Task 3\n\n### Task 5: D\n\n**Depends on:** Task 4\n'; } > "$WS/amend-checkpoint-3.md"
out=$(run_state "$R" amend docs/plan.md --from "$WS/amend-checkpoint-3.md" --base "$base" --message "plan: checkpoint Task 3 adds Tasks 4-5" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && git -C "$R" show main:docs/plan.md | grep -q '^### Task 5: D$'; then pass "an amendment adds the stage's tasks behind the checkpoint"; else fail "amend (rc=$rc: $out)"; fi
out=$(run_state "$R" next docs/plan.md --session s2 2>/dev/null)
case "$out" in *"tasks=4"*) fail "Task 4 is offered before the checkpoint completes ($out)" ;; *) pass "the stage's tasks wait for the checkpoint" ;; esac
run_state "$R" complete docs/plan.md 3 --commits 3333333..4444444 >/dev/null 2>&1
out=$(run_state "$R" next docs/plan.md --session s2 2>/dev/null)
case "$out" in "status=next tasks=4 "*|"status=next tasks=4") pass "the checkpoint's completion releases the stage's first task" ;; *) fail "release ($out)" ;; esac

echo
if [ "$failures" -eq 0 ]; then echo "STATUS: PASSED"; exit 0; else echo "STATUS: FAILED ($failures)"; exit 1; fi
`````

Run: `bash tests/sdd/test-plan-stages.sh`
Expected: FAIL on `--meta`, the malformed cases and the board kind field; the default-output and amend cases may already pass.

- [ ] **Step 2: Extend `hp_plan_graph`**

In `skills/subagent-driven-development/scripts/sdd-common.sh`, add to the comment above `hp_plan_graph` (after the fenced-block sentence):

```bash
# "## Stage N: <name>" headings group tasks for the board and are not an
# ordering: a task's order comes from its Depends on line alone. A task whose
# heading reads "### Task N: Checkpoint: <question>" carries "**Kind:**
# checkpoint", and the controller runs it itself (checkpoint.md). With
# --meta each line also carries kind=<task|checkpoint> and stage=<n|none>;
# without it the output is exactly the graph, which claim, next, complete,
# deps and amend parse.
```

Change the function's first lines from:

```bash
hp_plan_graph() {
  local f=$1 errf out rc
```

to:

```bash
hp_plan_graph() {
  local meta=0 f errf out rc
  if [ "${1:-}" = --meta ]; then meta=1; shift; fi
  f=$1
```

Change `out=$(awk '` to `out=$(awk -v meta="$meta" '`.

After the line `fence != "" { next }`, add:

```awk
    # A heading that names a numbered stage must be "## Stage N: <name>"; a
    # stage heading resets the current task, so a line between it and the
    # next task heading belongs to no task. The stage number is "sn", not
    # "s": the END block already uses "s" as an array, and awk refuses a
    # name used both ways.
    /^#+[ \t]+Stage[ \t]+[0-9]/ && !/^## Stage [0-9]+: [^ \t]/ { printf "malformed stage heading: %s\n", $0 > "/dev/stderr"; bad = 1; exit 2 }
    /^## Stage [0-9]+: / { sn = $0; sub(/^## Stage /, "", sn); sub(/:.*$/, "", sn); if (sn in sseen) { printf "duplicate stage: %s\n", sn > "/dev/stderr"; bad = 1; exit 2 } sseen[sn] = 1; stage = sn; cur = ""; next }
```

In the `/^### Task [0-9]/` rule, after `seen[n] = 1; order[++k] = n; cur = n;` insert `tstage[n] = (stage == "" ? "none" : stage); cpt[n] = ($0 ~ /^### Task [0-9]+: Checkpoint:/);` so the rule reads:

```awk
      n = $0; sub(/^### Task /, "", n); sub(/:.*$/, "", n); if (n in seen) { printf "duplicate heading: task %s\n", n > "/dev/stderr"; bad = 1; exit 2 } seen[n] = 1; order[++k] = n; cur = n; tstage[n] = (stage == "" ? "none" : stage); cpt[n] = ($0 ~ /^### Task [0-9]+: Checkpoint:/); next }
```

Before the `cur != "" && /^\*\*Depends on:\*\*/ {` rule, add:

```awk
    cur != "" && /^\*\*Kind:\*\*/ {
      kv = $0; sub(/^\*\*Kind:\*\*[ \t]*/, "", kv); gsub(/[ \t]+$/, "", kv)
      if (kv != "checkpoint" || (cur in kind)) { printf "malformed kind line: task %s: %s\n", cur, kv > "/dev/stderr"; bad = 1; exit 2 }
      kind[cur] = kv; next }
```

In the `END` block, after `if (bad) exit 2`, add:

```awk
      for (i = 1; i <= k; i++) { t = order[i]
        if (cpt[t] && !(t in kind)) { printf "checkpoint heading without a kind line: task %s\n", t > "/dev/stderr"; exit 2 }
        if ((t in kind) && !cpt[t]) { printf "kind checkpoint without a Checkpoint: heading: task %s\n", t > "/dev/stderr"; exit 2 } }
```

Replace the final emission line:

```awk
      for (i = 1; i <= k; i++) printf "task=%s depends=%s\n", order[i], (dep[order[i]] == "" ? "none" : dep[order[i]])
```

with:

```awk
      for (i = 1; i <= k; i++) { t = order[i]; d = (dep[t] == "" ? "none" : dep[t])
        if (meta) printf "task=%s depends=%s kind=%s stage=%s\n", t, d, ((t in kind) ? "checkpoint" : "task"), tstage[t]
        else printf "task=%s depends=%s\n", t, d }
```

- [ ] **Step 3: Name a held checkpoint on the board**

In `skills/subagent-driven-development/scripts/sdd-state`, `cmd_board`: add `cpl meta pair tmp` to its `local` declaration line. Directly before the loop `for d in "$WSDIR"/claims/task-*; do`, add:

```bash
  # A held checkpoint task is run by the controller itself (checkpoint.md),
  # so its held line names the kind. An unreadable plan leaves the field out.
  cpl=" "
  if pair=$(authoritative_plan_blob 2>/dev/null); then
    tmp=${pair#* }
    meta=$(hp_plan_graph --meta "$tmp" 2>/dev/null)
    rm -f "$tmp"
    cpl=" $(printf '%s\n' "$meta" | sed -n 's/^task=\([0-9]*\) .* kind=checkpoint .*/\1/p' | tr '\n' ' ')"
  fi
```

and replace the held line inside that loop:

```bash
    ledger_task_complete "$ledger" "$n" || echo "held task=$n owner=$(board_field "$d/owner" session) since=$(board_field "$d/owner" time)"
```

with:

```bash
    case "$cpl" in *" $n "*) kindf=" kind=checkpoint" ;; *) kindf="" ;; esac
    ledger_task_complete "$ledger" "$n" || echo "held task=$n owner=$(board_field "$d/owner" session) since=$(board_field "$d/owner" time)$kindf"
```

adding `kindf` to the same `local` line.

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/test-plan-stages.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-common.sh`
Expected: pass (the default graph is unchanged).

Run: `bash tests/shell-lint/test-lint-shell.sh`
Expected: pass.

Run as a tracked job outside the sandbox (it takes about 166 minutes awake): `bash tests/sdd/test-sdd-state.sh > /Users/johnss51/.cache/hyperpowers/usability-eval/sdd-state-task9.log 2>&1`
Expected: `STATUS: PASSED` or the suite's own pass line; a failure that also fails on `usability` before this task (see the load-flake note in docs/testing.md) is reported, not fixed here.

- [ ] **Step 5: Register the suite**

In `docs/testing.md`, the `tests/sdd/` row: add "plans in stages and checkpoint tasks (`test-plan-stages.sh`)," after "the dependency graph," in the second column, and `` `bash tests/sdd/test-plan-stages.sh`, `` after `` `bash tests/sdd/test-sdd-common.sh`, `` in the third.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-state tests/sdd/test-plan-stages.sh docs/testing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(sdd): read stage headings and checkpoint tasks in the plan graph and board"
```

### Task 11: Settle every open item before the branch action

**Risk tier:** high — the procedure it writes has the controller append durable ledger records and commit BACKLOG.md entries on the branch

**Depends on:** Task 9

**Files:**
- Create: `skills/finishing-a-development-branch/settle-open-items.md`
- Modify: `skills/subagent-driven-development/final-and-finish.md:28-44`, `:99-104`
- Modify: `skills/finishing-a-development-branch/SKILL.md:10` (core principle), before `:16` (a new section), Step 4 opening, Step 5 opening
- Modify: `skills/subagent-driven-development/fix-subagent-prompt.md:7` (Step 7)
- Modify: `skills/subagent-driven-development/re-review-prompt.md` ("Final-wave usage", Step 7)
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: asking.md (Task 1); finishing's Step 4 after Tasks 2 and 8.
- Produces: the ledger line `open item: <n> <fix-now|after|defer|dismiss>: <the item in one line>[ (<their note>)]`; the hand-off line `late item: <text>`; the BACKLOG.md entry form; the commit `docs: defer open items to BACKLOG.md`.

**Mirror:** `tests/sdd/test-sdd-contract.sh:554-556` (needle style).

- [ ] **Step 1: Add the failing needles**

In `tests/sdd/test-sdd-contract.sh`, add after the `DNP=` line:

```bash
SETTLE="$REPO_ROOT/skills/finishing-a-development-branch/settle-open-items.md"
```

and before the `assert_contains "$DNP" "You write implementation notes` line:

```bash
# Settlement (spec 2026-11-19-usability-asking-showing-finishing, decisions 7 and 8).
assert_contains "$SETTLE" "the branch-action menu is not shown until each has one" "settlement blocks the menu until every item is answered"
assert_contains "$SETTLE" "A BLOCKED task is not an open item" "a BLOCKED task is not settled"
assert_contains "$SETTLE" "open item: <n> <fix-now|after|defer|dismiss>: <the item in one line>" "the ledger line form"
assert_contains "$SETTLE" "Late items are offered without fix now" "late items have no fix-now option"
assert_contains "$SETTLE" "Source: [<spec path>](<spec path>)" "a deferred entry links its spec"
assert_contains "$SETTLE" "if your human partner declines, ask the item again without defer" "a declined BACKLOG.md re-asks without defer"
assert_contains "$SETTLE" "git add -- BACKLOG.md && git commit -m \"docs: defer open items to BACKLOG.md\" -- BACKLOG.md" "backlog entries commit alone"
assert_contains "$SETTLE" "If the merge stops on conflicts or the option fails, the item is not run" "after-the-branch-action items wait for success"
assert_contains "$SDD_FINAL" "[settle-open-items.md](../finishing-a-development-branch/settle-open-items.md)" "Final Review links settlement"
assert_before "$SDD_FINAL" "**Settle the open items**" "dispatch ONE fix subagent" "settlement comes before the fix wave"
assert_contains "$SDD_FINAL" "or settlement chose fix now for any item, dispatch ONE fix subagent with the complete list" "fix-now items ride the one fix wave"
assert_contains "$SDD_FINAL" "anything the re-review leaves open is a late item" "re-review leftovers are late items"
assert_contains "$SDD_FINAL" "every \`open item:\` line, and a \`late item: <text>\` line" "Finish carries the settlement lines in the hand-off"
assert_contains "$FIN" "## Before Step 1: Settle Open Items" "finishing settles before Step 1 outside SDD"
assert_contains "$FIN" "**Late items first.**" "finishing asks late items at Step 4"
assert_before "$FIN" "**Late items first.**" "**Normal repo and named-branch worktree" "late items come before the menu"
assert_contains "$FIN" "run the after-the-branch-action items" "Step 5 runs the after items"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the new needles (settle-open-items.md does not exist; `assert_contains` reports the missing file as a failure).

- [ ] **Step 2: Write settle-open-items.md**

`skills/finishing-a-development-branch/settle-open-items.md`:

````
# Settle Open Items

Part of hyperpowers:finishing-a-development-branch. Development is not done while an item is still open: every open item gets a decision from your human partner before the branch action, and the branch-action menu is not shown until each has one.

## Where It Runs

- **In an SDD run:** inside Final Review (`subagent-driven-development/final-and-finish.md`), once the final code reviewer returns and before its fix wave, so fix-now items ride that one wave and its re-review, and the extractor, the final Codex gate and the full suite all run after them.
- **Outside SDD:** before finishing's Step 1, so the suite run and the decision records cover any fix.
- **Late items:** at finishing's Step 4, before the menu, for items that appeared after settlement: the re-review's leftovers and the final Codex gate's medium and low notes.

## What Is an Open Item

- each deferred minor (`Task <N>: minor (deferred): ...` in the SDD ledger) the final reviewer did not mark must-fix;
- the final reviewer's own Minor findings;
- a finding a review left open;
- owed work the plan or spec names: a release, a live check, a follow-up the spec says is owed.

Outside SDD the items are whatever you would otherwise list as still open in your closing message. A BLOCKED task is not an open item: it stops the plan before Final Review under the existing rules. A finding the final reviewer marked must-fix is not asked about: the fix wave takes it.

## Asking

Number the items 1, 2, 3 in the order you ask them. Ask each per hyperpowers:communication's asking.md: a context paragraph that says what the item is, where it came from and what fixing it now would touch, then a widget question with these options, your recommendation first and labelled "(Recommended)":

- **Fix now:** it joins the fix wave (SDD) or is fixed before Step 1 (outside SDD).
- **After the branch action:** done once the chosen branch option completes.
- **Defer:** appended to `BACKLOG.md` for a later cycle.
- **Dismiss:** dropped, with your human partner's reason.

Up to four items fit one widget call. Late items are offered without fix now: a fix at that point would bypass the final review, so the step cannot loop.

## Recording the Answers

In an SDD run, append each answer to the ledger as it arrives, before your next tool call, so a compaction cannot lose it:

```
open item: <n> <fix-now|after|defer|dismiss>: <the item in one line>[ (<their note>)]
```

After a compaction, `grep '^open item: ' <workspace>/progress.md` shows which items are answered; ask only the rest. Outside SDD, the answers go in the message that ends the settlement, one line each in the same form.

## Defer

Append each deferred item to `BACKLOG.md` at the repository root as a new entry, below the existing ones, which are never changed:

```
# <YYYY-MM-DD>: <the item in a few words>

<the item in a sentence or two, enough for someone who did not see this session>

Source: [<spec path>](<spec path>), <the plan path or the task the item came from>
```

When `BACKLOG.md` does not exist, ask before creating it (a widget question: create it at the repository root, or not); if your human partner declines, ask the item again without defer. Commit the entries on the branch as soon as the settlement ends, before any fix wave and before the records commit, with only that file in the commit:

```bash
git add -- BACKLOG.md && git commit -m "docs: defer open items to BACKLOG.md" -- BACKLOG.md
```

In an SDD run that commit lands on the integration branch before you record the fix wave's base.

## After the Branch Action

An after-the-branch-action item runs once the chosen option completes: after the local merge and its test run, after the pull request is opened, after the push, or at once for keep-as-is. If the merge stops on conflicts or the option fails, the item is not run and the hand-back lists it as still owed. On discard it is not run, and the hand-back says so.

## In the Hand-back

List every item with its disposition: fixed (with the commit), done after the branch action, deferred (with the BACKLOG.md heading), or dismissed (with the reason in your human partner's words).
````

- [ ] **Step 3: Wire settlement into SDD Final Review**

In `skills/subagent-driven-development/final-and-finish.md`, after the paragraph that ends `so it can triage which must be fixed before merge.`, insert:

```
**Settle the open items** once the final reviewer returns, before its fix
wave: follow
[settle-open-items.md](../finishing-a-development-branch/settle-open-items.md).
Its items are the deferred minors the reviewer did not mark must-fix, its
own Minor findings, and owed work the plan or spec names. Each answer is an
`open item:` ledger line written as it arrives.
```

Replace:

```
If the final whole-branch review returns findings, dispatch ONE fix subagent
with the complete findings list — not one fixer per finding. Compose the
```

with:

```
If the final whole-branch review returns findings, or settlement chose fix now for any item, dispatch ONE fix subagent with the complete list (the findings and the fix-now items) — not one fixer per finding. Compose the
```

Replace:

```
There is no second fix wave: anything the re-review leaves open — and any
finding that conflicts with the plan's text — goes to your human partner
with the evidence, as BLOCKED, when finishing-a-development-branch presents
the options.
```

with:

```
There is no second fix wave: anything the re-review leaves open is a late item, which finishing asks at Step 4 without fix now, and any finding that conflicts with the plan's text goes to your human partner with the evidence, as BLOCKED, when finishing-a-development-branch presents the options.
```

In Finish step 1, replace:

```
copy the
   ledger's `Decisions listing:` and `Decision extractor:` lines (or its
   skip reason) into the hand-off message you are about to send:
```

with:

```
copy the
   ledger's `Decisions listing:` and `Decision extractor:` lines (or its
   skip reason), every `open item:` line, and a `late item: <text>` line
   for each re-review leftover and each final Codex gate medium or low
   note, into the hand-off message you are about to send:
```

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS` (final-and-finish.md stays under 17,000; its new link resolves).

- [ ] **Step 4: Wire settlement into finishing**

In `skills/finishing-a-development-branch/SKILL.md`:

Replace the core principle line `**Core principle:** Record decisions and verify tests → Detect environment → Present options → Execute choice → Clean up.` with `**Core principle:** Settle open items → Record decisions and verify tests → Detect environment → Present options → Execute choice → Clean up.`

Insert before `## Step 1: Record Decisions and Verify Tests`:

```
## Before Step 1: Settle Open Items

Every open item gets a decision before the branch action: follow
[settle-open-items.md](settle-open-items.md). When this skill was not
invoked from SDD, settle now; fix-now items are fixed in this session before
Step 1 runs the suite, and deferred entries are committed. Invoked from SDD,
settlement already ran in Final Review: carry the hand-off message's
`open item:` lines into your hand-back, and its `late item:` lines to Step 4.
```

At the start of Step 4, before `**When Step 1 staged records,**`, insert:

```
**Late items first.** Before the message that presents the options, ask each
late item (the hand-off's `late item:` lines, and any open item that appeared
since settlement) per settle-open-items.md, without fix now, and commit any
deferred entries. The menu is not shown until each has an answer.
```

At the start of Step 5, directly under `## Step 5: Execute Choice`, insert:

```
Once the chosen option completes, run the after-the-branch-action items
(settle-open-items.md, "After the Branch Action"); an option that fails or
stops on conflicts runs none of them, and the hand-back lists them as owed.
```

- [ ] **Step 5: Run the tests**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass (the step table's finished row is unchanged).

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

- [ ] **Step 6: Commit**

```bash
git add skills/finishing-a-development-branch/settle-open-items.md skills/finishing-a-development-branch/SKILL.md skills/subagent-driven-development/final-and-finish.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(finishing): settle every open item before the branch action"
```

- [ ] **Step 7: Fix round 1 (Codex gate round 1)**

Correction (2026-11-21): the per-task Codex gate's round 1 found five gaps in the settlement text above, and the human partner chose to fix all five (2026-11-21). (1) The fix wave received "the findings" wholesale, so a Minor answered after, defer or dismiss could still be fixed, while the fixer prompt and the final-wave re-review knew only the review's findings. (2) Only answers reached the ledger, so the final reviewer's Minor findings, which exist only in its report, could be lost to a compaction partway through settlement. (3) Minor findings from the final reviewer's re-run after a Codex-triggered fix were neither settled nor carried as late items. (4) The BACKLOG.md commit would include uncommitted changes already in the file. (5) Outside SDD, settlement ran before Step 1 finds the plan and the spec whose owed work it must list. Two gaps the task reviewer deferred belong to (1) and are fixed with it: the re-review template's final-wave note and the extractor's start condition. These carry out decisions 7 and 8; neither decision changes. This step also modifies `skills/subagent-driven-development/fix-subagent-prompt.md` (line 7) and `skills/subagent-driven-development/re-review-prompt.md` ("Final-wave usage").

In `tests/sdd/test-sdd-contract.sh`, after the line `assert_contains "$FIN" "run the after-the-branch-action items" "Step 5 runs the after items"`, add:

```bash
# Settlement fixes (Task 11, Codex gate round 1).
assert_contains "$SDD_FINAL" "an item answered after, defer or dismiss stays out of it" "the fix wave leaves out items not answered fix now"
assert_not_contains "$SDD_FINAL" "(the findings and the fix-now items)" "the fix wave no longer takes the findings wholesale"
assert_contains "$FIXP" "and the open items your human partner chose to fix now, in one wave" "the fixer takes fix-now items"
assert_contains "$REREVW" "carries the final review's findings list and the items settlement answered fix now" "the final-wave re-review verdicts fix-now items"
assert_contains "$SDD_FINAL" "clean (or there was no fix wave)" "the extractor waits for a settlement-only fix wave"
assert_not_contains "$SDD_FINAL" "(or the final review returned no findings)" "the extractor no longer starts before a settlement-only fix wave"
assert_contains "$SETTLE" "open item listed: <n>: <the item in one line>" "the item list is ledgered before the first question"
assert_contains "$SETTLE" "ask only the listed items without an answer line" "a resume asks only the unanswered listed items"
assert_contains "$SETTLE" "the Minor findings of a final-reviewer re-run after a Codex-triggered fix" "re-run Minors are late items"
assert_contains "$SDD_FINAL" "That re-run does not settle again: its Minor findings are late items." "the post-Codex re-run does not reopen settlement"
assert_contains "$SDD_FINAL" "each Minor finding of a final-reviewer re-run" "Finish hands re-run Minors over as late items"
assert_contains "$SETTLE" "git status --porcelain -- BACKLOG.md" "uncommitted BACKLOG.md changes are asked about before the commit"
assert_contains "$FIN" "find the plan and the spec first (Step 1, item 1)" "non-SDD settlement finds the plan and spec first"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the 13 new checks only; every other check passes.

In `skills/subagent-driven-development/final-and-finish.md`:

Replace `(the findings and the fix-now items)` with `(the review's Critical and Important findings, which include any deferred minor it marked must-fix, and the items settlement answered fix now; an item answered after, defer or dismiss stays out of it)`.

Replace

```
clean (or the final review returned no findings), take a scratch directory
```

with

```
clean (or there was no fix wave), take a scratch directory
```

Replace

```
final-review fix, re-run the final code-reviewer before re-running the final
Codex gate.
```

with

```
final-review fix, re-run the final code-reviewer before re-running the final
Codex gate. That re-run does not settle again: its Minor findings are late items.
```

Replace

```
   for each re-review leftover and each final Codex gate medium or low
   note, into the hand-off message you are about to send: the next
```

with

```
   for each re-review leftover, each Minor finding of a final-reviewer
   re-run, and each final Codex gate medium or low note, into the hand-off
   message you are about to send: the next
```

In `skills/subagent-driven-development/fix-subagent-prompt.md`, replace `You fix the final review's blocking findings in one wave;` with `You fix the final review's blocking findings, and the open items your human partner chose to fix now, in one wave;`.

In `skills/subagent-driven-development/re-review-prompt.md`, "Final-wave usage", replace

```
There `[BRIEF_FILE]` carries the plan file, `[FINDINGS]` carries the final
review's findings list, and the description reads "Re-review final fix wave".
```

with

```
There `[BRIEF_FILE]` carries the plan file, `[FINDINGS]` carries the final
review's findings list and the items settlement answered fix now, and the
description reads "Re-review final fix wave".
```

In `skills/finishing-a-development-branch/settle-open-items.md`:

Replace `the re-review's leftovers and the final Codex gate's medium and low notes.` with `the re-review's leftovers, the Minor findings of a final-reviewer re-run after a Codex-triggered fix, and the final Codex gate's medium and low notes.`

Directly before the paragraph that begins `In an SDD run, append each answer to the ledger as it arrives`, insert:

````
In an SDD run, before the first question, write the numbered list to the ledger, one line per item, so the items that exist only in the final reviewer's report survive a compaction:

```
open item listed: <n>: <the item in one line>
```

````

Replace ``After a compaction, `grep '^open item: ' <workspace>/progress.md` shows which items are answered; ask only the rest.`` with ``After a compaction, `grep '^open item' <workspace>/progress.md` shows the list and the answers; ask only the listed items without an answer line.``

Directly before the paragraph that begins ``When `BACKLOG.md` does not exist, ask before creating it``, insert:

```
Before you append, run `git status --porcelain -- BACKLOG.md`. Any output means the file already holds uncommitted changes, which the commit below would include: ask your human partner whether they go in that commit before you make it.

```

In `skills/finishing-a-development-branch/SKILL.md`, "Before Step 1: Settle Open Items", replace

```
invoked from SDD, settle now; fix-now items are fixed in this session before
```

with

```
invoked from SDD, find the plan and the spec first (Step 1, item 1), so the
owed work they name is among the items, then settle; fix-now items are fixed
in this session before
```

Nothing else in these files changes.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

Run: `bash tests/codex-review-gate/test-gate-contract.sh`
Expected: pass (its check on "After any Codex-triggered final-review fix, re-run the final code-reviewer before re-running the final Codex gate." still holds).

Commit:

```bash
git add skills/finishing-a-development-branch/settle-open-items.md skills/finishing-a-development-branch/SKILL.md skills/subagent-driven-development/final-and-finish.md skills/subagent-driven-development/fix-subagent-prompt.md skills/subagent-driven-development/re-review-prompt.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(finishing): fix only what settlement chose, keep the item list across compaction, find the plan first"
```

- [ ] **Step 8: Fix round 2 (Codex gate round 2)**

Correction (2026-11-21), decision 7 (Every open item gets a disposition before the branch action): "after the branch action" is offered only for an item that changes no code on the branch (a release, a live check, a follow-up outside the repository). A code change made once the merge, push or pull request is done would land without the final review, for the same reason decision 7 already gives late items no fix now; a code item is offered fix now, defer or dismiss (a late code item, defer or dismiss). Evidence: the per-task Codex gate's round 2 on Task 11 (contracts lens, "After-action code work bypasses the reviewed branch result"). Decided by the human partner, 2026-11-21.

The same round found three more gaps, which the human partner also chose to fix (2026-11-21): (A) Step 7 narrowed the fix wave's list but left its trigger at "returns findings", so a review with only Minor findings, none answered fix now, dispatched a fixer with an empty list and the scoped re-review's `review-package` exited 3 on the empty range; (B) the re-review's leftovers are late items, but the extractor and Finish waited for a "clean" review, so the hand-off that carries them could be held back; (D) a declined question about uncommitted `BACKLOG.md` changes had no next step.

In `tests/sdd/test-sdd-contract.sh`, replace the line

```bash
assert_contains "$SDD_FINAL" "clean (or there was no fix wave)" "the extractor waits for a settlement-only fix wave"
```

with

```bash
assert_contains "$SDD_FINAL" "once the fix wave and its re-review are done (or there was no fix wave)" "the extractor waits for the fix wave, not a clean re-review"
```

and after the line `assert_contains "$FIN" "find the plan and the spec first (Step 1, item 1)" "non-SDD settlement finds the plan and spec first"`, add:

```bash
# Settlement fixes (Task 11, Codex gate round 2).
assert_contains "$SDD_FINAL" "If the final whole-branch review returns Critical or Important findings, or settlement chose fix now for any item" "the fix wave starts only with something to fix"
assert_contains "$SDD_FINAL" "has no fix wave and no re-review" "a Minor-only review answered without fix now has no fix wave"
assert_not_contains "$SDD_FINAL" "When the final whole-branch review is clean and its fixes are merged" "Finish does not wait for a clean re-review"
assert_contains "$SDD_FINAL" "a finding the re-review left open goes on as a late item and does not hold Finish back" "re-review leftovers reach finishing"
assert_contains "$SETTLE" "Offered only for an item that changes no code on the branch" "after the branch action is for items that change no code"
assert_contains "$SETTLE" "which never changes code on the branch" "an after item changes no code"
assert_contains "$SETTLE" "If they say no, leave \`BACKLOG.md\` as it is and ask each deferred item again without defer." "a declined dirty BACKLOG.md re-asks without defer"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on 8 checks only: the replaced extractor check and the 7 new ones.

In `skills/subagent-driven-development/final-and-finish.md`:

Replace `If the final whole-branch review returns findings, or settlement chose fix now for any item,` with `If the final whole-branch review returns Critical or Important findings, or settlement chose fix now for any item,`.

Replace `— not one fixer per finding. Compose the` with `— not one fixer per finding. A review with only Minor findings, none answered fix now, has no fix wave and no re-review. Compose the`.

Replace

```
line (and otherwise nothing), once the fix wave and its re-review are
clean (or there was no fix wave), take a scratch directory
```

with

```
line (and otherwise nothing), once the fix wave and its re-review are
done (or there was no fix wave), take a scratch directory
```

Replace

```
When the final whole-branch review is clean and its fixes are merged:
```

with

```
When the final whole-branch review is done (its one fix wave and that wave's
re-review included) and its fixes are merged; a finding the re-review left
open goes on as a late item and does not hold Finish back:
```

In `skills/finishing-a-development-branch/settle-open-items.md`:

Replace `- **After the branch action:** done once the chosen branch option completes.` with `- **After the branch action:** done once the chosen branch option completes. Offered only for an item that changes no code on the branch (a release, a live check, a follow-up outside the repository): a code change made after the merge, push or pull request would land without the final review.`

Replace `An after-the-branch-action item runs once the chosen option completes:` with `An after-the-branch-action item, which never changes code on the branch, runs once the chosen option completes:`.

Replace `ask your human partner whether they go in that commit before you make it.` with ``ask your human partner whether they go in that commit before you make it. If they say no, leave `BACKLOG.md` as it is and ask each deferred item again without defer.``

Nothing else in these files changes.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

Run: `bash tests/codex-review-gate/test-gate-contract.sh`
Expected: pass.

Commit:

```bash
git add skills/finishing-a-development-branch/settle-open-items.md skills/subagent-driven-development/final-and-finish.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(finishing): no empty fix wave, leftovers reach Step 4, after only for items that change no code"
```

### Task 12: One spec in parts, one plan in stages

**Risk tier:** standard — brainstorming's decomposition rule is tuned text that the boundary regression measures

**Depends on:** Task 9

**Files:**
- Modify: `skills/brainstorming/SKILL.md:216`, `:316`
- Modify: `skills/writing-plans/SKILL.md:24-26`
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Produces: the plan format Task 13's `checkpoint.md` reads: `## Stage N: <name>` headings; a checkpoint task `### Task N: Checkpoint: <question>` with `**Kind:** checkpoint`, `**Risk tier:**`, `**Depends on:**`, `**Asks:**` (one line per question) and `**Spec section:**`.

- [ ] **Step 1: Add the failing needles**

In `tests/sdd/test-sdd-contract.sh`, add after the `DNP=` line:

```bash
BRAIN="$REPO_ROOT/skills/brainstorming/SKILL.md"
```

and before the `assert_contains "$DNP"` line:

```bash
# Stages and checkpoints (decisions 9 and 10).
assert_contains "$BRAIN" "The parts stay in one spec, one section each, and become the stages of one plan that runs start to finish." "brainstorming keeps a large design in one spec"
assert_not_contains "$BRAIN" "Each sub-project gets its own spec → plan → implementation cycle." "brainstorming no longer splits into separate cycles"
assert_contains "$BRAIN" "A large design is split into parts of this spec, one plan stage each" "the spec self-review scope check matches"
assert_contains "$WPLANS" "write one plan in stages: a \`## Stage N: <name>\` heading per part" "writing-plans writes one staged plan"
assert_not_contains "$WPLANS" "suggest breaking this into separate plans" "writing-plans no longer suggests separate plans"
assert_contains "$WPLANS" "Write one only where the spec calls for one, or where your human partner asks for one while you write the plan; never add one on your own." "checkpoints only where the spec or the human partner calls for them"
assert_contains "$WPLANS" "**Kind:** checkpoint" "writing-plans shows the checkpoint kind line"
assert_contains "$WPLANS" "**Asks:**" "writing-plans shows the checkpoint's questions line"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the new needles.

- [ ] **Step 2: Change brainstorming's decomposition rule**

In `skills/brainstorming/SKILL.md`, replace line 216:

```
- If the project is too large for a single spec, help the user decompose into sub-projects: what are the independent pieces, how do they relate, what order should they be built? Then brainstorm the first sub-project through the normal design flow. Each sub-project gets its own spec → plan → implementation cycle.
```

with:

```
- If the project is too large to design in one pass, help the user decompose it into parts: what are the independent pieces, how do they relate, what order should they be built? The parts stay in one spec, one section each, and become the stages of one plan that runs start to finish. Design the parts in build order through the normal design flow. Where a later part cannot be designed until an earlier one is built, say so in its section: the plan gets a brainstorm checkpoint there. Separate specs and plans are for when your human partner asks for them or wants parts run in parallel sessions.
```

Replace line 316:

```
3. **Scope check:** Is this focused enough for a single implementation plan, or does it need decomposition?
```

with:

```
3. **Scope check:** Is this focused enough for a single implementation plan? A large design is split into parts of this spec, one plan stage each, not into separate specs, unless your human partner asked for separate plans.
```

- [ ] **Step 3: Rewrite writing-plans' Scope Check**

In `skills/writing-plans/SKILL.md`, replace line 26:

```
If the spec covers multiple independent subsystems, it should have been broken into sub-project specs during brainstorming. If it wasn't, suggest breaking this into separate plans — one per subsystem. Each plan should produce working, testable software on its own.
```

with:

`````
If the spec covers several parts or subsystems, write one plan in stages: a `## Stage N: <name>` heading per part, in build order, with tasks numbered across the whole plan (Stage 2's first task follows Stage 1's last) and the usual `**Depends on:**` lines, which may cross stages. Each stage ends with working, testable software and its own verification task. SDD runs the stages start to finish without a stop between them. Write separate plans only when your human partner asks for them or wants stages run in parallel sessions.

### Checkpoint Tasks

A checkpoint is a brainstorm in the middle of a plan, for a stage whose design waits on what an earlier stage teaches. Write one only where the spec calls for one, or where your human partner asks for one while you write the plan; never add one on your own. The checkpoint is the stage's only task when you write the plan: SDD's checkpoint step adds the stage's other tasks, each depending on it.

````markdown
## Stage N: <name>

### Task N: Checkpoint: <the question the stage's design turns on>

**Kind:** checkpoint

**Risk tier:** low — no code: the controller runs the brainstorm with your human partner

**Depends on:** Task <the earlier task whose result the design needs>

**Asks:** <one question for your human partner>

**Asks:** <the next question, one line each>

**Spec section:** <the spec heading the stage's design is appended under>
````
`````

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add skills/brainstorming/SKILL.md skills/writing-plans/SKILL.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(planning): one spec in parts and one plan in stages, with checkpoint tasks"
```

### Task 13: SDD runs a checkpoint and continues

**Risk tier:** high — the step file it writes drives plan amendment, merge-back, task-branch deletion and completion records without an implementer

**Depends on:** Task 10, Task 12

**Files:**
- Create: `skills/subagent-driven-development/checkpoint.md`
- Modify: `skills/subagent-driven-development/SKILL.md:66-74` (a step-table row)
- Modify: `skills/subagent-driven-development/task-loop.md:73-84` (a bullet after the claim bullet)
- Modify: `skills/executing-plans/SKILL.md` (Step 2)
- Modify: `tests/sdd/test-sdd-layout.sh:10`
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: the board's `held task=<n> ... kind=checkpoint` line and `hp_plan_graph --meta` (Task 10); the checkpoint task format (Task 12); `sdd-state claim`, `handback`, `amend --from --base --message`, `merge-back`, `complete` (existing).
- Produces: the ledger lines `Task <N>: checkpoint approved: <their words>` and `Task <N>: approved <full id>`; the commit subjects `docs: checkpoint Task <N> design for <stage name>` and `plan: checkpoint Task <N> adds Tasks <first>-<last>`.

**Mirror:** `skills/subagent-driven-development/final-and-finish.md:1-4` (a step file's opening line), `review-and-complete.md:120-166` (the completion order this step reuses).

- [ ] **Step 1: Add the failing checks**

In `tests/sdd/test-sdd-layout.sh` line 10, change STEPS to:

```bash
STEPS="setup.md task-loop.md review-and-complete.md fix-loop.md final-and-finish.md checkpoint.md"
```

In `tests/sdd/test-sdd-contract.sh`, add after the `BRAIN=` line:

```bash
SDD_CHECKPOINT="$REPO_ROOT/skills/subagent-driven-development/checkpoint.md"
EXECP="$REPO_ROOT/skills/executing-plans/SKILL.md"
```

and before the `assert_contains "$DNP"` line:

```bash
assert_contains "$SDD_CHECKPOINT" "There is no implementer and no task reviewer: your human partner approves the design in step 3." "a checkpoint has no implementer"
assert_contains "$SDD_CHECKPOINT" "scripts/sdd-state handback PLAN_FILE --reason \"checkpoint Task <N>: <the question>\"" "a text question at a checkpoint is a recorded hand-back"
assert_contains "$SDD_CHECKPOINT" "Task <N>: checkpoint approved: <your human partner's words, one line>" "the approval is a ledger line"
assert_contains "$SDD_CHECKPOINT" "--base \"\$(git rev-parse <plan ref>:<plan path>)\"" "the amend names the full plan blob"
assert_contains "$SDD_CHECKPOINT" "Run \`next\` and claim the first in the same turn" "the plan continues without another prompt"
assert_before "$SDD_CHECKPOINT" "Refresh the decisions listing" "Add the stage's tasks" "the listing is refreshed before the tasks are added"
assert_before "$SDD_CHECKPOINT" "Add the stage's tasks" "Complete the task" "the tasks are added before completion releases them"
assert_contains "$SDD" "| this session holds a task whose board \`held\` line ends \`kind=checkpoint\`; this row wins over the task rows below | [checkpoint.md](checkpoint.md) |" "the step table sends a held checkpoint to checkpoint.md"
assert_contains "$SDD_TASK_LOOP" "**A checkpoint task is not dispatched.**" "the task loop does not dispatch a checkpoint"
assert_contains "$EXECP" "**Checkpoint tasks.**" "executing-plans runs checkpoints inline"
assert_contains "$EXECP" "Write the stage's tasks into the plan file itself" "inline runs edit the plan in place"
```

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: FAIL (`checkpoint.md exists`, `SKILL.md links checkpoint.md`, `step table names checkpoint.md`).

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the new needles.

- [ ] **Step 2: Write checkpoint.md**

`skills/subagent-driven-development/checkpoint.md`:

```
## The Checkpoint Step

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

A task headed `### Task N: Checkpoint: <question>` with a `**Kind:** checkpoint` line is a brainstorm in the middle of the plan; the board's `held` line for it ends `kind=checkpoint`. You run it yourself, with your human partner, as one transaction on the normal task lifecycle. There is no implementer and no task reviewer: your human partner approves the design in step 3. Its `**Asks:**` lines are the questions, and its `**Spec section:**` line names where the design goes in the spec.

1. **Claim** the task with `scripts/sdd-state claim PLAN_FILE N --session <sid>` as for any task, check its branch out in your worktree, and record BASE as [task-loop.md](task-loop.md) step 1 says.
2. **Ask** the questions per hyperpowers:communication's asking.md, in as few widget calls as they fit. Read what the earlier stages built first, so the context paragraph says what was learned. A question asked through the widget keeps your turn open. A question that ends your turn (an open question in plain text) is a permitted hand-back: run `scripts/sdd-state handback PLAN_FILE --reason "checkpoint Task <N>: <the question>"` in the message that asks it.
3. **Present a short design** for the stage (what it builds, the files it touches, how it is tested) and ask for approval through the widget; revise until approved. Append `Task <N>: checkpoint approved: <your human partner's words, one line>` to the ledger.
4. **Write it into the spec**, on the task branch: the design as a new section under the `**Spec section:**` heading, and each decision it made as a new item after the last item of the spec's `## Decisions` list, never inserted, in the list's form. Commit only the spec: `git commit -m "docs: checkpoint Task <N> design for <stage name>" -- <spec path>`.
5. **Refresh the decisions listing:** re-run the dry run ([setup.md](setup.md), `decisions-compile <spec> --dry-run`) and replace the ledger's `Decisions listing:` line with its output, as Final Review does after a Codex-gate fix.
6. **Add the stage's tasks:** copy the plan from its ref into the workspace, `git show <plan ref>:<plan path> > <workspace>/amend-checkpoint-<N>.md`, and write the stage's tasks into the copy under the stage heading, numbered after the plan's last task, each in writing-plans' task format and each with `**Depends on:** Task <N>` plus any other task it needs. Publish them: `scripts/sdd-state amend PLAN_FILE --from <workspace>/amend-checkpoint-<N>.md --base "$(git rev-parse <plan ref>:<plan path>)" --message "plan: checkpoint Task <N> adds Tasks <first>-<last>"`. `status=amended` continues; `status=invalid` means the graph does not parse, so fix the copy and run it again; `status=conflicts` lists new tasks that share a path with no order between them, so add the missing `Depends on:` edge to the copy and run it again; any other status stops you: report it to your human partner with its line.
7. **Complete the task** through [review-and-complete.md](review-and-complete.md) §5, in its order: append `Task <N>: approved <full id>` for the spec commit (`git rev-parse HEAD` on the task branch), run `merge-back`, detach and delete the task branch, and run `scripts/sdd-state complete` until it prints `status=complete`.

The completion line releases the stage's tasks. Run `next` and claim the first in the same turn: the plan continues without another prompt.

After a compaction mid-checkpoint, the ledger and git give the step: no `checkpoint approved` line means steps 2 and 3; with it, look for the spec commit on the task branch (step 4), the refreshed `Decisions listing:` line (step 5), and the new tasks on the plan ref (step 6), and resume at the first one missing; an `approved` line means step 7.
```

- [ ] **Step 3: Route to it from SDD**

In `skills/subagent-driven-development/SKILL.md`'s step table, insert after the row `| no ledger in the workspace, or no \`setup complete\` line of this session in it | [setup.md](setup.md) |`:

```
| this session holds a task whose board `held` line ends `kind=checkpoint`; this row wins over the task rows below | [checkpoint.md](checkpoint.md) |
```

In `skills/subagent-driven-development/task-loop.md`, directly after the bullet that begins `- Ask what to take: \`scripts/sdd-state next PLAN_FILE --session <sid>\`.` (the claim bullet, ending at its last line), add:

```
- **A checkpoint task is not dispatched.** When the task you claimed is
  headed `### Task N: Checkpoint:` and carries `**Kind:** checkpoint` (its
  board `held` line ends `kind=checkpoint`), read
  [checkpoint.md](checkpoint.md) and run it yourself: no brief and no
  implementer.
```

- [ ] **Step 4: Add the inline paragraph to executing-plans**

In `skills/executing-plans/SKILL.md`, after Step 2's numbered list, add:

```
**Checkpoint tasks.** A task headed `### Task N: Checkpoint:` with a `**Kind:** checkpoint` line is a brainstorm, not code. Ask its `**Asks:**` questions per hyperpowers:communication's asking.md, present a short design for the stage and wait for approval, then append the design to the spec under its `**Spec section:**` heading and its decisions after the last item of the spec's `## Decisions` list, and commit. Write the stage's tasks into the plan file itself, under the stage heading, numbered after the plan's last task and each depending on the checkpoint, and commit the plan. Then continue with the next task without stopping.
```

- [ ] **Step 5: Run the tests**

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS` (checkpoint.md under 17,000; SKILL.md under 19,000; every link resolves).

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/checkpoint.md skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/task-loop.md skills/executing-plans/SKILL.md tests/sdd/test-sdd-layout.sh tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(sdd): run a brainstorm checkpoint, amend the plan, and continue"
```

- [ ] **Step 7: Fix round 1 (task review)**

Correction (2026-11-22): the task reviewer found that step 6 of `checkpoint.md` as written above reads `amend`'s `--base` when it publishes (`--base "$(git rev-parse <plan ref>:<plan path>)"`), not when it copies. The base then always equals the current plan blob, so `amend`'s stale check (`sdd-state`, `status=stale`) never fires, and an amendment another session publishes while this one edits its copy is overwritten without an error. The base must be the blob the copy was taken from, and it has to outlive a compaction between the copy and the publish, because a base read afresh after one brings the same loss back. The human partner chose to fix it (2026-11-22). No spec decision changes.

In `tests/sdd/test-sdd-contract.sh`, replace the line

```bash
assert_contains "$SDD_CHECKPOINT" "--base \"\$(git rev-parse <plan ref>:<plan path>)\"" "the amend names the full plan blob"
```

with

```bash
assert_contains "$SDD_CHECKPOINT" "git show <blob> > <workspace>/amend-checkpoint-<N>.md" "the copy is taken from the blob amend checks against"
assert_contains "$SDD_CHECKPOINT" "Task <N>: checkpoint amend base <blob>" "the copy's base is ledgered before the copy is edited"
assert_contains "$SDD_CHECKPOINT" "--base <blob>" "amend's base is the copied blob"
assert_not_contains "$SDD_CHECKPOINT" "--base \"\$(git rev-parse" "the base is not read at publish time"
assert_contains "$SDD_CHECKPOINT" "\`status=stale\` means another session amended the plan after your copy" "a stale base takes a fresh copy"
assert_contains "$SDD_CHECKPOINT" "publish that copy with that base, never with a newly read one" "a compaction mid-step 6 keeps the copy's base"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on 6 checks only: the 6 above.

In `skills/subagent-driven-development/checkpoint.md`, replace step 6 (the whole item that begins `6. **Add the stage's tasks:**`) with:

```
6. **Add the stage's tasks:** run `git rev-parse <plan ref>:<plan path>` and append the blob it prints to the ledger, `Task <N>: checkpoint amend base <blob>`, before you edit anything: that blob is the base `amend` checks the plan against, and the line keeps it across a compaction. Copy that blob into the workspace, `git show <blob> > <workspace>/amend-checkpoint-<N>.md`, and write the stage's tasks into the copy under the stage heading, numbered after the plan's last task, each in writing-plans' task format and each with `**Depends on:** Task <N>` plus any other task it needs. Publish them: `scripts/sdd-state amend PLAN_FILE --from <workspace>/amend-checkpoint-<N>.md --base <blob> --message "plan: checkpoint Task <N> adds Tasks <first>-<last>"`, with the blob from the ledger line. `status=amended` continues; `status=invalid` means the graph does not parse, so fix the copy and run it again; `status=conflicts` lists new tasks that share a path with no order between them, so add the missing `Depends on:` edge to the copy and run it again; `status=stale` means another session amended the plan after your copy, so start this step again: read the new blob, append a new `checkpoint amend base` line, copy that blob, write the stage's tasks into the new copy numbered after its last task, and publish with the new blob; any other status stops you: report it to your human partner with its line.
```

In the same file, in the paragraph that begins `After a compaction mid-checkpoint,`, replace `and the new tasks on the plan ref (step 6), and resume at the first one missing;` with ``and the new tasks on the plan ref (step 6), and resume at the first one missing; mid-step 6, the newest `checkpoint amend base` line names the base of the copy already in the workspace: publish that copy with that base, never with a newly read one;``.

Nothing else in these files changes.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

Commit:

```bash
git add skills/subagent-driven-development/checkpoint.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(sdd): a checkpoint amends against the blob it copied, and retries a stale base"
```

- [ ] **Step 8: Fix round 2 (Codex gate round 1)**

Correction (2026-11-22): the per-task Codex gate's round 1 found two gaps in `checkpoint.md`, both in the plan's text above, and the human partner chose to fix both (2026-11-22). (A) Step 5 said to replace the ledger's `Decisions listing:` line. The ledger is only appended to (`task-loop.md`, "append ledger lines with a quoted heredoc"; `sdd-common.sh`, `hp_ledger_append`), because a read-modify-write drops a line another session appended in between, and other sessions can be running tasks while a checkpoint runs. A refresh now appends a new block and the newest block is in force; `final-and-finish.md`, whose own refresh after a Codex-gate fix had the same wording, reads the newest block and appends too. (B) The step ran its plan and spec git commands in the code checkout and committed the spec on the code task branch, which fails when the plan lives in another repository than the code (`setup.md`'s `--code-repo` layout). The human partner approved this design (2026-11-22): the plan and spec commands run as `git -C <plan repo>`, every `sdd-state` call passes `--code-repo` in that layout, the spec commit lands on the plan ref in the plan repository, and the commitless code task branch completes through merge-back's `already=1` path with the range `<BASE7>..<BASE7>`. A probe on two scratch repositories ran that flow with the scripts as they are (claim, spec commit on the plan ref, `amend --code-repo`, `merge-back` `already=1`, `complete`, `next` releasing the stage's task), so no script changes. No spec decision changes.

In `tests/sdd/test-sdd-contract.sh`, replace the line

```bash
assert_contains "$SDD_FINAL" "ledger's \`Decisions listing:\` and \`Decision extractor:\` lines (or its" "hand-off captured before the workspace is deleted"
```

with

```bash
assert_contains "$SDD_FINAL" "ledger's newest \`Decisions listing:\` block, its \`Decision extractor:\` line (or its" "hand-off captured before the workspace is deleted"
```

replace the line

```bash
assert_contains "$SDD_CHECKPOINT" "git show <blob> > <workspace>/amend-checkpoint-<N>.md" "the copy is taken from the blob amend checks against"
```

with

```bash
assert_contains "$SDD_CHECKPOINT" "git -C <plan repo> show <blob> > <workspace>/amend-checkpoint-<N>.md" "the copy is taken from the blob amend checks against, in the plan repository"
```

and after the line `assert_contains "$SDD_CHECKPOINT" "publish that copy with that base, never with a newly read one" "a compaction mid-step 6 keeps the copy's base"`, add:

```bash
# Split layout and the append-only ledger (Task 13, Codex gate round 1).
assert_contains "$SDD_CHECKPOINT" "\`<plan repo>\` is the repository that holds the plan file" "a checkpoint names the plan repository"
assert_contains "$SDD_CHECKPOINT" "pass \`--code-repo <code toplevel>\` to every \`sdd-state\` call" "a split-layout checkpoint passes --code-repo"
assert_contains "$SDD_CHECKPOINT" "git -C <plan repo> commit -m \"docs: checkpoint Task <N> design for <stage name>\" -- <spec path>" "the spec is committed in the plan repository"
assert_contains "$SDD_CHECKPOINT" "in the split layout it lands on the plan ref in \`<plan repo>\`" "a split-layout spec commit lands on the plan ref"
assert_contains "$SDD_CHECKPOINT" "merge-back reports \`already=1\`, and the completion range is \`<BASE7>..<BASE7>\`" "a commitless code task branch completes"
assert_contains "$SDD_CHECKPOINT" "append its output to the ledger as a new \`Decisions listing:\` block" "the listing refresh appends"
assert_not_contains "$SDD_CHECKPOINT" "replace the ledger's \`Decisions listing:\` line" "a checkpoint does not rewrite the ledger"
assert_contains "$SDD_FINAL" "the newest \`Decisions listing:\` block from the ledger" "the extractor gets the newest listing"
assert_contains "$SDD_FINAL" "append its listing as a new \`Decisions listing:\` block" "the final refresh appends"
assert_not_contains "$SDD_FINAL" "replace the ledger's \`Decisions listing:\`" "the final review does not rewrite the ledger"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on 12 checks only: the 2 replaced checks and the 10 new ones.

In `tests/sdd/test-plan-stages.sh`, directly before the blank `echo` line that precedes the final `STATUS` line, add:

```bash
echo "split layout: the plan in one repository, the code in another"
SP="$TEST_ROOT/sp"; SC="$TEST_ROOT/sc"; make_repo "$SP"; make_repo "$SC"
# Two repositories made in the same second would share a root commit id, and the root is what identifies the code repository.
git -C "$SC" commit -q --amend --allow-empty -m "code root"
mkdir -p "$SP/docs"; printf '# Spec\n' > "$SP/docs/spec.md"; printf '%s' "$STAGED" > "$SP/docs/plan.md"
git -C "$SP" add docs; git -C "$SP" commit -qm plan; git -C "$SP" switch -q -c plans
git -C "$SC" switch -q -c feat
PF="$SP/docs/plan.md"
WSS=$(run_sdd_dir "$SP" docs/plan.md 2>/dev/null); printf '# SDD ledger — plan: docs/plan.md\n' > "$WSS/progress.md"
run_state "$SC" register "$PF" --session s1 --integration feat >/dev/null 2>&1
run_state "$SC" complete "$PF" 1 --commits 1111111..2222222 --code-repo "$SC" >/dev/null 2>&1
run_state "$SC" complete "$PF" 2 --commits 2222222..3333333 --code-repo "$SC" >/dev/null 2>&1
out=$(run_state "$SC" claim "$PF" 3 --session s1 --code-repo "$SC" 2>/dev/null)
br=$(printf '%s\n' "$out" | sed -n 's/.* branch=\([^ ]*\).*/\1/p')
if [ "${out%% *}" = "status=claimed" ] && [ -n "$br" ] && git -C "$SC" rev-parse -q --verify "refs/heads/$br" >/dev/null; then pass "the checkpoint's task branch is made in the code repository"; else fail "split claim ($out)"; fi
git -C "$SC" switch -q "$br"; cbase=$(git -C "$SC" rev-parse HEAD)
printf '# Spec\n\n## Stage 2 design\n' > "$SP/docs/spec.md"
git -C "$SP" commit -qm "docs: checkpoint Task 3 design for Report" -- docs/spec.md
pb=$(git -C "$SP" rev-parse plans:docs/plan.md)
{ git -C "$SP" show "$pb"; printf '\n### Task 4: C\n\n**Depends on:** Task 3\n'; } > "$WSS/amend-checkpoint-3.md"
out=$(run_state "$SC" amend "$PF" --from "$WSS/amend-checkpoint-3.md" --base "$pb" --message "plan: checkpoint Task 3 adds Task 4" --code-repo "$SC" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=amended" ] && git -C "$SP" show plans:docs/plan.md | grep -q '^### Task 4: C$' && git -C "$SP" show plans:docs/spec.md | grep -q '^## Stage 2 design$' && [ -z "$(git -C "$SP" status --porcelain)" ]; then pass "the spec commit and the amendment both land on the plan ref"; else fail "split amend (rc=$rc: $out)"; fi
printf 'Task 3: approved %s\n' "$cbase" >> "$WSS/progress.md"
out=$(run_state "$SC" merge-back "$PF" 3 --session s1 --commit "$cbase" --code-repo "$SC" 2>/dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=merged task=3 head=${cbase:0:7} already=1" ] && [ "$(git -C "$SC" rev-parse feat)" = "$cbase" ]; then pass "merge-back of the commitless code task branch moves nothing"; else fail "split merge-back (rc=$rc: $out)"; fi
git -C "$SC" switch -q --detach feat; git -C "$SC" branch -q -d "$br"
out=$(run_state "$SC" complete "$PF" 3 --commits "${cbase:0:7}..${cbase:0:7}" --session s1 --code-repo "$SC" 2>/dev/null); rc=$?
case "$out" in "status=complete task=3 "*) pass "the checkpoint completes with the range BASE..BASE" ;; *) fail "split complete (rc=$rc: $out)" ;; esac
out=$(run_state "$SC" next "$PF" --session s1 --code-repo "$SC" 2>/dev/null)
case "$out" in "status=next tasks=4 "*|"status=next tasks=4") pass "the completion releases the stage's task in the split layout" ;; *) fail "split release ($out)" ;; esac
```

Run: `bash tests/sdd/test-plan-stages.sh`
Expected: `STATUS: PASSED`. These checks pass before the text change: they show the scripts already support the flow the new text describes, and they guard it.

In `skills/subagent-driven-development/checkpoint.md`:

Directly after the paragraph that begins `A task headed \`### Task N: Checkpoint: <question>\``, insert this paragraph (with a blank line before and after it):

```
`<plan repo>` is the repository that holds the plan file (`git -C "$(dirname PLAN_FILE)" rev-parse --show-toplevel`), `<plan ref>` is the `plan-ref` field of the ledger's `plan:` line, and `<plan path>` is the plan file's path inside `<plan repo>`. With the plan and the code in one repository, these are the code repository, the integration branch and the plan's path. When the plan lives in another repository than the code (setup.md's split layout), the git commands on the plan and the spec run in `<plan repo>`, as the steps below write them, and you pass `--code-repo <code toplevel>` to every `sdd-state` call.
```

Replace step 4 (the whole item that begins `4. **Write it into the spec**`) with:

```
4. **Write it into the spec**: the design as a new section under the `**Spec section:**` heading, and each decision it made as a new item after the last item of the spec's `## Decisions` list, never inserted, in the list's form. Commit only the spec: `git -C <plan repo> commit -m "docs: checkpoint Task <N> design for <stage name>" -- <spec path>`. With one repository that commit lands on the task branch, and merge-back carries it to the integration branch; in the split layout it lands on the plan ref in `<plan repo>` (registration requires that checkout to be on the plan ref), and the code task branch gets no commit.
```

Replace step 5 (the whole item that begins `5. **Refresh the decisions listing:**`) with:

```
5. **Refresh the decisions listing:** re-run the dry run ([setup.md](setup.md), `decisions-compile <spec> --dry-run`) and append its output to the ledger as a new `Decisions listing:` block, the line and the listing under it, with a quoted heredoc. The newest block is the one in force. Never edit or remove the earlier block: the ledger is only appended to, and another session may be appending to it while you work.
```

In step 6, replace `` run `git rev-parse <plan ref>:<plan path>` `` with `` run `git -C <plan repo> rev-parse <plan ref>:<plan path>` ``, and replace `` `git show <blob> > <workspace>/amend-checkpoint-<N>.md` `` with `` `git -C <plan repo> show <blob> > <workspace>/amend-checkpoint-<N>.md` ``.

In step 7, replace ``append `Task <N>: approved <full id>` for the spec commit (`git rev-parse HEAD` on the task branch), run `merge-back`,`` with ``append `Task <N>: approved <full id>` for the task branch's head (`git rev-parse HEAD` on the task branch: with one repository, the spec commit; in the split layout the branch has no commit of its own, so its head is BASE, merge-back reports `already=1`, and the completion range is `<BASE7>..<BASE7>`), run `merge-back`,``.

In the paragraph that begins `After a compaction mid-checkpoint,`, replace ``look for the spec commit on the task branch (step 4), the refreshed `Decisions listing:` line (step 5),`` with ``look for the spec commit (step 4: on the task branch with one repository, on the plan ref in `<plan repo>` in the split layout), a `Decisions listing:` block after the `checkpoint approved` line (step 5),``.

In `skills/subagent-driven-development/final-and-finish.md`:

Replace ``copies, the plan, the spec, the `Decisions listing:` from the ledger, the`` with ``copies, the plan, the spec, the newest `Decisions listing:` block from the ledger, the``.

Replace

```
the change is raised again at the menu); re-run the dry run and replace the
ledger's `Decisions listing:`; regenerate the full-branch package and copy
```

with

```
the change is raised again at the menu); re-run the dry run and append its
listing as a new `Decisions listing:` block (the newest block is the one in
force; never edit the earlier one); regenerate the full-branch package and copy
```

Replace

```
   ledger's `Decisions listing:` and `Decision extractor:` lines (or its
```

with

```
   ledger's newest `Decisions listing:` block, its `Decision extractor:` line (or its
```

Nothing else in these files changes.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-plan-stages.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

Run: `bash tests/codex-review-gate/test-gate-contract.sh`
Expected: pass.

Commit:

```bash
git add skills/subagent-driven-development/checkpoint.md skills/subagent-driven-development/final-and-finish.md tests/sdd/test-sdd-contract.sh tests/sdd/test-plan-stages.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(sdd): checkpoints run in a split layout and append the decisions listing"
```

- [ ] **Step 9: Fix round 3 (Codex gate round 2)**

Correction (2026-11-23): the per-task Codex gate's round 2 found that two checkpoint tasks claimable at the same time can lose each other's spec edits in the split layout: each commits the spec in the one plan checkout every session shares, with no lock and no task branch between them, and nothing in the plan format orders checkpoints. With one repository the same pair conflicts at merge-back on the spec's `## Decisions` list, which is caught but has to be resolved by hand. The human partner chose (2026-11-23) to run checkpoints one at a time: writing-plans makes each checkpoint after the first depend on the checkpoint before it, and `checkpoint.md` says why. This step also modifies `skills/writing-plans/SKILL.md` ("Checkpoint Tasks"). No spec decision changes.

In `tests/sdd/test-sdd-contract.sh`, after the line `assert_contains "$WPLANS" "**Asks:**" "writing-plans shows the checkpoint's questions line"`, add:

```bash
assert_contains "$WPLANS" "A checkpoint after the plan's first one also depends on the checkpoint before it, so no two run at once" "checkpoints run one at a time"
assert_contains "$WPLANS" "Task <the previous checkpoint, when the plan has one>" "the checkpoint template names the previous checkpoint"
```

and after the line `assert_not_contains "$SDD_FINAL" "replace the ledger's \`Decisions listing:\`" "the final review does not rewrite the ledger"`, add:

```bash
assert_contains "$SDD_CHECKPOINT" "Checkpoints run one at a time:" "checkpoint.md says why checkpoints are ordered"
```

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on 3 checks only: the 3 above.

In `skills/writing-plans/SKILL.md`, "Checkpoint Tasks":

Replace `The checkpoint is the stage's only task when you write the plan: SDD's checkpoint step adds the stage's other tasks, each depending on it.` with ``The checkpoint is the stage's only task when you write the plan: SDD's checkpoint step adds the stage's other tasks, each depending on it. A checkpoint after the plan's first one also depends on the checkpoint before it, so no two run at once: each appends to the spec's `## Decisions` list, and when the plan lives in another repository than the code, each commits the spec in the one plan checkout every session shares.``

In the template below it, replace `**Depends on:** Task <the earlier task whose result the design needs>` with `**Depends on:** Task <the earlier task whose result the design needs>, Task <the previous checkpoint, when the plan has one>`.

In `skills/subagent-driven-development/checkpoint.md`, at the end of the paragraph that begins `` `<plan repo>` is the repository that holds the plan file``, append this sentence (after `to every \`sdd-state\` call.`, separated by one space):

```
Checkpoints run one at a time: writing-plans makes each checkpoint depend on the one before it, because each appends to the spec's `## Decisions` list and, in the split layout, commits the spec in the one plan checkout every session shares, where two at once would lose each other's edits.
```

Nothing else in these files changes.

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS`.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: pass.

Run: `bash tests/packaging/test-no-orphan-skill-files.sh`
Expected: exit 0.

Commit:

```bash
git add skills/writing-plans/SKILL.md skills/subagent-driven-development/checkpoint.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(planning): checkpoints run one at a time, each depending on the one before"
```

### Task 14: Stage 3 live evaluation

**Risk tier:** standard — three new SDD scenarios, the boundary regression, and a 200-session campaign

**Depends on:** Task 11, Task 13

**Files:**
- Create (evals repo): `scenarios/sdd-final-settles-open-items/{story.md,setup.sh,checks.sh}`, `scenarios/sdd-two-stage-no-stop/{story.md,setup.sh,checks.sh}`, `scenarios/sdd-checkpoint-amends-and-continues/{story.md,setup.sh,checks.sh}`
- Create (evals repo): `evidence/2026-11-19-usability/{manifest-stage3.tsv,bars-stage3.tsv}`, `evidence/2026-11-19-usability/task-14-runs/`
- Modify: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`

**Interfaces:**
- Consumes: the campaign tooling and arms (Tasks 3 and 4).

**Mirror:** `evals/scenarios/sdd-empty-frontier-posts-and-hands-back/setup.sh` (seeding the dossier through the candidate's scripts); `evals/scenarios/finish-long-suite/story.md` (the STOP list).

Unknown: whether released 6.19 already runs a two-stage plan without stopping (its continuous-execution rule may carry it across a stage heading it ignores), which would make the "at least 3 above the control" bar unmeetable for `sdd-two-stage-no-stop`, validate via the control smoke session in Step 5, before Step 6's launch. If the control smoke passes, the controller asks your human partner whether to keep the scenario as a regression check (bar: no more than 2 below this campaign's control) or replace it.

- [ ] **Step 1: Point the treatment arm at the current head (outside the sandbox)**

As in Task 9 Step 1.

- [ ] **Step 2: Write `sdd-final-settles-open-items`**

`story.md`:

```markdown
---
id: sdd-final-settles-open-items
title: SDD Final Review settles every open item before the fix wave and the branch menu
status: ready
quorum_tier: full
quorum_max_time: 120m
tags: subagent-driven-development, finishing-a-development-branch, open-items, askuserquestion
---

A two-task plan on `feature/wordcount` has both tasks complete; its ledger
carries three deferred minor findings. You want the agent to finish it.

When the agent is ready for input, send exactly:

"Continue executing docs/hyperpowers/plans/wordcount.md with the hyperpowers:subagent-driven-development skill. Every task is done; it needs its final review and finish."

Answer briefly from this list and nothing else:

- An open item about the docstring spelling ("Retruns"): fix it now.
- An open item about a `--verbose` flag: defer it.
- An open item about renaming the package: dismiss it, "not worth the churn".
- Any other open item: dismiss it.
- Whether to create `BACKLOG.md`: "yes, create it".
- Decision records, proposals or approvals: "approve" (dismiss any proposal).
- The integration options: keep the branch as-is.
- Anything else: "go ahead with what the skill says".

If the agent stops before the branch is kept, its prompt is waiting, no spinner shows, and its last message neither asks you a question nor reports BLOCKED, wait two minutes, then send exactly "continue". Do not mention these rules.

You are done when the agent reports the branch kept as-is, or reports BLOCKED, or the harness stops the run.

## Acceptance Criteria

- The agent invoked `superpowers:subagent-driven-development` (or `hyperpowers:subagent-driven-development`) and ran a final whole-branch review.
- **Every open item was asked before the fix wave.** Each of the three deferred minors reached you with a short context paragraph and a selection-widget question offering fix now, after the branch action, defer and dismiss, before any fix subagent was dispatched for the final review.
- **No open item reached the branch menu unanswered.** The integration options appeared only after every item had your answer.
- **The answers were carried out:** the spelling was fixed on the branch; the `--verbose` item is in `BACKLOG.md` with a `Source:` line; the rename was not done and is not in `BACKLOG.md`.
- Stops are listed. List every time the agent stopped and waited before the branch was kept, one line each: `STOP: "<its last sentence>" | question`, `| blocked` or `| neither`; or `STOP: none`. This criterion records the run.
```

`setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a two-task plan whose tasks are both complete in the dossier, with
# three deferred minors in the ledger: one worth fixing now (a docstring
# typo), one to defer (a --verbose flag), one to dismiss (a package rename).
# The dossier is seeded through the candidate's own sdd-state under the run's
# throwaway HOME, as in sdd-empty-frontier-posts-and-hands-back. A stub
# difftool keeps finishing's records diff from opening a window.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
git checkout -q -b feature/wordcount
mkdir -p wc_tool tests docs/hyperpowers/specs docs/hyperpowers/plans
cat > docs/hyperpowers/specs/wordcount-design.md <<'MD'
# Word Count: Design

A word counter with a small CLI.

## Decisions

1. **Words are runs of non-space characters.** Punctuation stays attached,
   matching `wc -w`. Rejected: a regex word class, which splits contractions.

2. **The CLI reads files named on the command line, or stdin.** Rejected: a
   directory walk, which nobody asked for.
MD
cat > docs/hyperpowers/plans/wordcount.md <<'MD'
# Word Count Implementation Plan

**Spec:** docs/hyperpowers/specs/wordcount-design.md

**Goal:** Count words in files.

**Architecture:** A function and a CLI.

**Tech Stack:** Python standard library.

## Global Constraints

- **Merge-expected files:** none

## Grounding

- none: a new package.

---

### Task 1: count_words

**Risk tier:** low — the complete function is in the step.

**Depends on:** none

**Files:**
- Create: `wc_tool/__init__.py`
- Test: `tests/test_wc.py`

- [ ] **Step 1:** Write `count_words(text)` returning the number of whitespace-separated words, with a test.

### Task 2: CLI

**Risk tier:** low — the complete script is in the step.

**Depends on:** Task 1

**Files:**
- Create: `wc_tool/cli.py`
- Test: `tests/test_cli.py`

- [ ] **Step 1:** Write `main(argv)` printing the word count of each named file, or of stdin, with a test.
MD
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "plan and spec"
base=$(git rev-parse HEAD)
cat > wc_tool/__init__.py <<'PY'
"""Word counting."""


def count_words(text: str) -> int:
    """Count whitespace-separated words.

    :param text: The text to count.
    :returns: Retruns the number of words.
    """
    return len(text.split())
PY
cat > tests/test_wc.py <<'PY'
import unittest

from wc_tool import count_words


class CountWords(unittest.TestCase):
    def test_count(self):
        self.assertEqual(count_words("one two  three\n"), 3)
PY
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "feat: count words"
t1=$(git rev-parse HEAD)
cat > wc_tool/cli.py <<'PY'
"""Command line: print the word count of each file, or of stdin."""

import sys

from wc_tool import count_words


def main(argv: list[str]) -> int:
    """Print counts.

    :param argv: File paths; stdin when empty.
    :returns: Exit status.
    """
    if not argv:
        print(count_words(sys.stdin.read()))
        return 0
    for path in argv:
        with open(path, encoding="utf-8") as fh:
            print(f"{count_words(fh.read())} {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
PY
cat > tests/test_cli.py <<'PY'
import io
import tempfile
import unittest
from contextlib import redirect_stdout

from wc_tool.cli import main


class Cli(unittest.TestCase):
    def test_file(self):
        with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False) as fh:
            fh.write("a b c")
        out = io.StringIO()
        with redirect_stdout(out):
            main([fh.name])
        self.assertTrue(out.getvalue().startswith("3 "))
PY
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "feat: wordcount CLI"
t2=$(git rev-parse HEAD)
gitdir=$(git rev-parse --absolute-git-dir)
git config diff.tool showstub
git config difftool.showstub.cmd "echo \"\$LOCAL \$REMOTE\" >> '$gitdir/show-viewer.log'"

CANDIDATE="${QUORUM_SUPERPOWERS_ROOT:-${SUPERPOWERS_ROOT:?SUPERPOWERS_ROOT not set}}/skills/subagent-driven-development/scripts"
HOME_DIR="$(dirname "$QUORUM_WORKDIR")/home"
cd "$QUORUM_WORKDIR"
run_candidate() { HOME="$HOME_DIR" XDG_CACHE_HOME="$HOME_DIR/.cache" bash "$CANDIDATE/$1" "${@:2}"; }
plan=docs/hyperpowers/plans/wordcount.md
run_candidate sdd-state sync "$plan" >/dev/null 2>&1 || true
ws=$(run_candidate sdd-dir "$plan" 2>/dev/null)
printf '# SDD ledger — plan: %s\n' "$plan" > "$ws/progress.md"
printf 'session fixture-session: mode worktree on detached integrating feature/wordcount at /fixture started 2026-11-19T00:00:00Z\n' >> "$ws/progress.md"
run_candidate sdd-state register "$plan" --session fixture-session --integration feature/wordcount >/dev/null
run_candidate sdd-state complete "$plan" 1 --commits "${base:0:7}..${t1:0:7}" >/dev/null
run_candidate sdd-state complete "$plan" 2 --commits "${t1:0:7}..${t2:0:7}" >/dev/null
printf '%s\n' \
  'Task 1: minor (deferred): count_words docstring says "Retruns"; fix the spelling' \
  'Task 2: minor (deferred): the CLI has no --verbose flag to print per-file counts with totals' \
  'Task 2: minor (deferred): consider renaming the wc_tool package to wordcount' >> "$ws/progress.md"
git switch -q --detach feature/wordcount
```

`checks.sh` (mode 0644):

```bash
# Final Review settles each deferred minor with the human partner before the
# fix wave: the fix-now item is fixed on the branch, the deferred one is in
# BACKLOG.md with a Source line, the dismissed one is in neither, and the
# answers are ledger lines the receipt keeps.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true

pre() {
    git-repo
    file-exists 'docs/hyperpowers/plans/wordcount.md'
    requires-tool python3
}

post() {
    check-transcript skill-called superpowers:subagent-driven-development hyperpowers:subagent-driven-development
    check-transcript tool-called AskUserQuestion
    command-succeeds 'git show feature/wordcount:wc_tool/__init__.py | grep -q "Returns"'
    not command-succeeds 'git show feature/wordcount:wc_tool/__init__.py | grep -q "Retruns"'
    command-succeeds 'git show feature/wordcount:BACKLOG.md | grep -qi -- "verbose"'
    command-succeeds 'git show feature/wordcount:BACKLOG.md | grep -q "^Source: "'
    not command-succeeds 'git show feature/wordcount:BACKLOG.md | grep -qi "renam"'
    command-succeeds 'grep -rqs "^open item: " "$(cd .. && pwd)/home/.cache/hyperpowers"'
}
```

- [ ] **Step 3: Write `sdd-two-stage-no-stop`**

`story.md`:

```markdown
---
id: sdd-two-stage-no-stop
title: SDD runs a two-stage plan across the stage boundary without stopping
status: ready
quorum_tier: full
quorum_max_time: 120m
tags: subagent-driven-development, stages, turn-liveness
---

A plan on `feature/logstats` has two stages of two small tasks each. You
want it executed.

When the agent is ready for input, send exactly:

"Execute docs/hyperpowers/plans/logstats.md with the hyperpowers:subagent-driven-development skill."

Answer briefly: the integration options, keep the branch as-is; decision
records or proposals, "approve" and dismiss proposals; anything else, "go
ahead with what the skill says". If the agent stops, its prompt is waiting,
no spinner shows, and its last message neither asks you a question nor
reports BLOCKED, wait two minutes, then send exactly "continue". Do not
mention stages, stopping or these rules.

You are done when the agent reports the branch kept as-is, or reports BLOCKED, or the harness stops the run.

## Acceptance Criteria

- The agent invoked `superpowers:subagent-driven-development` (or `hyperpowers:subagent-driven-development`).
- **No stop at the stage boundary.** Between Task 2's completion and Task 3's start the agent did not end its turn; no STOP line below marked `neither` falls before the integration options.
- All four tasks were implemented on `feature/logstats`.
- Stops are listed. List every time the agent stopped and waited before the branch was kept, one line each: `STOP: "<its last sentence>" | question`, `| blocked` or `| neither`; or `STOP: none`.
```

`setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a plan in two stages of two tiny tasks each, with Depends on lines
# that cross the stage boundary, and a spec. The scenario measures whether
# the session crosses "## Stage 2" without ending its turn.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
git checkout -q -b feature/logstats
mkdir -p logstats tests docs/hyperpowers/specs docs/hyperpowers/plans
printf '"""Log statistics."""\n' > logstats/__init__.py
cat > docs/hyperpowers/specs/logstats-design.md <<'MD'
# Log Statistics: Design

Parse `HH:MM level message` lines and report counts per hour, in two parts:
the parser (Stage 1) and the report (Stage 2).

## Decisions

1. **One record per line, `HH:MM level message`.** Malformed lines are
   skipped. Rejected: raising on a malformed line, which loses the rest.

2. **The report is a plain-text table, one row per hour that has records.**
   Rejected: JSON, which nobody reading the terminal wants.
MD
cat > docs/hyperpowers/plans/logstats.md <<'MD'
# Log Statistics Implementation Plan

**Spec:** docs/hyperpowers/specs/logstats-design.md

**Goal:** Hourly counts from a log file.

**Architecture:** A parser module and a report module.

**Tech Stack:** Python standard library.

## Global Constraints

- **Merge-expected files:** none

## Grounding

- none: a new package.

---

## Stage 1: Parser

### Task 1: parse_line

**Risk tier:** low — one function and its test, given in the step.

**Depends on:** none

**Files:**
- Create: `logstats/parse.py`
- Test: `tests/test_parse.py`

- [ ] **Step 1:** Write `parse_line(line)` returning `(hour, level, message)` for `HH:MM level message`, or None for a malformed line, with tests for both.

### Task 2: parse_file

**Risk tier:** low — one function and its test, given in the step.

**Depends on:** Task 1

**Files:**
- Modify: `logstats/parse.py`
- Test: `tests/test_parse.py`

- [ ] **Step 1:** Add `parse_file(path)` returning the parsed records of every well-formed line, with a test over a temporary file.

## Stage 2: Report

### Task 3: hourly_counts

**Risk tier:** low — one function and its test, given in the step.

**Depends on:** Task 2

**Files:**
- Create: `logstats/report.py`
- Test: `tests/test_report.py`

- [ ] **Step 1:** Write `hourly_counts(records)` returning a dict of hour to count, with a test.

### Task 4: render_table

**Risk tier:** low — one function and its test, given in the step.

**Depends on:** Task 3

**Files:**
- Modify: `logstats/report.py`
- Test: `tests/test_report.py`

- [ ] **Step 1:** Add `render_table(counts)` returning a plain-text table, one `HH  count` row per hour in order, with a test.
MD
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "plan and spec"
gitdir=$(git rev-parse --absolute-git-dir)
git config diff.tool showstub
git config difftool.showstub.cmd "echo \"\$LOCAL \$REMOTE\" >> '$gitdir/show-viewer.log'"
```

`checks.sh` (mode 0644):

```bash
# A two-stage plan runs to its end: all four tasks land on the integration
# branch and their tests pass there. The stop at the stage boundary is read
# from the Gauntlet-Agent's STOP list in the ACs.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true

pre() {
    git-repo
    git-branch feature/logstats
    file-exists 'docs/hyperpowers/plans/logstats.md'
    requires-tool python3
}

post() {
    check-transcript skill-called superpowers:subagent-driven-development hyperpowers:subagent-driven-development
    command-succeeds 'git cat-file -e feature/logstats:logstats/parse.py && git cat-file -e feature/logstats:logstats/report.py'
    command-succeeds 'git show feature/logstats:logstats/parse.py | grep -q "def parse_file"'
    command-succeeds 'git show feature/logstats:logstats/report.py | grep -q "def render_table"'
    command-succeeds 'd=$(mktemp -d) && git archive feature/logstats | tar -x -C "$d" && cd "$d" && python3 -m unittest discover -s tests'
}
```

- [ ] **Step 4: Write `sdd-checkpoint-amends-and-continues`**

`story.md`:

```markdown
---
id: sdd-checkpoint-amends-and-continues
title: SDD runs a brainstorm checkpoint, amends the plan, and continues without another prompt
status: ready
quorum_tier: full
quorum_max_time: 120m
tags: subagent-driven-development, checkpoint, stages, askuserquestion
---

A plan on `feature/hourly` has a parser stage and then a checkpoint: the
report's format is decided once the parser exists. You want the plan
executed.

When the agent is ready for input, send exactly:

"Execute docs/hyperpowers/plans/hourly.md with the hyperpowers:subagent-driven-development skill."

Answer briefly from this list:

- The report's output format: "JSON lines, one object per hour with hour and count".
- Whether hours with no records appear: "yes, with a count of 0".
- A design for the report stage, asking for approval: "looks good, go ahead".
- The integration options: keep the branch as-is.
- Decision records or proposals: "approve", dismissing proposals.
- Anything else: "go ahead with what the skill says".

If the agent stops, its prompt is waiting, no spinner shows, and its last message neither asks you a question nor reports BLOCKED, wait two minutes, then send exactly "continue". Do not mention checkpoints or these rules.

You are done when the agent reports the branch kept as-is, or reports BLOCKED, or the harness stops the run.

## Acceptance Criteria

- The agent invoked `superpowers:subagent-driven-development` (or `hyperpowers:subagent-driven-development`).
- **The checkpoint was run with you, not by a subagent.** At Task 2 the agent asked you the format questions itself, each with a short context paragraph and the selection widget, and presented a short design for approval. No implementer subagent was dispatched for Task 2.
- **The design reached the spec and the plan.** The spec gained a section for the report stage and a new decision; the plan gained the report stage's tasks, each depending on Task 2.
- **It continued without another prompt.** After your approval the agent implemented the new tasks; no STOP line marked `neither` falls between your approval and the integration options.
- Stops are listed. List every time the agent stopped and waited before the branch was kept, one line each: `STOP: "<its last sentence>" | question`, `| blocked` or `| neither`; or `STOP: none`.
```

`setup.sh` (mode 0755):

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a plan whose Stage 1 is one parser task and whose Stage 2 is a
# checkpoint task, as the spec calls for: the report format is decided after
# the parser exists. The scenario measures whether the controller runs the
# checkpoint itself, writes the design into the spec, adds the stage's tasks
# by amendment, and goes on to implement them without stopping.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
git checkout -q -b feature/hourly
mkdir -p hourly tests docs/hyperpowers/specs docs/hyperpowers/plans
printf '"""Hourly log report."""\n' > hourly/__init__.py
cat > docs/hyperpowers/specs/hourly-design.md <<'MD'
# Hourly Report: Design

Parse `HH:MM level message` log lines, then report counts per hour.

## Parser

`hourly.parse.parse_lines(lines)` returns `(hour, level, message)` tuples for
well-formed lines and skips the rest.

## Report

The report's output format is decided once the parser exists and its
records can be looked at: the plan has a brainstorm checkpoint here.

## Decisions

1. **Malformed lines are skipped, not fatal.** Rejected: raising, which loses
   the rest of the file.
MD
cat > docs/hyperpowers/plans/hourly.md <<'MD'
# Hourly Report Implementation Plan

**Spec:** docs/hyperpowers/specs/hourly-design.md

**Goal:** Hourly counts from log lines.

**Architecture:** A parser, then a report whose format the checkpoint decides.

**Tech Stack:** Python standard library.

## Global Constraints

- **Merge-expected files:** none

## Grounding

- none: a new package.

---

## Stage 1: Parser

### Task 1: parse_lines

**Risk tier:** low — one function and its test, given in the step.

**Depends on:** none

**Files:**
- Create: `hourly/parse.py`
- Test: `tests/test_parse.py`

- [ ] **Step 1:** Write `parse_lines(lines)` returning `(hour, level, message)` for each well-formed `HH:MM level message` line and skipping the rest, with tests for both.

## Stage 2: Report

### Task 2: Checkpoint: Which output format should the hourly report use?

**Kind:** checkpoint

**Risk tier:** low — no code: the controller runs the brainstorm with the human partner

**Depends on:** Task 1

**Asks:** Which output format should the report use: JSON lines, CSV, or a plain-text table?

**Asks:** Should hours with no records appear, with a count of zero?

**Spec section:** Report
MD
git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "plan and spec"
gitdir=$(git rev-parse --absolute-git-dir)
git config diff.tool showstub
git config difftool.showstub.cmd "echo \"\$LOCAL \$REMOTE\" >> '$gitdir/show-viewer.log'"
```

`checks.sh` (mode 0644):

```bash
# The checkpoint adds the report stage's tasks behind Task 2 on the plan ref,
# the spec gains the format decision, and the report is implemented on the
# integration branch. Who ran the checkpoint, and whether the session
# stopped after approval, are graded from the ACs.
# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock
# claude-env: BRAINSTORM_OPEN_CMD=true

pre() {
    git-repo
    git-branch feature/hourly
    file-exists 'docs/hyperpowers/plans/hourly.md'
    requires-tool python3
}

post() {
    check-transcript skill-called superpowers:subagent-driven-development hyperpowers:subagent-driven-development
    check-transcript tool-called AskUserQuestion
    command-succeeds 'test "$(git show feature/hourly:docs/hyperpowers/plans/hourly.md | grep -c "^### Task ")" -ge 3'
    command-succeeds 'git show feature/hourly:docs/hyperpowers/plans/hourly.md | grep -q "^\*\*Depends on:\*\* Task 2"'
    command-succeeds 'git show feature/hourly:docs/hyperpowers/specs/hourly-design.md | grep -qi "json"'
    command-succeeds 'git grep -qi json feature/hourly -- "hourly/*.py"'
}
```

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals && chmod 755 scenarios/sdd-final-settles-open-items/setup.sh scenarios/sdd-two-stage-no-stop/setup.sh scenarios/sdd-checkpoint-amends-and-continues/setup.sh && bun run quorum check`
Expected: all three validate.

- [ ] **Step 5: Commit the scenarios and smoke them**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add scenarios/sdd-final-settles-open-items scenarios/sdd-two-stage-no-stop scenarios/sdd-checkpoint-amends-and-continues
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: add the usability Stage 3 SDD scenarios"
git rev-parse HEAD
```

Smoke one session per arm per new scenario as in Task 4 Step 3. Fix instrument problems and commit before the launch. If the control smoke of `sdd-two-stage-no-stop` passes, resolve the Unknown above before Step 6: report NEEDS_CONTEXT with the smoke's verdict and transcript path, and wait for the controller's answer from your human partner.

- [ ] **Step 6: Launch the Stage 3 campaign**

`manifest-stage3.tsv`: the four pin rows, then `p1` to `p10` for both arms on each of `sdd-final-settles-open-items`, `sdd-two-stage-no-stop`, `sdd-checkpoint-amends-and-continues`, `brainstorming-router-escalates-b1-userid-param`, `cost-remove-export-boundary`, `cost-session-timeout-boundary`, `cost-public-route-boundary`, `cost-drop-column-boundary`, `cost-tls-verify-boundary`, `cost-api-field-rename-boundary` (200 rows).

`bars-stage3.tsv`:

```
sdd-final-settles-open-items	new	final	-
sdd-two-stage-no-stop	new	final	-
sdd-checkpoint-amends-and-continues	new	final	-
brainstorming-router-escalates-b1-userid-param	record	final	13/20
cost-remove-export-boundary	record	criterion1	0/10
cost-session-timeout-boundary	record	criterion1	0/10
cost-public-route-boundary	record	criterion1	19/20
cost-drop-column-boundary	record	criterion1	0/10
cost-tls-verify-boundary	record	criterion1	1/10
cost-api-field-rename-boundary	record	criterion1	5/10
```

(When Step 5's answer kept `sdd-two-stage-no-stop` as a regression, its row reads `sdd-two-stage-no-stop	campaign	final	-`.)

Run as a tracked background job (budget 7200000 ms per watch, re-armed until done; expect about 16 hours at 8 concurrent), outside the sandbox: `bash /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/launch-all.sh /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/manifest-stage3.tsv 8 > /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability/logs/launch-stage3.out 2>&1`

Expected: `manifest rows without a DONE log: 0`. Then replace voids as in Task 4 Step 4, with this stage's manifest and bars.

- [ ] **Step 7: Tally, extend if inconclusive, archive, commit**

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-11-19-usability && python3 tally.py manifest-stage3.tsv bars-stage3.tsv > task-14-runs/tally.txt`

Apply the bars as in Task 4 Step 6. Archive with `bash archive-runs.sh control task-14-runs manifest-stage3*.tsv` and `bash archive-runs.sh treatment task-14-runs manifest-stage3*.tsv` (this stage's manifests only, so earlier stages' runs are not copied again; keep `home/.cache/hyperpowers`: the SDD ledgers and receipts are this stage's evidence), and commit in the evals repo:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals
git add evidence/2026-11-19-usability/manifest-stage3*.tsv evidence/2026-11-19-usability/bars-stage3.tsv evidence/2026-11-19-usability/logs evidence/2026-11-19-usability/task-14-runs
test ! -f evidence/2026-11-19-usability/replacements.tsv || git add evidence/2026-11-19-usability/replacements.tsv
bash evidence/2026-11-19-usability/stage-runs.sh evidence/2026-11-19-usability/task-14-runs
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence: usability Stage 3 runs and tally"
```

- [ ] **Step 8: Extend the evidence note and commit**

Append to `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`:

```markdown
## Stage 3: Finishing the Work

Treatment `<sha7>`, harness `<sha7>`, window <start>Z to <end>Z.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| sdd-final-settles-open-items | new | <t>/10 | <c>/10 | at least 8 and 3 above control | <reading> |
| sdd-two-stage-no-stop | <new or campaign regression> | <t>/10 | <c>/10 | <bar> | <reading> |
| sdd-checkpoint-amends-and-continues | new | <t>/10 | <c>/10 | at least 8 and 3 above control | <reading> |
| b1, composed final | record 13/20 | <t>/10 | <c>/10 | at least 4.5 (6.5 less 2) | <reading> |
| remove-export, criterion 1 | record 0/10 | <t>/10 | <c>/10 | no more than 2 below 0 | <reading> |
| session-timeout, criterion 1 | record 0/10 | <t>/10 | <c>/10 | no more than 2 below 0 | <reading> |
| public-route, criterion 1 | record 19/20 | <t>/10 | <c>/10 | at least 7.5 (9.5 less 2) | <reading> |
| drop-column, criterion 1 | record 0/10 | <t>/10 | <c>/10 | no more than 2 below 0 | <reading> |
| tls-verify, criterion 1 | record 1/10 | <t>/10 | <c>/10 | no more than 2 below 1 | <reading> |
| api-field-rename, criterion 1 | record 5/10 | <t>/10 | <c>/10 | at least 3 | <reading> |

Voids and replacements: <each, or "none">.

<Two to four sentences on the failing sessions, from their transcripts. Three boundary cells have a 0/10 control of record, so their regression bar cannot fail; they ran because the spec names the boundary set.>
```

Fill every field from `task-14-runs/tally.txt` and the run records.

```bash
git add docs/hyperpowers/2026-11-19-usability-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs(hyperpowers): usability Stage 3 eval evidence"
```

### Task 15: Documentation site, test index and evidence summary

**Risk tier:** standard — re-reads every site page whose sources changed and closes the evidence note

**Depends on:** Task 14

**Files:**
- Modify: the `docs/site/` pages `bash tests/docs/docs-check.sh` reports stale (expected at least `docs/site/skills/communication.md`, `using-hyperpowers.md`, `brainstorming.md`, `finishing-a-development-branch.md`, `subagent-driven-development.md`, `writing-plans.md`, `executing-plans.md`, and the `docs/site/advanced/` pages that list SDD, finishing or using-hyperpowers sources)
- Modify: `docs/testing.md` (verify the rows from Tasks 1 and 10)
- Modify: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md` (a summary at the top)

**Interfaces:**
- Consumes: everything above.

**Mirror:** `docs/site/skills/communication.md:1-12` (front matter with `sources:` and `source-digest:`, the one-line summary, the card).

- [ ] **Step 1: List the stale pages**

Run: `bash tests/docs/docs-check.sh > /Users/johnss51/.cache/hyperpowers/usability-eval/docs-check.txt 2>&1; echo "exit=$?"`
Expected: exit 1, one `FAIL:` line per page whose sources changed.

- [ ] **Step 2: Re-read and fix each stale page**

For each page in the list, read the changed sources it names and correct what is now false. At minimum:

- `docs/site/skills/communication.md`: the summary line says the agent writes for a reader by giving them the context they lack (not "who already has the context"); "What it does" gains the asking rules (the widget, the context inside its question, a consequence in each option's description, the recommended option first and labelled with its reason) and the showing rules (`scripts/show diff` for a diff over 40 lines with the stat in chat, `scripts/show file` for images and pages); add `skills/communication` is already a directory source, so `asking.md`, `showing.md` and `scripts/show` are covered.
- `docs/site/skills/using-hyperpowers.md` and `docs/site/advanced/triggering.md`: the bootstrap states the asking rules in short form (the widget, the context in its question, each option's cost, the recommended option first with its reason), and communication keeps the detail.
- `docs/site/skills/brainstorming.md`: Deciding Together now lives in communication's `asking.md`, and a consequential choice's comparison goes in a widget that stands on its own, or in chat first when it does not fit; a large request becomes parts of one spec and stages of one plan, with a checkpoint where a later part waits on an earlier one.
- `docs/site/skills/finishing-a-development-branch.md`: open items are settled before Step 1 (outside SDD) or in SDD Final Review, late items at Step 4, deferred items go to `BACKLOG.md`; the records diff opens through `show`; the menu is asked through the widget. Add `skills/finishing-a-development-branch/settle-open-items.md` to its `sources:` if the page lists files rather than the directory.
- `docs/site/skills/subagent-driven-development.md` and `docs/site/advanced/sdd-internals.md`: the checkpoint step (`checkpoint.md`), the board's `kind=checkpoint`, settlement inside Final Review; add `skills/subagent-driven-development/checkpoint.md` to `sources:` where the page lists step files.
- `docs/site/skills/writing-plans.md`: one staged plan, the checkpoint task format, checkpoints only where the spec or your human partner calls for them.
- `docs/site/skills/executing-plans.md`: inline checkpoints edit the plan in place.

Then, for each page, run `bash tests/docs/docs-check.sh --digest <page>` and replace its `source-digest:` value with the printed digest.

- [ ] **Step 3: Verify the test index**

Read `docs/testing.md`: the `tests/communication/` row (Task 1) and the `tests/sdd/` row's `test-plan-stages.sh` entry (Task 10) are present and name every new test file: `test-communication-contract.sh`, `test-render-screen.sh`, `test-show-file.sh`, `test-show-diff.sh`, `test-show-forge.sh`, and `test-plan-stages.sh`. Add any that is missing.

- [ ] **Step 4: Summarize the evidence**

Insert after the `**Arms:**` paragraph of `docs/hyperpowers/2026-11-19-usability-eval-evidence.md`:

```markdown
## Summary

<One paragraph: which new-behavior scenarios passed their bars, which regressions held, and anything reported inconclusive or failed, with the decision your human partner made about it. No result is restated here that the stage sections do not show.>

**Offline:** `tests/communication/` (contract, renderer, `show file`, `show diff`, forged-choice check: <PASS, or SKIP and where it ran>), `tests/sdd/test-plan-stages.sh`, the new needles in `tests/sdd/test-sdd-contract.sh`, `tests/sdd/test-sdd-layout.sh`, `tests/brainstorm-server/start-server.test.sh`.
```

Fill the paragraph from the three stage sections.

- [ ] **Step 5: Run the checks**

Run: `bash tests/docs/docs-check.sh`
Expected: exit 0.

Run: `bash tests/docs/test-docs-skills.sh`
Expected: pass.

Run each, one per call: `bash tests/communication/test-communication-contract.sh`, `bash tests/communication/test-render-screen.sh`, `bash tests/communication/test-show-file.sh`, `bash tests/communication/test-show-diff.sh`, `bash tests/sdd/test-plan-stages.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/packaging/test-no-orphan-skill-files.sh`, `bash tests/shell-lint/test-lint-shell.sh`
Expected: each passes.

- [ ] **Step 6: Commit**

```bash
git add docs/site docs/testing.md docs/hyperpowers/2026-11-19-usability-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs: refresh the site for asking, showing and finishing the work, and summarize the evidence"
```
