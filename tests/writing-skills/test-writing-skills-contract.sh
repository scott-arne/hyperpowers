#!/usr/bin/env bash
# Writing-skills contract: the two rules on hooks, checks and skill text, and
# the split that keeps SKILL.md under the 20,000 bytes Claude Code re-attaches
# after a compaction. Each moved section lives in a sibling file that starts
# with the section's heading, and SKILL.md links it.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
WS_DIR="$REPO_ROOT/skills/writing-skills"
WS="$WS_DIR/SKILL.md"

SIZE_BOUND=18500

FAILURES=0

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

assert_contains() {
  local file="$1"
  local needle="$2"
  local description="$3"
  local haystack

  haystack="$(tr '\n\t' '  ' <"$file" | sed 's/  */ /g')"
  if grep -Fq -- "$needle" < <(printf '%s\n' "$haystack"); then
    pass "$description"
  else
    fail "$description"
    echo "    expected to find: $needle"
    echo "    in: $file"
  fi
}

# assert_no_line FILE LINE DESCRIPTION: no line of FILE is exactly LINE.
assert_no_line() {
  local file="$1"
  local line="$2"
  local description="$3"

  if grep -Fxq -- "$line" "$file"; then
    fail "$description"
    echo "    did not expect the line: $line"
    echo "    in: $file"
  else
    pass "$description"
  fi
}

# assert_first_line FILE LINE DESCRIPTION: FILE exists and its first line is LINE.
assert_first_line() {
  local file="$1"
  local line="$2"
  local description="$3"
  local first=""

  if [ -f "$file" ]; then
    IFS= read -r first <"$file" || true
  fi
  if [ "$first" = "$line" ]; then
    pass "$description"
  else
    fail "$description"
    echo "    expected first line: $line"
    echo "    in: $file (first line: ${first:-<missing or empty>})"
  fi
}

echo "=== writing-skills: the two rules ==="
assert_contains "$WS" "Before a hook or guard is written, measure the behaviour it targets with a transcript audit or a five-session text-only trial." \
  "a hook or guard waits for a transcript audit or a five-session text-only trial"
assert_contains "$WS" "A mechanical mistake becomes a deterministic check, and a judgement rule goes to the reviewer's standards; neither goes into always-loaded skill text by default." \
  "mechanical mistakes become checks and judgement rules go to the reviewer's standards"
assert_contains "$WS" "a section a SKILL.md near the 20,000-character re-attach limit cannot hold, moved verbatim to a file beside it, with a pointer in SKILL.md that says when to read it" \
  "a section a SKILL.md near the re-attach limit cannot hold is a reason to split"

echo "=== writing-skills: the split ==="
# sibling file|its section heading
for pair in \
  "skill-discovery.md|## Skill Discovery Optimization (SDO)" \
  "bulletproofing.md|## Bulletproofing Skills Against Rationalization" \
  "red-green-refactor.md|## RED-GREEN-REFACTOR for Skills"; do
  sibling="${pair%%|*}"
  heading="${pair#*|}"
  assert_contains "$WS" "[$sibling]($sibling)" "SKILL.md links $sibling"
  assert_first_line "$WS_DIR/$sibling" "$heading" "$sibling starts with \"$heading\""
  assert_no_line "$WS" "$heading" "SKILL.md no longer carries \"$heading\""
done

size="$(wc -c <"$WS" | tr -d ' ')"
if [ "$size" -lt "$SIZE_BOUND" ]; then
  pass "SKILL.md is $size bytes, under $SIZE_BOUND"
else
  fail "SKILL.md is $size bytes, not under $SIZE_BOUND"
fi

echo
if [ "$FAILURES" -gt 0 ]; then
  echo "STATUS: FAILED ($FAILURES failures)"
  exit 1
fi
echo "STATUS: PASSED"
