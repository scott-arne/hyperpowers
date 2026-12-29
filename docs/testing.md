# Testing Hyperpowers

Hyperpowers has two distinct kinds of tests, in two different repositories:

- **`tests/`** — does the plugin's non-LLM code work? Bash, node, and python
  tests over the hooks, the gate scripts, the SDD helpers, and each harness
  integration. These live here and run offline.
- **`evals/`** — do agents behave correctly in real LLM sessions? Quorum drives
  real agent CLI sessions of Claude Code and Codex and judges skill compliance
  with an LLM verifier. This is a **separate clone** of
  [hyperpowers-evals](https://github.com/scott-arne/hyperpowers-evals/), not a
  submodule, and it is gitignored here. Scenario and harness work gets
  committed in that repo, never in this one.

## Plugin tests

Most suites are standalone bash scripts; two directories are not. There is no
CI. `bash tests/run-offline.sh` runs the documented offline set, one script per
`bash` invocation; while working, `bash tests/run-quick.sh` runs the suites
that cover what you changed (see "The quick check" below).

| Directory | Covers | Runner |
|---|---|---|
| `tests/hooks/` | session-start context injection, the ungated notice, the Codex broker janitor, the heredoc fence (no heredoc or here-string in `hooks/`, no here-string in `tests/`), the SDD stop guard (`test-sdd-stop-guard.sh` runs the node unit matrix, `node --test hooks/lib/stop-guard.test.mjs` with `STOP_GUARD_BENCH=1`, whose four `# bench` lines it prints (the cold no-plan call, the warm no-plan median, the no-plan decision through a real wrapper process, and the with-plan decision), then the wrapper cases: the registration, the fail-open paths, a ledger left under the retired `state/` root, the bash/node clone-key parity, and the completion-pattern parity), the SDD dispatch guard (`test-sdd-dispatch-guard.sh` runs `node --test hooks/lib/dispatch-guard.test.mjs` with `DISPATCH_GUARD_BENCH=1`, whose three `# bench` lines it prints (the step-2 decision in-process, the same decision through a real wrapper process, and a refusal over a 64 MB transcript), then the wrapper cases: the registration, both refusals through the wrapper and through `run-hook.cmd`, silence for foreground and subagent calls, and the fail-open paths) | each `test-*.sh`, one per `bash` call |
| `tests/codex-review-gate/` | gate scripts (`verdict-normalize`, `gate-round`, `gate-run`, `gate-telemetry`, `gate-wait`, `ungated-ledger`, preflight, broker health), gate topology, and the gate-split losslessness proof | each `test-*.sh`, one per `bash` call |
| `tests/sdd/` | the subagent-driven-development contract, the step-file layout (`test-sdd-layout.sh`), the state library (`sdd-common.sh`), the state commands (`sdd-state`'s `start`, `done` and `status`, `next`, `deps` and the overlap check, `handback`, and `finish` with `prune --receipts`), the dependency graph, plans in stages and checkpoint tasks (`test-plan-stages.sh`), the receipt a finish leaves behind (`sdd-state finish`, `prune --receipts`), the tracked-job helper (`tracked-job`, in five suites that share `tests/sdd/tracked-job/lib.sh`; their process-identity cases skip where `ps` is unavailable, so run them outside a sandbox for the full set), and the re-read-after-compaction paragraph test | `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/sdd/test-sdd-common.sh`, `bash tests/sdd/test-plan-stages.sh`, `bash tests/sdd/test-sdd-state.sh` (runs the state suites in `tests/sdd/state/` in parallel; name suites to run a subset, as in `bash tests/sdd/test-sdd-state.sh start-done next`, and set `HYPERPOWERS_STATE_JOBS` to change how many run at once), `bash tests/sdd/test-sdd-state-finish-receipt.sh`, `bash tests/sdd/test-tracked-job.sh`, `bash tests/sdd/test-tracked-job-barrier.sh`, `bash tests/sdd/test-tracked-job-wait.sh`, `bash tests/sdd/test-tracked-job-stop.sh`, `bash tests/sdd/test-tracked-job-sweep.sh`, `bash tests/sdd/test-compaction-reread.sh` |
| `tests/claude-code/` | offline: SDD workspace derivation (the cache root, pointers), helper stdout and range guards, delivery resolution, worktree path policy, the planning-directory allowlist, the Finish suite wait helper, the Finish plan-removal commit, the workspace plan check and worktree start commit; live: skill tests that spawn the real `claude` CLI | offline: `test-sdd-dir-path.sh`, `test-codex-review-dir-path.sh`, `test-delivery-resolution.sh`, `test-worktree-path-policy.sh`, `test-docs-allowlist.sh`, `test-wait-exit.sh`, `test-plan-removal.sh`, `test-workspace-choice.sh`, one per `bash` call; live: `run-skill-tests.sh` (covers `test-subagent-driven-development.sh`; `--integration` adds `test-subagent-driven-development-integration.sh`), plus `test-worktree-native-preference.sh <phase> [runs]` (phases `green`, `pressure`, `choice`; with no argument it runs the skipped `red` phase and exercises nothing) |
| `tests/packaging/` | manifest wiring, the orphaned-skill-file guard, skill frontmatter, and the frontmatter rejection fixtures that prove the validator still rejects | each `test-*.sh`, one per `bash` call |
| `tests/brainstorm-server/` | the brainstorm server: JavaScript unit tests plus the start/stop and Windows-lifecycle shell tests, and the frame template's card render check (`card-layout.test.js` measures a wireframe card in headless Chrome and prints SKIP where Chrome cannot start) | `cd tests/brainstorm-server && npm test`; `bash tests/brainstorm-server/windows-lifecycle.test.sh` |
| `tests/ui-measure/` | ui-measure: the in-page checks over fixture pages in headless Chrome, the animation settle checks through Playwright (`settle.test.mjs`), Playwright resolution and install, and the command's exit codes and output files (the Playwright group needs `playwright-core` resolvable, through `UI_MEASURE_TEST_ROOT` or a `ui-measure --install`, and prints SKIP otherwise) | `bash tests/ui-measure/test-ui-measure.sh` |
| `tests/pi/` | the Pi extension | `node tests/pi/test-pi-extension.mjs` |
| `tests/opencode/`, `tests/kimi/`, `tests/antigravity/` | per-harness plugin loading, bootstrap caching, tool registration | each directory's `run-tests.sh` (default set); OpenCode's `test-tools.sh` and `test-priority.sh` are integration suites, run only with `run-tests.sh --integration` and an installed OpenCode |
| `tests/writing-skills/`, `tests/systematic-debugging/` | skill-specific structural checks, including writing-skills' rules on hooks and skill text and its split into sibling files (`test-writing-skills-contract.sh`) | each `test-*.sh`, one per `bash` call |
| `tests/communication/` | the communication skill's asking and showing rules and the skills that point at them (`test-communication-contract.sh`, including the move of Deciding Together from brainstorming to `asking.md`), and the `show` script: page rendering (`test-render-screen.sh`), `show file` (`test-show-file.sh`), `show diff`'s inline threshold, stat and path lines and configured-difftool case (`test-show-diff.sh`), and the forged-choice check (`test-show-forge.sh` drives headless Chrome against a real companion and prints SKIP where Chrome cannot start) | each `test-*.sh`, one per `bash` call |
| `tests/explicit-skill-requests/` | Haiku-specific, multi-turn, and skill-name-prompted behavior (live) | `tests/explicit-skill-requests/run-all.sh` |
| `tests/shell-lint/` | shellcheck over the repo's shell scripts | `bash tests/shell-lint/test-lint-shell.sh` |
| `tests/run-quick/` | the quick check: `run-quick.sh`'s selection rules and its doubts through `--list` against a fixture repository with its own map (`test-run-quick-list.sh`), its parallel run, result lines and exit status against stub suites (`test-run-quick-run.sh`), and this repository's `tests/quick-map.tsv` (`test-quick-map.sh`: the map parses, every tracked path matches a rule, no rule names `tests/run-offline.sh`, every suite of the offline set can be selected, and only the SDD scripts and `tests/sdd/` select the state suites) | each `test-*.sh`, one per `bash` call |
| `tests/docs/` | the documentation site: every skill has a page, the skills index links it, a page whose `source-digest` no longer matches its `sources` is reported (a warning, and a failure with `--release`), skill pages keep the template, no dollar amounts; plus the checker's own fixture test; and the changelog check (`test-changelog-version.sh`: the newest `## X.Y.Z` heading in `CHANGELOG.md` is the version every manifest in `vrzn.toml` carries) | each `test-*.sh`, one per `bash` call |
| `tests/skill-size/` | every `skills/*/SKILL.md` is under 20,000 bytes, the most Claude Code re-attaches after a compaction; an exception list names the skills still over the limit (empty since writing-skills was split), and it only shrinks | `bash tests/skill-size/test-skill-size.sh` |

Run one suite directly:

```bash
bash tests/codex-review-gate/test-verdict-normalize.sh
```

Run a directory's worth and fail if any suite fails. A loop that only echoes on
failure exits 0 and reads as green, and `bash tests/hooks/test-*.sh` runs only
the first file:

```bash
fails=0
for t in tests/hooks/test-*.sh; do bash "$t" || { echo "FAILED: $t"; fails=$((fails + 1)); }; done
[ "$fails" -eq 0 ]
```

The offline set is every `test-*.sh` outside `tests/claude-code/` and
`tests/explicit-skill-requests/` (excluding `tests/opencode/test-tools.sh` and
`tests/opencode/test-priority.sh`), the seven offline `tests/claude-code/` suites
named in the table, `npm test` in `tests/brainstorm-server/`, the
`windows-lifecycle.test.sh` test, and the Pi Node file. The live suites spawn
the real `claude` CLI: they need credentials, take minutes, and are not part of
any automated run. `tests/run-offline.sh` runs exactly that set; the
`tests/brainstorm-server/` suite inside it needs `npm ci` there first
(`node_modules` is not committed) and a shell outside the Claude Code
sandbox, whose file watchers it cannot open.

## The quick check

`bash tests/run-quick.sh` is the check to run for one task. It runs an
always-run set (the shell-lint suite, skill frontmatter, packaging, the
orphaned-skill-file guard and the skill size test) plus the suites that
`tests/quick-map.tsv` selects for the paths you changed, four at a time, and
prints one line per suite and a summary:

```
PASS tests/sdd/test-sdd-layout.sh (4s)
FAIL tests/sdd/test-sdd-contract.sh (exit 1, 139s, log: /tmp/quick-logs.Ab12Cd/tests_sdd_test-sdd-contract.sh.log)
run-quick: 7 suites, 1 failed (logs: /tmp/quick-logs.Ab12Cd)
```

It exits non-zero when any suite failed. Each suite's output goes to a log
in `$OUT` when that is set, and otherwise in a temporary directory that is
removed when everything passed and kept when something failed.
`RUN_QUICK_JOBS` sets how many suites run at once. A suite that runs longer than
`RUN_QUICK_SLOW_SECS` seconds (default 300) is named on stderr as
`run-quick: slow suite <path> (<seconds>s)`.

With no argument the changed paths are those of `git diff --name-status`
from the merge base with `main` to the working tree, so committed and
uncommitted changes both count. A new file counts once it is staged, because
`git diff` does not list untracked files. `bash tests/run-quick.sh <base>..<head>`
compares two commits instead. A renamed file counts under its old and its
new path, and a deleted file under its path.
`bash tests/run-quick.sh --list` prints the suites it would run, one per
line, and runs nothing.

`tests/quick-map.tsv` holds one rule per line: a glob, a tab, and the suites
it selects, separated by spaces. Lines starting with `#` and blank lines are
ignored. A glob is a bash `case` pattern matched against the whole
repository-relative path, so `*` also matches `/`: `skills/*` covers every
file under `skills/`. A path that matches several rules selects the union of
their suites. A suite is run by its name: a `package.json` is `npm test` in
its directory, a `.mjs`, `.cjs` or `.js` file runs under `node`, and
anything else under `bash`. A rule that names only
`tests/shell-lint/test-lint-shell.sh`, which always runs, marks a path that
needs nothing beyond the always-run set.

A doubt fails the check until its cause is fixed; the quick check never runs
the full offline set. A map doubt is a changed path no rule matches, a map
line that does not parse, a suite name that is not a file, or a rule that
names `tests/run-offline.sh`. A changed path gone from the head (the range's
head, or the working tree when no range is given), such as a deleted file or
the old name of a renamed one, needs no rule; a path given with
`--paths-from` needs one whether or not it exists. `run-quick.sh` prints each
map doubt on stderr as
`run-quick: map doubt: <reason>`, still runs (or, with `--list`, prints) what
the readable rules select, ends with the summary
`run-quick: <N> suites, <F> failed, <D> map doubt(s)`, and exits 1. A
command doubt is a range that is not `<base>..<head>`, a ref git cannot
resolve, a `git diff` that fails, no merge base with `main`, a missing
`--paths-from` file, a map that is missing or cannot be read, or a missing
always-run suite: it prints `run-quick: <reason>`, runs nothing, and exits
2. So a new suite or a new top-level path needs a rule:
`bash tests/run-quick/test-quick-map.sh` fails when a tracked path matches
no rule or when a suite of the offline set is selected by no rule
(`bash tests/run-offline.sh --list` prints that set). The state suites
(`tests/sdd/test-sdd-state.sh`, which runs `tests/sdd/state/`) are the
slowest in the repository, and only changes under
`skills/subagent-driven-development/scripts/` and `tests/sdd/` select them.

The quick check does not replace the offline set. `bash tests/run-offline.sh`
still runs once before a branch is finished.

## Building the docs

The Read the Docs site lives in `docs/site/` (Sphinx, the Lumina theme,
MyST). The root `package.json` has two scripts for it. They need `uv`, no
`npm install`, and write to `docs/site/_build/html`:

```bash
npm run docs        # live-reload server at http://127.0.0.1:8000
npm run docs:build  # one-off build that fails on any warning, as Read the Docs does
```

`npm run docs` rebuilds when a file under `docs/site/` changes and reloads
the page in your browser. Warnings are printed but do not stop the server.
`npm run docs -- --port 8001` serves on another port.

Without npm, build it, and check its external links, with pinned
dependencies in an ephemeral environment:

```bash
uv run --python 3.13 --with-requirements docs/site/requirements.txt \
  sphinx-build -W --keep-going docs/site docs/site/_build/html
uv run --python 3.13 --with-requirements docs/site/requirements.txt \
  sphinx-build -b linkcheck docs/site docs/site/_build/linkcheck
```

`bash tests/docs/docs-check.sh --digest <page>` prints the digest a page's
`source-digest:` should hold after its sources change.

A stale `source-digest:` is a warning in an ordinary `bash tests/docs/docs-check.sh` run and a failure with `--release`. A change that touches a page's sources re-reads the page and fixes what is stale, and leaves the digest line alone. The digests are refreshed once per release: after the version bump (`vrzn` rewrites the plugin manifests, which are sources of the using-hyperpowers and triggering pages) and before the release commit, run `bash tests/docs/docs-check.sh --refresh`, which rewrites every stale `source-digest:` line and prints one `refreshed:` line per page, then `bash tests/docs/docs-check.sh --release`, which must pass. Write a release's changelog entry under a `## Unreleased` heading while the work is in flight, and rename that heading to `## X.Y.Z (YYYY-MM-DD)` in the release commit: `bash tests/docs/test-changelog-version.sh` fails while the manifests carry a version that the newest versioned heading in `CHANGELOG.md` does not.

## Skill behavior evals

Quorum is the harness. Scenarios live at `evals/scenarios/<name>/` as a
`setup.sh`, a `checks.sh` with `pre()` and `post()` functions, and a
`story.md`. See `evals/README.md` for setup.

Live eval runs are trusted-maintainer operations: they consume real API
credit and run agents in dangerous mode. Never add live evals, API keys, or
dangerous-mode launches to public CI.

Evals are slow — minutes to tens of minutes each — and run real LLM sessions.
They are the required evidence for any change to behavior-shaping skill prose;
see "Skill Changes Require Evaluation" in `CLAUDE.md`.
