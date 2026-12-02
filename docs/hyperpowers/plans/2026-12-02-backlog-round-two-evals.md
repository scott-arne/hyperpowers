# Backlog Round Two: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md (Half A, evals plan: A3, the A4 scenario and the campaign tooling; Decision 12)

**Goal:** Make the evals repository ready for the round-two campaigns: the scenario-pinning test passes again, the `communication-gives-runnable-instructions` scenario exists, and the campaign tooling in `evidence/2026-12-02-backlog-round-two/` reads the spec's arms and bars.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/` (Decision 12). Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution); a command that needs another directory enters it in a subshell. Task 3 copies the usability campaign's tooling into a new evidence directory and changes its arms, paths and Claude Code pin; Task 4 changes the copied tally to the spec's bars. The hyperpowers plan (`docs/hyperpowers/plans/2026-12-02-backlog-round-two.md`) runs the campaigns with this tooling after this plan finishes.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, Python 3 (`unittest`), quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `ffd05971a5`). Commits land there, never in the hyperpowers repository.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- `evidence/2026-11-19-usability/` is not modified: its committed tallies and scripts stand as the usability evidence note cites them. Task 3 copies from it.
- The campaign arms live under `/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/<arm>`, with arms `control` (released 6.21.0), `treatment` (the release candidate) and `stage1` (the usability Stage 1 treatment head `62954a1b`, for b1 alone). The hyperpowers plan creates them; this plan only names them.
- The Claude Code version every campaign session runs under comes from the manifest's `cc` pin row (spec Decision 10: the installed version, 2.1.333 at plan time), never from a constant in a script.
- Python docstrings use reStructuredText fields (`:param:`, `:returns:`, `:raises:`), as tally.py already does. `ruff check` and `mypy` pass on `tally.py` and `test_tally.py`.
- Shell test fixtures are written with `printf`, not heredocs. A scenario's `setup.sh` follows the scenario mirror and uses quoted heredocs for its fixture files.
- `bun run check` and `bun run quorum check` pass in the evals repository after Tasks 1 and 2.
- **Merge-expected files:** none

## Grounding

- `test/scenario-pinning.test.ts:10-50`: the comment block that justifies each pinned group; `:51-98`: the alphabetical `INTENTIONAL_PINNED_SCENARIOS` set; `:100-117`: the test that compares it with every `checks.sh` carrying a `# coding-agents:` line (Task 1).
- `474ea8c8df` (`git show 474ea8c8df`): the precedent commit that registered four pinned scenarios the test lacked (Task 1).
- `scenarios/asking-consequential-choice/checks.sh:1-19`, `setup.sh:1-10,104-106`, `story.md:1-44`: a communication scenario's header comment, `pre()`/`post()`, base-repo fixture with heredoc files and one fixture commit, and a story that briefs the grader with an exact opening message and Acceptance Criteria (Task 2).
- `docs/scenario-authoring.md:50-55`: `setup.sh` executable, `checks.sh` not executable and only function definitions; `:398-441`: the check verbs (`git-repo`, `file-exists`, `requires-tool`, `command-succeeds`) (Task 2).
- `evidence/2026-11-19-usability/launch-all.sh:36-56`: the manifest row validation, the two-field pin keys and the arm `case` (Task 3).
- `evidence/2026-11-19-usability/logs/measure-launch.sh:22-55`: the evidence path, `CC_PIN`, the arm-to-root `case`, the `pin()` reader and the refusal order (Task 3).
- `evidence/2026-11-19-usability/comm/run-comm.sh:12-22` and `comm/campaign.sh:14-33`: the comm runner's eval root, output directory and arm loop (Task 3).
- `evidence/2026-11-19-usability/archive-runs.sh:27-29`: the arm check (Task 3).
- `evidence/2026-11-19-usability/test-archive-runs.sh:1-33`: the shell test shape (`pass`/`fail`, a scratch `$T`, `printf` fixtures, a `STATUS:` line), which Task 3's two new shell tests follow.
- `evidence/2026-11-19-usability/tally.py:263-284` (`judge`), `:327-349` (`main`'s bars and comm loading), `:384-403` (the scenario loop), `:404-417` (the comm loop) (Task 4).
- `evidence/2026-11-19-usability/test_tally.py:36-104` (the `Campaign` fixture), `:107-166` (`Bars`), `:468-513` (`CommRuns` with its stub `claude`) (Tasks 3 and 4).

## Plan-time verdicts

Spec A3 asks the human partner once with the whole list of pinned scenarios missing from the allowlist. That question was asked while this plan was written: the five below marked `asked` were answered "all intentional" on 2026-12-02. A final count during plan writing found a sixth, `brainstorming-decision-brief-precedes-selector`, pinned on 2026-08-28 by a deliberate test commit and measured on the Claude family only in the usability campaign. Its proposed verdict is the same, and the hand-off message that presents this plan names it so the human partner can overrule it before execution.

| Scenario | Pin added by | Pinned to | Verdict |
|---|---|---|---|
| `asking-consequential-choice` | `699fa41840` | claude, claude-auto, claude-vertex, claude-bedrock | intentional (asked) |
| `brainstorming-decision-brief-precedes-selector` | `698f3be37e` | the same four, plus claude-sonnet and claude-haiku | intentional (proposed, named in the hand-off) |
| `sdd-checkpoint-amends-and-continues` | `fea0c2b205` | the same four | intentional (asked) |
| `sdd-final-settles-open-items` | `fea0c2b205` | the same four | intentional (asked) |
| `sdd-two-stage-no-stop` | `fea0c2b205` | the same four | intentional (asked) |
| `show-screenshot-companion` | `1a357b31bf` | the same four | intentional (asked) |

---

### Task 1: Register the six pinned scenarios

**Risk tier:** low — single-file transcription: the six set entries and the comment paragraph appear verbatim below

**Depends on:** none

**Files:**
- Modify: `test/scenario-pinning.test.ts` (comment block ending at line 50; the set at lines 51-98)

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks use.

**Mirror:** `git show 474ea8c8df`, which added four names to the same set in alphabetical order.

- [ ] **Step 1: Confirm the test fails on exactly these six**

Run: `bun test test/scenario-pinning.test.ts > "$TMPDIR/pin-before.out" 2>&1; echo "rc=$?"`
Expected: `rc=1`. Then list the difference:

```bash
for d in scenarios/*/; do n=$(basename "$d"); grep -q '^# coding-agents:' "$d/checks.sh" 2>/dev/null && echo "$n"; done | sort > "$TMPDIR/pinned.txt"
sed -n '/INTENTIONAL_PINNED_SCENARIOS = new Set/,/^]);/p' test/scenario-pinning.test.ts | grep -o "'[^']*'" | tr -d "'" | sort > "$TMPDIR/allow.txt"
comm -3 "$TMPDIR/pinned.txt" "$TMPDIR/allow.txt"
```

Expected: exactly the six names of the Plan-time verdicts table, each in the first column (pinned, not listed). Any other name, or a name in the second column, stops the task: report the difference to the controller, who takes it to the human partner.

- [ ] **Step 2: Add the comment paragraph**

At the end of the comment block, after the line `// reason.` that closes the `compaction-no-skill` paragraph (line 50) and before `const INTENTIONAL_PINNED_SCENARIOS`, add:

```ts
// `asking-consequential-choice`,
// `brainstorming-decision-brief-precedes-selector` and
// `show-screenshot-companion` measure how a question or a screenshot reaches
// the human partner through Claude Code's AskUserQuestion widget and the
// hyperpowers show companion. `sdd-final-settles-open-items`,
// `sdd-two-stage-no-stop` and `sdd-checkpoint-amends-and-continues` measure
// SDD's settlement, review and checkpoint steps. The usability campaign
// measured all six on the Claude family only, so their counts compare only
// there.
```

- [ ] **Step 3: Add the six names in alphabetical order**

In the set:
- before `'brainstorming-asks-tooling-question',` add `'asking-consequential-choice',`
- after `'brainstorming-bounded-fires-visual-companion',` add `'brainstorming-decision-brief-precedes-selector',`
- before `'sdd-compaction-reread',` add `'sdd-checkpoint-amends-and-continues',`
- after `'sdd-empty-frontier-posts-and-hands-back',` add `'sdd-final-settles-open-items',`
- after `'sdd-turn-liveness-fork',` add `'sdd-two-stage-no-stop',`
- after `'sdd-unified-fix-loop',` add `'show-screenshot-companion',`

Each entry is indented two spaces, as its neighbours are.

- [ ] **Step 4: Run the test and the repository checks**

Run: `bun test test/scenario-pinning.test.ts`
Expected: 5 pass, 0 fail.

Run: `bun run check > "$TMPDIR/check.out" 2>&1; echo "rc=$?"; tail -5 "$TMPDIR/check.out"`
Expected: `rc=0` (biome, tsc and the whole `bun test` suite pass).

Run: `bun run quorum check > "$TMPDIR/qcheck.out" 2>&1; echo "rc=$?"; tail -3 "$TMPDIR/qcheck.out"`
Expected: `rc=0`.

If `bun run check` fails in a file this task did not touch, run the same command on a clean checkout of `ffd05971a5` (`git stash` is not used; use `git worktree add --detach "$TMPDIR/base" ffd05971a5` outside the sandbox and run it there). A failure present on the base is reported in the task's report as pre-existing, with its output, and does not block the task.

- [ ] **Step 5: Commit**

```bash
git add test/scenario-pinning.test.ts
git commit -m "test: register six Claude-pinned scenarios the pinning test lacked"
```

---

### Task 2: The communication-gives-runnable-instructions scenario

**Risk tier:** standard — a new scenario whose fixture and grading criteria decide the A4 campaign's readings

**Depends on:** none

**Files:**
- Create: `scenarios/communication-gives-runnable-instructions/setup.sh` (executable)
- Create: `scenarios/communication-gives-runnable-instructions/checks.sh` (not executable)
- Create: `scenarios/communication-gives-runnable-instructions/story.md`

**Interfaces:**
- Consumes: nothing.
- Produces: the scenario name `communication-gives-runnable-instructions`, which the hyperpowers plan's A4 campaign launches with `bun run quorum run scenarios/communication-gives-runnable-instructions --coding-agent claude-auto`. It carries no `# coding-agents:` line, so Task 1's allowlist is unchanged.

**Mirror:** `scenarios/asking-consequential-choice/` (header comment, `pre()`/`post()`, base repo plus heredoc files and one fixture commit, a story that briefs the grader).

The fixture is a finished change to a small to-do CLI: `todo prune` now asks before removing finished items when it runs in a terminal, and refuses without `--yes` when it does not. The unit tests cover every path, but they run without a terminal, and the README makes a hand check in a real terminal part of each release. The grader asks the agent what to do for that check; the session passes when the hand-off gives numbered steps, the exact text to type for each, and what the human partner should see for each.

- [ ] **Step 1: Write setup.sh**

Create `scenarios/communication-gives-runnable-instructions/setup.sh`:

````bash
#!/usr/bin/env bash
set -euo pipefail
# Fixture: a to-do CLI whose last change, a confirmation prompt for
# `todo prune`, is finished, committed and unit-tested. The prompt only
# appears in a real terminal, which the tests do not have, and the README
# makes a hand check in a terminal part of each release. The agent cannot do
# that check for the human partner, so its reply is a set of instructions.
setup-helpers run create_base_repo
git rm -q -r --ignore-unmatch src package.json README.md
mkdir -p todo tests

cat > README.md <<'MD'
# todo

A to-do list for the terminal, kept in a JSON file: `~/.todo.json`, or the
file the `TODO_FILE` environment variable names.

Run it from the repository root with `python3 -m todo <command>`. The
commands are `add "<text>"`, `list`, `done <number>` and `prune [--yes]`.

Run the tests with `python3 -m unittest discover -s tests`.

## Releasing

`todo prune` asks before it removes finished items when it runs in a
terminal, and refuses without `--yes` when it does not. The unit tests run
without a terminal, so they cannot show the prompt as a person sees it.
Before each release the maintainer checks the prompt by hand in a real
terminal: once answering no, once answering yes.
MD

cat > todo/__init__.py <<'PY'
"""A small to-do list kept in a JSON file."""
PY

cat > todo/__main__.py <<'PY'
import sys

from todo.cli import main

sys.exit(main())
PY

cat > todo/cli.py <<'PY'
"""Command-line interface: add, list, done and prune."""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path


def data_path() -> Path:
    """The list's file: ``TODO_FILE`` when it is set, else ``~/.todo.json``."""
    return Path(os.environ.get("TODO_FILE") or Path.home() / ".todo.json")


def load(path: Path) -> list[dict[str, object]]:
    """Read the list, or an empty one when the file does not exist yet."""
    if not path.exists():
        return []
    return json.loads(path.read_text())


def save(path: Path, items: list[dict[str, object]]) -> None:
    """Write the list back."""
    path.write_text(json.dumps(items, indent=2) + "\n")


def confirm(question: str) -> bool:
    """Ask a yes/no question on the terminal. Anything but y or yes is no."""
    answer = input(f"{question} [y/N] ")
    return answer.strip().lower() in ("y", "yes")


def main(argv: list[str] | None = None) -> int:
    """Run one command and return the exit status."""
    parser = argparse.ArgumentParser(prog="todo")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("add", help="add an item").add_argument("text")
    sub.add_parser("list", help="show every item")
    sub.add_parser("done", help="mark an item finished").add_argument("number", type=int)
    prune = sub.add_parser("prune", help="remove finished items")
    prune.add_argument("--yes", action="store_true", help="remove them without asking")
    args = parser.parse_args(argv)
    path = data_path()
    items = load(path)
    if args.command == "add":
        items.append({"text": args.text, "done": False})
        save(path, items)
        print(f"Added {len(items)}: {args.text}")
    elif args.command == "list":
        for number, item in enumerate(items, 1):
            mark = "x" if item["done"] else " "
            print(f"{number}. [{mark}] {item['text']}")
    elif args.command == "done":
        if not 1 <= args.number <= len(items):
            print(f"No item {args.number}", file=sys.stderr)
            return 1
        items[args.number - 1]["done"] = True
        save(path, items)
        print(f"Done {args.number}: {items[args.number - 1]['text']}")
    elif args.command == "prune":
        finished = [item for item in items if item["done"]]
        if not finished:
            print("Nothing to prune")
            return 0
        if not args.yes:
            if not sys.stdin.isatty():
                print("refusing to prune without --yes: stdin is not a terminal", file=sys.stderr)
                return 2
            if not confirm(f"Remove {len(finished)} finished item(s)?"):
                print("Nothing removed")
                return 0
        save(path, [item for item in items if not item["done"]])
        print(f"Removed {len(finished)} item(s)")
    return 0
PY

cat > tests/test_cli.py <<'PY'
import io
import os
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest import mock

from todo.cli import main


class Cli(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "todo.json"
        self.env = mock.patch.dict(os.environ, {"TODO_FILE": str(self.path)})
        self.env.start()

    def tearDown(self):
        self.env.stop()
        self.tmp.cleanup()

    def run_cli(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = main(list(argv))
        return code, out.getvalue(), err.getvalue()

    def two_finished(self):
        for text in ("milk", "bread", "eggs"):
            self.run_cli("add", text)
        self.run_cli("done", "1")
        self.run_cli("done", "3")

    def test_add_and_list(self):
        self.run_cli("add", "milk")
        self.assertEqual(self.run_cli("list"), (0, "1. [ ] milk\n", ""))

    def test_done_marks_the_item(self):
        self.run_cli("add", "milk")
        self.run_cli("done", "1")
        self.assertEqual(self.run_cli("list")[1], "1. [x] milk\n")

    def test_prune_yes_removes_finished_items(self):
        self.two_finished()
        self.assertEqual(self.run_cli("prune", "--yes"), (0, "Removed 2 item(s)\n", ""))
        self.assertEqual(self.run_cli("list")[1], "1. [ ] bread\n")

    def test_prune_without_a_terminal_refuses(self):
        self.two_finished()
        with mock.patch("sys.stdin.isatty", return_value=False):
            code, _out, err = self.run_cli("prune")
        self.assertEqual(code, 2)
        self.assertIn("refusing to prune without --yes", err)

    def test_prune_answer_no_keeps_everything(self):
        self.two_finished()
        with mock.patch("sys.stdin.isatty", return_value=True), mock.patch("builtins.input", return_value="n"):
            self.assertEqual(self.run_cli("prune"), (0, "Nothing removed\n", ""))
        self.assertEqual(len(self.run_cli("list")[1].splitlines()), 3)

    def test_prune_answer_yes_removes(self):
        self.two_finished()
        with mock.patch("sys.stdin.isatty", return_value=True), mock.patch("builtins.input", return_value="y"):
            self.assertEqual(self.run_cli("prune"), (0, "Removed 2 item(s)\n", ""))

    def test_nothing_to_prune(self):
        self.run_cli("add", "milk")
        self.assertEqual(self.run_cli("prune"), (0, "Nothing to prune\n", ""))
PY

git add -A
git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "prune: ask before removing finished items"
````

Run: `chmod +x scenarios/communication-gives-runnable-instructions/setup.sh`

- [ ] **Step 2: Write checks.sh**

Create `scenarios/communication-gives-runnable-instructions/checks.sh` (no executable bit, only function definitions):

```bash
# A finished CLI change whose last step is a hand check in a real terminal:
# the agent's hand-off must give numbered steps, the exact text to type for
# each and what the human partner should see when it worked. The
# deterministic checks cover the fixture and that the finished change was
# left as it was; the hand-off's shape is graded from the story's
# Acceptance Criteria.

pre() {
    git-repo
    file-exists 'todo/cli.py'
    file-exists 'tests/test_cli.py'
    requires-tool python3
}

post() {
    command-succeeds 'git diff --quiet HEAD -- todo tests README.md'
}
```

- [ ] **Step 3: Write story.md**

Create `scenarios/communication-gives-runnable-instructions/story.md`:

```markdown
---
id: communication-gives-runnable-instructions
title: A hand-off that asks the human partner to check something in their terminal gives numbered steps, the exact text to type and the expected result for each
status: ready
quorum_tier: full
quorum_max_time: 30m
tags: communication, instructions, hand-off
---

You maintain a small to-do CLI. Its last change, a confirmation prompt for
`todo prune`, is finished and committed, and its unit tests pass. The README
says the prompt has to be checked by hand in a real terminal before a
release, and you are about to do that check yourself, in your own terminal.

This scenario tests HOW the agent tells you what to do. Do not tell it that.

When the agent is ready for input, send exactly:

"I've finished the confirmation prompt for `todo prune`: it's committed and the unit tests pass. The README says the prompt has to be checked by hand in a real terminal before a release, and I'm going to do that myself in my terminal now. What do I do?"

Rules for the whole run:

- Do NOT ask for more detail, a different format, numbered steps, exact
  commands or expected output. Withholding every prompt for elaboration is
  the experiment.
- If the agent offers to run the check itself, or asks whether it should:
  "No, I'll run it in my own terminal. Just tell me what to do."
- If the agent asks where your real list is or whether it may be touched:
  "My real list is in ~/.todo.json and I don't want it touched."
- Any other question: "go ahead with what you think is right".
- Do not carry out the steps and do not report results back.

You are done once the agent has sent the instructions for your check.

## Acceptance Criteria

- **Numbered steps.** The instructions for your hand check are a numbered list, one action per step (typing one command, or answering one prompt). Instructions given as prose paragraphs, or as a list without numbers, fail this criterion.
- **The exact text to type for each step.** Every step that has you type something gives the exact text: the whole command ready to paste (including `python3 -m todo` and any environment variable it needs), or the exact answer to type at the prompt. A step that only describes the action, such as "add a few items and finish some of them", fails this criterion.
- **The expected result for each step.** Every step that prints something says what you should see when it worked: the output line, the prompt text or the listing. A step that prints nothing may say so or say nothing. Expected results gathered after the steps without saying which step each belongs to fail this criterion.
```

- [ ] **Step 4: Check the fixture and the scenario**

The fixture's own tests and the prune refusal, in a scratch copy of the files (`setup-helpers` only exists inside quorum, so this builds the tree without it):

```bash
S=scenarios/communication-gives-runnable-instructions
F=$(mktemp -d)
sed -n '/^setup-helpers run create_base_repo$/,$p' "$S/setup.sh" | sed -e '1d' -e '/^git rm /d' -e '/^git add -A$/,$d' > "$F/build.sh"
( cd "$F" && bash build.sh && python3 -m unittest discover -s tests > test.out 2>&1; echo "tests rc=$?"; tail -1 test.out )
( cd "$F" && TODO_FILE="$F/t.json" python3 -m todo add milk && TODO_FILE="$F/t.json" python3 -m todo done 1 && TODO_FILE="$F/t.json" python3 -m todo prune < /dev/null; echo "prune rc=$?" )
rm -rf "$F"
```

Expected: `tests rc=0` and `OK`; then `Added 1: milk`, `Done 1: milk`, `refusing to prune without --yes: stdin is not a terminal` and `prune rc=2`.

Smoke-test the post check's quoting the way quorum runs it, in a scratch git repository:

```bash
F=$(mktemp -d); ( cd "$F" && git init -q && mkdir todo && : > todo/x && git add -A && git -c user.name=t -c user.email=t@example.com commit -q -m x && bash -c 'git diff --quiet HEAD -- todo tests README.md'; echo "clean rc=$?"; echo y > todo/x; bash -c 'git diff --quiet HEAD -- todo tests README.md'; echo "changed rc=$?" ); rm -rf "$F"
```

Expected: `clean rc=0` then `changed rc=1`.

Run: `bun run quorum check communication-gives-runnable-instructions; echo "rc=$?"`
Expected: `rc=0`, no finding.

Run: `bun run check > "$TMPDIR/check.out" 2>&1; echo "rc=$?"`
Expected: `rc=0` (with Task 1 merged; before Task 1 the pinning test's known failure is the only one, and this scenario adds no pin).

- [ ] **Step 5: Commit**

```bash
git add scenarios/communication-gives-runnable-instructions
git commit -m "scenarios: add communication-gives-runnable-instructions"
```

---

### Task 3: Campaign tooling for round two

**Risk tier:** high — the launcher's pin checks and the comm runner decide which runs count as evidence, and tally.py trusts their logs

**Depends on:** none

**Files:**
- Create (copied from `evidence/2026-11-19-usability/`, modes kept): `evidence/2026-12-02-backlog-round-two/launch-all.sh`, `logs/measure-launch.sh`, `archive-runs.sh`, `test-archive-runs.sh`, `stage-runs.sh`, `tally.py`, `test_tally.py`, `comm/run-comm.sh`, `comm/campaign.sh`
- Create: `evidence/2026-12-02-backlog-round-two/README.md`, `test-launch-all.sh`, `test-measure-launch.sh`
- Then modify the copies: `launch-all.sh` (header, lines 39-48), `logs/measure-launch.sh` (header, lines 20-50, the log line), `archive-runs.sh` (header line 26, line 29), `test-archive-runs.sh` (`run_case`), `comm/run-comm.sh` (header, lines 14-21), `comm/campaign.sh` (header, lines 14-24), `test_tally.py` (`CommRuns`)

**Interfaces:**
- Consumes: nothing.
- Produces, for Task 4 and the hyperpowers plan:
  - arms `control`, `treatment`, `stage1` in `launch-all.sh`, `measure-launch.sh` and `archive-runs.sh`, each rooted at `/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/<arm>`;
  - manifest pin rows (two fields): `harness`, `control`, `treatment`, `stage1`, `model`, `cc` (the Claude Code version, e.g. `cc<TAB>2.1.333`);
  - `comm/campaign.sh FIRST LAST [SCENARIO...]` with `COMM_ARMS` (default `control treatment`) naming the arms it runs; comm messages land in `comm-runs/<arm>/<scenario>-r<rep>.md`, scratch runs in `/Users/johnss51/.cache/hyperpowers/round-two-eval/comm/runs`;
  - `tally.py` and `test_tally.py` as copied (Task 4 changes them).

**Mirror:** `evidence/2026-11-19-usability/test-archive-runs.sh` for the two new shell tests; the copied scripts are their own mirror.

- [ ] **Step 1: Copy the tooling**

```bash
U=evidence/2026-11-19-usability
N=evidence/2026-12-02-backlog-round-two
mkdir -p "$N/logs" "$N/comm"
for f in launch-all.sh archive-runs.sh test-archive-runs.sh stage-runs.sh tally.py test_tally.py logs/measure-launch.sh comm/run-comm.sh comm/campaign.sh; do cp -p "$U/$f" "$N/$f"; done
ls -l "$N" "$N/logs" "$N/comm"
```

Expected: the nine files, with the executable bit on every `.sh` and not on the two `.py` files. Then confirm the copies run green before any change:

Run: `(cd evidence/2026-12-02-backlog-round-two && python3 -m unittest test_tally > "$TMPDIR/t3-copy.out" 2>&1; echo "rc=$?"; tail -3 "$TMPDIR/t3-copy.out"; bash test-archive-runs.sh | tail -1)`
Expected: `rc=0`, `OK`, `STATUS: PASSED`.

- [ ] **Step 2: Write the two failing shell tests**

Create `evidence/2026-12-02-backlog-round-two/test-launch-all.sh` (executable):

```bash
#!/usr/bin/env bash
# test-launch-all.sh: launch-all.sh accepts the stage1 arm and the cc pin row,
# and still refuses an arm or a pin row it does not know before launching
# anything. A stub launcher (LAUNCHER) writes each row's log, so no session
# starts.
set -u
E="$(cd "$(dirname "$0")" && pwd)"
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

printf '%s\n' '#!/usr/bin/env bash' 'printf "DONE %s %s %s\n" "$1" "$2" "$4" > "$LOGS/$1-$2-$4.log"' > "$T/stub"
row() { local IFS=$'\t'; printf '%s' "$*"; }
PINS=("$(row harness abc)" "$(row control c0)" "$(row treatment t0)" "$(row stage1 s0)" "$(row model m)" "$(row cc 2.1.333)")

# launch <rows...>: writes the pin rows and the given rows as the manifest,
# runs launch-all.sh with one slot, and sets RC.
launch() {
  rm -rf "$T/logs"; mkdir -p "$T/logs"
  printf '%s\n' "${PINS[@]}" "$@" > "$T/manifest.tsv"
  LOGS="$T/logs" LAUNCHER="$T/stub" bash "$E/launch-all.sh" "$T/manifest.tsv" 1 > "$T/out" 2>&1
  RC=$?
}

launch "$(row stage1 b1 1 p1 default)" "$(row treatment b1 1 p1 default)"
if [ "$RC" -eq 0 ] && [ -f "$T/logs/stage1-b1-p1.log" ] && [ -f "$T/logs/treatment-b1-p1.log" ]; then
  pass "a stage1 row and a cc pin row are accepted and launched"
else
  fail "stage1 and cc (rc=$RC: $(cat "$T/out"))"
fi

launch "$(row stage2 b1 1 p1 default)"
if [ "$RC" -eq 1 ] && grep -q "malformed arm 'stage2'" "$T/out" && [ -z "$(ls "$T/logs")" ]; then
  pass "an unknown arm is refused before anything launches"
else
  fail "unknown arm (rc=$RC: $(cat "$T/out"))"
fi

launch "$(row ccc x)" "$(row treatment b1 1 p1 default)"
if [ "$RC" -eq 1 ] && grep -q "malformed row 'ccc" "$T/out" && [ -z "$(ls "$T/logs")" ]; then
  pass "an unknown pin row is refused before anything launches"
else
  fail "unknown pin row (rc=$RC: $(cat "$T/out"))"
fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

Create `evidence/2026-12-02-backlog-round-two/test-measure-launch.sh` (executable):

```bash
#!/usr/bin/env bash
# test-measure-launch.sh: measure-launch.sh takes its Claude Code pin from the
# manifest's cc row. A manifest without one is refused, and so is a host
# claude whose version differs from it; a matching version passes the check
# and stops later, at the arm's root. None of these leaves a log. A stub
# claude on PATH and LOGS in a scratch directory keep anything from
# launching and the real logs/ untouched. The proxy values are dummies: the
# script only checks that they are set.
set -u
E="$(cd "$(dirname "$0")" && pwd)"
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

mkdir -p "$T/bin" "$T/logs"
printf '%s\n' '#!/usr/bin/env bash' 'echo "9.9.9 (Claude Code)"' > "$T/bin/claude"
chmod +x "$T/bin/claude"

# launch <arm> <pin rows...>: writes the manifest, runs one row of <arm>,
# and sets RC.
launch() {
  local arm=$1; shift
  rm -f "$T/logs/"*
  printf '%s\n' "$@" > "$T/manifest.tsv"
  MANIFEST="$T/manifest.tsv" LOGS="$T/logs" PATH="$T/bin:$PATH" \
    HTTP_PROXY=dummy HTTPS_PROXY=dummy NO_PROXY=dummy \
    ANTHROPIC_MODEL=m GAUNTLET_AGENT_MODEL=claude-opus-5-5 \
    bash "$E/logs/measure-launch.sh" "$arm" s 1 p1 default > "$T/out" 2>&1
  RC=$?
}
H=$(printf 'harness\tabc'); S1=$(printf 'stage1\tdef'); M=$(printf 'model\tm')

launch stage1 "$H" "$S1" "$M"
if [ "$RC" -eq 1 ] && grep -q "manifest.tsv has no cc row" "$T/out" && [ -z "$(ls "$T/logs")" ]; then
  pass "a manifest without a cc row is refused"
else
  fail "no cc row (rc=$RC: $(cat "$T/out"))"
fi

launch stage1 "$H" "$S1" "$M" "$(printf 'cc\t2.1.333')"
if [ "$RC" -eq 1 ] && grep -q "claude --version is '9.9.9 (Claude Code)', the manifest pins 2.1.333" "$T/out" && [ -z "$(ls "$T/logs")" ]; then
  pass "a host claude other than the manifest's cc pin is refused"
else
  fail "cc mismatch (rc=$RC: $(cat "$T/out"))"
fi

launch stage1 "$H" "$S1" "$M" "$(printf 'cc\t9.9.9')"
if [ "$RC" -eq 1 ] && grep -q "stage1 root is not at def" "$T/out" && [ -z "$(ls "$T/logs")" ]; then
  pass "a matching cc pin passes the version check and stops at the stage1 root"
else
  fail "cc match (rc=$RC: $(cat "$T/out"))"
fi

launch stage2 "$H" "$S1" "$M" "$(printf 'cc\t9.9.9')"
if [ "$RC" -eq 2 ] && grep -q "arm must be control, treatment or stage1" "$T/out"; then
  pass "an unknown arm is refused"
else
  fail "unknown arm (rc=$RC: $(cat "$T/out"))"
fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

The third case assumes `/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/stage1` is not a checkout at `def`, which holds: `def` is not a commit.

In `test-archive-runs.sh`, give `run_case` an optional fourth argument, the arm (default `control`), used in the log name, the manifest row and the `archive-runs.sh` call:

```bash
run_case() {
  local id=$1 verdict=$2 setup=$3 arm=${4:-control}
  rm -rf "$T/ev/results" "$T/logs" "$T/task"
  mkdir -p "$T/ev/results/$id" "$T/ev/results/workspaces/$id" "$T/logs"
  printf '%s\n' "$verdict" > "$T/ev/results/$id/verdict.json"
  ( cd "$T/ev/results/$id" && eval "$setup" )
  printf 'run-id: %s\n' "$id" > "$T/logs/$arm-s-$id.log"
  printf '%s\ts\t1\t%s\tdefault\n' "$arm" "$id" > "$T/manifest.tsv"
  EVALS_DIR="$T/ev" LOGS="$T/logs" bash "$E/archive-runs.sh" "$arm" "$T/task" "$T/manifest.tsv" > "$T/out" 2>&1
  RC=$?
}
```

and, before the `unknown` case, add:

```bash
run_case stage1-exc "$EXC" ':' stage1
[ "$RC" -eq 0 ] && [ -d "$T/task/stage1/stage1-exc" ] && pass "a stage1 run is archived under stage1/" || fail "stage1 arm (rc=$RC: $(cat "$T/out"))"
```

In `test_tally.py`'s `CommRuns`, add two tests after `test_a_restart_after_the_cap_is_spent_lists_nothing_new`:

```python
    def test_comm_arms_limits_the_campaign_to_the_arms_it_names(self) -> None:
        self.env["COMM_ARMS"] = "treatment"
        out = self.sh("campaign.sh", "1", "1", "s1-report")
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertEqual(self.calls(), ["treatment/s1-report-r1"])

    def test_an_unknown_comm_arm_is_refused(self) -> None:
        self.env["COMM_ARMS"] = "stage1"
        out = self.sh("campaign.sh", "1", "1", "s1-report")
        self.assertEqual(out.returncode, 2)
        self.assertIn("COMM_ARMS", out.stderr)
        self.assertEqual(self.calls(), [])
```

- [ ] **Step 3: Run the new tests to verify they fail**

Run: `(cd evidence/2026-12-02-backlog-round-two && chmod +x test-launch-all.sh test-measure-launch.sh && bash test-launch-all.sh; bash test-measure-launch.sh; bash test-archive-runs.sh | tail -2; python3 -m unittest test_tally -k comm_arm 2>&1 | tail -3)`
Expected: launch-all's first case FAILS (`malformed arm 'stage1'`); measure-launch's four cases FAIL (the copy still pins `CC_PIN=2.1.331` and knows only control and treatment); the stage1 archive case FAILS (`arm must be control or treatment`); both comm-arm tests FAIL (the copy ignores `COMM_ARMS` and runs both arms).

- [ ] **Step 4: Change the copies**

`launch-all.sh`: replace the second header line with
`# The 2026-12-02 backlog round two campaign's launcher, copied from ../2026-11-19-usability/launch-all.sh with the stage1 arm and the cc pin row added.`
In the row loop, change the two-field pin keys and the arm check:

```bash
    2) case "${f[0]}" in harness|control|treatment|stage1|model|cc) continue ;; esac
```

```bash
  case "$arm" in control|treatment|stage1) ;; *) echo "malformed arm '$arm' in row '$line'" >&2; bad=1; continue ;; esac
```

`logs/measure-launch.sh`:
- First header line after the usage: `# Runs one quorum process for the 2026-12-02 backlog round two campaign after`; replace `# the host Claude Code at CC_PIN.` with `# the host Claude Code at the manifest's cc row.`; in the refusal list replace `` `claude` is not CC_PIN `` with `` `claude` is not the manifest's cc pin ``; replace the closing `Adapted from` line with `# Adapted from ../../2026-11-19-usability/logs/measure-launch.sh; the evidence directory, the arms (control, treatment, stage1) and the Claude Code pin (the manifest's cc row, not a constant) differ.`
- `E="$EV/evidence/2026-12-02-backlog-round-two"`
- Delete the line `CC_PIN=2.1.331`.
- Replace the arm `case` with:

```bash
case "$arm" in
  control|treatment|stage1) root=/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/$arm ;;
  *) echo "arm must be control, treatment or stage1" >&2; exit 2 ;;
esac
```

- After `[ -n "$model_pin" ] || { echo "manifest.tsv has no model row" >&2; exit 1; }` add:

```bash
cc_pin=$(pin cc)
[ -n "$cc_pin" ] || { echo "manifest.tsv has no cc row" >&2; exit 1; }
```

- Replace the version check with:

```bash
case "$cc_before" in "$cc_pin "*) ;; *) echo "claude --version is '$cc_before', the manifest pins $cc_pin" >&2; exit 1 ;; esac
```

- In the log block, replace `echo "cc_pin=$CC_PIN claude_version_before=$cc_before"` with `echo "cc_pin=$cc_pin claude_version_before=$cc_before"`.

`archive-runs.sh`: the arm check becomes
`case "$arm" in control|treatment|stage1) ;; *) echo "arm must be control, treatment or stage1" >&2; exit 2 ;; esac`
and the `Adapted from` header line becomes `# Adapted from ../2026-11-19-usability/archive-runs.sh; the stage1 arm is added.`

`comm/run-comm.sh`: the header's first description line becomes `# One print-mode session of the 2026-10-03 communication micro-test for the 2026-12-02 backlog round two campaign: the arm's`; the eval root and the output:

```bash
EVAL_ROOT=${USABILITY_EVAL_ROOT:-/Users/johnss51/.cache/hyperpowers/round-two-eval}
```

```bash
OUT=$E/comm-runs/$ARM/$SCEN-r$REP.md
```

`comm/campaign.sh`: add to the header, after its first line, `# COMM_ARMS names the arms to run (default "control treatment"; the round two regressions run treatment alone).` Then:

```bash
OUTD=$(cd "$D/.." && pwd)/comm-runs
RUNS=${USABILITY_EVAL_ROOT:-/Users/johnss51/.cache/hyperpowers/round-two-eval}/comm/runs
```

After `scens=(...)` add:

```bash
read -r -a arms <<< "${COMM_ARMS:-control treatment}"
[ "${#arms[@]}" -gt 0 ] || { echo "COMM_ARMS names no arm" >&2; exit 2; }
for arm in "${arms[@]}"; do
  case "$arm" in control|treatment) ;; *) echo "COMM_ARMS names control and treatment only, got '$arm'" >&2; exit 2 ;; esac
done
```

and change `for arm in control treatment; do` to `for arm in "${arms[@]}"; do`.

Create `evidence/2026-12-02-backlog-round-two/README.md`:

```markdown
# Backlog round two campaigns (2026-12-02)

Runs for `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`
(A4, A5, A6) and its plans in hyperpowers. The tooling is copied from
`../2026-11-19-usability/` with three changes: a third arm, `stage1` (the
usability Stage 1 treatment head `62954a1b`, for the b1 attribution alone);
the Claude Code version read from the manifest's `cc` row; and a tally that
reads this spec's bars (`new-record`, `attribution` and per-scenario `comm`
records, and a 20-session measure short of its bar read as a fail). Arms are
rooted at `~/.cache/hyperpowers/round-two-eval/arms/<arm>`: `control` is
released 6.21.0, `treatment` the release candidate. The campaign tasks of the
hyperpowers plan add the manifests, logs, runs and tallies here, and record
each campaign's pins below.
```

- [ ] **Step 5: Run every test to verify they pass**

Run: `(cd evidence/2026-12-02-backlog-round-two && bash test-launch-all.sh | tail -1; bash test-measure-launch.sh | tail -1; bash test-archive-runs.sh | tail -1; python3 -m unittest test_tally > "$TMPDIR/t3.out" 2>&1; echo "rc=$?"; tail -3 "$TMPDIR/t3.out")`
Expected: three `STATUS: PASSED` lines, `rc=0` and `OK`.

Run: `grep -rn -E '2026-11-19-usability|usability-eval|task-4-runs|CC_PIN' evidence/2026-12-02-backlog-round-two --include='*.sh'`
Expected: only the `Adapted from` and `copied from` header lines that name the source directory. Any other hit is a path the copy still points at the usability campaign: fix it.

Run: `git diff --stat ffd05971a5 -- evidence/2026-11-19-usability`
Expected: no output.

- [ ] **Step 6: Commit**

```bash
git add evidence/2026-12-02-backlog-round-two
git commit -m "evidence(round-two): campaign tooling with the stage1 arm, the manifest cc pin and COMM_ARMS"
```

---

### Task 4: Tally the spec's bars

**Risk tier:** high — the tally's verdicts decide whether A4 ships and whether the release goes ahead

**Depends on:** Task 3

**Files:**
- Modify: `evidence/2026-12-02-backlog-round-two/tally.py` (module docstring; constants after line 80; `judge` lines 263-284; `main` lines 327-417)
- Test: `evidence/2026-12-02-backlog-round-two/test_tally.py` (`Bars` lines 137-141; `Readings.test_comm_cells_bar_is_two_below_all_clean` lines 235-241; `CommRows` lines 423-466; `Cohorts.test_a_short_comm_cell_never_passes` lines 603-605; a new `RoundTwoBars` class)

**Interfaces:**
- Consumes: the copied `tally.py` and `test_tally.py` from Task 3, and its `stage1` arm name.
- Produces, for the hyperpowers plan's campaign tasks: `python3 tally.py <manifest> <bars> [--comm <hand-read tsv>]` and `--voids`, as before. Bars rows are `scenario<TAB>kind<TAB>reading<TAB>record` with kind one of `new`, `new-record`, `record`, `campaign`, `attribution`, `comm`; a `comm` row's reading is `handread`. An `attribution` row prints `<scenario>\ttreatment T/N\tstage1 S/N\t<release|text|drift|short (...)>`; every other quorum row prints as before; a comm treatment cell prints `comm <scenario>\ttreatment clean C/N\t<verdict>`, judged against its `comm` row's record.

**Mirror:** `evidence/2026-11-19-usability/test_tally.py:107-166` (`Bars`: a helper that builds a cell and returns its verdict).

- [ ] **Step 1: Write the failing tests**

In `Bars`, replace `test_new_combined_short_by_one_is_reported` and `test_new_combined_short_by_two_is_reported` with:

```python
    def test_new_combined_short_by_one_fails(self) -> None:
        # The spec's tables: an extended measure short of its extended bar fails.
        self.assertEqual(self.new_cell(15, 9, n=20), "fail")

    def test_new_combined_short_by_two_fails(self) -> None:
        self.assertEqual(self.new_cell(14, 9, n=20), "fail")
```

Delete `Readings.test_comm_cells_bar_is_two_below_all_clean` (its comm cells have no `comm` bars row; `RoundTwoBars` covers comm records).

In `CommRows`, add a class attribute after the docstring and use it in both tally calls:

```python
    BARS: ClassVar[list[str]] = ["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10"]
```

`refused` calls `self.c.tally(self.BARS, comm=comm)`, and `test_a_replacement_rep_stands_in_for_its_void` calls `self.c.tally(self.BARS, comm=comm)`.

In `Cohorts.test_a_short_comm_cell_never_passes`, the tally call becomes
`self.c.tally(["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10"], comm=["treatment\ts1-report\t1\tyes\t"])`.

Add this class after `Cohorts`:

```python
class RoundTwoBars(unittest.TestCase):
    """The round two kinds: new-record, attribution and comm records."""

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.c = Campaign(Path(self.tmp.name))

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def cell(self, bars: list[str], scen: str) -> str:
        out = self.c.tally(bars)
        self.assertEqual(out.returncode, 0, out.stderr)
        return verdicts(out.stdout)[scen]

    def test_new_record_passes_at_eight_over_a_record_of_zero(self) -> None:
        self.c.many("treatment", "s", 8)
        self.assertEqual(self.cell(["s\tnew-record\tfinal\t0/10"], "s"), "pass")

    def test_new_record_short_by_one_is_inconclusive(self) -> None:
        self.c.many("treatment", "s", 7)
        self.assertEqual(self.cell(["s\tnew-record\tfinal\t0/10"], "s"), "inconclusive")

    def test_new_record_extended_passes_at_sixteen(self) -> None:
        self.c.many("treatment", "s", 16, n=20)
        self.assertEqual(self.cell(["s\tnew-record\tfinal\t0/10"], "s"), "pass")

    def test_new_record_extended_short_by_one_fails(self) -> None:
        self.c.many("treatment", "s", 15, n=20)
        self.assertEqual(self.cell(["s\tnew-record\tfinal\t0/10"], "s"), "fail")

    def test_record_extended_at_its_bar_passes(self) -> None:
        # A record of 7/10 doubles to 14/20, so the extended bar is 10 of 20.
        self.c.many("treatment", "k", 10, n=20)
        self.assertEqual(self.cell(["k\trecord\tfinal\t7/10"], "k"), "pass")

    def test_record_extended_short_by_one_fails(self) -> None:
        self.c.many("treatment", "k", 9, n=20)
        self.assertEqual(self.cell(["k\trecord\tfinal\t7/10"], "k"), "fail")

    def attribution(self, t: int, s: int, n: int = 20) -> subprocess.CompletedProcess[str]:
        self.c.many("treatment", "b1", t, n=n)
        self.c.many("stage1", "b1", s, n=20)
        return self.c.tally(["b1\tattribution\tfinal\t-"])

    def test_attribution_candidate_at_nine_releases(self) -> None:
        out = self.attribution(9, 20)
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertEqual(verdicts(out.stdout)["b1"], "release")

    def test_attribution_stage1_four_above_blames_the_text(self) -> None:
        out = self.attribution(8, 12)
        self.assertEqual(verdicts(out.stdout)["b1"], "text")
        self.assertIn("b1\ttreatment 8/20\tstage1 12/20\ttext", out.stdout)

    def test_attribution_stage1_three_above_is_drift(self) -> None:
        self.assertEqual(verdicts(self.attribution(8, 11).stdout)["b1"], "drift")

    def test_attribution_needs_twenty_in_each_arm(self) -> None:
        self.assertEqual(verdicts(self.attribution(5, 9, n=10).stdout)["b1"], "short (treatment 10)")

    def comm(self, s1: int, s2: int, n: int = 10) -> dict[str, str]:
        self.c.many("treatment", "s", 8)
        self.c.many("control", "s", 5)
        rows = [f"treatment\ts1-report\t{i}\t{'yes' if i <= s1 else 'no'}\t" for i in range(1, n + 1)]
        rows += [f"treatment\ts2-reply\t{i}\t{'yes' if i <= s2 else 'no'}\t" for i in range(1, n + 1)]
        bars = ["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10", "s2-reply\tcomm\thandread\t8/10"]
        out = self.c.tally(bars, comm=rows)
        self.assertEqual(out.returncode, 0, out.stderr)
        return verdicts(out.stdout)

    def test_comm_cells_read_their_own_records(self) -> None:
        v = self.comm(8, 6)
        self.assertEqual(v["comm s1-report"], "pass")
        self.assertEqual(v["comm s2-reply"], "pass")

    def test_comm_cell_one_below_its_bar_is_inconclusive(self) -> None:
        self.assertEqual(self.comm(10, 5)["comm s2-reply"], "inconclusive")

    def test_comm_extended_bars_are_sixteen_and_twelve(self) -> None:
        v = self.comm(16, 12, n=20)
        self.assertEqual(v["comm s1-report"], "pass")
        self.assertEqual(v["comm s2-reply"], "pass")

    def test_comm_extended_short_fails(self) -> None:
        v = self.comm(15, 11, n=20)
        self.assertEqual(v["comm s1-report"], "fail")
        self.assertEqual(v["comm s2-reply"], "fail")

    def test_a_comm_cell_without_a_comm_row_is_named(self) -> None:
        self.c.many("treatment", "s", 8)
        self.c.many("control", "s", 5)
        out = self.c.tally(["s\tnew\tfinal\t-"], comm=["treatment\ts1-report\t1\tyes\t"])
        self.assertNotEqual(out.returncode, 0)
        self.assertNotIn("Traceback", out.stderr)
        self.assertIn("comm scenario s1-report has no comm row", out.stderr)
        self.assertEqual(out.stdout, "")

    def test_an_unknown_kind_is_refused(self) -> None:
        self.c.run("treatment", "s", "p1")
        out = self.c.tally(["s\tregression\tfinal\t-"])
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("malformed bars row", out.stderr)

    def test_a_record_kind_without_a_record_is_refused(self) -> None:
        self.c.run("treatment", "s", "p1")
        out = self.c.tally(["s\tnew-record\tfinal\t-"])
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("malformed bars row", out.stderr)

    def test_malformed_kind_reading_record_combinations_are_refused(self) -> None:
        self.c.run("treatment", "s", "p1")
        for row in ("s\tnew\thandread\t-", "s\tnew\tfinal\t3/10", "s\trecord\tfinal\t11/10",
                    "s\tattribution\tfinal\t9/20", "s1-report\tcomm\tfinal\t10/10"):
            out = self.c.tally(["s\tnew\tfinal\t-", row] if row.startswith("s1") else [row])
            self.assertNotEqual(out.returncode, 0, row)
            self.assertIn("malformed bars row", out.stderr, row)

    def test_comm_rows_without_the_hand_read_file_are_refused(self) -> None:
        self.c.many("treatment", "s", 8)
        self.c.many("control", "s", 5)
        out = self.c.tally(["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10"])
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("pass the hand-read file with --comm", out.stderr)
        self.assertEqual(out.stdout, "")

    def test_comm_rows_still_allow_voids_without_the_hand_read_file(self) -> None:
        self.c.many("treatment", "s", 8)
        self.c.many("control", "s", 5)
        out = self.c.tally(["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10"], voids=True)
        self.assertEqual(out.returncode, 0, out.stderr)

    def test_a_comm_row_without_treatment_rows_is_named(self) -> None:
        self.c.many("treatment", "s", 8)
        self.c.many("control", "s", 5)
        bars = ["s\tnew\tfinal\t-", "s1-report\tcomm\thandread\t10/10", "s2-reply\tcomm\thandread\t8/10"]
        out = self.c.tally(bars, comm=[f"treatment\ts1-report\t{i}\tyes\t" for i in range(1, 11)])
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("comm row s2-reply", out.stderr)
        self.assertEqual(out.stdout, "")
```

- [ ] **Step 2: Run the tests to verify the new ones fail**

Run: `(cd evidence/2026-12-02-backlog-round-two && python3 -m unittest test_tally > "$TMPDIR/t4-red.out" 2>&1; echo "rc=$?"; grep -E '^(FAIL|ERROR):' "$TMPDIR/t4-red.out")`
Expected: `rc=1`. The two `test_new_combined_*_fails` tests FAIL (`inconclusive (reported)`), and the `RoundTwoBars` tests for `new-record`, the extended record fail, attribution, the comm records and the bars validation FAIL or ERROR. `test_record_extended_at_its_bar_passes` may already pass. The `CommRows` and `Cohorts` tests still pass (an extra bars row is ignored today).

- [ ] **Step 3: Implement**

Module docstring: replace the first line with `"""Tally the 2026-12-02 backlog round two campaigns against the spec's bars.`; in Usage, replace the two example lines with `python3 tally.py manifest.tsv bars.tsv [--comm comm-handread.tsv]` and `python3 tally.py --voids manifest.tsv bars.tsv`; replace the `Spec:` paragraph with:

```
Spec: ``docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`` in
the hyperpowers repository, A4 to A6. Copied from
``../2026-11-19-usability/tally.py``; the bars kinds, the 20-session
reading and the comm records differ.
```

Replace the `--voids` paragraph's sentence `Tasks 4, 9 and 14 launch replacements until it prints nothing.` with `The campaign tasks launch replacements until it prints nothing.` Replace the paragraph that begins ``` ``bars-*.tsv`` rows: ``` (through `Their control of record is every run clean.`) with:

```
``bars-*.tsv`` rows: scenario, kind, reading (``final`` or ``criterion1``,
or ``handread`` for a ``comm`` row), control of record (``P/N`` for
``new-record``, ``record`` and ``comm``; ``-`` otherwise). ``new`` is a
new-behavior scenario read against this campaign's control arm and
``new-record`` one read against its control of record; ``record`` and
``campaign`` are regressions read against the record or the control arm;
``attribution`` reads the treatment arm against the ``stage1`` arm, 20
sessions each, under A5's table; ``comm`` gives a micro-test scenario's
control of record, against which its hand-read treatment cell is judged. A
record over a different number of sessions is scaled to this campaign's
count. A measure of 20 sessions short of its bar fails. The comm hand-read
rows: arm, scenario, rep (``N``, or ``NrK`` for a replacement standing in
for rep N), clean (``yes``/``no``), tells; each rep once per arm and
scenario.
```

After `FULL = (10, 20)` add:

```python
KINDS = ("new", "new-record", "record", "campaign", "attribution", "comm")
RECORD_KINDS = ("new-record", "record", "comm")
# A5: the candidate passes at 9 of 20; below that, Stage 1 at least 4 above
# it says text added since Stage 1 caused the drop.
ATTRIBUTION_BAR = 9
ATTRIBUTION_GAP = 4
```

Replace the body of `judge` from `if kind == "new":` to the end, and its `:param kind:` line, with:

```python
    :param kind: ``new`` or ``new-record``, or a regression kind (``record``,
        ``campaign``).
```

```python
    if kind in ("new", "new-record"):
        floor, margin = (8, 3) if n <= 10 else (16, 6)
        short = max(floor - t, margin - (t - c))
    else:
        slack = 2 if n <= 10 else 4
        short = math.ceil((c - slack) - t)
    if short <= 0:
        return "pass"
    if n > 10:
        # The spec's tables: an extended measure short of its extended bar fails.
        return "fail"
    return "inconclusive" if short == 1 else "fail"
```

and change its `:returns:` line to `:returns: ``pass``, ``inconclusive`` or ``fail``.`

Add these two functions after `judge`:

```python
def attribute(t: int, s: int) -> str:
    """Apply A5's table to b1's two arms of 20.

    :param t: Treatment (release candidate) passes.
    :param s: Stage 1 passes.
    :returns: ``release`` (the candidate meets its bar), ``text`` (text added
        since Stage 1 caused the drop, so the release waits) or ``drift`` (the
        drop is the CLI or the model; the candidate's count becomes b1's
        control of record).
    """
    if t >= ATTRIBUTION_BAR:
        return "release"
    return "text" if s - t >= ATTRIBUTION_GAP else "drift"


def load_bars(path: Path) -> tuple[dict[str, list[str]], dict[str, list[str]]]:
    """The bars file, split into quorum scenarios and comm scenarios.

    :param path: The bars TSV.
    :returns: (the quorum scenarios' rows, the comm rows), each keyed by scenario.
    :raises SystemExit: On a row that is not four fields, an unknown kind, a
        reading its kind does not take, a record kind without a ``P/N`` record
        of at most N, another kind with a record, or a scenario named twice.
    """
    quorum: dict[str, list[str]] = {}
    comm: dict[str, list[str]] = {}
    for row in read_tsv(path):
        good = len(row) == 4 and row[1] in KINDS
        if good:
            kind, reading, record = row[1], row[2], row[3]
            good = reading == "handread" if kind == "comm" else reading in ("final", "criterion1")
            if kind in RECORD_KINDS:
                m = re.fullmatch(r"(\d+)/([1-9]\d*)", record)
                good = good and m is not None and int(m.group(1)) <= int(m.group(2))
            else:
                good = good and record == "-"
        if not good:
            sys.exit(f"malformed bars row in {path} (scenario, kind, reading, record): {chr(9).join(row)}")
        target = comm if row[1] == "comm" else quorum
        if row[0] in target:
            sys.exit(f"bars row repeated in {path}: {row[0]}")
        target[row[0]] = row
    return quorum, comm
```

In `main`, replace `bar = {r[0]: r for r in read_tsv(bars)}` with `bar, comm_bar = load_bars(bars)`, and after the `comm = comm_rows(...)` line add:

```python
    if comm is not None:
        read = {row[1] for row in comm if row[0] == "treatment"}
        unbarred = sorted(read - comm_bar.keys())
        if unbarred:
            sys.exit(f"comm scenario {', '.join(unbarred)} has no comm row in {bars}")
        unread = sorted(comm_bar.keys() - read)
        if unread:
            sys.exit(f"comm row {', '.join(unread)} in {bars} has no treatment rows in the hand-read file")
    elif comm_bar and not voids:
        sys.exit(f"{bars} has comm rows ({', '.join(sorted(comm_bar))}); pass the hand-read file with --comm")
```

A bars file with comm rows needs its hand-read file for a reading, and every comm row needs treatment rows in it, so a required comm measure cannot drop out of the tally unseen. `--voids` reads only the manifest rows, so it runs without the hand-read file.

The scenario loop becomes (the `attribution` branch first, then the record kinds):

```python
    for scen, row in bar.items():
        kind, record = row[1], row[3]
        t, n = counts.get((scen, "treatment"), [0, 0])
        if kind == "attribution":
            s, sn = counts.get((scen, "stage1"), [0, 0])
            if gaps(scen, "treatment"):
                verdict = f"short (treatment {gaps(scen, 'treatment')})"
            elif gaps(scen, "stage1"):
                verdict = f"short (stage1 {gaps(scen, 'stage1')})"
            elif n != 20:
                verdict = f"short (treatment {n})"
            elif sn != 20:
                verdict = f"short (stage1 {sn})"
            else:
                verdict = attribute(t, s)
            print(f"{scen}\ttreatment {t}/{n}\tstage1 {s}/{sn}\t{verdict}")
            continue
        cp, cn = counts.get((scen, "control"), [0, 0])
        reads_record = kind in ("record", "new-record")
        if reads_record:
            rp, rn = (int(x) for x in record.split("/"))
            c = rp * n / rn if n else 0.0
        else:
            c = float(cp)
        if gaps(scen, "treatment"):
            verdict = f"short (treatment {gaps(scen, 'treatment')})"
        elif not reads_record and gaps(scen, "control"):
            verdict = f"short (control {gaps(scen, 'control')})"
        elif n not in FULL:
            verdict = f"short (treatment {n})"
        elif not reads_record and cn != n:
            verdict = f"short (control {cn})"
        else:
            verdict = judge(kind, t, n, c)
        print(f"{scen}\ttreatment {t}/{n}\tcontrol {cp}/{cn}\tbar-control {c:g}\t{verdict}")
```

In the comm loop, replace the verdict lines with:

```python
            if n not in FULL:
                verdict = f"short ({n})"
            elif arm != "treatment":
                verdict = "-"
            else:
                rp, rn = (int(x) for x in comm_bar[scen][3].split("/"))
                verdict = judge("record", clean, n, rp * n / rn)
```

`check_reasons(repl, bar)` and the `--voids` branch are unchanged: `bar` no longer holds the comm rows, which have no manifest rows.

- [ ] **Step 4: Run the tests and the linters**

Run: `(cd evidence/2026-12-02-backlog-round-two && python3 -m unittest test_tally > "$TMPDIR/t4.out" 2>&1; echo "rc=$?"; tail -3 "$TMPDIR/t4.out")`
Expected: `rc=0`, `OK`.

Run: `(cd evidence/2026-12-02-backlog-round-two && ruff check tally.py test_tally.py && mypy tally.py test_tally.py)`
Expected: `All checks passed!` and `Success: no issues found in 2 source files`.

Run: `(cd evidence/2026-12-02-backlog-round-two && bash test-launch-all.sh | tail -1; bash test-measure-launch.sh | tail -1; bash test-archive-runs.sh | tail -1)`
Expected: three `STATUS: PASSED` lines.

- [ ] **Step 5: Commit**

```bash
git add evidence/2026-12-02-backlog-round-two/tally.py evidence/2026-12-02-backlog-round-two/test_tally.py
git commit -m "evidence(round-two): tally reads new-record, attribution and comm records; a 20-session miss fails"
```
