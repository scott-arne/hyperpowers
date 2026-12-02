#!/usr/bin/env bash
# The newest versioned heading in CHANGELOG.md is the version vrzn manages.
#
# v6.20.0 was tagged with no changelog entry. vrzn.toml lists the manifests
# that carry the version; this check reads each one and fails unless they
# agree with each other and with the first `## X.Y.Z` heading in
# CHANGELOG.md. A `## Unreleased` heading may sit above it while work is in
# flight: the release commit renames it to the new version, and until it
# does, a bumped manifest fails here.
#
# Usage: test-changelog-version.sh
#   CHANGELOG_VERSION_ROOT=<dir>   check <dir> instead of this repository
# The fixture cases below use it to prove each rule fails when it should.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

FAILURES=0
pass() { echo "  [PASS] ${1}"; }
fail() { echo "  [FAIL] ${1}"; FAILURES=$((FAILURES + 1)); }

# changelog_version FILE: X.Y.Z from the first heading of the form
# "## X.Y.Z" or "## X.Y.Z (date)", or nothing.
changelog_version() {
  sed -n 's/^## \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\( .*\)\{0,1\}$/\1/p' "${1}" | head -n 1
}

# manifest_version FILE: the value of the first "version" key, or nothing.
manifest_version() {
  sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*$/\1/p' "${1}" | head -n 1
}

# check_root ROOT: one line per finding; returns 1 when any is a FAIL.
check_root() {
  local root="${1}" heading file version bad=0 seen=0
  if [ ! -f "$root/CHANGELOG.md" ] || [ ! -f "$root/vrzn.toml" ]; then
    echo "  FAIL: $root needs both CHANGELOG.md and vrzn.toml"
    return 1
  fi
  heading="$(changelog_version "$root/CHANGELOG.md")"
  if [ -z "$heading" ]; then
    echo "  FAIL: CHANGELOG.md has no '## X.Y.Z' heading"
    return 1
  fi
  # A file key may use either TOML string quote and carry a trailing comment.
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    seen=$((seen + 1))
    if [ ! -f "$root/$file" ]; then
      echo "  FAIL: vrzn.toml lists $file, which does not exist"
      bad=1
      continue
    fi
    version="$(manifest_version "$root/$file")"
    if [ "$version" = "$heading" ]; then
      echo "  PASS: $file is $version"
    else
      echo "  FAIL: $file is ${version:-unversioned}, and the newest CHANGELOG.md heading is $heading"
      bad=1
    fi
  done < <(sed -nE "s/^file[[:space:]]*=[[:space:]]*(\"([^\"]*)\"|'([^']*)')[[:space:]]*(#.*)?$/\\2\\3/p" "$root/vrzn.toml")
  if [ "$seen" -eq 0 ]; then
    echo "  FAIL: vrzn.toml lists no file"
    bad=1
  fi
  return "$bad"
}

if [ -n "${CHANGELOG_VERSION_ROOT:-}" ]; then
  check_root "$CHANGELOG_VERSION_ROOT"
  exit $?
fi

TEST_ROOT="$(mktemp -d)" || { echo "mktemp failed" >&2; exit 1; }
cleanup() { rm -rf "${TEST_ROOT:?}"; }
trap cleanup EXIT

# write_fixture ROOT MANIFEST_VERSION HEADING_LINE...: a root with one
# manifest and a changelog whose headings are the remaining arguments.
write_fixture() {
  local root="${1}" version="${2}" line
  shift 2
  mkdir -p "$root"
  printf '[[locations]]\nfile = "package.json"\ntype = "package-json"\n' > "$root/vrzn.toml"
  printf '{\n  "name": "fixture",\n  "version": "%s"\n}\n' "$version" > "$root/package.json"
  printf '# Changelog\n\n' > "$root/CHANGELOG.md"
  for line in "$@"; do
    printf '%s\n\n- An entry.\n\n' "$line" >> "$root/CHANGELOG.md"
  done
}

run_fixture() {
  CHANGELOG_VERSION_ROOT="${1}" bash "$SCRIPT_DIR/test-changelog-version.sh"
}

echo "=== changelog version: the rules, over fixture roots ==="
fx="$TEST_ROOT/match"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)" "## 1.1.0 (2026-01-01)"
if out="$(run_fixture "$fx")"; then pass "a newest heading equal to the manifest version passes"; else fail "a newest heading equal to the manifest version passes ($out)"; fi

fx="$TEST_ROOT/missing"; write_fixture "$fx" 1.2.0 "## 1.1.0 (2026-01-01)"
rc=0; out="$(run_fixture "$fx")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'FAIL: package.json is 1.2.0, and the newest CHANGELOG.md heading is 1.1.0'; then pass "a release with no changelog entry fails"; else fail "a release with no changelog entry fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/unreleased"; write_fixture "$fx" 1.2.0 "## Unreleased" "## 1.2.0 (2026-01-02)"
if out="$(run_fixture "$fx")"; then pass "an Unreleased heading above the current version passes"; else fail "an Unreleased heading above the current version passes ($out)"; fi

fx="$TEST_ROOT/unrenamed"; write_fixture "$fx" 1.3.0 "## Unreleased" "## 1.2.0 (2026-01-02)"
rc=0; out="$(run_fixture "$fx")" || rc=$?
if [ "$rc" -eq 1 ]; then pass "a bump that leaves the entry under Unreleased fails"; else fail "a bump that leaves the entry under Unreleased fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/drift"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)"
mkdir -p "$fx/.claude-plugin"
printf '{\n  "version": "1.1.0"\n}\n' > "$fx/.claude-plugin/plugin.json"
printf '\n[[locations]]\nfile = ".claude-plugin/plugin.json"\ntype = "package-json"\n' >> "$fx/vrzn.toml"
rc=0; out="$(run_fixture "$fx")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'FAIL: .claude-plugin/plugin.json is 1.1.0'; then pass "a manifest that disagrees fails"; else fail "a manifest that disagrees fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/noheading"; write_fixture "$fx" 1.2.0
rc=0; out="$(run_fixture "$fx")" || rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q "no '## X.Y.Z' heading"; then pass "a changelog with no versioned heading fails"; else fail "a changelog with no versioned heading fails (rc=$rc: $out)"; fi

fx="$TEST_ROOT/single-quoted"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)"
printf "[[locations]]\nfile = 'package.json'\ntype = \"package-json\"\n" > "$fx/vrzn.toml"
if out="$(run_fixture "$fx")" && printf '%s\n' "$out" | grep -q 'PASS: package.json is 1.2.0'; then pass "a single-quoted file key is read"; else fail "a single-quoted file key is read ($out)"; fi

fx="$TEST_ROOT/commented"; write_fixture "$fx" 1.2.0 "## 1.2.0 (2026-01-02)"
printf '[[locations]]\nfile = "package.json"  # the npm manifest\ntype = "package-json"\n' > "$fx/vrzn.toml"
if out="$(run_fixture "$fx")" && printf '%s\n' "$out" | grep -q 'PASS: package.json is 1.2.0'; then pass "a file key with a trailing comment is read"; else fail "a file key with a trailing comment is read ($out)"; fi

echo "=== changelog version: this repository ==="
if out="$(check_root "$REPO_ROOT")"; then
  pass "the newest CHANGELOG.md heading is the version every vrzn manifest carries"
else
  fail "the newest CHANGELOG.md heading is the version every vrzn manifest carries"
fi
printf '%s\n' "$out"

echo
if [ "$FAILURES" -gt 0 ]; then
  echo "STATUS: FAILED ($FAILURES failures)"
  exit 1
fi
echo "STATUS: PASSED"
