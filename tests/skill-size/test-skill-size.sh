#!/usr/bin/env bash
# Every skills/*/SKILL.md stays under 20,000 bytes. Claude Code re-attaches at
# most the first 20,000 characters of a skill after a compaction, so a longer
# SKILL.md comes back cut off. Bytes are counted, which is never fewer than
# characters, so a file that passes here is re-attached whole.
#
# EXCEPTIONS names the skills that are over the limit today, by directory
# name. The list only shrinks: a listed skill that is under the limit fails
# until its name is removed, and so does a name with no SKILL.md.
#
# Usage: test-skill-size.sh
#   SKILL_SIZE_ROOT=<dir>   check <dir>/skills instead of this repository's
#   SKILL_SIZE_EXCEPTIONS=  replace the exception list (space-separated)
# The fixture cases below use both to prove each rule fails when it should.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

LIMIT=20000
EXCEPTIONS="finishing-a-development-branch writing-skills brainstorming"

FAILURES=0
pass() { echo "  [PASS] ${1}"; }
fail() { echo "  [FAIL] ${1}"; FAILURES=$((FAILURES + 1)); }

is_exception() {
  local name
  for name in ${2}; do
    [ "$name" = "${1}" ] && return 0
  done
  return 1
}

# check_tree ROOT EXCEPTIONS: one PASS or FAIL line per skill and per
# exception; returns 1 when any line is a FAIL.
check_tree() {
  local root="${1}" exceptions="${2}" skill name size bad=0 seen=0
  for skill in "$root"/skills/*/SKILL.md; do
    [ -f "$skill" ] || continue
    seen=$((seen + 1))
    name="$(basename "$(dirname "$skill")")"
    size="$(wc -c < "$skill" | tr -d ' ')"
    if is_exception "$name" "$exceptions"; then
      if [ "$size" -lt "$LIMIT" ]; then
        echo "  FAIL: $name is $size bytes, under $LIMIT: remove it from EXCEPTIONS"
        bad=1
      else
        echo "  PASS: $name is $size bytes, a listed exception"
      fi
    elif [ "$size" -lt "$LIMIT" ]; then
      echo "  PASS: $name is $size bytes"
    else
      echo "  FAIL: $name is $size bytes, and the limit is under $LIMIT"
      bad=1
    fi
  done
  for name in $exceptions; do
    if [ ! -f "$root/skills/$name/SKILL.md" ]; then
      echo "  FAIL: EXCEPTIONS names $name, which has no SKILL.md"
      bad=1
    fi
  done
  if [ "$seen" -eq 0 ]; then
    echo "  FAIL: no skills/*/SKILL.md under $root"
    bad=1
  fi
  return "$bad"
}

if [ -n "${SKILL_SIZE_ROOT:-}" ]; then
  check_tree "$SKILL_SIZE_ROOT" "${SKILL_SIZE_EXCEPTIONS-$EXCEPTIONS}"
  exit $?
fi

TEST_ROOT="$(mktemp -d)" || { echo "mktemp failed" >&2; exit 1; }
cleanup() { rm -rf "${TEST_ROOT:?}"; }
trap cleanup EXIT

# write_skill ROOT NAME BYTES: a SKILL.md of exactly BYTES bytes.
write_skill() {
  mkdir -p "${1}/skills/${2}"
  head -c "${3}" /dev/zero | tr '\0' 'x' > "${1}/skills/${2}/SKILL.md"
}

# run_fixture ROOT EXCEPTIONS: this script over a fixture tree.
run_fixture() {
  SKILL_SIZE_ROOT="${1}" SKILL_SIZE_EXCEPTIONS="${2}" bash "$SCRIPT_DIR/test-skill-size.sh"
}

echo "=== skill size: the rules, over fixture trees ==="
fx="$TEST_ROOT/under"; write_skill "$fx" small 19999
if out="$(run_fixture "$fx" "")"; then pass "a SKILL.md of 19,999 bytes passes"; else fail "a SKILL.md of 19,999 bytes passes ($out)"; fi

fx="$TEST_ROOT/at"; write_skill "$fx" exact 20000
rc=0; out="$(run_fixture "$fx" "")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'FAIL: exact is 20000 bytes'; then pass "a SKILL.md of exactly 20,000 bytes fails"; else fail "a SKILL.md of exactly 20,000 bytes fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/listed"; write_skill "$fx" big 20001; write_skill "$fx" small 10
if out="$(run_fixture "$fx" "big")"; then pass "a listed exception over the limit passes"; else fail "a listed exception over the limit passes ($out)"; fi

fx="$TEST_ROOT/stale"; write_skill "$fx" shrunk 19999
rc=0; out="$(run_fixture "$fx" "shrunk")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'FAIL: shrunk is 19999 bytes, under 20000: remove it from EXCEPTIONS'; then pass "a listed exception that is under the limit fails"; else fail "a listed exception that is under the limit fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/gone"; write_skill "$fx" small 10
rc=0; out="$(run_fixture "$fx" "removed-skill")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'FAIL: EXCEPTIONS names removed-skill, which has no SKILL.md'; then pass "an exception with no SKILL.md fails"; else fail "an exception with no SKILL.md fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/empty"; mkdir -p "$fx/skills"
rc=0; out="$(run_fixture "$fx" "")" || rc=$?
if [ "$rc" -eq 1 ]; then pass "a tree with no skills fails"; else fail "a tree with no skills fails (rc=$rc: $out)"; fi

echo "=== skill size: this repository ==="
grown=""
for name in $EXCEPTIONS; do
  case "$name" in
    finishing-a-development-branch | writing-skills | brainstorming) ;;
    *) grown="$grown $name" ;;
  esac
done
if [ -z "$grown" ]; then
  pass "the exception list holds only names from its starting three"
else
  fail "the exception list holds only names from its starting three (added:$grown)"
fi
if out="$(check_tree "$REPO_ROOT" "$EXCEPTIONS")"; then
  pass "every skills/*/SKILL.md is under $LIMIT bytes or a listed exception"
else
  fail "every skills/*/SKILL.md is under $LIMIT bytes or a listed exception"
fi
printf '%s\n' "$out"

echo
if [ "$FAILURES" -gt 0 ]; then
  echo "STATUS: FAILED ($FAILURES failures)"
  exit 1
fi
echo "STATUS: PASSED"
