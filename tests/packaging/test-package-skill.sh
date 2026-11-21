#!/usr/bin/env bash
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PACKAGE_SCRIPT="$REPO_ROOT/scripts/package-claude-skill.sh"

FAILURES=0

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

echo "Claude skill packaging tests"

# Create temp dist directory
TEST_DIST=$(mktemp -d)
trap 'rm -rf "$TEST_DIST"' EXIT

# Run the packaging script (stdout = artifact path, stderr = progress messages)
export DIST_DIR="$TEST_DIST"
if ! bash "$PACKAGE_SCRIPT" > /dev/null 2>&1; then
  fail "package-claude-skill.sh exited non-zero"
  echo
  echo "STATUS: FAILED (1)"
  exit 1
else
  pass "package-claude-skill.sh exited 0"
fi

# Read version from package.json
VERSION=$(jq -r .version "$REPO_ROOT/package.json")
EXPECTED_ZIP="$TEST_DIST/hyperpowers-$VERSION.zip"

# Test 1: zip exists and is named with package.json version
if [[ -f "$EXPECTED_ZIP" ]]; then
  pass "zip exists at expected path (hyperpowers-$VERSION.zip)"
else
  fail "zip not found at $EXPECTED_ZIP"
fi

# Test 2: unzip -l layout (folder at root, SKILL.md present)
# Every listing is written to a file before it is searched. A producer piped
# into `grep -q` dies of SIGPIPE when grep exits on its first match, and under
# pipefail the `if` then reads the match as no match. A producer that fails is
# a FAIL of its own, never an empty file a negative check would pass on.
ZIP_LISTING="$TEST_DIST/zip-listing.txt"
ZIP_LISTED=0
if unzip -l "$EXPECTED_ZIP" > "$ZIP_LISTING" 2>&1; then
  ZIP_LISTED=1
fi
if [[ "$ZIP_LISTED" -ne 1 ]]; then
  fail "unzip -l failed on the built zip $EXPECTED_ZIP: $(head -n 1 "$ZIP_LISTING")"
elif grep -q "hyperpowers/SKILL.md" "$ZIP_LISTING"; then
  pass "hyperpowers/SKILL.md present in zip"
else
  fail "hyperpowers/SKILL.md not found in zip"
fi

OUTSIDE_ENTRIES="$TEST_DIST/outside-entries.txt"
if [[ "$ZIP_LISTED" -ne 1 ]]; then
  fail "no listing of $EXPECTED_ZIP to check for entries outside hyperpowers/"
elif ! awk '!/(Archive:|Length|----| files$)/ && !/^ *[0-9]+ .* hyperpowers\// && /^ *[0-9]+/' "$ZIP_LISTING" > "$OUTSIDE_ENTRIES"; then
  fail "could not filter the listing of $EXPECTED_ZIP"
elif [[ -s "$OUTSIDE_ENTRIES" ]]; then
  fail "zip contains entries outside hyperpowers/ folder"
else
  pass "all zip entries under hyperpowers/ folder"
fi

# Extract zip for further tests
EXTRACT_DIR="$TEST_DIST/extracted"
mkdir -p "$EXTRACT_DIR"
unzip -q "$EXPECTED_ZIP" -d "$EXTRACT_DIR"

# A link to a skill's SKILL.md must follow the rename to INSTRUCTIONS.md.
if grep -rEl '\]\([^)]*SKILL\.md[)#]' "$EXTRACT_DIR/hyperpowers/skills" > "$TEST_DIST/skill-links.txt" 2>/dev/null; then
  fail "bundled files still link SKILL.md: $(tr '\n' ' ' < "$TEST_DIST/skill-links.txt")"
else
  pass "no bundled file links a renamed SKILL.md"
fi

SKILL_MD="$EXTRACT_DIR/hyperpowers/SKILL.md"

# Test 3: frontmatter has exactly name+description, name==hyperpowers (fix finding 2)
frontmatter_keys=$(sed -n '/^---$/,/^---$/p' "$SKILL_MD" | grep -E '^[^ :#]+:' | cut -d: -f1 | sort)
expected_keys=$(printf "description\nname")
if [[ "$frontmatter_keys" == "$expected_keys" ]]; then
  pass "frontmatter contains exactly name and description keys"
else
  fail "frontmatter keys mismatch (expected: name, description; found: $(echo $frontmatter_keys | tr '\n' ' '))"
fi

name=$(sed -n 's/^name: *//p' "$SKILL_MD")
if [[ "$name" == "hyperpowers" ]]; then
  pass "frontmatter name == hyperpowers"
else
  fail "frontmatter name is '$name', expected 'hyperpowers'"
fi

# Test 4: description length ≤195
description=$(sed -n 's/^description: *//p' "$SKILL_MD")
desc_len=${#description}
if [[ $desc_len -le 195 ]]; then
  pass "description length $desc_len ≤ 195"
else
  fail "description length $desc_len > 195"
fi

# Test 5: version string appears in body
if grep -q "Hyperpowers $VERSION" "$SKILL_MD"; then
  pass "version string $VERSION appears in SKILL.md body"
else
  fail "version string $VERSION not found in SKILL.md body"
fi

# Test 6: skill count in zip equals repo skill count minus 1 (using-hyperpowers excluded)
# Skills are renamed to INSTRUCTIONS.md during packaging
repo_skill_count=$(find "$REPO_ROOT/skills" -mindepth 2 -maxdepth 2 -name "SKILL.md" | wc -l | tr -d ' ')
expected_zip_count=$((repo_skill_count - 1))
zip_skill_count=$(find "$EXTRACT_DIR/hyperpowers/skills" -mindepth 2 -maxdepth 2 -name "INSTRUCTIONS.md" | wc -l | tr -d ' ')
if [[ "$expected_zip_count" -eq "$zip_skill_count" ]]; then
  pass "skill count = repo - 1 (router supersedes using-hyperpowers, $zip_skill_count INSTRUCTIONS.md files)"
else
  fail "skill count mismatch: expected $expected_zip_count (repo $repo_skill_count - 1), got $zip_skill_count INSTRUCTIONS.md files"
fi

# Test 7: LICENSE present
if [[ -f "$EXTRACT_DIR/hyperpowers/LICENSE" ]]; then
  pass "LICENSE present"
else
  fail "LICENSE not found"
fi

# Test 8: NO hooks/, tests/, docs/, .claude-plugin/ paths inside zip
if [[ "$ZIP_LISTED" -ne 1 ]]; then
  fail "no listing of $EXPECTED_ZIP to check for unwanted paths"
elif grep -qE 'hyperpowers/(hooks|tests|docs|\.claude-plugin)/' "$ZIP_LISTING"; then
  fail "zip contains unwanted paths (hooks/, tests/, docs/, .claude-plugin/)"
else
  pass "no hooks/, tests/, docs/, or .claude-plugin/ in zip"
fi

# Test 9: Red Flags table first row present (verbatim check)
red_flag_row_first='"This is just a simple question" | Questions are tasks. Check for skills.'
if grep -Fq "$red_flag_row_first" "$SKILL_MD"; then
  pass "Red Flags table present (verified first row)"
else
  fail "Red Flags table first row not found"
fi

# Test 10: Red Flags table last row present (verbatim check)
red_flag_row_last='"I know what that means" | Knowing the concept ≠ using the skill. Invoke it.'
if grep -Fq "$red_flag_row_last" "$SKILL_MD"; then
  pass "Red Flags table last row verified (verbatim)"
else
  fail "Red Flags table last row not found or text differs"
fi

# Test 11 (regression finding 1): rebuild removes stale zip entries
TEST_DIST_STALE=$(mktemp -d)
# shellcheck disable=SC2064
trap "rm -rf $TEST_DIST_STALE" EXIT
STALE_ZIP="$TEST_DIST_STALE/hyperpowers-$VERSION.zip"
(cd "$TEST_DIST_STALE" && mkdir -p hyperpowers && echo "stale" > hyperpowers/STALE.md && zip -qr "hyperpowers-$VERSION.zip" hyperpowers)
export DIST_DIR="$TEST_DIST_STALE"
bash "$PACKAGE_SCRIPT" > /dev/null 2>&1 || true
STALE_LISTING="$TEST_DIST_STALE/listing.txt"
if ! unzip -l "$STALE_ZIP" > "$STALE_LISTING" 2>&1; then
  fail "unzip -l failed on the rebuilt stale zip $STALE_ZIP: $(head -n 1 "$STALE_LISTING")"
elif grep -q "hyperpowers/STALE.md" "$STALE_LISTING"; then
  fail "rebuild did not remove stale zip entry (hyperpowers/STALE.md still present)"
else
  pass "rebuild removes stale zip entries"
fi

# Test 12 (regression finding 2): frontmatter guard rejects non-lowercase/drifted keys
TEST_TEMPLATE=$(mktemp)
cat "$REPO_ROOT/scripts/claude-skill-root.md" > "$TEST_TEMPLATE"
sed -i.bak '/^---$/,/^---$/ s/^description:/allowed-tools: read\ndescription:/' "$TEST_TEMPLATE"
TEST_DIST_GUARD=$(mktemp -d)
# shellcheck disable=SC2064
trap "rm -rf $TEST_DIST_GUARD $TEST_TEMPLATE ${TEST_TEMPLATE}.bak" EXIT
export DIST_DIR="$TEST_DIST_GUARD"
export SKILL_TEMPLATE="$TEST_TEMPLATE"
if bash "$PACKAGE_SCRIPT" > /dev/null 2>&1; then
  fail "frontmatter guard did not reject added allowed-tools key"
else
  pass "frontmatter guard rejects drifted template keys"
fi
unset SKILL_TEMPLATE DIST_DIR

# Test 13 (regression finding 3): relative DIST_DIR resolves from caller cwd
TEST_CWD=$(mktemp -d)
# shellcheck disable=SC2064
trap "rm -rf $TEST_CWD" EXIT
(cd "$TEST_CWD" && DIST_DIR=relout bash "$PACKAGE_SCRIPT" > /dev/null 2>&1 || true)
RELOUT_ZIP="$TEST_CWD/relout/hyperpowers-$VERSION.zip"
if [[ -f "$RELOUT_ZIP" ]]; then
  pass "relative DIST_DIR resolves from caller cwd"
else
  fail "relative DIST_DIR did not create zip at <caller cwd>/relout/"
fi

# Test 14 (regression wave 2): untracked files NOT staged
CANARY="$REPO_ROOT/skills/.tmp-untracked-canary"
# shellcheck disable=SC2064
trap "rm -f $CANARY" EXIT
touch "$CANARY"
TEST_DIST_CANARY=$(mktemp -d)
# shellcheck disable=SC2064
trap "rm -rf $TEST_DIST_CANARY $CANARY" EXIT
export DIST_DIR="$TEST_DIST_CANARY"
CANARY_ZIP="$TEST_DIST_CANARY/hyperpowers-$VERSION.zip"
# Assert the build before inspecting it. This file runs without `set -e`, so a
# failed packaging run left no archive, `unzip -l` failed, `grep -q` matched
# nothing, and the else branch reported PASS — the absent canary proving only
# that nothing was built at all.
if ! bash "$PACKAGE_SCRIPT" > /dev/null 2>&1; then
  fail "canary packaging run failed (untracked-file staging unproven)"
elif [ ! -f "$CANARY_ZIP" ]; then
  fail "canary packaging produced no archive at $CANARY_ZIP"
elif ! unzip -l "$CANARY_ZIP" > "$TEST_DIST_CANARY/listing.txt" 2>&1; then
  fail "unzip -l failed on the canary zip $CANARY_ZIP: $(head -n 1 "$TEST_DIST_CANARY/listing.txt")"
elif grep -q ".tmp-untracked-canary" "$TEST_DIST_CANARY/listing.txt"; then
  fail "untracked canary file was included in zip"
else
  pass "untracked files NOT staged (canary absent)"
fi
rm -f "$CANARY"

# Test 15: using-hyperpowers/SKILL.md excluded but references/ kept
if [[ "$ZIP_LISTED" -ne 1 ]]; then
  fail "no listing of $EXPECTED_ZIP to check the using-hyperpowers exclusion"
elif grep -q "hyperpowers/skills/using-hyperpowers/SKILL.md" "$ZIP_LISTING"; then
  fail "using-hyperpowers/SKILL.md present (should be excluded, router supersedes it)"
else
  pass "using-hyperpowers/SKILL.md excluded (router supersedes)"
fi

# Test 16: using-hyperpowers/references/ kept (cross-skill dependencies)
ref_count=$(unzip -l "$EXPECTED_ZIP" | grep -c "hyperpowers/skills/using-hyperpowers/references/.*\.md" || true)
if [[ "$ref_count" -gt 0 ]]; then
  pass "using-hyperpowers/references/ present ($ref_count files, cross-skill dependencies)"
else
  fail "using-hyperpowers/references/ not found (needed for skill cross-refs)"
fi

# Test 17: router precedence sentence present
if grep -q "Where a bundled skill's platform mechanics.*this document governs" "$SKILL_MD"; then
  pass "router precedence sentence present"
else
  fail "router precedence sentence not found in Environment Adaptations"
fi

# Test 17a: router carries the bootstrap's asking section
asking_missing=""
for needle in \
  '## Asking Your Human Partner' \
  "ask it with your harness's selection widget (AskUserQuestion in Claude Code); a numbered list is only for a harness without one." \
  'your recommended option comes first, its label ending "(Recommended)" and its description opening with the reason you recommend it.'; do
  if ! grep -qF -- "$needle" "$SKILL_MD"; then
    asking_missing="$asking_missing [$needle]"
  fi
done
if [ -z "$asking_missing" ]; then
  pass "router carries the bootstrap's asking section"
else
  fail "router is missing asking-section text:$asking_missing"
fi

# Test 17b: router carries the bootstrap's showing section
showing_missing=""
for needle in \
  '## Showing Your Human Partner' \
  'run its `scripts/show file <path>` or `scripts/show diff <git diff arguments>`, without asking first.' \
  'Write it before any selection widget about it, because a link inside the widget cannot be clicked.' \
  "When a selection widget asks about a diff, its question carries the stat's summary line, a sentence on what changed and the viewer's name instead: tool output reaches your human partner collapsed, if at all, and the widget is read in full."; do
  if ! grep -qF -- "$needle" "$SKILL_MD"; then
    showing_missing="$showing_missing [$needle]"
  fi
done
if [ -z "$showing_missing" ]; then
  pass "router carries the bootstrap's showing section"
else
  fail "router is missing showing-section text:$showing_missing"
fi

# Test 18: router does NOT reference skills/using-hyperpowers/SKILL.md
if grep -q "skills/using-hyperpowers/SKILL.md" "$SKILL_MD"; then
  fail "router still references skills/using-hyperpowers/SKILL.md (should be removed)"
else
  pass "router no longer references skills/using-hyperpowers/SKILL.md"
fi

# Test 18a: router catalog references INSTRUCTIONS.md (not SKILL.md)
catalog_instructions_count=$(grep -cE 'skills/[^/]+/INSTRUCTIONS\.md' "$SKILL_MD" || true)
if [[ "$catalog_instructions_count" -ge 14 ]]; then
  pass "router catalog references INSTRUCTIONS.md paths ($catalog_instructions_count occurrences)"
else
  fail "router catalog missing INSTRUCTIONS.md references (expected ≥14, got $catalog_instructions_count)"
fi

# Test 18b: router does NOT reference skills/*/SKILL.md paths (except prose mentions)
# Exclude the using-hyperpowers check (test 18) and allow writing-skills to mention it as prose
catalog_skill_md_refs=$(grep -E 'skills/[^/]+/SKILL\.md' "$SKILL_MD" | grep -v 'skills/using-hyperpowers/SKILL.md' || true)
if [[ -z "$catalog_skill_md_refs" ]]; then
  pass "router does not reference skills/*/SKILL.md paths (renamed to INSTRUCTIONS.md)"
else
  fail "router still references skills/*/SKILL.md paths: $catalog_skill_md_refs"
fi

# Test 19: exactly one SKILL.md basename in zip (upload format restriction)
skill_md_count=$(unzip -l "$EXPECTED_ZIP" | grep -E '^ *[0-9]+ .*/SKILL\.md$' | wc -l | tr -d ' ')
if [[ "$skill_md_count" -eq 1 ]]; then
  pass "exactly one SKILL.md basename in zip (upload format requirement)"
else
  fail "zip contains $skill_md_count files with basename SKILL.md (upload requires exactly 1)"
fi

# Test 20: at least one skills/*/INSTRUCTIONS.md present (bundled skills)
instructions_count=$(unzip -l "$EXPECTED_ZIP" | grep -cE 'hyperpowers/skills/[^/]+/INSTRUCTIONS\.md$' || true)
if [[ "$instructions_count" -gt 0 ]]; then
  pass "bundled skills present ($instructions_count INSTRUCTIONS.md files)"
else
  fail "no skills/*/INSTRUCTIONS.md files found in zip"
fi

# Test 21: NO skills/*/SKILL.md in zip (all renamed to INSTRUCTIONS.md)
bundled_skill_md_count=$(unzip -l "$EXPECTED_ZIP" | grep -cE 'hyperpowers/skills/[^/]+/SKILL\.md$' || true)
if [[ "$bundled_skill_md_count" -eq 0 ]]; then
  pass "no skills/*/SKILL.md in zip (all renamed to INSTRUCTIONS.md)"
else
  fail "zip contains $bundled_skill_md_count skills/*/SKILL.md files (should be 0, renamed to INSTRUCTIONS.md)"
fi

# Test 27 (NEW): early pipe closure doesn't kill the build
# Verify that piping output to head (which closes stdout early) still produces a valid artifact
TEST_DIST_PIPE=$(mktemp -d)
# shellcheck disable=SC2064
trap "rm -rf $TEST_DIST_PIPE" EXIT
export DIST_DIR="$TEST_DIST_PIPE"
if bash "$PACKAGE_SCRIPT" | head -1 > /dev/null 2>&1; then
  PIPE_ZIP="$TEST_DIST_PIPE/hyperpowers-$VERSION.zip"
  if [[ -f "$PIPE_ZIP" ]]; then
    pass "early pipe closure does not kill build (head -1 artifact exists)"
  else
    fail "early pipe closure resulted in missing artifact"
  fi
else
  fail "early pipe closure caused script to exit non-zero"
fi
unset DIST_DIR

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
