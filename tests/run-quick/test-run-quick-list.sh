#!/usr/bin/env bash
# Proves the selection rules of tests/run-quick.sh through its --list seam
# (docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md,
# Part 2, and docs/hyperpowers/specs/2026-12-12-quick-check-doubts-design.md
# for the doubts). Each case builds a small git repository with its own map
# and a known diff, and compares the suites --list prints, its doubts and its
# exit status with the expected ones. No suite is run.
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

# has_offline TEXT: TEXT has the line tests/run-offline.sh, which no case may
# print: a per-task check never runs the full offline set.
has_offline() { grep -qxF tests/run-offline.sh < <(printf '%s\n' "${1}"); }

# has_doubt TEXT REASON: TEXT has the map doubt line for REASON, either whole
# or followed by ": " and the map line it quotes.
has_doubt() {
  local line want="run-quick: map doubt: ${2}"
  while IFS= read -r line; do
    [ "$line" = "$want" ] && return 0
    case "$line" in "$want: "*) return 0 ;; esac
  done < <(printf '%s\n' "${1}")
  return 1
}

# expect_doubt LABEL DIR WANT COUNT REASON... [-- ARGS...]: --list exits 1,
# prints WANT, and prints exactly COUNT map doubt lines on stderr, one for each
# REASON among them. ARGS go after --, so the reasons can be any number.
expect_doubt() {
  local label="${1}" dir="${2}" want="${3}" count="${4}" out err status=0 got ok=1 reason
  local reasons=()
  shift 4
  while [ $# -gt 0 ] && [ "$1" != -- ]; do reasons+=("$1"); shift; done
  [ $# -eq 0 ] || shift
  out="$(bash "$QUICK" --list --root "$dir" "$@" 2> "$TEST_ROOT/stderr")" || status=$?
  err="$(cat "$TEST_ROOT/stderr")"
  got=$(printf '%s\n' "$err" | grep -c '^run-quick: map doubt: ' || true)
  [ "$status" -eq 1 ] && [ "$out" = "$want" ] && [ "$got" -eq "$count" ] || ok=0
  ! has_offline "$out" || ok=0
  for reason in ${reasons[@]+"${reasons[@]}"}; do
    has_doubt "$err" "$reason" || ok=0
  done
  if [ "$ok" -eq 1 ]; then
    pass "$label"
  else
    fail "$label (exit $status, $got map doubt(s), expected $count)"
    printf '%s\n' "--- expected" "$want" "--- stdout" "$out" "--- stderr" "$err" | sed 's/^/      /'
  fi
}

# expect_command_doubt LABEL DIR REASON [ARGS...]: --list exits 2, prints
# nothing on stdout, and names REASON on a stderr line starting "run-quick: ".
expect_command_doubt() {
  local label="${1}" dir="${2}" reason="${3}" out err status=0 matched=0 line
  shift 3
  out="$(bash "$QUICK" --list --root "$dir" "$@" 2> "$TEST_ROOT/stderr")" || status=$?
  err="$(cat "$TEST_ROOT/stderr")"
  while IFS= read -r line; do
    case "$line" in "run-quick: "*"$reason"*) matched=1 ;; esac
  done < <(printf '%s\n' "$err")
  if [ "$status" -eq 2 ] && [ -z "$out" ] && [ "$matched" -eq 1 ] && ! has_offline "$out"; then
    pass "$label"
  else
    fail "$label (exit $status, expected the reason: $reason)"
    printf '%s\n' "--- stdout" "$out" "--- stderr" "$err" | sed 's/^/      /'
  fi
}

# drop_tree DIR REV: delete the loose object of REV's root tree, so a diff
# that reads it fails while REV itself still resolves.
drop_tree() {
  local tree
  tree=$(git -C "${1}" rev-parse "${2}^{tree}")
  rm -f "${1}/.git/objects/${tree:0:2}/${tree:2}"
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
expect_doubt "a rename whose new path no rule matches is a map doubt" "$d" "$(expected tests/a.sh tests/c.sh)" 1 \
  "no rule matches other/x.txt" -- main..work

d="$(make_fixture deletion)"
git -C "$d" rm -q lib/x.txt
commit_all "$d" "delete"
expect_list "a deleted file counts under its path" "$d" "$(expected tests/a.sh tests/c.sh)" main..work

# A path gone from the head needs no rule: the only rule that could clear it
# would name a file that no longer exists. A path a rule matches still selects.
d="$(make_fixture deletion-unmatched)"
git -C "$d" rm -q other/z.txt
commit_all "$d" "delete an unmatched file"
expect_list "a deleted file no rule matches is not a map doubt" "$d" "$(expected)" main..work

d="$(make_fixture rename-in)"
git -C "$d" mv other/z.txt src/z.txt
commit_all "$d" "rename from an unmatched path"
case "$(git -C "$d" diff --name-status -M main work)" in
  R*) pass "the fixture's rename in is one git reports as a rename" ;;
  *) fail "the fixture's rename in is one git reports as a rename" ;;
esac
expect_list "a rename whose old path no rule matches is not a map doubt" "$d" "$(expected tests/a.sh)" main..work

d="$(make_fixture worktree-deletion)"
rm "$d/other/z.txt"
expect_list "with no range, a deleted file no rule matches is not a map doubt" "$d" "$(expected)"
printf 'new\n' > "$d/other/new.txt"
git -C "$d" add other/new.txt
expect_doubt "with no range, an added file no rule matches is still a map doubt" "$d" "$(expected)" 1 \
  "no rule matches other/new.txt"

d="$(make_fixture unmatched)"
printf 'changed\n' >> "$d/other/z.txt"
commit_all "$d" "change other"
expect_doubt "a changed path no rule matches is a map doubt" "$d" "$(expected)" 1 \
  "no rule matches other/z.txt" -- main..work
printf 'changed\n' >> "$d/src/two.txt"
commit_all "$d" "change two as well"
expect_doubt "one unmatched path among matched ones is a map doubt, and the matched ones keep their suites" "$d" "$(expected tests/a.sh)" 1 \
  "no rule matches other/z.txt" -- main..work

d="$(make_fixture every-unmatched)"
printf '%s\n' other/z.txt other/y.txt > "$TEST_ROOT/two-unmatched"
expect_doubt "every unmatched path is reported" "$d" "$(expected)" 2 \
  "no rule matches other/z.txt" "no rule matches other/y.txt" -- --paths-from "$TEST_ROOT/two-unmatched"
printf '%s\n' other/z.txt other/z.txt > "$TEST_ROOT/twice-unmatched"
expect_doubt "a path listed twice is reported once" "$d" "$(expected)" 1 \
  "no rule matches other/z.txt" -- --paths-from "$TEST_ROOT/twice-unmatched"

d="$(make_fixture bad-line)"
write_map "$TEST_ROOT/no-tab.tsv" 'src/*|tests/a.sh' 'lib/* tests/c.sh'
printf '%s\n' src/two.txt lib/x.txt > "$TEST_ROOT/bad-line-paths"
expect_doubt "a map line with no tab is a map doubt, and the lines that parse still select" "$d" "$(expected tests/a.sh)" 2 \
  "map line 2 does not parse (no tab): lib/* tests/c.sh" "no rule matches lib/x.txt" -- --map "$TEST_ROOT/no-tab.tsv" --paths-from "$TEST_ROOT/bad-line-paths"
printf 'src/*\ttests/a.sh\ttests/b.sh\n' > "$TEST_ROOT/two-tabs.tsv"
expect_doubt "a map line with two tabs is a map doubt" "$d" "$(expected)" 1 \
  "map line 1 does not parse (more than one tab)" -- --map "$TEST_ROOT/two-tabs.tsv"
printf 'src/*\t \n' > "$TEST_ROOT/no-suite.tsv"
expect_doubt "a map line with no suite is a map doubt" "$d" "$(expected)" 1 \
  "map line 1 does not parse (no suite)" -- --map "$TEST_ROOT/no-suite.tsv"
printf '\ttests/a.sh\n' > "$TEST_ROOT/no-glob.tsv"
expect_doubt "a map line with no glob is a map doubt" "$d" "$(expected)" 1 \
  "map line 1 does not parse (no glob)" -- --map "$TEST_ROOT/no-glob.tsv"
expect_command_doubt "a map that does not exist exits 2" "$d" "no map at" --map "$TEST_ROOT/absent.tsv"

# The range keeps git off the working tree, which would otherwise try to read
# the unreadable map and fail its diff first.
d="$(make_fixture unreadable-map)"
if [ "$(id -u)" -eq 0 ]; then
  echo "  [SKIP] a map that cannot be read exits 2 (root reads it anyway)"
else
  chmod 000 "$d/tests/quick-map.tsv"
  expect_command_doubt "a map that cannot be read exits 2" "$d" "cannot read map at tests/quick-map.tsv" main..work
  chmod 644 "$d/tests/quick-map.tsv"
fi

d="$(make_fixture not-a-file)"
printf '%s\n' src/two.txt > "$TEST_ROOT/src-two"
write_map "$TEST_ROOT/missing-suite.tsv" 'src/*|tests/a.sh tests/missing.sh'
expect_doubt "a suite name that is not a file is a map doubt, and its rule keeps its other suites" "$d" "$(expected tests/a.sh)" 1 \
  "map line 1 names tests/missing.sh, which is not a file" -- --map "$TEST_ROOT/missing-suite.tsv" --paths-from "$TEST_ROOT/src-two"
write_map "$TEST_ROOT/only-missing.tsv" 'src/*|tests/missing.sh'
expect_doubt "a rule whose only suite is missing still matches its paths" "$d" "$(expected)" 1 \
  "map line 1 names tests/missing.sh, which is not a file" -- --map "$TEST_ROOT/only-missing.tsv" --paths-from "$TEST_ROOT/src-two"
write_map "$TEST_ROOT/missing-twice.tsv" 'src/*|tests/missing.sh tests/missing.sh'
expect_doubt "a suite named twice on one line is reported once" "$d" "$(expected)" 1 \
  "map line 1 names tests/missing.sh, which is not a file" -- --map "$TEST_ROOT/missing-twice.tsv" --paths-from "$TEST_ROOT/src-two"
write_map "$TEST_ROOT/names-offline.tsv" 'src/*|tests/a.sh tests/run-offline.sh'
expect_doubt "a rule naming the full set is a map doubt" "$d" "$(expected tests/a.sh)" 1 \
  "map line 1 names tests/run-offline.sh, which a per-task check never runs" -- --map "$TEST_ROOT/names-offline.tsv" --paths-from "$TEST_ROOT/src-two"
# Another spelling of the same file is the same doubt, so a rule cannot reach
# the full set by writing its path differently.
printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$d/tests/run-offline.sh"
write_map "$TEST_ROOT/names-offline-dot.tsv" 'src/*|tests/a.sh ./tests/run-offline.sh'
expect_doubt "a rule naming the full set as ./tests/run-offline.sh is a map doubt" "$d" "$(expected tests/a.sh)" 1 \
  "map line 1 names ./tests/run-offline.sh, which a per-task check never runs" -- --map "$TEST_ROOT/names-offline-dot.tsv" --paths-from "$TEST_ROOT/src-two"
write_map "$TEST_ROOT/names-offline-up.tsv" 'src/*|tests/a.sh tests/../tests/run-offline.sh'
expect_doubt "a rule naming the full set through .. is a map doubt" "$d" "$(expected tests/a.sh)" 1 \
  "map line 1 names tests/../tests/run-offline.sh, which a per-task check never runs" -- --map "$TEST_ROOT/names-offline-up.tsv" --paths-from "$TEST_ROOT/src-two"
rm "$d/tests/run-offline.sh"
rm "$d/tests/skill-size/test-skill-size.sh"
expect_command_doubt "an always-run suite that is not a file exits 2" "$d" "always-run suite tests/skill-size/test-skill-size.sh is not a file"

d="$(make_fixture bad-range)"
expect_command_doubt "a base git cannot resolve exits 2" "$d" "git cannot resolve nosuch" nosuch..work
expect_command_doubt "a head git cannot resolve exits 2" "$d" "git cannot resolve nosuch" main..nosuch
expect_command_doubt "an argument that is not a range exits 2" "$d" "range work is not <base>..<head>" work
git -C "$d" branch -q -m main trunk
expect_command_doubt "no branch named main exits 2 when no range is given" "$d" "no merge base with main"

d="$(make_fixture range-diff-fails)"
printf 'changed\n' >> "$d/src/two.txt"
commit_all "$d" "change two"
drop_tree "$d" work
if git -C "$d" rev-parse -q --verify 'work^{commit}' > /dev/null; then
  pass "with its tree gone, work still resolves"
else
  fail "with its tree gone, work still resolves"
fi
expect_command_doubt "a range whose diff fails exits 2" "$d" "git diff main..work failed" main..work

d="$(make_fixture base-diff-fails)"
drop_tree "$d" main
expect_command_doubt "a merge-base diff that fails exits 2" "$d" "git diff against the merge base failed"

d="$(make_fixture paths-from)"
printf '%s\n' src/two.txt lib/x.txt > "$TEST_ROOT/paths"
expect_list "--paths-from takes the changed paths from a file" "$d" "$(expected tests/a.sh tests/c.sh)" --paths-from "$TEST_ROOT/paths"
: > "$TEST_ROOT/no-paths"
expect_list "--paths-from with an empty file selects the always-run set" "$d" "$(expected)" --paths-from "$TEST_ROOT/no-paths"
expect_command_doubt "--paths-from a file that does not exist exits 2" "$d" "no path list at" --paths-from "$TEST_ROOT/absent-paths"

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
