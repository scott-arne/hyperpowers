#!/usr/bin/env bash
# Checks this repository's tests/quick-map.tsv against the repository itself:
# the map parses and names only real suites, every tracked path matches a
# rule, no rule names the offline set, every suite of the offline set can be
# selected, and the state suites are named only where they belong. Nothing is
# run but --list.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
QUICK="$REPO_ROOT/tests/run-quick.sh"
MAP="$REPO_ROOT/tests/quick-map.tsv"
OFFLINE=tests/run-offline.sh
STATE=tests/sdd/test-sdd-state.sh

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

# list_for PATH...: run --list as if exactly these paths changed, in this
# shell, and set list_out to its stdout and list_status to its exit status.
# Its stderr is left in $TEST_ROOT/stderr.
list_for() {
  printf '%s\n' "$@" > "$TEST_ROOT/paths"
  list_status=0
  bash "$QUICK" --list --paths-from "$TEST_ROOT/paths" > "$TEST_ROOT/stdout" 2> "$TEST_ROOT/stderr" || list_status=$?
  list_out="$(cat "$TEST_ROOT/stdout")"
}

# selects LABEL PATH SUITE: a change to PATH selects SUITE, with no doubt.
selects() {
  list_for "${2}"
  if [ "$list_status" -eq 0 ] && grep -qxF -- "${3}" < <(printf '%s\n' "$list_out"); then
    pass "${1}"
  else
    fail "${1} (exit $list_status)"
    sed 's/^/      /' "$TEST_ROOT/stderr"
  fi
}

# leaves_out LABEL PATH SUITE: a change to PATH selects a quick set without
# SUITE, with no doubt.
leaves_out() {
  list_for "${2}"
  if [ "$list_status" -eq 0 ] && ! grep -qxF -- "${3}" < <(printf '%s\n' "$list_out"); then
    pass "${1}"
  else
    fail "${1} (exit $list_status)"
    printf '%s\n' "$list_out" | sed 's/^/      /'
    sed 's/^/      /' "$TEST_ROOT/stderr"
  fi
}

echo "=== quick map ==="

: > "$TEST_ROOT/none"
status=0
out="$(bash "$QUICK" --list --paths-from "$TEST_ROOT/none" 2> "$TEST_ROOT/stderr")" || status=$?
if [ "$status" -eq 0 ] && [ -n "$out" ] && ! grep -q '^run-quick: map doubt:' "$TEST_ROOT/stderr"; then
  pass "the map parses and every suite it names is a file"
else
  fail "the map parses and every suite it names is a file (exit $status)"
  sed 's/^/      /' "$TEST_ROOT/stderr"
fi
always="$out"

git -C "$REPO_ROOT" -c core.quotepath=off ls-files > "$TEST_ROOT/tracked"
status=0
out="$(bash "$QUICK" --list --paths-from "$TEST_ROOT/tracked" 2> "$TEST_ROOT/stderr")" || status=$?
if [ "$status" -eq 0 ]; then
  pass "every tracked path matches a rule"
else
  fail "every tracked path matches a rule (exit $status)"
  sed 's/^/      /' "$TEST_ROOT/stderr"
fi
everything="$out"

# A per-task check never runs the full offline set, so no rule may name it,
# under any spelling: each suite is normalized (".", "..", repeated slashes)
# before the comparison.
offline_rules="$(awk -F '\t' -v offline="$OFFLINE" '
  function norm(p,   parts, k, n, i, out) {
    n = split(p, parts, "/"); k = 0
    for (i = 1; i <= n; i++) {
      if (parts[i] == "" || parts[i] == ".") continue
      if (parts[i] == ".." && k > 0 && stack[k] != "..") { k--; continue }
      stack[++k] = parts[i]
    }
    out = ""
    for (i = 1; i <= k; i++) out = out (i > 1 ? "/" : "") stack[i]
    return out
  }
  /^#/ || NF < 2 { next }
  { n = split($2, w, /[[:space:]]+/); for (i = 1; i <= n; i++) if (w[i] != "" && norm(w[i]) == offline) { print $1; next } }
' "$MAP")"
if [ -z "$offline_rules" ]; then
  pass "no rule names $OFFLINE"
else
  fail "rules that name $OFFLINE: $(printf '%s' "$offline_rules" | tr '\n' ' ')"
fi

# With every tracked path changed, the selection is every suite the map can
# reach, so a suite of the offline set missing from it can never be selected.
# A runner without --list would run the whole set here, so that is checked
# before it is called.
if ! grep -q -- '--list) LIST=1' "$REPO_ROOT/$OFFLINE"; then
  fail "$OFFLINE has no --list option"
else
  unreachable=""
  listed=0
  while IFS= read -r suite; do
    [ -n "$suite" ] || continue
    listed=$((listed + 1))
    grep -qxF -- "$suite" < <(printf '%s\n' "$everything") || unreachable="$unreachable $suite"
  done < <(bash "$REPO_ROOT/$OFFLINE" --list)
  if [ "$listed" -gt 0 ] && [ -z "$unreachable" ]; then
    pass "every suite of the offline set is selected by some path"
  else
    fail "of $listed offline suites, no rule selects:$unreachable"
  fi
fi

# The always-run set is what the spec fixes: shell lint, frontmatter,
# packaging and the size test.
want="$(printf '%s\n' tests/shell-lint/test-lint-shell.sh tests/packaging/test-skill-frontmatter.sh tests/packaging/test-package-skill.sh tests/packaging/test-no-orphan-skill-files.sh tests/skill-size/test-skill-size.sh | LC_ALL=C sort)"
if [ "$always" = "$want" ]; then
  pass "an empty diff selects the always-run set"
else
  fail "an empty diff selects the always-run set"
  printf '%s\n' "$always" | sed 's/^/      /'
fi

# The state suites: named only by rules for the SDD scripts and tests/sdd/.
strays="$(awk -F '\t' -v state="$STATE" '
  /^#/ || NF < 2 { next }
  index(" " $2 " ", " " state " ") == 0 { next }
  $1 !~ /^skills\/subagent-driven-development\/scripts\// && $1 !~ /^tests\/sdd\// { print $1 }
' "$MAP")"
if [ -z "$strays" ]; then
  pass "only rules under the SDD scripts and tests/sdd/ name the state suites"
else
  fail "rules outside the SDD scripts and tests/sdd/ name the state suites: $strays"
fi
selects "a change to sdd-state selects the state suites" skills/subagent-driven-development/scripts/sdd-state "$STATE"
selects "a change to sdd-common.sh selects the state suites" skills/subagent-driven-development/scripts/sdd-common.sh "$STATE"
selects "a change to a state suite selects the state suites" tests/sdd/state/test-next.sh "$STATE"
leaves_out "a change to SDD skill prose leaves the state suites out" skills/subagent-driven-development/task-loop.md "$STATE"
leaves_out "a change to another skill leaves the state suites out" skills/brainstorming/SKILL.md "$STATE"
leaves_out "a change to a hook leaves the state suites out" hooks/session-start "$STATE"
leaves_out "a change to the SDD contract test leaves the state suites out" tests/sdd/test-sdd-contract.sh "$STATE"

# tests/sdd/test-tracked-job.sh was split into the test-tracked-job*.sh
# suites: every rule that names one of them names them all, so a path that
# selects the original selects every part.
tj_parts="$(cd "$REPO_ROOT" && printf '%s ' tests/sdd/test-tracked-job*.sh)"
partial="$(awk -F '\t' -v parts="$tj_parts" '
  /^#/ || NF < 2 { next }
  { n = split(parts, p, " "); named = 0; missing = 0
    for (i = 1; i <= n; i++) { if (index(" " $2 " ", " " p[i] " ")) named++; else missing++ }
    if (named > 0 && missing > 0) print $1 }
' "$MAP")"
if [ "$(printf '%s' "$tj_parts" | wc -w | tr -d ' ')" -gt 1 ] && [ -z "$partial" ]; then
  pass "every rule that names a tracked-job suite names all of them"
else
  fail "rules that name only some of the tracked-job suites ($tj_parts): $(printf '%s' "${partial:-none}" | tr '\n' ' ')"
fi
selects "a change to the tracked-job library selects the tracked-job suites" tests/sdd/tracked-job/lib.sh tests/sdd/test-tracked-job-stop.sh

# Every SDD script selects at least one suite of its own, beyond the docs
# check that every skill file selects.
while IFS= read -r script; do
  list_for "$script"
  if [ "$list_status" -eq 0 ] && grep -qE '^tests/(sdd|claude-code)/' < <(printf '%s\n' "$list_out"); then
    pass "$script selects a suite under tests/sdd/ or tests/claude-code/"
  else
    fail "$script selects no suite under tests/sdd/ or tests/claude-code/"
  fi
done < <(git -C "$REPO_ROOT" ls-files skills/subagent-driven-development/scripts)

selects "a changed suite selects itself" tests/sdd/test-sdd-layout.sh tests/sdd/test-sdd-layout.sh
selects "a skill change selects the docs check" skills/test-driven-development/SKILL.md tests/docs/test-docs-skills.sh
selects "a brainstorm-server change selects its npm suite" skills/brainstorming/scripts/server.cjs tests/brainstorm-server/package.json
selects "a change to a shell file under tests/ selects the here-string fence" tests/sdd/test-sdd-layout.sh tests/hooks/test-no-heredocs-in-hooks.sh
selects "a change to a nested state suite selects the here-string fence" tests/sdd/state/test-next.sh tests/hooks/test-no-heredocs-in-hooks.sh

# The fence reaches shell files under tests/ through the rules that already
# cover them, not through a catch-all: a catch-all would match a new suite no
# rule names, and that path has to be a map doubt, which fails the quick
# check until a rule names the new suite. The rules are matched here the way
# run-quick matches them (bash case, * crosses "/"), over the files the fence
# scans: a .sh name or a sh/bash shebang.
fence=tests/hooks/test-no-heredocs-in-hooks.sh
fence_globs=()
fence_named=()
while IFS=$'\t' read -r glob rule_suites; do
  case "$glob" in "" | "#"*) continue ;; esac
  fence_globs+=("$glob")
  case " $rule_suites " in *" $fence "*) fence_named+=(1) ;; *) fence_named+=(0) ;; esac
done < "$MAP"
missing_fence=""
shell_files=0
shebang_re='^#!.*(/|[[:space:]])(ba)?sh([[:space:]]|$)'
while IFS= read -r -d '' f; do
  case "$f" in
    *.sh) ;;
    *)
      first=""
      IFS= read -r first < "$REPO_ROOT/$f" 2>/dev/null || true
      [[ "$first" =~ $shebang_re ]] || continue
      ;;
  esac
  shell_files=$((shell_files + 1))
  hit=0
  named=0
  for i in "${!fence_globs[@]}"; do
    # shellcheck disable=SC2254 # the map's glob is a pattern by design
    case "$f" in
      ${fence_globs[$i]}) hit=1; [ "${fence_named[$i]}" -eq 1 ] && named=1 ;;
    esac
  done
  [ "$hit" -eq 1 ] && [ "$named" -eq 0 ] && missing_fence="$missing_fence $f"
done < <(git -C "$REPO_ROOT" ls-files -z -- tests)
if [ "$shell_files" -gt 0 ] && [ -z "$missing_fence" ]; then
  pass "every mapped shell file under tests/ selects the here-string fence ($shell_files files)"
else
  fail "mapped shell files under tests/ that do not select the here-string fence:${missing_fence:- none of $shell_files}"
fi
list_for tests/sdd/test-unmapped-suite.sh
if [ "$list_status" -eq 1 ] && grep -qxF 'run-quick: map doubt: no rule matches tests/sdd/test-unmapped-suite.sh' "$TEST_ROOT/stderr"; then
  pass "a new suite under tests/ that no rule names is a map doubt"
else
  fail "a new suite under tests/ that no rule names is a map doubt (exit $list_status)"
  sed 's/^/      /' "$TEST_ROOT/stderr"
fi

echo
if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "All quick-map tests passed"
