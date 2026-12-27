#!/usr/bin/env bash
# The developing-user-interfaces skill carries the strings its spec pins
# (docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md,
# sections 1 to 4): the description, the core principle, the eight UI-contract
# fields writing-plans copies, the red-flag thoughts, the checklist groups in
# order and the capture surfaces. Nothing in the skill may call npx, which
# downloads without asking (decision 6).
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL_DIR="$REPO_ROOT/skills/developing-user-interfaces"
SKILL="$SKILL_DIR/SKILL.md"
CHECKLIST="$SKILL_DIR/checklist.md"
CAPTURE="$SKILL_DIR/capture.md"

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

assert_contains() {
  local file="$1" needle="$2" description="$3" haystack
  if [ ! -f "$file" ]; then
    fail "$description (missing file $file)"
    return
  fi
  haystack="$(tr '\n\t' '  ' <"$file" | sed 's/  */ /g')"
  if grep -Fq -- "$needle" < <(printf '%s\n' "$haystack"); then
    pass "$description"
  else
    fail "$description"
    echo "    expected to find: $needle"
    echo "    in: $file"
  fi
}

# assert_line FILE LINE DESCRIPTION: FILE has LINE as a whole line.
assert_line() {
  local file="$1" line="$2" description="$3"
  if [ -f "$file" ] && grep -Fxq -- "$line" "$file"; then
    pass "$description"
  else
    fail "$description"
    echo "    expected the line: $line"
    echo "    in: $file"
  fi
}

echo "Stage 1: SKILL.md"
front=""
if [ -f "$SKILL" ]; then
  front="$(awk 'NR == 1 && $0 == "---" { inside = 1; next } inside && $0 == "---" { exit } inside { print }' "$SKILL")"
fi
desc='description: Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), including a quick color, theme or style edit, and before claiming any UI change works.'
if grep -Fxq 'name: developing-user-interfaces' < <(printf '%s\n' "$front"); then
  pass "front matter names the skill"
else
  fail "front matter names the skill"
fi
if grep -Fxq -- "$desc" < <(printf '%s\n' "$front"); then
  pass "front matter has the spec's description"
else
  fail "front matter has the spec's description"
fi
assert_contains "$SKILL" '**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the completion report.' "the communication line"
assert_contains "$SKILL" 'hyperpowers:systematic-debugging' "two failed attempts hand over to systematic-debugging"
assert_contains "$SKILL" 'frontend-design' "aesthetic direction is left to frontend-design"
assert_contains "$SKILL" 'dataviz' "figures are left to dataviz"
assert_contains "$SKILL" 'NOT checked' "an unchecked item is reported NOT checked"
# Agents that marked every rendered check NOT checked still opened the report
# with "I fixed it" (Task 11 correction, 2026-12-18).
assert_contains "$SKILL" '**While any item is NOT checked,** the report does not say the bug is fixed or the UI works, hedged or not. It says what changed in the code and that the result has not been seen.' "an unchecked item rules out saying the bug is fixed"
assert_contains "$SKILL" 'Wrong: "I fixed the header alignment." Right: "I changed the header'"'"'s flex rule in layout.css; I have not seen the result rendered."' "the wrong and right report openings"
assert_contains "$SKILL" 'a UI change is done when the rendered UI shows it, in every place it was meant to reach, with everything that worked before still working.' "the core principle"
for field in Instances States Sizes Constraints 'Keep working' Reference Setup Checks; do
  assert_contains "$SKILL" "**$field:**" "contract field $field is a bold label"
done
# The fields are in the order writing-plans copies them.
order_ok=1
prev=0
for field in Instances States Sizes Constraints 'Keep working' Reference Setup Checks; do
  n="$(grep -nF -- "**$field:**" "$SKILL" 2>/dev/null | head -n 1 | cut -d: -f1)"
  if [ -z "$n" ] || [ "$n" -le "$prev" ]; then order_ok=0; break; fi
  prev="$n"
done
if [ "$order_ok" -eq 1 ]; then pass "contract fields are in order"; else fail "contract fields are in order"; fi
assert_contains "$SKILL" '"The code is right, so it renders right."' "red flag: code is right"
assert_contains "$SKILL" '"I fixed the one in the screenshot."' "red flag: the one in the screenshot"
assert_contains "$SKILL" "\"This change can't affect that other fix.\"" "red flag: can't affect that other fix"
assert_contains "$SKILL" "\"There's no browser here, so I'll skip looking.\"" "red flag: no browser"
assert_contains "$SKILL" "\"The server restarted, so it's current.\"" "red flag: server restarted"
assert_contains "$SKILL" '"One more tweak will do it."' "red flag: one more tweak"
assert_contains "$SKILL" 'Re-check the contract. A fix that breaks an earlier fix is common.' "the earlier-fix red flag carries no count"
assert_contains "$SKILL" 'a usage, navigation, step, scope or measuring error (such as `focus probe failed`), or an output file that already exists' "exit 2 names a measuring error"
assert_contains "$SKILL" '](checklist.md)' "links checklist.md"
assert_contains "$SKILL" '](capture.md)' "links capture.md"
assert_contains "$SKILL" '`references/<platform>.md` exists for the platform at hand' "a platform reference file is read when one exists"
assert_contains "$SKILL" '## Reviewing a UI Task' "decision 8: the reviewer severities section"
assert_contains "$SKILL" 'An item reported passed with no evidence, or one you reproduced and cannot see: Critical.' "decision 8: a pass with no evidence is Critical"
assert_contains "$SKILL" 'An item left NOT checked without a reason, or items reported passed in a contract with no Setup: Important.' "decision 8: NOT checked without a reason is Important"
# Removing a live run's lock lets two runs publish the same filenames.
assert_contains "$SKILL" 'Remove it only after confirming no ui-measure run for that state and output directory is still running' "a stale lock is removed only when no run is live"
if [ -f "$SKILL" ]; then
  bytes="$(wc -c <"$SKILL" | tr -d ' ')"
  if [ "$bytes" -lt 10000 ]; then
    pass "SKILL.md is under 10,000 bytes ($bytes)"
  else
    fail "SKILL.md is under 10,000 bytes ($bytes)"
  fi
else
  fail "SKILL.md is under 10,000 bytes (missing)"
fi

echo "Stage 2: checklist.md"
groups=(
  'Wiring'
  'Alignment'
  'Clipping and overflow'
  'Truncation and wrapping'
  'States'
  'Color and contrast'
  'Consistency'
  'Sizing and responsive behavior'
  'Feedback states'
  'Text content'
  'Keyboard minimum'
)
for g in "${groups[@]}"; do
  assert_line "$CHECKLIST" "## $g" "checklist group heading: $g"
done
if [ -f "$CHECKLIST" ] && printf '%s\n' "${groups[@]}" | awk -v file="$CHECKLIST" '
  BEGIN { while ((getline l < file) > 0) { n++; if (l ~ /^## /) { pos[substr(l, 4)] = n } } }
  { if (!($0 in pos) || pos[$0] <= last) { bad = 1 } else { last = pos[$0] } }
  END { exit bad }'; then
  pass "checklist groups are in spec order"
else
  fail "checklist groups are in spec order"
fi
assert_contains "$CHECKLIST" 'Text reaches 4.5:1. Large text, meaningful icons and control boundaries reach 3:1.' "the spec's contrast requirement, verbatim"
# ui-measure's contrast check reads only elements with their own text, so a
# clean run says nothing about icons or control boundaries.
assert_contains "$CHECKLIST" '`contrast` measures text only' "contrast measurement covers text only"
assert_contains "$CHECKLIST" 'meaningful icons and control boundaries on the capture' "icons and control boundaries are checked on the capture"

echo "Stage 3: capture.md"
for s in 'Web' 'Desktop' 'Notebook widgets' 'Terminal UIs'; do
  assert_line "$CAPTURE" "## $s" "capture section: $s"
done
assert_contains "$CAPTURE" 'ui-measure --install' "capture names the install command"
assert_contains "$CAPTURE" 'your human partner' "capture keeps the human-partner voice"
assert_contains "$CAPTURE" 'tmux capture-pane -p -e' "capture names the tmux capture"
assert_contains "$CAPTURE" 'QT_QPA_PLATFORM=offscreen' "capture names the offscreen Qt platform"

echo "Stage 4: no npx"
if [ -d "$SKILL_DIR" ] && ! grep -rFq -- 'npx ' "$SKILL_DIR"; then
  pass "no file under the skill contains npx"
else
  fail "no file under the skill contains npx"
  [ -d "$SKILL_DIR" ] && grep -rnF -- 'npx ' "$SKILL_DIR" | sed 's/^/    /'
fi

echo
if [ "$FAILURES" -eq 0 ]; then
  echo "PASS: developing-user-interfaces contract"
  exit 0
fi
echo "FAIL: $FAILURES developing-user-interfaces contract check(s)"
exit 1
