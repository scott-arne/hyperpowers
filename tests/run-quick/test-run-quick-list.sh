#!/usr/bin/env bash
# Proves the selection rules of tests/run-quick.sh through its --list seam
# (docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md,
# Part 2). Each case builds a small git repository with its own map and a
# known diff, and compares the suites --list prints with the expected set.
# No suite is run.
#
# Fixture files are written with printf (heredocs under tests/ can deadlock
# on small macOS pipes).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
QUICK="$REPO_ROOT/tests/run-quick.sh"

failures=0
TEST_ROOT=$(mktemp -d) || { echo "mktemp failed" >&2; exit 1; }
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || { echo "no temporary directory" >&2; exit 1; }
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 1
case "$TEST_ROOT" in "" | / | "$REPO_ROOT" | "$REPO_ROOT"/*) echo "refusing temporary root $TEST_ROOT" >&2; exit 1 ;; esac
cleanup() {
  case "$TEST_ROOT" in "" | / | "$REPO_ROOT" | "$REPO_ROOT"/*) return ;; esac
  rm -rf "$TEST_ROOT"
}
trap cleanup EXIT

pass() { echo "  [PASS] ${1}"; }
fail() { echo "  [FAIL] ${1}"; failures=$((failures + 1)); }

ALWAYS="tests/shell-lint/test-lint-shell.sh tests/packaging/test-skill-frontmatter.sh tests/packaging/test-package-skill.sh tests/packaging/test-no-orphan-skill-files.sh tests/skill-size/test-skill-size.sh"
FULL=tests/run-offline.sh

# write_map FILE LINE...: one map line per argument; a rule's two fields are
# given as "glob|suites" and joined with a tab here.
write_map() {
  local file="${1}" line
  shift
  : > "$file"
  for line in "$@"; do
    case "$line" in
      *"|"*) printf '%s\t%s\n' "${line%%|*}" "${line#*|}" >> "$file" ;;
      *) printf '%s\n' "$line" >> "$file" ;;
    esac
  done
}

# make_fixture NAME: print the path of a fresh repository on branch main with
# the always-run suites, three more suites, four data files and a map,
# committed, and a branch named work checked out at that commit.
make_fixture() {
  local dir="$TEST_ROOT/${1}" suite
  mkdir -p "$dir/src" "$dir/lib" "$dir/other" "$dir/tests"
  for suite in $ALWAYS tests/a.sh tests/b.sh tests/c.sh; do
    mkdir -p "$dir/$(dirname "$suite")"
    printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$dir/$suite"
  done
  printf 'one\n' > "$dir/src/one.txt"
  printf 'two\n' > "$dir/src/two.txt"
  printf 'a file long enough for git to follow when it is renamed\n' > "$dir/lib/x.txt"
  printf 'z\n' > "$dir/other/z.txt"
  write_map "$dir/tests/quick-map.tsv" \
    '# a comment line' \
    '' \
    'src/*|tests/a.sh' \
    'src/one.txt|tests/b.sh' \
    'lib/*|tests/c.sh tests/a.sh' \
    'moved/*|tests/b.sh'
  git init -q -b main "$dir"
  git -C "$dir" config user.email test@example.com
  git -C "$dir" config user.name test
  git -C "$dir" add -A
  git -C "$dir" commit -q -m fixture
  git -C "$dir" switch -q -c work
  printf '%s\n' "$dir"
}

commit_all() { git -C "${1}" add -A && git -C "${1}" commit -q -m "${2}"; }

# expected SUITE...: the always-run set plus the named suites, as --list
# prints them: one per line, sorted bytewise, no repeats.
expected() {
  # shellcheck disable=SC2086 # ALWAYS is a space-separated list by design
  printf '%s\n' $ALWAYS "$@" | LC_ALL=C sort -u
}

# expect_list LABEL DIR WANT [ARGS...]: --list exits 0 and prints WANT.
expect_list() {
  local label="${1}" dir="${2}" want="${3}" out status=0
  shift 3
  out="$(bash "$QUICK" --list --root "$dir" "$@" 2> /dev/null)" || status=$?
  if [ "$status" -eq 0 ] && [ "$out" = "$want" ]; then
    pass "$label"
  else
    fail "$label (exit $status)"
    printf '%s\n' "--- expected" "$want" "--- got" "$out" | sed 's/^/      /'
  fi
}

# expect_full LABEL DIR REASON [ARGS...]: --list exits 0, prints only the full
# set's runner, and names REASON on stderr.
expect_full() {
  local label="${1}" dir="${2}" reason="${3}" out err status=0
  shift 3
  out="$(bash "$QUICK" --list --root "$dir" "$@" 2> "$TEST_ROOT/stderr")" || status=$?
  err="$(cat "$TEST_ROOT/stderr")"
  case "$err" in
    "run-quick: full offline set: "*"$reason"*) matched=1 ;;
    *) matched=0 ;;
  esac
  if [ "$status" -eq 0 ] && [ "$out" = "$FULL" ] && [ "$matched" -eq 1 ]; then
    pass "$label"
  else
    fail "$label (exit $status, expected the reason: $reason)"
    printf '%s\n' "--- stdout" "$out" "--- stderr" "$err" | sed 's/^/      /'
  fi
}

echo "=== run-quick --list ==="

d="$(make_fixture empty)"
expect_list "an empty diff selects the always-run set only" "$d" "$(expected)"

d="$(make_fixture default-range)"
printf 'changed\n' >> "$d/lib/x.txt"
commit_all "$d" "change lib"
printf 'changed\n' >> "$d/src/one.txt"
expect_list "with no range, committed and uncommitted changes both count" "$d" "$(expected tests/a.sh tests/b.sh tests/c.sh)"
expect_list "an explicit range leaves the working tree out" "$d" "$(expected tests/a.sh tests/c.sh)" main..work

d="$(make_fixture staged)"
printf 'new\n' > "$d/src/new.txt"
git -C "$d" add src/new.txt
expect_list "a staged new file counts" "$d" "$(expected tests/a.sh)"

d="$(make_fixture union)"
printf 'changed\n' >> "$d/src/one.txt"
commit_all "$d" "change one"
expect_list "a path matching two rules selects the union" "$d" "$(expected tests/a.sh tests/b.sh)" main..work

d="$(make_fixture one-rule)"
printf 'changed\n' >> "$d/src/two.txt"
commit_all "$d" "change two"
expect_list "a path matching one rule selects that rule's suites" "$d" "$(expected tests/a.sh)" main..work

d="$(make_fixture star-slash)"
mkdir -p "$d/src/deep/er"
printf 'deep\n' > "$d/src/deep/er/f.txt"
commit_all "$d" "add a nested file"
expect_list "a star in a glob also matches a slash" "$d" "$(expected tests/a.sh)" main..work

d="$(make_fixture rename)"
mkdir -p "$d/moved"
git -C "$d" mv lib/x.txt moved/x.txt
commit_all "$d" "rename"
case "$(git -C "$d" diff --name-status -M main work)" in
  R*) pass "the fixture's rename is one git reports as a rename" ;;
  *) fail "the fixture's rename is one git reports as a rename" ;;
esac
expect_list "a rename counts under its old and its new path" "$d" "$(expected tests/a.sh tests/b.sh tests/c.sh)" main..work

d="$(make_fixture rename-out)"
git -C "$d" mv lib/x.txt other/x.txt
commit_all "$d" "rename to an unmatched path"
expect_full "a rename whose new path no rule matches selects the full set" "$d" "no rule matches other/x.txt" main..work

d="$(make_fixture deletion)"
git -C "$d" rm -q lib/x.txt
commit_all "$d" "delete"
expect_list "a deleted file counts under its path" "$d" "$(expected tests/a.sh tests/c.sh)" main..work

d="$(make_fixture unmatched)"
printf 'changed\n' >> "$d/other/z.txt"
commit_all "$d" "change other"
expect_full "a changed path no rule matches selects the full set" "$d" "no rule matches other/z.txt" main..work
printf 'changed\n' >> "$d/src/two.txt"
commit_all "$d" "change two as well"
expect_full "one unmatched path among matched ones still selects the full set" "$d" "no rule matches other/z.txt" main..work

d="$(make_fixture bad-line)"
write_map "$TEST_ROOT/no-tab.tsv" 'src/*|tests/a.sh' 'lib/* tests/c.sh'
expect_full "a map line with no tab selects the full set" "$d" "map line does not parse" --map "$TEST_ROOT/no-tab.tsv"
printf 'src/*\ttests/a.sh\ttests/b.sh\n' > "$TEST_ROOT/two-tabs.tsv"
expect_full "a map line with two tabs selects the full set" "$d" "map line does not parse" --map "$TEST_ROOT/two-tabs.tsv"
printf 'src/*\t \n' > "$TEST_ROOT/no-suite.tsv"
expect_full "a map line with no suite selects the full set" "$d" "map line does not parse" --map "$TEST_ROOT/no-suite.tsv"
printf '\ttests/a.sh\n' > "$TEST_ROOT/no-glob.tsv"
expect_full "a map line with no glob selects the full set" "$d" "map line does not parse" --map "$TEST_ROOT/no-glob.tsv"
expect_full "a map that does not exist selects the full set" "$d" "no map at" --map "$TEST_ROOT/absent.tsv"

d="$(make_fixture not-a-file)"
write_map "$TEST_ROOT/missing-suite.tsv" 'src/*|tests/a.sh tests/missing.sh'
expect_full "a suite name that is not a file selects the full set" "$d" "map names tests/missing.sh, which is not a file" --map "$TEST_ROOT/missing-suite.tsv"
rm "$d/tests/skill-size/test-skill-size.sh"
expect_full "an always-run suite that is not a file selects the full set" "$d" "always-run suite tests/skill-size/test-skill-size.sh is not a file"

d="$(make_fixture bad-range)"
expect_full "a base git cannot resolve selects the full set" "$d" "git cannot resolve nosuch" nosuch..work
expect_full "a head git cannot resolve selects the full set" "$d" "git cannot resolve nosuch" main..nosuch
expect_full "an argument that is not a range selects the full set" "$d" "is not <base>..<head>" work
git -C "$d" branch -q -m main trunk
expect_full "no branch named main selects the full set when no range is given" "$d" "no merge base with main"

d="$(make_fixture paths-from)"
printf '%s\n' src/two.txt lib/x.txt > "$TEST_ROOT/paths"
expect_list "--paths-from takes the changed paths from a file" "$d" "$(expected tests/a.sh tests/c.sh)" --paths-from "$TEST_ROOT/paths"
: > "$TEST_ROOT/no-paths"
expect_list "--paths-from with an empty file selects the always-run set" "$d" "$(expected)" --paths-from "$TEST_ROOT/no-paths"
expect_full "--paths-from a file that does not exist selects the full set" "$d" "no path list at" --paths-from "$TEST_ROOT/absent-paths"

d="$(make_fixture usage)"
status=0
bash "$QUICK" --list --root "$d" --no-such-option > /dev/null 2>&1 || status=$?
if [ "$status" -eq 2 ]; then pass "an unknown option is a usage error"; else fail "an unknown option is a usage error (exit $status)"; fi
status=0
bash "$QUICK" --list --root "$d" main..work main..work > /dev/null 2>&1 || status=$?
if [ "$status" -eq 2 ]; then pass "two ranges are a usage error"; else fail "two ranges are a usage error (exit $status)"; fi

status=0
bash "$QUICK" --list --root "$d" --paths-from "$TEST_ROOT/paths" main..work > /dev/null 2>&1 || status=$?
if [ "$status" -eq 2 ]; then pass "--paths-from with a range is a usage error"; else fail "--paths-from with a range is a usage error (exit $status)"; fi

echo
if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "All run-quick --list tests passed"
