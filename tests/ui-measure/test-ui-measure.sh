#!/usr/bin/env bash
# Runs the ui-measure suites: the in-page checks over fixture pages, onScreen's
# settle option, the focus target path walker, Playwright resolution and
# install, and the command's exit codes and output files. Each prints its own
# PASS, FAIL and SKIP lines. The Chrome-based checks print SKIP where Chrome
# cannot start (in a sandbox, for one), the settle checks print SKIP unless
# playwright-core resolves through UI_MEASURE_TEST_ROOT, and the command's
# Playwright group prints SKIP unless it resolves through UI_MEASURE_TEST_ROOT
# or a `ui-measure --install`.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR" || exit 2
FAILURES=0
for suite in in-page.test.cjs settle.test.mjs target-path.test.mjs resolve-install.test.mjs cli.test.cjs; do
  node "$suite" || { echo "FAIL: $suite exited non-zero"; FAILURES=$((FAILURES + 1)); }
done
[ "$FAILURES" -eq 0 ] || exit 1
