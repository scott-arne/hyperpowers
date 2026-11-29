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
FIN="$REPO_ROOT/skills/finishing-a-development-branch/SKILL.md"
SETUP="$REPO_ROOT/skills/subagent-driven-development/setup.md"
SHOWMD="$REPO_ROOT/skills/communication/showing.md"
BOOT="$REPO_ROOT/skills/using-hyperpowers/SKILL.md"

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
# the file or either end is absent.
dt_sha() {
  node -e '
    const fs = require("fs");
    if (!fs.existsSync(process.argv[1])) { console.log("missing"); process.exit(0); }
    const t = fs.readFileSync(process.argv[1], "utf8").split("\n");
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
assert_contains "$COMM" "Put the context in the question itself." "rule 2: the context is in the question"
assert_contains "$COMM" "what you write in your thinking may never reach them" "rule 2: thinking does not count"
assert_not_contains "$COMM" "Send a short context paragraph first." "the chat-paragraph rule is gone"
assert_contains "$COMM" "Give every option its consequence in its description: what it buys and what it costs." "rule 3: a consequence per option"
assert_contains "$COMM" "List your recommended option first, end its label with \"(Recommended)\", and open its description with the reason you recommend it." "rule 4: recommended first, labelled, with its reason"
assert_not_contains "$ASK" "after its own context paragraph" "asking.md no longer asks for a paragraph per call"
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
assert_contains "$ASK" "## Deciding Together" "asking.md carries Deciding Together"
assert_contains "$ASK" "When the comparison fits in the widget, put it there" "Deciding Together: the comparison goes in the widget when it fits"
assert_contains "$ASK" "send it as a chat message first, then ask with a widget that still stands on its own as the asking rules in [SKILL.md](SKILL.md) say" "Deciding Together: a long comparison goes in chat first"
assert_not_contains "$ASK" "the comparison goes in chat, before you ask" "Deciding Together no longer requires a chat comparison"
assert_not_contains "$ASK" "you fold neither into the other" "Deciding Together no longer keeps the context out of the widget"
if [ "$(dt_sha "$BRAIN")" = missing ]; then pass "brainstorming no longer carries the Deciding Together text"; else fail "brainstorming no longer carries the Deciding Together text"; fi
assert_contains "$BRAIN" "[asking.md](../communication/asking.md)" "brainstorming points at asking.md"
assert_contains "$BRAIN" "see Deciding Together below" "brainstorming's earlier reference still has a target"

echo "Stage 1: finishing and SDD setup"
assert_contains "$FIN" "The option menus below are asked through the selection widget, as hyperpowers:communication's asking.md describes, with each option's wording kept." "finishing asks its menus through the widget"
assert_not_contains "$FIN" "The option menus below are presented exactly as written." "finishing no longer presents the menus as typed lists"
assert_contains "$FIN" "Your human partner answers through the selection widget, in one call when the questions fit its four" "the records questions and the menu share one widget call"
assert_contains "$FIN" "with more, ask in calls of at most four questions: the proposals first, and the records question and the menu in the final call" "more than four questions split into calls of at most four"
assert_not_contains "$FIN" "the proposals go in a first call" "proposals are not all put in one first call"
assert_contains "$FIN" "Ask the menu through the selection widget: the menu's first line is the question, and each numbered line is one option, with its wording kept and its number dropped." "the menu becomes widget options"
assert_contains "$FIN" "in the widget the recommended option comes first, labelled \"(Recommended)\"" "the menu carries a recommendation, first and labelled"
assert_contains "$FIN" "On a harness without a widget, present the menu exactly as written." "the numbered menu stays the fallback"
assert_contains "$FIN" "In the widget, that line goes in the question, and the widget offers options 2 and 3 alone." "a withheld merge leaves the widget without option 1"
assert_contains "$FIN" "merge withheld: plan <ws> is still open on this branch" "the withheld-merge line survives"
assert_contains "$SETUP" "communication's asking.md (Deciding Together) describes" "SDD setup points at asking.md"
assert_not_contains "$SETUP" "the brainstorming skill's Deciding Together section" "SDD setup no longer points at brainstorming"

assert_contains "$FIN" "The widget stands on its own, as communication's asking rules say: the question also says what they need to choose (the branch, the base, the test result)" "the menu's widget carries its own context"
assert_not_contains "$FIN" "The message before the widget says what they need to choose" "the menu's context is not only in a message before the widget"
assert_contains "$FIN" "Each question names what it decides (the proposal itself, or the records), because the widget may be all they see while it is open." "the records questions name what they decide"
assert_contains "$SETUP" "communication's asking.md (Deciding Together) describes: each question names its finding, and each option says what that resolution costs." "SDD setup's scan question carries its own context"
assert_not_contains "$SETUP" "costs in chat, then the selection widget" "SDD setup no longer requires a chat comparison"
assert_contains "$BRAIN" "the comparison and your recommendation in a selection widget that stands on its own, or in chat first when they do not fit in it." "brainstorming: the comparison may live in the widget"
assert_not_contains "$BRAIN" "the comparison goes in chat before you ask" "brainstorming no longer requires a chat comparison"
echo "Stage 1: the bootstrap"
assert_contains "$BOOT" "## Asking Your Human Partner" "the bootstrap carries the asking rules"
assert_contains "$BOOT" "ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one." "bootstrap: the widget"
assert_contains "$BOOT" "Put the context in the question itself" "bootstrap: the context is in the question"
assert_contains "$BOOT" "what you write in your thinking may never reach them" "bootstrap: thinking does not count"
assert_contains "$BOOT" "Each option's description says what it buys and what it costs" "bootstrap: a consequence per option"
assert_contains "$BOOT" "your recommended option comes first, its label ending \"(Recommended)\" and its description opening with the reason you recommend it." "bootstrap: recommended first, labelled, with its reason"
assert_contains "$BOOT" "hyperpowers:communication has the detail" "bootstrap points at communication"
echo "Stage 2: showing"
assert_contains "$COMM" "## Showing Your Human Partner" "communication has the showing section"
assert_contains "$COMM" "goes through \`scripts/show diff <git diff arguments>\`" "diffs go through show"
assert_contains "$COMM" "\`viewer=files\` means it was longer and nothing was opened: your chat text carries the \`stat=\` summary, a sentence on what changed, and every \`path=\` line as a path of its own" "a long diff is reported as its stat and paths"
assert_contains "$COMM" "The complete diff does not go in the message." "the complete diff stays out of the message"
assert_not_contains "$COMM" "viewer=none" "communication no longer falls back to the diff in chat"
assert_not_contains "$SHOWMD" "opens the first viewer that works" "showing.md no longer sends a diff through a viewer chain"
assert_contains "$COMM" "opens in the browser companion without asking: run \`scripts/show file <path>\`" "images open in the companion"
assert_contains "$COMM" "[showing.md](showing.md)" "communication links showing.md"
assert_contains "$SHOWMD" "## Starting the Companion" "showing.md holds the companion launch text"
assert_contains "$SHOWMD" "\`show diff\` never starts the browser companion and never opens an editor on its own." "showing.md says a diff opens nothing"
assert_not_contains "$SHOWMD" "show cleanup" "showing.md no longer names cleanup"
assert_contains "$BRAIN" "[showing.md](../communication/showing.md)" "brainstorming points at showing.md for the launch"
assert_not_contains "$BRAIN" "start the server with \`--open\` so the user's browser opens to the first screen" "the launch text left brainstorming"
assert_contains "$BRAIN" "It's bounded, so the visual companion doesn't apply" "brainstorming keeps its companion Red Flags row"
assert_contains "$FIN" "communication/scripts/show diff --cached -- \"\${paths[@]}\"" "finishing shows the records diff through show"
assert_not_contains "$FIN" "GIT_LITERAL_PATHSPECS=1 git diff --cached --stat -- \"\${paths[@]}\"" "finishing no longer runs its own stat"
assert_not_contains "$FIN" "show cleanup" "finishing no longer cleans up after a viewer"
assert_contains "$FIN" "When the block prints \`no records staged\`, Step 1 staged no records" "finishing routes an empty records.paths on the marker"
assert_contains "$FIN" "if [ \"\${#paths[@]}\" -gt 0 ]; then" "the diff commands sit behind a nonempty guard"
assert_contains "$FIN" "echo \"no records staged\"" "the empty branch prints a marker and runs no git command"
assert_contains "$FIN" "report the new staged diff the same way" "the re-stage uses show too"
assert_not_contains "$FIN" "The message carries that command's output itself, verbatim" "the verbatim-paste rule is now the fallback only"
echo "Stage 2: the bootstrap and the stat before the widget"
assert_contains "$BOOT" "## Showing Your Human Partner" "the bootstrap carries the showing rules"
assert_contains "$BOOT" "run its \`scripts/show file <path>\`, without asking first." "bootstrap: show file, no permission question"
assert_contains "$BOOT" "A diff they have to read goes through \`scripts/show diff <git diff arguments>\` from the same skill. It opens nothing on its own" "bootstrap: show diff opens nothing on its own, which leaves room for a configured difftool"
assert_contains "$BOOT" "every \`deleted=\` line as a file the change removes" "bootstrap: a deleted file is named as deleted, not offered as a path"
assert_contains "$BOOT" "A long diff never goes into the message whole." "bootstrap: a long diff is not pasted"
assert_contains "$BOOT" "written before any selection widget about it, because a link inside the widget cannot be clicked." "bootstrap: the link goes in chat before the widget"
assert_not_contains "$COMM" "Any other viewer means the message carries" "communication: the stat is not left to the message"
assert_not_contains "$FIN" "Chat text sent before the options carries the \`--stat\` output" "finishing: the stat is not required in chat before the options"
assert_not_contains "$FIN" "The options widget does not carry them" "finishing: the widget is where the stat goes"
assert_not_contains "$FIN" "The message carries the \`--stat\` output" "finishing: the old message sentence is gone"
echo "Stage 2: a widget about a diff carries its stat and paths"
assert_contains "$BOOT" "When a selection widget asks about a diff, its question carries the summary, that sentence and the paths instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full." "bootstrap: a widget about a diff carries the stat and paths"
assert_contains "$COMM" "When a selection widget asks about the diff, its question carries the summary, that sentence and the paths instead: your human partner sees tool output collapsed, if at all, and reads the widget in full." "communication: a widget about the diff carries the stat and paths"
assert_contains "$SHOWMD" "When a selection widget asks about the diff, its question carries the summary, the sentence and the paths instead" "showing.md: a widget about the diff carries the stat and paths"
assert_contains "$FIN" "The records question in the options widget carries \`show\`'s \`stat=\` summary line" "finishing: the records question carries the stat"
assert_contains "$FIN" "widget in full, so a stat left in the tool result has not been shown." "finishing: why the stat goes in the widget"
assert_not_contains "$FIN" "Copy the \`--stat\` lines" "finishing: the copy-into-chat rule is gone"
assert_not_contains "$COMM" "Copy the stat's lines" "communication: the copy-into-chat rule is gone"
echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
