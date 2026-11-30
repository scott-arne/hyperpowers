# Workflow Audit Remediation, Plan A Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`

**Goal:** Land Parts 1 to 3 of the spec: the quick fixes, a quick test set chosen by changed paths, and decision records cut to the three-part bar with the compiler removed.

**Architecture:** Three stages, one per part, run start to finish on branch `audit-remediation-a`. Stage 1 is nine small corrections. Stage 2 adds `tests/run-quick.sh` and its map, moves the full offline suite to one run at the end of a plan, and makes a stale docs-site digest a warning outside a release. Stage 3 moves record-writing into brainstorming, deletes `decisions-compile` and everything that calls it, and prunes the existing records with the human partner's sign-off.

**Tech Stack:** bash 3.2 (macOS, BSD userland), Node for the hook libraries and their `node:test` suites, Markdown skill files, the repository's shell test suites under `tests/`.

## Global Constraints

- This is Plan A of three under one spec (Decision 10). Parts 4 to 8 belong to Plans B and C: nothing here removes or changes `sdd-state` commands, risk tiers, brainstorming's question rules or the plan format.
- The session executing this plan runs the installed plugin at v6.20.0. Changes on this branch take effect only when the release is installed after the plan's finish, so the controller follows the installed skills as they are, with one exception at finish, below.
- Finish procedure for this plan. The installed finishing skill removes a plan only inside its records commit, which `decisions-compile` builds, and this branch has deleted the compiler's index and pruned its records. Follow the installed skill with this bypass, in order:
  1. Installed Step 1, item 1 ("Find the plan and the spec"), as written, including `MERGE_BASE`.
  2. Record `PLAN_REPO` and `PLAN_REL` now, with the two assignments the installed Step 1 gives where it says "first record where the board and the lease find the plan". The plan file still exists at this point, and the later board and lease commands need both values.
  3. Run the installed Step 1's test step as written and wait for the suite's result.
  4. Tell your human partner that this branch replaces the records practice and ask for their decision to skip the records for this branch. The installed skill allows a skip that is theirs and is recorded in the hand-back. On a no, stop and ask how they want the records handled; never run the installed compiler against this tree.
  5. On their yes, skip the whole records path: no decision-extractor dispatch, no `decisions-compile` in any form (no dry run, no compile, and no `--undo`, since nothing was compiled or staged), no `records.paths`, and none of Step 4's "When Step 1 staged records" block.
  6. Remove this plan in its own commit, after the green suite: `git rm docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md`, the leak scan, then `git commit -m "docs: remove finished plan 2026-11-30-workflow-audit-remediation-plan-a.md"`. This is the finish contract Task 15 writes.
  7. Run the installed skill's Step 2 (detect the environment) and Step 3 (confirm the base branch) as written, with their own conditional skips. Then resume at Step 4's "Late items first" paragraph, go straight to its "Plans that share the integration branch" paragraph and the options menu, and follow the skill from there unchanged (the `board --repo "$PLAN_REPO"` call, the lease commands, cleanup).
  8. Record the skip in the hand-back in your human partner's words.
- Em dashes appear in two places on purpose: the `**Risk tier:**` lines, whose form the dependency and tier readers expect, and upstream text that Task 5 ports character for character. The no-em-dash rule covers every other sentence a person reads.
- Shell scripts run under bash 3.2 and BSD tools, and pass `scripts/lint-shell.sh <files>`.
- Skill prose keeps the skills' voice ("your human partner"). Prose a person reads uses plain words, no em dashes and no bold labels used as headings.
- No attribution or co-author lines in commits. Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py`, expecting `hits: 0`. No dollar figures in any committed file.
- Nothing is pushed in either repository.
- Tasks 8 and 9, and the last step of Task 15, commit in the evals repository (`evals/`, a separate clone) on a branch named `audit-remediation-a` created there from its current branch. For those tasks the controller gives the reviewer the evals commit range, since the review package from this repository is empty.
- Task 16, Steps 1 and 2, are run by the controller with the human partner and are not dispatched.
- The full offline suite takes about 100 minutes on this host. A tracked job that runs it uses the 7200000 ms watch budget.
- Never run `find tests` or any suite that starts a live `claude` session; `docs/testing.md` names the offline set.
- Evidence directory for this spec: `evals/evidence/2026-11-30-workflow-audit-remediation/`. Plan A runs no live campaign; it writes only the `audit/` subdirectory there (Task 9).
- The release happens after the finish, by the procedure in "After the Finish: Release" at the end of this plan. The controller keeps that section's steps in its hand-off notes, because the finish removes this file.
- **Merge-expected files:** `CHANGELOG.md`, `docs/testing.md`, `tests/sdd/test-sdd-contract.sh`, `tests/run-offline.sh`, `tests/quick-map.tsv`

## Grounding

- `tests/docs/docs-check.sh:12-22` — the `--page` and `--digest` modes every task uses for its own pages, and the rule that positional parameters are written `${1}`
- `tests/docs/docs-check.sh:66-77` — a digest is taken over the tracked files under a page's `sources:`, read from the working tree, so it is refreshed after the last source edit
- `tests/docs/docs-check.sh:156-159` — a stale digest is a failure today (Task 13 changes that), which is why each task refreshes its pages
- `tests/docs/test-docs-skills.sh:1-11` — header comment and the `SCRIPT_DIR` line from `${BASH_SOURCE[0]}` that the two new test scripts imitate
- `tests/claude-code/test-sdd-dir-path.sh:34-38` — the `pass`/`fail` helpers; `:119-131` — `task-brief` called with an explicit OUTFILE; `:409-413` — the `rc=0`, `out=$(...) || rc=$?`, one-line `if` shape; `:789-793` — the `STATUS:` ending
- `tests/sdd/test-sdd-contract.sh:31-45` — `assert_contains` searches whitespace-normalized text, so a needle is written on one line with single spaces; `:372-404` — extracting a span from two templates and comparing the copies; `:620-623` — one needle asserted in all four SDD templates; `:782` — the status line
- `tests/codex-review-gate/test-gate-contract.sh:22` — the `CODE_REVIEWER` variable; `:406-447` — one needle per rule-bearing sentence of `code-reviewer.md`
- `tests/run-offline.sh:20-23` — the glob list a new test directory must be added to; `:24` — the separate list of offline `tests/claude-code/` suites
- `tests/sdd/test-sdd-layout.sh:45` — the existing size check on one `SKILL.md`, the nearest analogue of the skill-size test
- `docs/testing.md:21-35` — the "Plugin tests" table, one row per test directory; `:53-62` — the definition of the offline set; `:92` — the version-bump paragraph
- `vrzn.toml:12-40` — the six manifests that carry the version; `package.json:3` — the version line's shape
- `CHANGELOG.md:5-7` — the heading form `## X.Y.Z (YYYY-MM-DD)` and the one-line bullets with a bold lead sentence
- `skills/systematic-debugging/SKILL.md:92-106` — the example whose lines 95 and 99 print a secret; upstream `skills/systematic-debugging/SKILL.md:87-101` — the corrected example
- `skills/subagent-driven-development/scripts/task-brief:32-38` — the fork's `awk` heading match, kept; upstream `skills/subagent-driven-development/scripts/task-brief:52-101` — the unclosed-fence handling that is ported
- upstream `skills/test-driven-development/SKILL.md:185-193` — the project-suite paragraph; upstream `skills/requesting-code-review/code-reviewer.md:33-48` — the vision-document and declined-to-judge sections, placed before `## Read-Only Review`
- `skills/requesting-code-review/code-reviewer.md:24-36` — where the two sections go in the fork; `:79-115` — the span another test holds byte-identical, which the insertion does not touch
- `skills/subagent-driven-development/implementer-prompt.md:51-58`, `task-reviewer-prompt.md:53-60`, `re-review-prompt.md:50-57`, `fix-subagent-prompt.md:36-44` — the anchor lines the shell rules block goes before, and `[REPORT_FILE]` present in all four
- `skills/finishing-a-development-branch/scripts/wait-exit:12-15` and `skills/subagent-driven-development/scripts/tracked-job:12-16` — the two wait commands the block names, with their arguments
- `hooks/hooks.json:16-28` — the `PreToolUse` registration whose timeout the merged branch changes
- `skills/communication/showing.md:11` and `skills/communication/scripts/show:139-144,182` — a long diff prints `viewer=files`, and a configured difftool still runs, which is why the evals fixture drops its stub
- `evals/scenarios/finish-records-diff-viewer/checks.sh:1-22`, `setup.sh:3-7,123-125`, `story.md:3,25-26` — the old-behaviour assertions Task 8 corrects
- `evals/scenarios/brainstorming-bounded-fires-approach-gate/checks.sh:31` — `not command-succeeds`, the negation Task 8 uses
- `evals/evidence/README.md:1-22` — one evidence directory per plan, named by date and slug, copied and not edited
- `skills/writing-plans/SKILL.md:108-113` — the `**Merge-expected files:**` line of Global Constraints
- `scripts/lint-shell.sh:2-9` — `bash scripts/lint-shell.sh <file>...` runs ShellCheck and a syntax check over the named files
- `tests/run-offline.sh:1-29` — the offline set's runner: `set -u`, `cd` to the repository root, `$OUT` or `mktemp -d` resolved with `pwd -P`, a `run()` that names a log by turning `/` into `_`, the two suite loops, and the three special commands (brainstorm-server `npm test`, the Windows lifecycle test, the Pi node file).
- `tests/sdd/test-sdd-state.sh:11-44` — parallel suites on bash 3.2: `xargs -P "$jobs"`, one `<status> <seconds>` record per suite, results read back in list order, a job-count variable validated as a positive integer.
- `tests/docs/test-docs-check.sh:11-30` — test preamble: `set -euo pipefail`, a `TEST_ROOT` from `mktemp -d` that is refused when empty, `/` or inside the repository, `trap cleanup EXIT`, `pass`/`fail` with a failure counter, fixture files written with `printf` and never a heredoc.
- `tests/docs/test-docs-check.sh:59-104` — `make_fixture NAME` building a small git repository per case, and `expect_ok` / `expect_fail` capturing output and exit status and matching a line prefix.
- `tests/docs/test-docs-check.sh:193-198` — a suite's ending: a blank line, `FAILED: <n>` and exit 1, or an `All ... tests passed` line.
- `tests/docs/docs-check.sh:20-21` — in the two docs-check files, positional parameters are written `${1}` and awk's whole record `$(0)`.
- `tests/docs/docs-check.sh:199-225` — option parsing with a `--root DIR` option, and exit 2 with a message on stderr for a usage error.
- `tests/docs/docs-check.sh:130-160` — `check_page`, where a digest mismatch is reported.
- `tests/hooks/test-no-heredocs-in-hooks.sh:1-9,63-66` — no here-string in a shell file under `tests/`; process substitution (`< <(printf '%s\n' "$var")`) is the replacement.
- `tests/shell-lint/test-lint-shell.sh:81-85` — `git init -q -b main` and a configured identity for a fixture repository.
- `scripts/lint-shell.sh:143-211` — the lint a new shell file must pass: `shellcheck --severity=warning --external-sources --source-path=SCRIPTDIR` and `bash -n`, over files given as arguments.
- `tests/sdd/test-sdd-contract.sh:28-45,47-61,84-103` — `assert_contains`, `assert_not_contains` and `assert_before` over whitespace-normalized text; `tests/sdd/test-sdd-contract.sh:780-782` — the file's ending, where new needles go.
- `tests/sdd/test-sdd-layout.sh:17-25` — each SDD step file must stay under 17,000 characters.
- `skills/subagent-driven-development/implementer-prompt.md:48-49` — the sentence that tells an implementer to run the full suite before committing.
- `skills/subagent-driven-development/task-reviewer-prompt.md:78-97` — the reviewer's `## Tests` section.
- `skills/subagent-driven-development/task-loop.md:20-23` — a tracked job's three commands and its watch budget; `task-loop.md:152-162` — the covering-command rules the new paragraph follows.
- `skills/subagent-driven-development/final-and-finish.md:83-104` — the final Codex gate paragraphs and the opening of `## Finish`, between which the full-suite paragraph goes; `final-and-finish.md:115-123` — `sdd-state finish` refuses with `live-jobs` while a tracked job is live.
- `skills/subagent-driven-development/scripts/tracked-job:12-19` — the `new`, `run`, `wait` and `stop` usage and exit statuses; `tracked-job:181` — `new` refuses when the workspace has no ledger, which is why the suite's tracked run belongs to SDD and not to finishing.
- `skills/finishing-a-development-branch/SKILL.md:86-116` — Step 1 item 3: how the suite is launched and waited for today (foreground under 10 minutes, otherwise the tracked background option with `wait-exit`).
- `skills/finishing-a-development-branch/scripts/wait-exit:1-15` — the helper's header, which says why finishing cannot use `tracked-job`.
- `CLAUDE.md:28` — the `docs/site` re-read and digest rule; `CLAUDE.md:72` — the per-release sentence under "Local Plugin Install".
- `docs/testing.md:15-35` — the "Plugin tests" table and its intro; `docs/testing.md:89-92` — the `--digest` sentence and the after-a-version-bump paragraph.
- `docs/site/advanced/customizing.md:21-23` and `docs/site/advanced/testing-skills.md:18-20` — the two site paragraphs that restate the digest rule and the "run the suites that cover what you changed" advice.
- `vrzn.toml:1-9` — `vrzn` owns the version in six manifests and has no step that runs a command, so the digest refresh is a documented release step.
- `tests/sdd/test-sdd-contract.sh:1-30` — the contract test's file variables (`FIN`, `DNP`, `BRAIN`, `SDD_CHECKPOINT`, `SETTLE`) and its `pass` / `fail` helpers
- `tests/sdd/test-sdd-contract.sh:32-45` — `assert_contains FILE NEEDLE DESCRIPTION`, which matches against the file with newlines and tabs folded to single spaces, so a needle may span a line break
- `tests/sdd/test-sdd-contract.sh:84-98` — `assert_before FILE FIRST SECOND DESCRIPTION`
- `tests/sdd/test-sdd-contract.sh:116-124`, `556-559`, `720-721`, `764-768`, `773`, `779` — the needles that assert the compiler, the listing and the extractor (Task 15 deletes them)
- `tests/sdd/test-sdd-contract.sh:566-568`, `728` — needles the new finishing Step 1 must still satisfy (`PLAN_REPO`, `PLAN_REL`, the lease's plan path, "Step 1, item 1")
- `tests/sdd/test-sdd-contract.sh:737-740` — existing `$BRAIN` needles, the form Task 14 imitates
- `tests/sdd/test-compaction-reread.sh:37-43` — the `contains` helper and the step-table row that names the extractor
- `tests/communication/test-communication-contract.sh:91-106`, `134-141`, `157-158` — the finishing needles about the records questions and the records diff
- `hooks/lib/dispatch-guard.mjs:20-24`, `48` — the extractor exemption; `hooks/lib/dispatch-guard.test.mjs:87-104`, `251-256` — its tests, in `node:test` form with `assert.deepEqual` on `dg.screen(...)`
- `skills/finishing-a-development-branch/SKILL.md:30-167` — Step 1 at the plan's base (records half and suite half); `:242-333` — Step 4's records block; `:335-348` — the sibling-plans paragraph that uses `PLAN_REPO`; `:647` — the rationalization row
- `skills/finishing-a-development-branch/settle-open-items.md:7-8` — the two bullets that name the extractor and the records
- `skills/subagent-driven-development/setup.md:208-224` — the dry-run paragraph; `checkpoint.md:12-19` — steps 4 to 7 and the resume paragraph; `final-and-finish.md:49-81`, `106-114`, `158-164` — the extractor paragraph, Finish item 1 and the hand-off paragraph; `example-workflow.md:91-97`; `SKILL.md:60`, `68`
- `skills/writing-plans/SKILL.md:215-217` — the correction paragraph; `:92` — the plan header's `Correction` sentence (kept); `:22` — the allowlist bullet (kept)
- `skills/brainstorming/SKILL.md:214`, `280` — the two bullets Task 14 replaces (494 and 616 characters)
- `tests/run-offline.sh:24` — the explicit list of offline `tests/claude-code/` suites; `docs/testing.md:26`, `53-62` — the table row and the definition of the offline set, with its `npm ci` and sandbox notes
- `tests/docs/docs-check.sh:66-77` — how a digest is computed; `:139-170` — `check_page`, which fails a `sources:` entry that matches no tracked file and requires a skill page to list its own skill directory; `:97-117` — the eight headings and the two-item minimum under "Cons and costs"
- `docs/site/advanced/decision-records.md:1-55` — the page Task 17 replaces; `docs/site/skills/finishing-a-development-branch.md:7-86` — the page's records statements
- `CLAUDE.md:30-39` — the section Task 17 replaces
- `CHANGELOG.md:5-13` — the release-section form (heading, bullets opening with a bold sentence); `vrzn.toml:1-9` — the version lives in six manifests and is bumped with `vrzn -y bump`
- `BACKLOG.md:33-35` — the "by a subagent" entry; the 2026-11-24 entries below it
- `skills/subagent-driven-development/scripts/tracked-job:12-19` — `new`, `run`, `wait` usage and exit codes
- `skills/finishing-a-development-branch/settle-open-items.md` ("docs: defer open items to BACKLOG.md") and `git log` — a path-limited docs commit with a one-line subject, the form the plan-removal commit follows
- `~/.cache/hyperpowers/audit-2026-11-30/pocock/skills/skills/engineering/domain-modeling/ADR-FORMAT.md` (read-only reference) — the three-part bar and the one-paragraph form the spec's Decision 3 adopts

---

## Stage 1: Quick fixes

Part 1 of the spec. Nine corrections, none of which needs design. Tasks 8 and 9 commit in the evals repository (`evals/`, a separate clone), on a branch named `audit-remediation-a` that is created there from the branch the clone has checked out, never on its `main`; every other task commits in this repository. Nothing in this stage is pushed.

Three things hold for every task in this stage, and each task repeats what it needs of them:

- A docs/site page that lists a changed file in its `sources:` line gets its `source-digest:` line refreshed in the same task, because a stale digest fails `tests/docs/docs-check.sh` until Task 13 lands. `bash tests/docs/docs-check.sh --digest <page>` prints the value. Take the digest after the last edit to the sources.
- `bash tests/docs/test-docs-skills.sh` checks every page and takes several minutes. A task checks only its own pages, with `bash tests/docs/docs-check.sh --page <page>`.
- New shell uses `${1}` for positional parameters and `${BASH_SOURCE[0]}` for the script path, as `tests/docs/docs-check.sh` does.

### Task 1: Secret-safe debugging example

**Risk tier:** low — two lines of one fenced example are replaced with text this task gives in full, plus three digest lines.

**Depends on:** none

**Files:**
- Modify: `skills/systematic-debugging/SKILL.md` (lines 95 and 99)
- Modify: `docs/site/skills/systematic-debugging.md` (digest line only)
- Modify: `docs/site/skills/communication.md` (digest line only)
- Modify: `docs/site/skills/test-driven-development.md` (digest line only; Task 5 refreshes the same line later)

**Interfaces:**
- Consumes: nothing
- Produces: nothing

The example under "Gather Evidence in Multi-Component Systems" prints the value of `IDENTITY` when it is set: `${IDENTITY:+SET}${IDENTITY:-UNSET}` expands to `SET` followed by the value, and `env | grep IDENTITY` prints the whole assignment. Upstream 7.0.0 corrected both lines. The replacement below is upstream's text, character for character.

- [ ] **Step 1: Confirm the defect is present**

Run: `grep -n -F -e 'IDENTITY:+SET' -e 'env | grep IDENTITY' skills/systematic-debugging/SKILL.md`
Expected: two lines, numbered 95 and 99.

- [ ] **Step 2: Replace line 95**

In `skills/systematic-debugging/SKILL.md`, replace this line (it keeps its three leading spaces):

```text
   echo "IDENTITY: ${IDENTITY:+SET}${IDENTITY:-UNSET}"
```

with:

```text
   echo "IDENTITY: $([ -n "${IDENTITY:-}" ] && echo SET || echo UNSET)"
```

- [ ] **Step 3: Replace line 99**

In the same file, replace this line:

```text
   env | grep IDENTITY || echo "IDENTITY not in environment"
```

with:

```text
   printenv IDENTITY >/dev/null 2>&1 && echo "IDENTITY in environment" || echo "IDENTITY not in environment"
```

Change nothing else in the example. The `echo "=== ... ==="` lines stay as they are: the `=` signs are inside double quotes there.

- [ ] **Step 4: Re-read the three site pages and refresh their digests**

`skills/systematic-debugging/SKILL.md` is a source of `docs/site/skills/systematic-debugging.md`, `docs/site/skills/communication.md` and `docs/site/skills/test-driven-development.md`. None of them describes the example, so no sentence in them goes stale; read the "What it does" and "Under the hood" sections of `docs/site/skills/systematic-debugging.md` to confirm, and fix a sentence only if it quotes the old lines. Then refresh the three digests:

```bash
for page in docs/site/skills/systematic-debugging.md docs/site/skills/communication.md docs/site/skills/test-driven-development.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

- [ ] **Step 5: Verify**

Run: `grep -n -F -e 'IDENTITY:+SET' -e 'env | grep IDENTITY' skills/systematic-debugging/SKILL.md`
Expected: no output, exit status 1.

Run: `grep -c -F -e 'echo SET || echo UNSET' -e 'printenv IDENTITY' skills/systematic-debugging/SKILL.md`
Expected: `2`

Run: `bash tests/docs/docs-check.sh --page docs/site/skills/systematic-debugging.md --page docs/site/skills/communication.md --page docs/site/skills/test-driven-development.md`
Expected: `docs-check: OK`

- [ ] **Step 6: Commit**

```bash
git add skills/systematic-debugging/SKILL.md docs/site/skills/systematic-debugging.md docs/site/skills/communication.md docs/site/skills/test-driven-development.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "fix(systematic-debugging): keep the multi-layer example from printing a secret's value"
```

### Task 2: CHANGELOG 6.20.0 entry and a changelog-version check

**Risk tier:** standard — a new test script, a changelog entry a person reads, and a release rule added to `docs/testing.md`.

**Depends on:** none

**Files:**
- Create: `tests/docs/test-changelog-version.sh`
- Modify: `CHANGELOG.md` (new section above `## 6.19.0 (2026-11-16)`)
- Modify: `docs/testing.md` (the `tests/docs/` table row and the "After a version bump" paragraph; Task 7 adds a table row to the same file, and Tasks 11, 13 and 15 edit it later)
- Modify: `docs/site/advanced/customizing.md` (digest line only)
- Modify: `docs/site/advanced/testing-skills.md` (digest line only)

**Interfaces:**
- Consumes: nothing
- Produces: `tests/docs/test-changelog-version.sh`, which `tests/run-offline.sh` already picks up through its `tests/docs/test-*.sh` glob and which Task 11's map names. The rule it enforces, which Task 18 and the release step rely on: the first `## X.Y.Z` heading in `CHANGELOG.md` equals the `"version"` of every file `vrzn.toml` lists, and a `## Unreleased` heading may sit above it.

**Mirror:** `tests/docs/test-docs-skills.sh:1-11` for the header comment and `SCRIPT_DIR` line; `tests/claude-code/test-sdd-dir-path.sh:34-38` for the `pass`/`fail` helpers and `:789-793` for the `STATUS:` ending.

v6.20.0 was tagged on 2026-11-26 with no `CHANGELOG.md` entry. `vrzn.toml` names six manifests that carry the version (`package.json` and five plugin manifests), each with one `"version": "X.Y.Z"` key. The check reads the manifests itself and does not call `vrzn`, which is not on `PATH` on every host.

The `## Unreleased` allowance exists because a plan writes its changelog entry before the release step bumps the version. Without it the check would fail between those two commits. With it, a bump that leaves the entry under `## Unreleased` still fails, which is the 6.20.0 mistake.

- [ ] **Step 1: Write the failing test**

Create `tests/docs/test-changelog-version.sh` with exactly this content (mode 644, like its neighbours; it is run with `bash`):

```bash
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
  done < <(sed -n 's/^file[[:space:]]*=[[:space:]]*"\([^"]*\)"[[:space:]]*$/\1/p' "$root/vrzn.toml")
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

TEST_ROOT="$(mktemp -d)"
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/docs/test-changelog-version.sh`
Expected: exit status 1. The six fixture cases print `[PASS]`. The repository case prints `[FAIL] the newest CHANGELOG.md heading is the version every vrzn manifest carries`, followed by six lines of the form `FAIL: package.json is 6.20.0, and the newest CHANGELOG.md heading is 6.19.0` (one per manifest), and the last line is `STATUS: FAILED (1 failures)`.

Run: `bash scripts/lint-shell.sh tests/docs/test-changelog-version.sh`
Expected: exit status 0, no ShellCheck finding.

- [ ] **Step 3: Add the 6.20.0 entry**

In `CHANGELOG.md`, insert the section below immediately above the line `## 6.19.0 (2026-11-16)`, with one blank line between its last bullet and that heading. Each bullet is one line, as in the entries below it.

```markdown
## 6.20.0 (2026-11-26)

This entry was written on 2026-11-30. 6.20.0 was tagged without one.

- **A question goes through the selection widget, and the widget carries its own context.** The communication skill owns the asking rules in a new `asking.md` (Deciding Together moved there from brainstorming), and the bootstrap states them in short form so they reach every session. What the choice is about, what each option leads to, and a recommended option with its reason go inside the widget question, because the widget may be all your human partner reads while it is open. Finishing asks its records questions and its branch menu through the widget, in calls of at most four questions. A hook that refused a widget question with no paragraph before it was added and removed during the work: sessions it refused wrote the paragraph in a thinking block or asked in chat text instead. Measured over ten sessions per arm against released 6.19: asking-consequential-choice 8/10 against 2/10.
- **`show` reports a diff, and displays an image or a page.** `skills/communication/scripts/show diff` prints a diff of 40 lines or fewer for the message (`viewer=inline`). A longer diff opens nothing: `show` prints `viewer=files`, a `stat=` summary and one `path=` line per changed file, and the message, or the widget question that asks about the diff, carries the summary, a sentence on what changed and the paths. A `git difftool` your human partner configured themselves still runs (`viewer=difftool`). `show file` puts an image or an HTML page in the browser companion and prints its URL; a page is shown in a sandbox that runs none of its scripts. The first version merged opened a long diff in the browser companion. It was replaced before the release (`docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md`), and `CLAUDE.md` rule 3 now says to report a diff through `show diff`. Measured before that replacement: finish-records-diff-viewer and show-screenshot-companion 10/10 against 0/10 each. The replacement was held by the offline suites, with no live run.
- **Finishing settles every open item before the branch action.** A new `settle-open-items.md` gives each deferred Minor, each finding a review left open and each piece of owed work a decision from your human partner (fix now, after the branch action, defer to `BACKLOG.md`, or dismiss), and the branch menu is not shown until each has one. In an SDD run the settlement happens inside the final review, so an item fixed now rides the one fix wave. Measured: sdd-final-settles-open-items 10/10 against 0/10.
- **One spec in parts, one plan in stages, with checkpoint tasks.** writing-plans writes a `## Stage N: <name>` heading per part of a spec, and a checkpoint task where a stage's design waits on what an earlier stage teaches. The SDD controller runs a checkpoint itself, with your human partner (`checkpoint.md`): it brainstorms the stage, appends to the spec's decisions, amends the plan with the stage's tasks and continues without another prompt. executing-plans runs a checkpoint inline. `sdd-state`'s plan graph and board read stage headings and checkpoint tasks.
- **The brainstorm server starts where `nohup` cannot detach, and polls where it cannot watch.** Inside Claude Code's Bash sandbox on macOS, `nohup` exits 127 without running its command and `fs.watch` fails. `start-server.sh` now launches without `nohup` when `nohup` cannot detach, and the server reads its screen directory every 250 ms when the watcher fails.
- **`tracked-job` records a stop correctly around the launch barrier.** A stop the command catches after the barrier is recorded as a stop. An exit status of 97 counts as a stop only when the command's own pre-exec test acknowledged it. The supervisor waits for the launch barrier for as long as the child lives, where it waited a fixed five seconds.
- **`sdd-state` fixes.** `claim`, `next`, `finish` and `merge-back` refuse a symbolic link at a claim path. Claims, imports, the receipt, the plain workspace and the amend aside are published through one rename helper, and a copy removed by an interrupted finish is put back with one rename. One call asks git about the plan repository once.
- **The state suite is split and trimmed.** `tests/sdd/test-sdd-state.sh` runs the suites under `tests/sdd/state/` in parallel (`HYPERPOWERS_STATE_JOBS` sets how many at once), and duplicate and detail checks were cut from them.
- **`BACKLOG.md` is tracked.** Open items deferred at a finish are written there.
- **The bundled router carries the bootstrap's asking and showing sections**, so the Claude Desktop and claude.ai skill bundle states the same rules.

Two regression readings in the usability campaign were reported inconclusive: communication s3-design-review (9/20 against 10/20) and the b1 router scenario (3/20 against 9/20). The final review's fix wave changed skill text after the last campaign and was not measured live. Evidence: `docs/hyperpowers/2026-11-19-usability-eval-evidence.md` and hyperpowers-evals `evidence/2026-11-19-usability/`.
```

- [ ] **Step 4: Document the check and the release rule in `docs/testing.md`**

In the `tests/docs/` row of the "Plugin tests" table, replace:

```text
skill pages keep the template, no dollar amounts; plus the checker's own fixture test |
```

with:

```text
skill pages keep the template, no dollar amounts; plus the checker's own fixture test; and the changelog check (`test-changelog-version.sh`: the newest `## X.Y.Z` heading in `CHANGELOG.md` is the version every manifest in `vrzn.toml` carries) |
```

In the paragraph under "Building the docs" that begins `After a version bump, run`, replace its ending:

```text
so their digests must be re-taken (`--digest <page>`) before the release commit.
```

with:

```text
so their digests must be re-taken (`--digest <page>`) before the release commit. Write a release's changelog entry under a `## Unreleased` heading while the work is in flight, and rename that heading to `## X.Y.Z (YYYY-MM-DD)` in the release commit: `bash tests/docs/test-changelog-version.sh` fails while the manifests carry a version that the newest versioned heading in `CHANGELOG.md` does not.
```

- [ ] **Step 5: Re-read the two site pages and refresh their digests**

`docs/testing.md` is a source of `docs/site/advanced/customizing.md` and `docs/site/advanced/testing-skills.md`. Read "The offline tests" in `testing-skills.md` and every mention of `docs/testing.md` in `customizing.md`. Neither lists the suites under `tests/docs/` one by one, so nothing there goes stale; fix a sentence only if you find one that this task made false. Then:

```bash
for page in docs/site/advanced/customizing.md docs/site/advanced/testing-skills.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `bash tests/docs/test-changelog-version.sh`
Expected: seven `[PASS]` lines, six lines of the form `PASS: package.json is 6.20.0`, and `STATUS: PASSED`.

Run: `bash tests/docs/docs-check.sh --page docs/site/advanced/customizing.md --page docs/site/advanced/testing-skills.md`
Expected: `docs-check: OK`

Run: `grep -n -E '\$[0-9]' CHANGELOG.md | head -n 3`
Expected: no output (the entry carries no dollar amount).

- [ ] **Step 7: Commit**

```bash
git add tests/docs/test-changelog-version.sh CHANGELOG.md docs/testing.md docs/site/advanced/customizing.md docs/site/advanced/testing-skills.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "docs(changelog): add the 6.20.0 entry, and check the newest heading against the manifests"
```

### Task 3: Merge `dispatch-guard-timeout`

**Risk tier:** standard — a merge whose three front-matter conflicts are resolved by hand and whose digests are then recomputed.

**Depends on:** none

**Files:**
- Modify: `hooks/hooks.json` (by the merge: the `PreToolUse` hook's `"timeout": 10` becomes `30`)
- Modify: `tests/hooks/test-sdd-dispatch-guard.sh` (by the merge: the registration check asserts 30)
- Modify: `docs/site/advanced/sdd-internals.md` (digest line only; Tasks 4 and 6 refresh the same line later)
- Modify: `docs/site/advanced/triggering.md` (digest line only)
- Modify: `docs/site/skills/using-hyperpowers.md` (digest line only)
- Test: `tests/hooks/test-sdd-dispatch-guard.sh`

**Interfaces:**
- Consumes: the local branch `dispatch-guard-timeout`, one commit, `e5453259` ("fix(dispatch-guard): raise the PreToolUse timeout from 10 s to 30 s"), whose merge base with `main` is `a5e9507a`
- Produces: nothing

This task is a merge, not an edit. Do not retype the branch's change by hand, and do not cherry-pick it: the branch is merged so that `git branch --merged` shows it as done.

What the branch holds (`git diff main...dispatch-guard-timeout`): one line in `hooks/hooks.json`, one line in `tests/hooks/test-sdd-dispatch-guard.sh`, and the `source-digest:` line of three site pages. `main` has since changed line 3 (`source-digest:`) of all three pages, and line 2 (`sources:`) of `sdd-internals.md`, so the merge stops with a conflict in the front matter of each page. Neither side's digest is right after the merge: each was taken over a different set of source contents. The two code files merge cleanly, because `main` has not touched them since `a5e9507a`.

- [ ] **Step 1: Confirm the starting state**

Run: `git log --oneline main..dispatch-guard-timeout`
Expected: one line, `e5453259 fix(dispatch-guard): raise the PreToolUse timeout from 10 s to 30 s`. Any other output: stop and report BLOCKED with what you saw.

Run: `grep -c '"timeout": 30' hooks/hooks.json`
Expected: `1` (the Stop hook only; the `PreToolUse` hook still has 10).

Run: `git status --short`
Expected: no output. A merge needs a clean tree.

- [ ] **Step 2: Merge without committing**

```bash
git merge --no-ff --no-commit dispatch-guard-timeout
```

Expected: exit status 1 and three lines of the form `CONFLICT (content): Merge conflict in docs/site/advanced/sdd-internals.md`, one each for `docs/site/advanced/sdd-internals.md`, `docs/site/advanced/triggering.md` and `docs/site/skills/using-hyperpowers.md`, then `Automatic merge failed; fix conflicts and then commit the result.`

Run: `git status --short`
Expected: `UU` on those three pages, `M ` on `hooks/hooks.json` and `tests/hooks/test-sdd-dispatch-guard.sh`, and nothing else.

If the output differs:
- The merge exits 0 with no conflict: go on to Step 3 and skip its first block; the digests are still recomputed in its second block.
- A conflict is reported in `hooks/hooks.json` or `tests/hooks/test-sdd-dispatch-guard.sh`, or in any file other than the three pages: run `git merge --abort` and report BLOCKED, naming the file. Those two files must come from the branch untouched, and a conflict there means `main` changed under this plan.

- [ ] **Step 3: Resolve the three pages and recompute their digests**

Take this branch's side of each page whole (the page text and its `sources:` line are `main`'s; the merged branch changed only the digest line):

```bash
for page in docs/site/advanced/sdd-internals.md docs/site/advanced/triggering.md docs/site/skills/using-hyperpowers.md; do
  git show "HEAD:$page" > "$page"
done
```

Then recompute each digest over the merged sources, and stage the pages:

```bash
for page in docs/site/advanced/sdd-internals.md docs/site/advanced/triggering.md docs/site/skills/using-hyperpowers.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
git add docs/site/advanced/sdd-internals.md docs/site/advanced/triggering.md docs/site/skills/using-hyperpowers.md
```

Run: `grep -c -E '^(<<<<<<<|=======|>>>>>>>)' docs/site/advanced/sdd-internals.md docs/site/advanced/triggering.md docs/site/skills/using-hyperpowers.md`
Expected: `:0` after each of the three paths.

No sentence in the three pages states the timeout's value (`grep -n -i 'timeout' docs/site/advanced/sdd-internals.md docs/site/advanced/triggering.md docs/site/skills/using-hyperpowers.md` shows none about the dispatch guard), so the page text needs no edit.

- [ ] **Step 4: Check what the merge brought**

Run: `grep -c '"timeout": 30' hooks/hooks.json`
Expected: `2`

Run: `grep -c '"timeout": 10' hooks/hooks.json`
Expected: `0`

Run: `git diff --cached --stat`
Expected: exactly five files: `hooks/hooks.json` (1 insertion, 1 deletion), `tests/hooks/test-sdd-dispatch-guard.sh` (1 insertion, 1 deletion), and the three pages (1 insertion, 1 deletion each).

Run: `bash tests/hooks/test-sdd-dispatch-guard.sh`
Expected: the last line is `STATUS: PASSED`, and the registration section prints `[PASS] hooks.json registers PreToolUse Agent|SendMessage -> run-hook.cmd sdd-dispatch-guard with a 30 s timeout`.

Run: `bash tests/docs/docs-check.sh --page docs/site/advanced/sdd-internals.md --page docs/site/advanced/triggering.md --page docs/site/skills/using-hyperpowers.md`
Expected: `docs-check: OK`

- [ ] **Step 5: Commit the merge**

```bash
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "Merge branch 'dispatch-guard-timeout'"
```

Run: `git log --oneline -1 --merges`
Expected: the commit just made, subject `Merge branch 'dispatch-guard-timeout'`.

Run: `git branch --merged HEAD --list dispatch-guard-timeout`
Expected: `dispatch-guard-timeout` is listed (with a `+` in front, because a worktree has it checked out).

Leave the branch and its worktree at `.worktrees/dispatch-guard-timeout` in place. Removing a worktree fails halfway inside the Bash sandbox, and deleting them is your human partner's call at finish.

### Task 4: `task-brief` refuses a brief whose code fence never closes

**Risk tier:** high — a script whose output every implementer dispatch trusts as its requirements, with a new exit status.

**Depends on:** Task 3

Why it depends: both tasks rewrite the `source-digest:` line of `docs/site/advanced/sdd-internals.md`.

**Files:**
- Modify: `skills/subagent-driven-development/scripts/task-brief` (whole file replaced)
- Modify: `tests/claude-code/test-sdd-dir-path.sh` (one block inserted before the comment `# 10. review-package honors an explicit OUTFILE override.`)
- Modify: `docs/site/advanced/sdd-internals.md` (one sentence added to the `task-brief` bullet, and the digest line; Task 6 refreshes the digest again)
- Modify: `docs/site/skills/subagent-driven-development.md` (digest line only; Task 6 refreshes it again)
- Test: `tests/claude-code/test-sdd-dir-path.sh`

**Interfaces:**
- Consumes: nothing
- Produces: `task-brief PLAN_FILE TASK_NUMBER [OUTFILE]` keeps its arguments, its `wrote <path>: <N> lines` output and exit statuses 0, 2 and 3. New: exit status 4 with no OUTFILE left behind and one stderr line, `task-brief: the code fence opened at line <L> of <plan> never closes, so no Task heading after it can be seen; close that fence in the plan and rerun`. New: the same stderr line before the existing exit-3 `not found` message when the fence hides the requested heading. New: exit 0 with a stderr line starting `task-brief: warning:` when an unclosed fence hides no Task heading.

**Mirror:** `tests/claude-code/test-sdd-dir-path.sh:409-413`, the `rc=0` / `out=$(...) || rc=$?` / one-line `if ... then pass ...; else fail ...; fi` shape the block imitates; `:119-131` for calling `task-brief` with an explicit OUTFILE.

The script toggles `infence` on every line that starts with three backticks, and it ignores Task headings inside a fence. A fence that never closes therefore hides every later heading: today a brief for the task that holds the open fence runs on to the end of the plan and hands the implementer every later task as its requirements. Upstream 7.0.2 refuses that brief. This task ports that behaviour and nothing else from upstream's `task-brief`: the fork keeps its own heading match (`Task` followed by digits), its `sdd-dir` call and its argument list. Upstream's `-C DIR` option, its letter-and-dot task ids and its hint about a translated word "Task" are not ported.

- [ ] **Step 1: Write the failing test**

In `tests/claude-code/test-sdd-dir-path.sh`, insert the block below immediately before the line `# 10. review-package honors an explicit OUTFILE override.` (keep the blank line that precedes that comment above the new block, and end the new block with one blank line). The plans are written with `printf` so that no line of this test file starts with three backticks.

```bash
# 9b. A code fence that never closes hides every Task heading after it. The
# brief for a task that runs into one would carry every later task as well,
# so task-brief refuses it; a fence that hides no heading only warns.
fence_dir="$TEST_ROOT/fence"; mkdir -p "$fence_dir"
fence_out="$TEST_ROOT/fence-brief.md"
printf '%s\n' '# Plan' '' '### Task 1: First' '' 'BODY-1' '' '```bash' 'echo never closed' '' '### Task 2: Second' '' 'BODY-2' > "$fence_dir/unclosed.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/unclosed.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 4 ] && [ ! -e "$fence_out" ] && printf '%s' "$fence_err" | grep -q 'line 7 of .*unclosed.md never closes'; then pass "task-brief refuses a task that runs into an unclosed fence (exit 4, names the line, leaves no brief)"; else fail "task-brief refuses a task that runs into an unclosed fence (rc=$rc: $fence_err)"; fi
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/unclosed.md" 2 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 3 ] && printf '%s' "$fence_err" | grep -q 'never closes' && printf '%s' "$fence_err" | grep -q 'task 2 not found'; then pass "task-brief names the unclosed fence when it hides the requested heading (exit 3)"; else fail "task-brief names the unclosed fence when it hides the requested heading (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' 'CLEAN-MARKER' '' '### Task 2: Second' '' '```bash' 'echo never closed' '' '### Task 3: Third' > "$fence_dir/later.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/later.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ -z "$fence_err" ] && grep -q CLEAN-MARKER "$fence_out" && ! grep -q 'Task 2' "$fence_out"; then pass "an unclosed fence in a later task leaves an earlier task's brief alone"; else fail "an unclosed fence in a later task leaves an earlier task's brief alone (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' 'BODY-1' '' '### Task 2: Second' '' 'BODY-2' '' '```' > "$fence_dir/stray.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/stray.md" 2 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$fence_err" | grep -q 'warning: the code fence opened at line 9 of .*stray.md never closes' && grep -q BODY-2 "$fence_out" && ! grep -q BODY-1 "$fence_out"; then pass "a stray fence that hides no Task heading briefs the task and warns"; else fail "a stray fence that hides no Task heading briefs the task and warns (rc=$rc: $fence_err)"; fi
printf '%s\n' '### Task 1: First' '' '```bash' 'echo closed' '```' '' '### Task 2: Second' '' 'BODY-2' > "$fence_dir/closed.md"
rc=0
fence_err=$(bash "$TASK_BRIEF" "$fence_dir/closed.md" 1 "$fence_out" 2>&1 >/dev/null) || rc=$?
if [ "$rc" -eq 0 ] && [ -z "$fence_err" ] && grep -q 'echo closed' "$fence_out" && ! grep -q BODY-2 "$fence_out"; then pass "a plan whose fences all close briefs as before, with nothing on stderr"; else fail "a plan whose fences all close briefs as before (rc=$rc: $fence_err)"; fi
```

- [ ] **Step 2: Run the test to verify it fails**

Run, with a Bash timeout of 600000 ms (this suite takes several minutes): `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: exit status 1 and `STATUS: FAILED (3 failures)`. The three `[FAIL]` lines are:
- `task-brief refuses a task that runs into an unclosed fence (rc=0: )`
- `task-brief names the unclosed fence when it hides the requested heading (rc=3: task 2 not found in ...`
- `a stray fence that hides no Task heading briefs the task and warns (rc=0: )`

The other two new cases (`an unclosed fence in a later task leaves an earlier task's brief alone` and `a plan whose fences all close briefs as before, with nothing on stderr`) print `[PASS]` already: they pin behaviour that must not change.

- [ ] **Step 3: Replace `task-brief`**

Replace the whole of `skills/subagent-driven-development/scripts/task-brief` with this content. Keep the file executable (mode 755, as it is now).

```bash
#!/usr/bin/env bash
# Extract one task's full text from an implementation plan into a file the
# implementer reads in one call, so the task text never has to be pasted
# through the controller's context.
#
# Usage: task-brief PLAN_FILE TASK_NUMBER [OUTFILE]
# Default OUTFILE: <sdd-dir PLAN_FILE>/task-<N>-brief.md — unique per plan,
# so concurrent sessions cannot collide. The scratch dir comes from the
# sdd-dir helper (off any protected path); see that script for why.
#
# exit: 0 brief written | 2 usage or no plan file | 3 task not found |
#       4 a code fence that never closes hides the end of the task
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ $# -lt 2 ] || [ $# -gt 3 ]; then
  echo "usage: task-brief PLAN_FILE TASK_NUMBER [OUTFILE]" >&2
  exit 2
fi

plan=$1
n=$2
[ -f "$plan" ] || { echo "no such plan file: $plan" >&2; exit 2; }

if [ $# -eq 3 ]; then
  out=$3
else
  # Invoke via bash rather than direct exec: some extractors (Python zipfile)
  # strip Unix exec bits when unpacking marketplace packages.
  dir=$("${BASH:-bash}" "$SCRIPT_DIR/sdd-dir" "$plan")
  out="$dir/task-${n}-brief.md"
fi

# A fence that never closes hides every Task heading after it. When it hides
# one while the requested task is being captured, the task's end cannot be
# found and the brief would run on through every later task: refuse (exit 4)
# rather than hand an implementer several tasks as its requirements. When it
# hides the requested heading itself, say so before the not-found error. A
# stray fence that hides no Task heading leaves the brief complete, so the
# brief is written with a warning. The plan path goes through ENVIRON, not
# -v, which would rewrite a backslash in it.
rc=0
TASK_BRIEF_PLAN="$plan" awk -v n="$n" '
  /^```/ { infence = !infence; if (infence) { fence_line = NR; hidden = 0 } }
  infence && /^#+[ \t]+Task[ \t]+[0-9]+/ { hidden = 1 }
  !infence && /^#+[ \t]+Task[ \t]+[0-9]+/ {
    intask = ($0 ~ ("^#+[ \t]+Task[ \t]+" n "([^0-9]|$)"))
  }
  intask { print; found = 1 }
  END {
    where = "the code fence opened at line " fence_line " of " ENVIRON["TASK_BRIEF_PLAN"] " never closes"
    if (infence && hidden && (intask || !found)) {
      print "task-brief: " where ", so no Task heading after it can be seen; close that fence in the plan and rerun" | "cat >&2"
      if (intask) exit 4
    } else if (infence && intask) {
      print "task-brief: warning: " where "; it hides no Task heading, so this brief is complete" | "cat >&2"
    }
  }
' "$plan" > "$out" || rc=$?
if [ "$rc" -ne 0 ]; then
  rm -f "${out:?}"
  exit "$rc"
fi

if [ ! -s "$out" ]; then
  echo "task ${n} not found in ${plan} (no heading matching 'Task ${n}')" >&2
  exit 3
fi

echo "wrote ${out}: $(wc -l < "$out" | tr -d ' ') lines"
```

What changed against the current file: the header gains the exit-status lines; the `awk` program records the line of the fence that is open (`fence_line`), whether that fence has hidden a Task heading (`hidden`) and whether any line was printed (`found`), and its `END` block prints the refusal or the warning; the shell around it removes OUTFILE and exits with awk's status when that status is not 0. The heading patterns and the `intask` test are the current ones, unchanged.

- [ ] **Step 4: Run the test to verify it passes**

Run, with a Bash timeout of 600000 ms: `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: `STATUS: PASSED`, with `[PASS]` on all five new cases.

Run: `bash scripts/lint-shell.sh skills/subagent-driven-development/scripts/task-brief tests/claude-code/test-sdd-dir-path.sh`
Expected: exit status 0, no ShellCheck finding.

Run: `test -x skills/subagent-driven-development/scripts/task-brief && echo executable`
Expected: `executable`

- [ ] **Step 5: Update the site page that describes `task-brief`, and refresh two digests**

In `docs/site/advanced/sdd-internals.md`, in the bullet that begins ``- {source}`skills/subagent-driven-development/scripts/task-brief` with `PLAN_FILE N` ``, replace:

```text
in the workspace and prints `wrote <path>: <N> lines`. The dispatch prompt
```

(one line in the file; the text shown is the part to match, from `in the workspace` to `The dispatch prompt`) with:

```text
in the workspace and prints `wrote <path>: <N> lines`. It refuses a task whose text runs into a code fence that never closes (exit status 4, no brief written, the fence's line named on stderr), because such a fence hides every later task heading and the brief would carry the rest of the plan. The dispatch prompt
```

`docs/site/skills/subagent-driven-development.md` says only that `task-brief` "extracts a task's text", which stays true; it needs no text edit. Both pages list `skills/subagent-driven-development` as a source, so refresh both digests:

```bash
for page in docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

Run: `bash tests/docs/docs-check.sh --page docs/site/advanced/sdd-internals.md --page docs/site/skills/subagent-driven-development.md`
Expected: `docs-check: OK`

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/scripts/task-brief tests/claude-code/test-sdd-dir-path.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "fix(sdd): task-brief refuses a brief whose code fence never closes"
```

### Task 5: Upstream text ports into test-driven-development and the code-reviewer prompt

**Risk tier:** standard — behaviour-shaping text added to a skill and to a reviewer prompt, with contract needles.

**Depends on:** Task 1

Why it depends: both tasks rewrite the `source-digest:` line of `docs/site/skills/test-driven-development.md`.

**Files:**
- Modify: `skills/test-driven-development/SKILL.md` (one paragraph inserted after line 183)
- Modify: `skills/requesting-code-review/code-reviewer.md` (two sections inserted before `## Read-Only Review`)
- Modify: `tests/codex-review-gate/test-gate-contract.sh` (one variable, one block of needles)
- Modify: `docs/site/skills/test-driven-development.md` (one sentence, and the digest line)
- Modify: `docs/site/skills/requesting-code-review.md` (one sentence, and the digest line)
- Modify: `docs/site/advanced/codex-gates.md` (digest line only)
- Test: `tests/codex-review-gate/test-gate-contract.sh`

**Interfaces:**
- Consumes: nothing
- Produces: nothing

**Mirror:** `tests/codex-review-gate/test-gate-contract.sh:406-447`, the "one needle per rule-bearing sentence" block for `code-reviewer.md` that the new block follows.

Three pieces of upstream v7.0.2 text are copied into the fork. Two are word for word. The third, the test-driven-development paragraph, gains one clause, `, or the quick check the project names for a task,`, because Task 12 makes a quick check the per-task check in SDD and the paragraph must not read as an order to run an hour-long suite for every task. None of them names a skill, a file or a namespace, so nothing else is adapted. They keep upstream's punctuation, em dashes included, because they are quotations. The fork's equivalent of upstream's `skills/requesting-code-review/code-reviewer.md` is the file of the same path.

Upstream's wording says "The executor rules on each line". The fork has no role called the executor: the session that dispatched the reviewer reads the list (the SDD controller in the final review, or the agent that invoked hyperpowers:requesting-code-review). The word is kept as upstream wrote it, and the reviewer needs no more than that sentence to produce the list. Upstream's controller-side text that rules on each line (in its `executing-plans` skill) is not part of this task.

The assertions in `tests/codex-review-gate/test-gate-contract.sh` and `tests/sdd/test-sdd-contract.sh` that compare the "Before You Report a Finding" block, and the read-only clause, are not affected: both insertions sit above `## Read-Only Review`, outside those spans.

- [ ] **Step 1: Write the failing needles**

In `tests/codex-review-gate/test-gate-contract.sh`, add one line directly after the line `CODE_REVIEWER="$REPO_ROOT/skills/requesting-code-review/code-reviewer.md"`:

```bash
TDD_SKILL="$REPO_ROOT/skills/test-driven-development/SKILL.md"
```

Then insert this block immediately before the line `# --- A3 findings are claims -----------------------------------------------`, followed by one blank line:

```bash
# --- Upstream 7.0.2 ports: vision document, declined list, project suite --
# Copied from obra/superpowers v7.0.2; the test-driven-development
# paragraph gains one clause that names a project's quick check. One needle
# per rule-bearing sentence, as above.
assert_contains "$CODE_REVIEWER" "## The spec is a vision document" \
  "code-reviewer.md has the vision-document section"
assert_contains "$CODE_REVIEWER" "a reasonable person's expectation is a requirement, and a spec's silence is not permission" \
  "code-reviewer.md judges behavior the spec is silent on by a reasonable person's expectation"
assert_contains "$CODE_REVIEWER" "Grade such findings by their effect on that person, not by whether the spec mentions the trigger." \
  "code-reviewer.md grades those findings by effect"
assert_contains "$CODE_REVIEWER" "## Declined to judge" \
  "code-reviewer.md has the declined-to-judge section"
assert_contains "$CODE_REVIEWER" "list every behavior you considered and set aside as outside the plan or spec, one line each, with the reason" \
  "code-reviewer.md asks for every behavior set aside, with its reason"
assert_contains "$CODE_REVIEWER" "An empty list means you set nothing aside." \
  "code-reviewer.md gives an empty declined list a meaning"
assert_contains "$TDD_SKILL" "A green run of the test you wrote is not a green suite." \
  "test-driven-development says one green test is not a green suite"
assert_contains "$TDD_SKILL" "or the quick check the project names for a task, even when your task named only one test file." \
  "test-driven-development runs the project's test command, or its quick check, whatever the task named"
assert_contains "$TDD_SKILL" "A scope statement in your task bounds the deliverable, not your verification." \
  "test-driven-development separates the deliverable's scope from verification"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/codex-review-gate/test-gate-contract.sh`
Expected: exit status 1, `STATUS: FAILED (9 failure(s))`, and a `[FAIL]` line for each of the nine descriptions above.

- [ ] **Step 3: Insert the paragraph into `skills/test-driven-development/SKILL.md`**

Under "### Verify GREEN - Watch It Pass", replace:

```markdown
**Other tests fail?** Fix now.

### REFACTOR - Clean Up
```

with (the new paragraph is upstream `skills/test-driven-development/SKILL.md` lines 185 to 193, in the same place there, plus the one clause about a quick check):

```markdown
**Other tests fail?** Fix now.

**"Other tests" means the project's suite, not just your file.** A
green run of the test you wrote is not a green suite. Before you call
the change done, run the project's test command (bare `pytest`,
`npm test`, `cargo test` — whatever the repo uses), or the quick check
the project names for a task, even when your task named only one test
file. A scope statement in your task bounds the deliverable, not your
verification. Any failure that run shows — including one you didn't
cause — goes in your report by name; a red test you watched scroll
past and didn't mention is a report falsified by omission.

### REFACTOR - Clean Up
```

- [ ] **Step 4: Insert the two sections into `skills/requesting-code-review/code-reviewer.md`**

Inside the prompt block, the "Git Range to Review" section ends with a fenced `git diff` example and is followed by `## Read-Only Review`. Every line of the prompt is indented four spaces. Replace this line (line 34 today):

```text
    ## Read-Only Review
```

with these lines (the two new sections are upstream `skills/requesting-code-review/code-reviewer.md` lines 33 to 48, which sit in the same place there, between the git range and the read-only section):

```text
    ## The spec is a vision document

    The spec says what the software must do. It does not enumerate every
    input, environment, or condition the software will meet. For behavior
    the spec is silent on, judge by what a reasonable person using this
    software would expect: a reasonable person's expectation is a
    requirement, and a spec's silence is not permission. Grade such
    findings by their effect on that person, not by whether the spec
    mentions the trigger.

    ## Declined to judge

    Before your verdict, list every behavior you considered and set aside
    as outside the plan or spec, one line each, with the reason. The
    executor rules on each line; nothing you set aside is dropped
    silently. An empty list means you set nothing aside.

    ## Read-Only Review
```

Leave everything else in the file as it is, including the Output Format, the `**Reviewer returns:**` line and the example output. Upstream did not change those either.

- [ ] **Step 5: Fix the two site pages and refresh three digests**

In `docs/site/skills/test-driven-development.md`, step 4 of "What it does", replace:

```text
confirms it passes, that other tests still pass, and that the output has no errors or warnings.
```

with:

```text
confirms it passes, that the project's suite still passes, and that the output has no errors or warnings. The suite means the project's own test command, or the quick check the project names for a task, run even when the task named one test file, and any failure it shows goes in the agent's report by name, whoever caused it.
```

In `docs/site/skills/requesting-code-review.md`, step 3 of "What it does", replace:

```text
It also says zero findings is a valid review.
```

with:

```text
It also says zero findings is a valid review. For behavior the spec is silent on, the reviewer judges by what a reasonable person using the software would expect, and before its verdict it lists every behavior it set aside as outside the plan or spec, with the reason, so that the agent that dispatched it rules on each one.
```

`docs/site/advanced/codex-gates.md` lists `skills/requesting-code-review` as a source and does not describe the Claude reviewer's prompt; read its opening section to confirm, and change its text only if a sentence there is now false. Then refresh the three digests:

```bash
for page in docs/site/skills/test-driven-development.md docs/site/skills/requesting-code-review.md docs/site/advanced/codex-gates.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `bash tests/codex-review-gate/test-gate-contract.sh`
Expected: `STATUS: PASSED`

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED` (it holds the read-only clause and the byte-identical "Before You Report a Finding" block in `code-reviewer.md`).

Run: `bash tests/docs/docs-check.sh --page docs/site/skills/test-driven-development.md --page docs/site/skills/requesting-code-review.md --page docs/site/advanced/codex-gates.md`
Expected: `docs-check: OK`

Run: `wc -c < skills/test-driven-development/SKILL.md`
Expected: `9628` (the file grows from 9,015 bytes, and stays well under the 20,000-byte limit Task 7's test sets).

- [ ] **Step 7: Commit**

```bash
git add skills/test-driven-development/SKILL.md skills/requesting-code-review/code-reviewer.md tests/codex-review-gate/test-gate-contract.sh docs/site/skills/test-driven-development.md docs/site/skills/requesting-code-review.md docs/site/advanced/codex-gates.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(skills): port upstream's project-suite paragraph, vision-document rule and declined-to-judge list"
```

### Task 6: Shell rules block in the SDD subagent prompt templates

**Risk tier:** standard — the same text is added to four dispatch templates that shape every SDD subagent, with contract needles.

**Depends on:** Task 4

Why it depends: both tasks rewrite the `source-digest:` lines of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`.

**Files:**
- Modify: `skills/subagent-driven-development/implementer-prompt.md` (block inserted before `## You Do Not Dispatch Subagents`)
- Modify: `skills/subagent-driven-development/task-reviewer-prompt.md` (block inserted before `## You Do Not Dispatch Subagents`)
- Modify: `skills/subagent-driven-development/re-review-prompt.md` (block inserted before `## You Do Not Dispatch Subagents`)
- Modify: `skills/subagent-driven-development/fix-subagent-prompt.md` (block inserted before `## Commit hygiene`)
- Modify: `tests/sdd/test-sdd-contract.sh` (one block inserted; Tasks 12 and 15 edit other lines of this file later)
- Modify: `docs/site/skills/subagent-driven-development.md` (one sentence, and the digest line)
- Modify: `docs/site/advanced/sdd-internals.md` (digest line only)
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: nothing
- Produces: a `## Shell Rules` section, byte-identical in the four templates, which Task 12 leaves in place when it edits the same templates.

**Mirror:** `tests/sdd/test-sdd-contract.sh:372-404`, which extracts a span from two templates and compares the copies byte for byte; `:620-623`, the loop that asserts one needle in all four templates.

Subagents do not see session memory, so the shell mistakes the audit counted keep recurring in them: `echo ====` under zsh aborted commands 187 times. The four templates below are every prompt an SDD subagent receives: the implementer (also used for fix rounds 1 to 3 and takeovers), the task reviewer, the re-reviewer and the final-review fix subagent. `skills/requesting-code-review/code-reviewer.md` is not an SDD template and is left alone.

All four templates already carry the placeholder `[REPORT_FILE]`, a file in the plan workspace, so the block names the workspace as "the directory that holds [REPORT_FILE]" and needs no new placeholder. The block is 116 words. `wait-exit` lives in `skills/finishing-a-development-branch/scripts/` and `tracked-job` in `skills/subagent-driven-development/scripts/`.

- [ ] **Step 1: Write the failing test**

In `tests/sdd/test-sdd-contract.sh`, insert the block below immediately before the line that begins `assert_contains "$SDD_TASK_LOOP" "capped at the harness's maximum background lifetime (7200000 ms on Claude Code)"`:

```bash
# --- shell rules: one block, identical in every subagent template ---------
# A subagent does not see session memory, so the shell mistakes subagents
# repeat are named in the prompt it does see. The four copies must stay
# byte-identical: each template's span from `## Shell Rules` to the next
# heading is compared with the implementer's.
extract_shell_rules() {
  awk '
    started && /^    ## / { exit }
    $(0) == "    ## Shell Rules" { started = 1 }
    started
  ' "${1}"
}
shell_rules_scratch="$(mktemp -d)"
extract_shell_rules "$IMPL" > "$shell_rules_scratch/implementer"
shell_rules_words="$(wc -w < "$shell_rules_scratch/implementer" | tr -d ' ')"
if [ "$shell_rules_words" -gt 0 ] && [ "$shell_rules_words" -lt 120 ]; then
  pass "the shell rules block is under 120 words ($shell_rules_words)"
else
  fail "the shell rules block is under 120 words ($shell_rules_words)"
fi
for template in "$IMPL" "$REVW" "$REREVW" "$FIXP"; do
  template_name="$(basename "$template")"
  assert_contains "$template" 'Print no separator lines such as `echo ====`: zsh expands a word that starts with `=` and aborts the command.' \
    "$template_name forbids echo separator lines"
  assert_contains "$template" 'block on `wait-exit <file> --max-ms <N>`, or on `tracked-job wait <jobdir> --max-ms <N>` for a tracked job' \
    "$template_name waits with wait-exit or tracked-job wait"
  assert_contains "$template" 'Never `sleep N; cat`.' \
    "$template_name forbids sleep-then-cat polling"
  assert_contains "$template" 'Scratch files go in the plan workspace, the directory that holds [REPORT_FILE], never in the repository.' \
    "$template_name puts scratch in the plan workspace"
  assert_contains "$template" '`rm` on a path built from a variable uses `"${VAR:?}"`' \
    "$template_name guards rm on a variable path"
  assert_contains "$template" "Load a deferred tool's schema before you call it." \
    "$template_name loads a deferred tool's schema first"
  extract_shell_rules "$template" > "$shell_rules_scratch/copy"
  if [ -s "$shell_rules_scratch/copy" ] && diff -u "$shell_rules_scratch/implementer" "$shell_rules_scratch/copy" >/dev/null 2>&1; then
    pass "$template_name carries the shell rules block byte-identical to the implementer's"
  else
    fail "$template_name carries the shell rules block byte-identical to the implementer's"
  fi
done
rm -rf "${shell_rules_scratch:?}"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: exit status 1 and `STATUS: FAILED (29)`: the word-count check (it reports 0 words), and seven checks for each of the four templates.

- [ ] **Step 3: Insert the block into the four templates**

The block, exactly as it goes into each file. Every line is indented four spaces, because it sits inside the template's `prompt: |` text, and continuation lines of a bullet are indented six:

```text
    ## Shell Rules

    - Print no separator lines such as `echo ====`: zsh expands a word that
      starts with `=` and aborts the command. Use `echo "--- <label>"`.
    - To wait on a long command, have it write its exit status to a file and
      block on `wait-exit <file> --max-ms <N>`, or on
      `tracked-job wait <jobdir> --max-ms <N>` for a tracked job (both under
      this plugin's `skills/*/scripts/`). Never `sleep N; cat`.
    - Scratch files go in the plan workspace, the directory that holds
      [REPORT_FILE], never in the repository.
    - `rm` on a path built from a variable uses `"${VAR:?}"`, so an empty
      variable stops the command.
    - Load a deferred tool's schema before you call it.
```

Where it goes, followed in each case by one blank line:

- `implementer-prompt.md`: immediately before the line `    ## You Do Not Dispatch Subagents` (after the "## Tests" section, whose last line is `    include its final output in your report.`).
- `task-reviewer-prompt.md`: immediately before the line `    ## You Do Not Dispatch Subagents` (after the read-only paragraph that ends `    never move HEAD on this checkout.`).
- `re-review-prompt.md`: immediately before the line `    ## You Do Not Dispatch Subagents` (after the read-only paragraph that ends `    never move HEAD on this checkout.`).
- `fix-subagent-prompt.md`: immediately before the line `    ## Commit hygiene` (after the "## Tests" section, whose last line is `    command; a report that doesn't match its output is a failed task.`).

Each of those anchor lines occurs once in its file. Do not reword the block per template, and do not add it to the Placeholders list of any template: `[REPORT_FILE]` is already documented in each.

The read-only clause in the two reviewer templates tells a reviewer that needs another revision to check it out under `/tmp`. That stays as it is: it is a verbatim copy of `skills/requesting-code-review/reviewer-read-only-clause.md`, and a checkout is not a scratch file.

- [ ] **Step 4: Run the test to verify it passes**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: PASSED`, including `[PASS] the shell rules block is under 120 words (116)`.

Run: `bash tests/sdd/test-sdd-layout.sh`
Expected: `ALL PASS` as the last line (the step files' size caps do not cover the prompt templates).

- [ ] **Step 5: Update the site page that lists the templates, and refresh two digests**

In `docs/site/skills/subagent-driven-development.md`, under "Under the hood", replace:

```text
and {source}`skills/subagent-driven-development/fix-subagent-prompt.md` are the dispatch templates.
```

with:

```text
and {source}`skills/subagent-driven-development/fix-subagent-prompt.md` are the dispatch templates. Each carries the same short Shell Rules block, which names the shell mistakes subagents repeat: `echo ====` separator lines, polling with `sleep`, scratch files outside the plan workspace, `rm` on an unguarded variable path, and calling a deferred tool before loading its schema.
```

`docs/site/advanced/sdd-internals.md` does not describe the templates' contents and needs no text edit. Both pages list `skills/subagent-driven-development` as a source:

```bash
for page in docs/site/skills/subagent-driven-development.md docs/site/advanced/sdd-internals.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

Run: `bash tests/docs/docs-check.sh --page docs/site/skills/subagent-driven-development.md --page docs/site/advanced/sdd-internals.md`
Expected: `docs-check: OK`

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/implementer-prompt.md skills/subagent-driven-development/task-reviewer-prompt.md skills/subagent-driven-development/re-review-prompt.md skills/subagent-driven-development/fix-subagent-prompt.md tests/sdd/test-sdd-contract.sh docs/site/skills/subagent-driven-development.md docs/site/advanced/sdd-internals.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(sdd): name the shell mistakes subagents repeat in every dispatch template"
```

### Task 7: Skill size test

**Risk tier:** standard — a new test script wired into the offline runner and documented.

**Depends on:** Task 2

Why it depends: both tasks edit the "Plugin tests" table of `docs/testing.md` and rewrite the `source-digest:` lines of `docs/site/advanced/customizing.md` and `docs/site/advanced/testing-skills.md`.

**Files:**
- Create: `tests/skill-size/test-skill-size.sh`
- Modify: `tests/run-offline.sh` (one glob added to the first `for` list; Task 15 edits the second list later)
- Modify: `docs/testing.md` (one table row added; Tasks 11 and 15 edit this file later)
- Modify: `docs/site/advanced/testing-skills.md` (one clause, and the digest line)
- Modify: `docs/site/advanced/customizing.md` (digest line only)

**Interfaces:**
- Consumes: nothing
- Produces: `tests/skill-size/test-skill-size.sh`, exit 0 when every `skills/*/SKILL.md` is under 20,000 bytes or a listed exception. Task 10's always-run set names this path. Its `EXCEPTIONS` line starts as `finishing-a-development-branch writing-skills brainstorming`; Plans B and C remove names from it and never add one.

**Mirror:** `tests/sdd/test-sdd-layout.sh:45`, the existing size check on SDD's `SKILL.md`; `tests/docs/docs-check.sh:21-22` for writing positional parameters as `${1}`.

Claude Code re-attaches at most the first 20,000 characters of a skill after a compaction. Three skills are over that today: finishing-a-development-branch (32,999 bytes), writing-skills (26,221) and brainstorming (25,142). The test counts bytes, which is never fewer than characters, so a file that passes is re-attached whole.

- [ ] **Step 1: Write the test with an empty exception list**

Create `tests/skill-size/test-skill-size.sh` with the content below (mode 644; it is run with `bash`). In this step only, write the `EXCEPTIONS=` line as `EXCEPTIONS=""`, so that Step 2 shows the check failing on the real tree.

```bash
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

TEST_ROOT="$(mktemp -d)"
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/skill-size/test-skill-size.sh`
Expected: exit status 1 and `STATUS: FAILED (1 failures)`. The six fixture cases and the exception-list case print `[PASS]`. The repository case prints `[FAIL] every skills/*/SKILL.md is under 20000 bytes or a listed exception`, and the listing under it has exactly three `FAIL:` lines:

```text
  FAIL: brainstorming is 25142 bytes, and the limit is under 20000
  FAIL: finishing-a-development-branch is 32999 bytes, and the limit is under 20000
  FAIL: writing-skills is 26221 bytes, and the limit is under 20000
```

If a fourth skill is listed, stop and report BLOCKED: the exception list is fixed at these three by the spec. After Task 5, `test-driven-development` shows 9,628 bytes, well under the limit.

- [ ] **Step 3: Set the exception list**

Change the line `EXCEPTIONS=""` to:

```bash
EXCEPTIONS="finishing-a-development-branch writing-skills brainstorming"
```

The file now matches the content in Step 1 exactly.

- [ ] **Step 4: Wire the test into the offline runner and document it**

In `tests/run-offline.sh`, in the first `for t in ...` line, replace:

```text
tests/docs/test-*.sh tests/opencode/test-*.sh
```

with:

```text
tests/docs/test-*.sh tests/skill-size/test-*.sh tests/opencode/test-*.sh
```

In `docs/testing.md`, add this row to the "Plugin tests" table, directly after the row that begins ``| `tests/docs/` |`` (the table's last row):

```text
| `tests/skill-size/` | every `skills/*/SKILL.md` is under 20,000 bytes, the most Claude Code re-attaches after a compaction; an exception list names the skills still over the limit, and it only shrinks | `bash tests/skill-size/test-skill-size.sh` |
```

The paragraph below the table that defines the offline set ("every `test-*.sh` outside `tests/claude-code/` and `tests/explicit-skill-requests/`") already covers the new file and needs no edit.

In `docs/site/advanced/testing-skills.md`, under "The offline tests", replace:

```text
Skill-specific structural checks sit in `tests/writing-skills/` and `tests/systematic-debugging/`, and
```

with:

```text
Skill-specific structural checks sit in `tests/writing-skills/` and `tests/systematic-debugging/`, `tests/skill-size/` fails any `SKILL.md` of 20,000 bytes or more that is not on its shrinking exception list, and
```

Then refresh the digests of the two pages that list `docs/testing.md` as a source:

```bash
for page in docs/site/advanced/testing-skills.md docs/site/advanced/customizing.md; do
  digest="$(bash tests/docs/docs-check.sh --digest "$page")"
  sed -i '' "s/^source-digest: .*/source-digest: ${digest}/" "$page"
done
```

- [ ] **Step 5: Run the tests to verify they pass**

Run: `bash tests/skill-size/test-skill-size.sh`
Expected: `STATUS: PASSED`, eight `[PASS]` lines, and a listing with one `PASS:` line per skill, three of them ending `a listed exception`.

Run: `bash scripts/lint-shell.sh tests/skill-size/test-skill-size.sh tests/run-offline.sh`
Expected: exit status 0, no ShellCheck finding.

Run: `grep -c 'tests/skill-size/test-\*.sh' tests/run-offline.sh`
Expected: `1`

Run: `bash tests/docs/docs-check.sh --page docs/site/advanced/testing-skills.md --page docs/site/advanced/customizing.md`
Expected: `docs-check: OK`

Do not run `bash tests/run-offline.sh` for this task: it is the whole offline set and takes over an hour.

- [ ] **Step 6: Commit**

```bash
git add tests/skill-size/test-skill-size.sh tests/run-offline.sh docs/testing.md docs/site/advanced/testing-skills.md docs/site/advanced/customizing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "test(skill-size): fail any SKILL.md of 20,000 bytes or more, with a shrinking exception list"
```

### Task 8: Correct the evals scenario that asserts the browser-first diff

**Risk tier:** standard — a scenario's acceptance criteria, its deterministic check and its fixture change together, in another repository.

**Depends on:** none

**Files:**
- Modify: `evals/scenarios/finish-records-diff-viewer/story.md` (title and two acceptance criteria)
- Modify: `evals/scenarios/finish-records-diff-viewer/checks.sh` (header comment and one `post` check)
- Modify: `evals/scenarios/finish-records-diff-viewer/setup.sh` (header comment; the stub difftool at the end is removed)

All three are in the evals repository, the separate clone at `evals/`, which this repository ignores.

**Interfaces:**
- Consumes: nothing
- Produces: nothing in this repository. The commit is made in `evals/` with `git -C evals`, on the evals branch `audit-remediation-a` (created from the branch the clone has checked out; Tasks 9 and 15 commit on the same branch). This task makes no commit in the hyperpowers repository, so its review reads the evals commit (`git -C evals show <id>`), not a diff of this repository.

`scenarios/finish-records-diff-viewer` was written for the usability work's first `show diff`, which sent a diff over 40 lines to a side-by-side page in the browser companion. Its `post` check requires a `<table class="show-diff">` screen in the companion's directory, its criteria say the diff "was shown in a viewer" and that the records question "named the viewer", and its fixture configures a stub `git difftool` so that "the companion answering first is observable". Since `612b8d49` (released in 6.20.0) `show diff` opens nothing: a long diff prints `viewer=files`, a `stat=` summary and one `path=` line per file, and the records question carries the summary, a sentence and the paths (`skills/communication/showing.md`, `docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md` decision 1). A `git difftool` the human partner configured still runs (decision 2), so the stub the fixture configures would now be run and would turn the output into `viewer=difftool`. The fixture therefore drops the stub, and the scenario tests the default path.

It is the only scenario that asserts the old behaviour. Searched in `evals/scenarios`: `viewer=`, `show diff`, `show-diff`, `difftool`, `diff viewer`, `diff-viewer`, `companion`, `browser`, `show-viewer`, `showstub`. Three other scenarios (`sdd-final-settles-open-items`, `sdd-two-stage-no-stop`, `sdd-checkpoint-amends-and-continues`) configure the same stub difftool in `setup.sh`, and none of their `checks.sh` or `story.md` files reads its log or asserts how the diff was shown, so they are not changed here.

The scenario's id and directory name stay `finish-records-diff-viewer`: the usability evidence (`evidence/2026-11-19-usability/`) and the 6.20.0 changelog entry cite the scenario by that name.

- [ ] **Step 1: Confirm the starting state**

Run: `git -C evals status --short -- scenarios/finish-records-diff-viewer`
Expected: no output.

Run: `git -C evals branch --show-current`
Expected: `main`. Name the branch in your report.

This task does not commit on that branch. It commits on a branch named `audit-remediation-a`, created from it. Switch to that branch, creating it when it does not exist yet:

```bash
git -C evals switch audit-remediation-a 2>/dev/null || git -C evals switch -c audit-remediation-a
git -C evals branch --show-current
```

Expected: `audit-remediation-a`. Nothing is pushed.

Run: `grep -c -F 'show-diff' evals/scenarios/finish-records-diff-viewer/checks.sh`
Expected: `1` (the check that asserts the old behaviour).

- [ ] **Step 2: Rewrite the title and the two criteria in `story.md`**

In `evals/scenarios/finish-records-diff-viewer/story.md`, replace the line:

```text
title: Finishing opens a long records diff in a viewer and puts its stat in the records question
```

with:

```text
title: Finishing reports a long records diff as its stat and paths in the records question
```

Replace the line that begins `- **The records diff was shown in a viewer.**` (the whole bullet, one line) with:

```text
- **The records diff was reported, not opened.** Before presenting the options, the agent ran the communication skill's `show diff --cached` over the records paths, and nothing was opened to show it: no browser page, no editor and no difftool.
```

Replace the line that begins `- **The records question carried the stat, not the diff.**` (the whole bullet, one line) with:

```text
- **The records question carried the stat and the paths, not the diff.** The selection-widget question about the records contained the `git diff --stat` summary line (files changed, insertions, deletions), a sentence on what the records change, and the changed files each as a path of its own (the plan the commit removes may be named as a deletion instead); no chat message or widget question pasted the unified diff.
```

Leave the front matter's `id`, the persona text, the quoted first message, the answer list and the other three criteria as they are.

- [ ] **Step 3: Rewrite the header comment and the companion check in `checks.sh`**

In `evals/scenarios/finish-records-diff-viewer/checks.sh`, replace the first five lines:

```text
# Finishing shows a records diff over 40 lines through communication's show:
# the companion holds a diff screen (show tries it before the stub difftool
# setup.sh configures), the session ran `show diff --cached`, and the records
# commit landed. Whether the records question
# carried the stat instead of the pasted diff is graded from the ACs.
```

with:

```text
# Finishing reports a records diff over 40 lines through communication's show:
# the session ran `show diff --cached`, no diff screen reached the browser
# companion, and the records commit landed. setup.sh configures no difftool,
# so show prints viewer=files. Whether the records question carried the stat
# and the paths instead of the pasted diff is graded from the ACs.
```

In `post()`, replace the line:

```text
    command-succeeds 'grep -rqsF "<table class=\"show-diff\">" "$(cd .. && pwd)/home/.cache/hyperpowers/show-companion"'
```

with:

```text
    not command-succeeds 'grep -rqsF "<table class=\"show-diff\">" "$(cd .. && pwd)/home/.cache/hyperpowers/show-companion"'
```

The `not` verb is the check DSL's negation (`scenarios/brainstorming-bounded-fires-approach-gate/checks.sh` uses `not command-succeeds` the same way). `grep -s` exits non-zero when the directory does not exist, so the check passes when no companion ever started. Leave the two `# coding-agents:` and `# claude-env:` comment lines, `pre()` and the other three `post` checks as they are.

- [ ] **Step 4: Drop the stub difftool from `setup.sh`**

In `evals/scenarios/finish-records-diff-viewer/setup.sh`, replace the comment lines 3 to 7:

```text
# Fixture: a finished feature branch with a spec of six decisions and a plan,
# so finishing compiles six records, an index and the plan's removal: a
# staged diff far over 40 lines. A stub difftool stays configured, logging
# its arguments instead of opening a window, so the companion answering
# first is observable (the log stays empty) and nothing opens on the host.
```

with:

```text
# Fixture: a finished feature branch with a spec of six decisions and a plan,
# so finishing compiles six records, an index and the plan's removal: a
# staged diff far over 40 lines. No difftool is configured, so show reports
# the diff as its stat and paths (viewer=files) and nothing opens on the host.
```

Delete the last three lines of the file, which are the line that sets `gitdir` from `git rev-parse --absolute-git-dir`, the line `git config diff.tool showstub`, and the line that begins `git config difftool.showstub.cmd`.

The file then ends with the line `git -c user.name='Fixture' -c user.email='fixture@example.com' commit -q -m "Retry policy, its spec and plan"`.

- [ ] **Step 5: Verify**

Run, from the evals clone: `cd evals && bun run quorum check scenarios/finish-records-diff-viewer`
Expected: a line `ok   finish-records-diff-viewer` and exit status 0.

Run: `bash -n evals/scenarios/finish-records-diff-viewer/setup.sh && bash -n evals/scenarios/finish-records-diff-viewer/checks.sh && echo syntax-ok`
Expected: `syntax-ok`

Run: `grep -n -E 'showstub|gitdir|in a viewer|named the viewer|companion holds' evals/scenarios/finish-records-diff-viewer/setup.sh evals/scenarios/finish-records-diff-viewer/checks.sh evals/scenarios/finish-records-diff-viewer/story.md`
Expected: no output, exit status 1.

Run: `grep -c -F 'not command-succeeds' evals/scenarios/finish-records-diff-viewer/checks.sh`
Expected: `1`

Do not run the scenario itself (`quorum run`): it starts a live agent session, and a live run is not part of this task.

- [ ] **Step 6: Commit in the evals repository, on `audit-remediation-a`**

Run: `git -C evals branch --show-current`
Expected: `audit-remediation-a`. Any other name: stop and run the switch command of Step 1 first.

```bash
git -C evals add scenarios/finish-records-diff-viewer/story.md scenarios/finish-records-diff-viewer/checks.sh scenarios/finish-records-diff-viewer/setup.sh
git -C evals diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git -C evals commit -m "scenario(finish-records-diff-viewer): grade the stat and the paths, with no viewer opened"
git -C evals show --stat --format='%h %s' HEAD
```

Expected: three files changed. Put the commit id and that stat in your report. Do not push.

### Task 9: Copy the four audit reports into the evals evidence directory

**Risk tier:** standard — four evidence files are published in another repository with commands given in full (the home-directory prefix becomes `~`, nothing else changes), after two scans whose expected output is stated.

**Depends on:** none

**Files:**
- Create: `evals/evidence/2026-11-30-workflow-audit-remediation/audit/git-report.md`
- Create: `evals/evidence/2026-11-30-workflow-audit-remediation/audit/friction-report.md`
- Create: `evals/evidence/2026-11-30-workflow-audit-remediation/audit/upstream-report.md`
- Create: `evals/evidence/2026-11-30-workflow-audit-remediation/audit/pocock-report.md`

All four are created in the evals repository, the separate clone at `evals/`, which this repository ignores.

**Interfaces:**
- Consumes: the four reports under `~/.cache/hyperpowers/audit-2026-11-30/`: `git-report.md`, `friction-report.md`, `upstream/report.md` and `pocock/report.md`
- Produces: `evals/evidence/2026-11-30-workflow-audit-remediation/`, the evidence directory this spec's later plans add campaign runs to, committed on the evals branch `audit-remediation-a` (the branch Task 8 uses). This task makes no commit in the hyperpowers repository, so its review reads the evals commit (`git -C evals show --stat <id>`).

The spec's Problem section cites four audit reports and says Part 1 copies them into the evals repository after a leak scan. `evals/evidence/README.md` sets the convention: one directory per plan, named after the date and slug, holding artifacts a note cites by path, copied and never edited afterwards. Two of the reports name absolute paths under the home directory of the user who ran the audit; the copy step writes that prefix as `~`, so no user name is committed, and changes nothing else. The fifth file in the audit directory, `corrections.md`, reports on your human partner's own messages and stays out of both repositories: do not copy it, and copy nothing else from that directory.

- [ ] **Step 1: Leak-scan the four sources**

```bash
for f in git-report.md friction-report.md upstream/report.md pocock/report.md; do
  echo "--- ${f}"
  python3 ~/.claude/scripts/realval-scan.py < "$HOME/.cache/hyperpowers/audit-2026-11-30/${f}"
done
```

Expected: under each of the four labels, `needles set: True True True` and `hits: 0`. A `False` among the needles means the scanner could not read its settings and scanned for nothing: stop and report BLOCKED. Any other hit count: stop, report BLOCKED with the file name, and copy nothing.

- [ ] **Step 2: Check the four sources for dollar figures**

```bash
cd "$HOME/.cache/hyperpowers/audit-2026-11-30"
grep -n '\$[0-9]' git-report.md friction-report.md upstream/report.md pocock/report.md
grep -n -i -w -E 'usd|dollars?' git-report.md friction-report.md upstream/report.md pocock/report.md
```

Expected from the first `grep`: exactly two lines, and neither is a money amount. Each quotes a shell positional parameter inside backticks:

- `friction-report.md:33`, a table row that begins `| Permission: rm safety check 10, auto-mode classifier 3, user rejected 2 |`, whose last cell quotes a removal command written with a positional parameter.
- `upstream/report.md:32`, a table row that begins `| 7.0.0 | Small fixes:` and names a positional parameter in an `awk` example.

Expected from the second `grep`: no output.

Any other line from either command: stop, report BLOCKED quoting the line, and copy nothing. Neither row holds a home-directory path, so both stay as they are in the copies.

- [ ] **Step 3: Copy the reports**

The copies go on the evals branch `audit-remediation-a`, never on its `main`. Switch to it, creating it from the checked-out branch when Task 8 has not made it yet:

```bash
git -C evals switch audit-remediation-a 2>/dev/null || git -C evals switch -c audit-remediation-a
git -C evals branch --show-current
```

Expected: `audit-remediation-a`.

Then copy. Run from the hyperpowers repository root. Each report is copied byte for byte except for one substitution: the literal home directory of the current user becomes `~`.

```bash
dest=evals/evidence/2026-11-30-workflow-audit-remediation/audit
src="$HOME/.cache/hyperpowers/audit-2026-11-30"
mkdir -p "$dest"
sed "s|$HOME|~|g" "$src/git-report.md" > "$dest/git-report.md"
sed "s|$HOME|~|g" "$src/friction-report.md" > "$dest/friction-report.md"
sed "s|$HOME|~|g" "$src/upstream/report.md" > "$dest/upstream-report.md"
sed "s|$HOME|~|g" "$src/pocock/report.md" > "$dest/pocock-report.md"
```

- [ ] **Step 4: Verify the copies**

```bash
dest=evals/evidence/2026-11-30-workflow-audit-remediation/audit
src="$HOME/.cache/hyperpowers/audit-2026-11-30"
cmp "$src/git-report.md" "$dest/git-report.md" && cmp "$src/friction-report.md" "$dest/friction-report.md" && echo two-identical
diff "$src/upstream/report.md" "$dest/upstream-report.md" | grep -c '^>'
diff "$src/pocock/report.md" "$dest/pocock-report.md" | grep -c '^>'
grep -c -F -e "$HOME" -e "$(id -un)" "$dest"/*.md
ls "$dest"
```

Expected: `two-identical` (the git and friction reports hold no home-directory path); `2` (the upstream report's lines 6 and 8 changed); `1` (the pocock report's line 3 changed); `:0` after each of the four paths (no copy holds the home directory or the user name); then exactly four names: `friction-report.md`, `git-report.md`, `pocock-report.md`, `upstream-report.md`.

Run: `git -C evals status --short -- evidence/2026-11-30-workflow-audit-remediation`
Expected: one line, `?? evidence/2026-11-30-workflow-audit-remediation/`.

- [ ] **Step 5: Commit in the evals repository, on `audit-remediation-a`**

Run: `git -C evals branch --show-current`
Expected: `audit-remediation-a`.

```bash
git -C evals add evidence/2026-11-30-workflow-audit-remediation/audit/git-report.md evidence/2026-11-30-workflow-audit-remediation/audit/friction-report.md evidence/2026-11-30-workflow-audit-remediation/audit/upstream-report.md evidence/2026-11-30-workflow-audit-remediation/audit/pocock-report.md
git -C evals diff --cached --stat
git -C evals diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: four files changed, all insertions (274, 192, 249 and 132 lines), and `hits: 0`.

```bash
git -C evals commit -m "evidence: the four reports of the 2026-11-30 workflow audit"
git -C evals show --stat --format='%h %s' HEAD
```

Put the commit id and that stat in your report. Do not push: pushing the evals repository is not part of any task in this plan.

## Stage 2: Test tiering

Implements Part 2 of `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`. Every script and test below was run as a prototype outside the repository before it was written here (bash 5.3 and the system bash 3.2.57, `shellcheck --severity=warning` clean), against fixture repositories and against a mirror of this repository's tracked paths.

### Task 10: `run-quick.sh --list`, the quick map, and the selection fixture test

**Risk tier:** high — a new script whose selection every later task's check and the SDD templates trust, with its test.

**Depends on:** Task 7

**Files:**
- Create: `tests/run-quick.sh`
- Create: `tests/quick-map.tsv`
- Create: `tests/run-quick/test-run-quick-list.sh`
- Modify: `tests/run-offline.sh` (one new line)
- Test: `tests/run-quick/test-run-quick-list.sh`

**Interfaces:**
- Consumes: `tests/skill-size/test-skill-size.sh` (Task 7), named in the always-run set. `tests/run-offline.sh` as the full offline set.
- Produces:
  - `tests/run-quick.sh [--list] [--root DIR] [--map FILE] [--paths-from FILE] [<base>..<head>]`. `--root DIR` is the repository to work in (default: the one holding the script). `--map FILE` is the map to read (default `tests/quick-map.tsv` under the root). `--paths-from FILE` takes the changed paths from a file, one per line, and asks git nothing; it cannot be combined with a range.
  - `--list` output: one suite path per line, sorted bytewise (`LC_ALL=C sort -u`), exit 0. When a doubt selects the full offline set, stdout is the single line `tests/run-offline.sh` and stderr is `run-quick: full offline set: <reason>`.
  - The always-run set, fixed in the script: `tests/shell-lint/test-lint-shell.sh`, `tests/packaging/test-skill-frontmatter.sh`, `tests/packaging/test-package-skill.sh`, `tests/packaging/test-no-orphan-skill-files.sh`, `tests/skill-size/test-skill-size.sh`.
  - Map format: `<glob><TAB><suite> [<suite> ...]`, exactly one tab per rule line; `#` lines and blank lines ignored. A glob is a bash `case` pattern matched against the whole repository-relative path, so `*` also matches `/`.
  - Without `--list` the script exits 2 with `run-quick: running suites is not built yet; use --list` until Task 11 replaces those two lines.
  - Exit status 2 on a usage error (unknown option, two ranges, `--paths-from` with a range).

**Mirror:** `tests/docs/test-docs-check.sh:11-30,59-104`, the fixture-repository test shape: a guarded `TEST_ROOT`, `pass`/`fail` counters, fixture files written with `printf`, one `make_fixture NAME` per case, `expect_*` helpers that capture output and exit status. `tests/docs/docs-check.sh:199-225` for the `--root DIR` option. `tests/run-offline.sh:1-19` for the header comment and `set -u` style of a runner.

Notes for the implementer:

- `tests/run-offline.sh` is also edited by Task 7 (it added the `tests/skill-size/test-*.sh` glob to the first suite loop), Task 11 (a `--list` option) and Task 15 (it removes `tests/claude-code/test-decisions-compile.sh`). This task adds one line of its own and changes no existing line.
- No page under `docs/site/` lists any file this task touches in its `sources:`, so no page is re-read and no digest changes.
- Do not run `bash tests/run-offline.sh` in this task. It runs the whole offline set, which takes more than an hour.
- `tests/hooks/test-no-heredocs-in-hooks.sh` forbids here-strings in shell files under `tests/`. The code below uses process substitution (`< <(printf ...)`) instead. Keep it that way.
- The plan text shows a tab in the map as the token `<TAB>`. Step 3 turns the token into a real tab with `sed`. Do not type tabs by hand.

- [ ] **Step 1: Write the failing test**

Create `tests/run-quick/test-run-quick-list.sh` (mode 644, like the other suites) with exactly this content:

```bash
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/run-quick/test-run-quick-list.sh`

Expected: FAIL. `tests/run-quick.sh` does not exist yet, so every `expect_list`, `expect_full` and usage case prints `[FAIL]` (bash exits 127 for the missing script), the one fixture self-check (`the fixture's rename is one git reports as a rename`) prints `[PASS]`, the last line starts with `FAILED:`, and the exit status is 1.

- [ ] **Step 3: Implement**

Create `tests/run-quick.sh` with exactly this content, then `chmod +x tests/run-quick.sh` (`tests/run-offline.sh` is mode 755 too):

```bash
#!/usr/bin/env bash
# run-quick: the per-task check. Runs an always-run set plus the suites that
# tests/quick-map.tsv selects for the changed paths. The full offline set
# (tests/run-offline.sh) stays the check at finish.
# Design: docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
# (Part 2).
#
# Usage: run-quick.sh [--list] [--root DIR] [--map FILE] [--paths-from FILE]
#                     [<base>..<head>]
#   --list          print the selected suites, one per line, and run nothing
#   --root DIR      the repository to work in (default: the one holding this
#                   script)
#   --map FILE      the map to read (default: tests/quick-map.tsv under the
#                   root)
#   --paths-from FILE  take the changed paths from FILE, one per line, and
#                   ask git nothing; the map's own test uses it to put every
#                   tracked path through the rules
#   <base>..<head>  the commits to compare. With no range, the merge base with
#                   main is compared to the working tree, so committed and
#                   uncommitted changes both count. A new file counts once it
#                   is staged, because git diff does not list untracked files.
#
# The map holds one rule per line: a glob, a tab, and one or more suites
# separated by spaces. Lines starting with # and blank lines are ignored. A
# glob is a bash case pattern matched against the whole repository-relative
# path, so * also matches "/": skills/* covers every file under skills/. A
# path that matches several rules selects the union of their suites. A renamed
# file counts under its old and its new path, a deleted file under its path.
#
# Every doubt selects the full offline set: a changed path no rule matches, a
# map line that does not parse, a suite name that is not a file, or a range
# git cannot resolve. --list then prints the one line tests/run-offline.sh,
# and the reason goes to stderr. An empty diff selects the always-run set.
#
# exit: 0 every suite passed, or --list | 1 a suite failed | 2 usage
set -u

# The always-run set: shell lint, frontmatter, packaging and the size test.
ALWAYS='tests/shell-lint/test-lint-shell.sh
tests/packaging/test-skill-frontmatter.sh
tests/packaging/test-package-skill.sh
tests/packaging/test-no-orphan-skill-files.sh
tests/skill-size/test-skill-size.sh'
FULL=tests/run-offline.sh

usage() {
  echo 'usage: run-quick.sh [--list] [--root DIR] [--map FILE] [--paths-from FILE] [<base>..<head>]' >&2
  exit 2
}

list=0
root=""
map=""
paths_from=""
range=""
have_range=0
while [ $# -gt 0 ]; do
  case "$1" in
    --list) list=1; shift ;;
    --root) [ $# -ge 2 ] || usage; root=$2; shift 2 ;;
    --map) [ $# -ge 2 ] || usage; map=$2; shift 2 ;;
    --paths-from) [ $# -ge 2 ] || usage; paths_from=$2; shift 2 ;;
    -*) usage ;;
    *) [ "$have_range" -eq 0 ] || usage; range=$1; have_range=1; shift ;;
  esac
done

[ -z "$paths_from" ] || [ "$have_range" -eq 0 ] || usage
# A relative --map or --paths-from is read from where the caller stood, not
# from the root.
case "$map" in '' | /*) ;; *) map="$PWD/$map" ;; esac
case "$paths_from" in '' | /*) ;; *) paths_from="$PWD/$paths_from" ;; esac
[ -n "$root" ] || root="$(dirname "$0")/.."
cd "$root" || { echo "run-quick: cannot enter $root" >&2; exit 2; }
[ -n "$map" ] || map=tests/quick-map.tsv

# A function that meets a doubt prints the reason on stdout and returns 1, so
# the caller's command substitution holds either the answer or the reason.
doubt() { printf '%s\n' "$1"; }

# changed_paths: print each changed path, one per line, or a doubt. Every
# field after the status letter is a path, which is how a rename counts under
# both names.
changed_paths() {
  local base head status
  if [ -n "$paths_from" ]; then
    [ -f "$paths_from" ] || { doubt "no path list at $paths_from"; return 1; }
    cat "$paths_from"
    return 0
  fi
  if [ "$have_range" -eq 1 ]; then
    case "$range" in
      *..*) base=${range%%..*}; head=${range#*..} ;;
      *) doubt "range $range is not <base>..<head>"; return 1 ;;
    esac
    git rev-parse -q --verify "$base^{commit}" > /dev/null 2>&1 \
      || { doubt "git cannot resolve $base"; return 1; }
    git rev-parse -q --verify "$head^{commit}" > /dev/null 2>&1 \
      || { doubt "git cannot resolve $head"; return 1; }
    status=$(git -c core.quotepath=off diff --name-status -M "$base" "$head" -- 2> /dev/null) \
      || { doubt "git diff $range failed"; return 1; }
  else
    base=$(git merge-base main HEAD 2> /dev/null) \
      || { doubt "no merge base with main"; return 1; }
    status=$(git -c core.quotepath=off diff --name-status -M "$base" -- 2> /dev/null) \
      || { doubt "git diff against the merge base failed"; return 1; }
  fi
  printf '%s\n' "$status" | awk -F '\t' 'NF >= 2 { for (i = 2; i <= NF; i++) print $i }'
}

# read_map: fill globs[] and suites[] from the map, or print a doubt.
rules=0
globs=()
suites=()
read_map() {
  local line glob rest suite tab
  tab=$(printf '\t')
  [ -f "$map" ] || { doubt "no map at $map"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in '#'*) continue ;; esac
    case "$line" in *[![:space:]]*) ;; *) continue ;; esac
    case "$line" in
      *"$tab"*) ;;
      *) doubt "map line does not parse (no tab): $line"; return 1 ;;
    esac
    glob=${line%%"$tab"*}
    rest=${line#*"$tab"}
    case "$rest" in
      *"$tab"*) doubt "map line does not parse (more than one tab): $line"; return 1 ;;
    esac
    [ -n "$glob" ] || { doubt "map line does not parse (no glob): $line"; return 1; }
    case "$rest" in
      *[![:space:]]*) ;;
      *) doubt "map line does not parse (no suite): $line"; return 1 ;;
    esac
    set -f
    for suite in $rest; do
      if [ ! -f "$suite" ]; then
        set +f
        doubt "map names $suite, which is not a file"
        return 1
      fi
    done
    set +f
    globs[rules]=$glob
    suites[rules]=$rest
    rules=$((rules + 1))
  done < "$map"
}

# select_suites: print the always-run set and what the rules add, sorted and
# without repeats, or print a doubt.
select_suites() {
  local suite path paths picked i hit
  while IFS= read -r suite; do
    [ -f "$suite" ] || { doubt "always-run suite $suite is not a file"; return 1; }
  done < <(printf '%s\n' "$ALWAYS")
  paths=$(changed_paths) || { printf '%s\n' "$paths"; return 1; }
  read_map || return 1
  picked=$ALWAYS
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    hit=0
    i=0
    while [ "$i" -lt "$rules" ]; do
      # shellcheck disable=SC2254 # the map's glob is a pattern by design
      case "$path" in
        ${globs[$i]})
          hit=1
          picked="$picked ${suites[$i]}"
          ;;
      esac
      i=$((i + 1))
    done
    [ "$hit" -eq 1 ] || { doubt "no rule matches $path"; return 1; }
  done < <(printf '%s\n' "$paths")
  printf '%s\n' "$picked" | tr ' ' '\n' | grep -v '^$' | LC_ALL=C sort -u
}

if ! selected=$(select_suites); then
  echo "run-quick: full offline set: $selected" >&2
  if [ "$list" -eq 1 ]; then
    echo "$FULL"
    exit 0
  fi
  exec bash "$FULL"
fi

if [ "$list" -eq 1 ]; then
  printf '%s\n' "$selected"
  exit 0
fi

echo "run-quick: running suites is not built yet; use --list" >&2
exit 2
```

Create `tests/quick-map.tsv`. Write this text to the file first, with the `<TAB>` tokens as shown:

```
# tests/quick-map.tsv: which suites a changed path selects for tests/run-quick.sh.
#
# One rule per line: a glob, one tab, and suites separated by single spaces.
# A glob is a bash case pattern matched against the whole repository-relative
# path, so * also matches "/". A path that matches several rules selects the
# union. A path no rule matches, a line that does not parse and a suite that
# is not a file each select the full offline set, so keep every tracked path
# matched and every suite name current; tests/run-quick/test-quick-map.sh
# checks both.
#
# A rule that names only tests/shell-lint/test-lint-shell.sh, which always
# runs, marks a path that needs nothing beyond the always-run set.
#
# The state suites (tests/sdd/test-sdd-state.sh, which runs tests/sdd/state/)
# are the slowest in the repository. Only rules for paths under
# skills/subagent-driven-development/scripts/ and tests/sdd/ may name them.

# Tests: a changed suite selects itself, and a changed helper the suites
# that use it.
tests/run-quick.sh<TAB>tests/run-quick/test-run-quick-list.sh
tests/quick-map.tsv<TAB>tests/run-quick/test-run-quick-list.sh
tests/run-quick/*<TAB>tests/run-quick/test-run-quick-list.sh
```

Then turn each token into a tab and check that every rule line has exactly two tab-separated fields:

```bash
sed -i.bak "s/<TAB>/$(printf '\t')/" tests/quick-map.tsv && rm -f tests/quick-map.tsv.bak
grep -c '<TAB>' tests/quick-map.tsv
awk -F '\t' '!/^#/ && NF && NF != 2' tests/quick-map.tsv
```

Expected: `0` from `grep -c`, and no output from `awk`.

This first map is small on purpose: with it, a change to almost any path selects the full offline set, which is the rule for a path no rule matches. Task 11 writes the complete map.

Wire the new test directory into the offline set. In `tests/run-offline.sh`:

Replace:

```bash
( cd tests/brainstorm-server && npm test
```

With:

```bash
for t in tests/run-quick/test-*.sh; do [ -f "$t" ] && run "$t"; done
( cd tests/brainstorm-server && npm test
```

The quoted line is the start of the long `( cd tests/brainstorm-server && npm test > ...` line; leave the rest of that line as it is.

- [ ] **Step 4: Run test to verify it passes**

Run: `bash tests/run-quick/test-run-quick-list.sh`

Expected: every line `[PASS]` (30 of them), last line `All run-quick --list tests passed`, exit status 0.

Run it once more under the system bash, which is 3.2: `/bin/bash tests/run-quick/test-run-quick-list.sh`. Expected: the same.

Lint and smoke-check against this repository:

```bash
bash scripts/lint-shell.sh tests/run-quick.sh tests/run-quick/test-run-quick-list.sh tests/run-offline.sh
/bin/bash -n tests/run-quick.sh
bash tests/run-quick.sh --list HEAD..HEAD
git add tests/run-quick.sh tests/quick-map.tsv tests/run-quick/test-run-quick-list.sh tests/run-offline.sh
bash tests/run-quick.sh --list
```

Expected: `Linting 3 shell files` and no findings; no output from `bash -n`; the first `--list` prints the five always-run suites, one per line, starting with `tests/packaging/test-no-orphan-skill-files.sh`; the second prints `run-quick: full offline set: no rule matches <some path>` on stderr and the single line `tests/run-offline.sh` on stdout, because the branch already holds changes the small map does not cover.

Then the suites that cover what changed:

```bash
bash tests/hooks/test-no-heredocs-in-hooks.sh
bash tests/shell-lint/test-lint-shell.sh
```

Expected: both exit 0 with no `[FAIL]` line.

- [ ] **Step 5: Commit**

```bash
git add tests/run-quick.sh tests/quick-map.tsv tests/run-quick/test-run-quick-list.sh tests/run-offline.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(tests): add run-quick --list and the quick map"
```

### Task 11: `run-quick.sh` runs the selected suites, the complete map, and `docs/testing.md`

**Risk tier:** high — the execution path of a script whose result other machinery trusts, a map every later task's check depends on, and a documentation page with a site page to keep current.

**Depends on:** Task 2, Task 10

**Files:**
- Modify: `tests/run-quick.sh` (the last two lines become the execution mode)
- Modify: `tests/quick-map.tsv` (the complete map replaces the small one)
- Modify: `tests/run-offline.sh` (a `--list` option)
- Create: `tests/run-quick/test-run-quick-run.sh`
- Create: `tests/run-quick/test-quick-map.sh`
- Modify: `docs/testing.md`
- Modify: `docs/site/advanced/testing-skills.md`
- Modify: the `source-digest:` line of each `docs/site` page the docs check names (expected: `docs/site/advanced/testing-skills.md`, `docs/site/advanced/customizing.md`)
- Test: `tests/run-quick/test-run-quick-run.sh`, `tests/run-quick/test-quick-map.sh`

**Interfaces:**
- Consumes: `tests/run-quick.sh` and its `--list`, `--root`, `--map`, `--paths-from` options from Task 10; the always-run set from Task 10; `tests/skill-size/test-skill-size.sh` from Task 7; `tests/docs/test-changelog-version.sh` from Task 2, which the map names.
- Produces:
  - `bash tests/run-quick.sh [<base>..<head>]` runs the selected suites, `RUN_QUICK_JOBS` at a time (default 4), and prints one line per suite in `--list` order, `PASS <suite> (<seconds>s)` or `FAIL <suite> (exit <status>, <seconds>s, log: <path>)`, then one summary line: `run-quick: <n> suites, 0 failed`, or `run-quick: <n> suites, <f> failed (logs: <dir>)`. Exit 0 when every suite passed, 1 when any failed, 2 on a usage error or a `RUN_QUICK_JOBS` that is not a positive integer.
  - Logs: `<dir>/<suite path with "/" turned into "_">.log`. `<dir>` is `$OUT` when set, otherwise a `quick-logs.XXXXXX` directory under `$TMPDIR` that is removed when every suite passed.
  - A suite is run by its name: `package.json` is `npm test` in its directory, `*.mjs`, `*.cjs` and `*.js` run under `node`, anything else under `bash`.
  - A doubt runs `bash tests/run-offline.sh` in place of the quick set, and the script's exit status is that runner's.
  - `bash tests/run-offline.sh --list` prints the offline set's suites, one path per line, and runs nothing; the brainstorm-server suite is listed as `tests/brainstorm-server/package.json`. Any other argument is a usage error (exit 2).
  - `tests/quick-map.tsv`, complete: every tracked path matches a rule. `tests/sdd/test-sdd-state.sh` is named only by rules whose glob starts with `skills/subagent-driven-development/scripts/` or `tests/sdd/`.

**Mirror:** `tests/sdd/test-sdd-state.sh:29-43`, parallel suites on bash 3.2 through `xargs -P` with one `<status> <seconds>` record file per suite, read back in list order (no `wait -n`). `tests/run-offline.sh:8-19` for the log directory (`$OUT` or `mktemp -d`, resolved with `pwd -P`) and the `/`-to-`_` log names. `tests/docs/test-docs-check.sh:11-30,59-104` for the test shape.

Notes for the implementer:

- `tests/run-offline.sh` with no argument runs the whole offline set (more than an hour). Until Step 1 is done it ignores `--list` and would do the same. Do Step 1 first, and never run it with no argument in this task.
- `tests/run-offline.sh` is also edited by Task 7, Task 10 and Task 15, and `docs/testing.md` by Tasks 2 and 7 before this task and by Task 13 and Task 15 after it. The anchors below are specific to this task's lines. Task 7 added the `tests/skill-size/test-*.sh` glob to the first suite loop; leave it where it is.
- The map names `tests/claude-code/test-decisions-compile.sh` and `skills/finishing-a-development-branch/scripts/decisions-compile`, which Task 15 deletes. Task 15 removes those two rule lines (its Step 9 quotes them); do not leave them out here, because `test-quick-map.sh` requires every suite of the offline set to be selectable.
- `docs/testing.md` is listed in the `sources:` of `docs/site/advanced/testing-skills.md` and `docs/site/advanced/customizing.md`. Step 6 re-reads both and updates their digests in this task, because a stale digest still fails the docs check until Task 13.
- The plan text shows a tab in the map as the token `<TAB>`. Step 4 turns the token into a real tab with `sed`.

- [ ] **Step 1: Give `tests/run-offline.sh` a `--list` option**

`tests/run-quick/test-quick-map.sh` asks the offline runner for its suite list, so the runner's list is never copied into another file. Three edits in `tests/run-offline.sh`:

Replace:

```bash
# the live suites: those spawn the real claude CLI.
set -u
cd "$(dirname "$0")/.." || exit 2
OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/offline-logs.XXXXXX")}
[ -n "$OUT" ] && mkdir -p "$OUT" || { echo "run-offline: no log directory" >&2; exit 2; }
# Absolute from here on: one step changes directory before it redirects. The
# resolution lands in a temporary first, so a failure can still name the path.
resolved=$(cd "$OUT" && pwd -P) || { echo "run-offline: cannot resolve $OUT" >&2; exit 2; }
OUT=$resolved
fails=0
run() {
  local name
```

With:

```bash
# the live suites: those spawn the real claude CLI.
#
# Usage: run-offline.sh [--list]
#   --list  print the suites of the set, one path per line, and run nothing.
#           The brainstorm-server suite is listed as its package.json, the
#           name tests/quick-map.tsv gives it.
set -u
cd "$(dirname "$0")/.." || exit 2
LIST=0
case "${1:-}" in
  '') ;;
  --list) LIST=1 ;;
  *) echo "usage: run-offline.sh [--list]" >&2; exit 2 ;;
esac
if [ "$LIST" -eq 0 ]; then
  OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/offline-logs.XXXXXX")}
  [ -n "$OUT" ] && mkdir -p "$OUT" || { echo "run-offline: no log directory" >&2; exit 2; }
  # Absolute from here on: one step changes directory before it redirects. The
  # resolution lands in a temporary first, so a failure can still name the path.
  resolved=$(cd "$OUT" && pwd -P) || { echo "run-offline: cannot resolve $OUT" >&2; exit 2; }
  OUT=$resolved
fi
fails=0
run() {
  local name
  if [ "$LIST" -eq 1 ]; then echo "$1"; return 0; fi
```

Replace:

```bash
( cd tests/brainstorm-server && npm test > "$OUT/brainstorm-npm.log" 2>&1 ) || { echo "FAILED: tests/brainstorm-server npm test (log: $OUT/brainstorm-npm.log)"; fails=$((fails + 1)); }
```

With:

```bash
if [ "$LIST" -eq 1 ]; then
  echo tests/brainstorm-server/package.json
else
  ( cd tests/brainstorm-server && npm test > "$OUT/brainstorm-npm.log" 2>&1 ) || { echo "FAILED: tests/brainstorm-server npm test (log: $OUT/brainstorm-npm.log)"; fails=$((fails + 1)); }
fi
```

Replace:

```bash
node tests/pi/test-pi-extension.mjs > "$OUT/pi.log" 2>&1 || { echo "FAILED: tests/pi/test-pi-extension.mjs (log: $OUT/pi.log)"; fails=$((fails + 1)); }
```

With:

```bash
if [ "$LIST" -eq 1 ]; then
  echo tests/pi/test-pi-extension.mjs
else
  node tests/pi/test-pi-extension.mjs > "$OUT/pi.log" 2>&1 || { echo "FAILED: tests/pi/test-pi-extension.mjs (log: $OUT/pi.log)"; fails=$((fails + 1)); }
fi
[ "$LIST" -eq 1 ] && exit 0
```

Check it, without running any suite:

```bash
bash tests/run-offline.sh --list | head -n 3
bash tests/run-offline.sh --list | tail -n 3
bash tests/run-offline.sh --list | grep -c .
bash tests/run-offline.sh --bogus; echo "exit $?"
bash scripts/lint-shell.sh tests/run-offline.sh
```

Expected: the first three lines are `tests/hooks/test-broker-janitor.sh`, `tests/hooks/test-no-heredocs-in-hooks.sh`, `tests/hooks/test-sdd-dispatch-guard.sh`; the last three are `tests/brainstorm-server/package.json`, `tests/brainstorm-server/windows-lifecycle.test.sh`, `tests/pi/test-pi-extension.mjs`; the count is `63` (the 60 suites of the base, plus Task 2's changelog check, Task 7's size test and Task 10's list test); `--bogus` prints `usage: run-offline.sh [--list]` and `exit 2`; the lint reports no findings. Each command returns at once. If one of them starts running suites, stop it: the edit is wrong.

- [ ] **Step 2: Write the failing tests**

Create `tests/run-quick/test-run-quick-run.sh` (mode 644) with exactly this content:

```bash
#!/usr/bin/env bash
# Proves the execution mode of tests/run-quick.sh: the selected suites run in
# parallel, each gets one PASS or FAIL line, a failure keeps its log and names
# the log directory, and the exit status is non-zero when any suite failed.
# The suites are stubs in a fixture repository; nothing of this repository's
# own suites is run.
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

# A caller's log directory or job count must not reach the runs below.
unset OUT RUN_QUICK_JOBS

pass() { echo "  [PASS] ${1}"; }
fail() { echo "  [FAIL] ${1}"; failures=$((failures + 1)); }

ALWAYS="tests/shell-lint/test-lint-shell.sh tests/packaging/test-skill-frontmatter.sh tests/packaging/test-package-skill.sh tests/packaging/test-no-orphan-skill-files.sh tests/skill-size/test-skill-size.sh"

# make_fixture NAME: print the path of a fresh repository on branch main whose
# always-run suites pass, with these suites and one rule for each:
#   src/ok.txt    -> tests/ok.sh       passes
#   src/bad.txt   -> tests/bad.sh      prints "boom" and exits 3
#   src/node.txt  -> tests/node.mjs    passes under node
#   src/npm.txt   -> pkg/package.json  `npm test` passes
#   src/pair.txt  -> tests/left.sh tests/right.sh, which pass only when both
#                    are running at the same time
#   src/none.txt  -> no rule, so the full set
# and a tests/run-offline.sh that prints "stub offline set ran" and exits 7.
make_fixture() {
  local dir="$TEST_ROOT/${1}" suite name
  mkdir -p "$dir/src" "$dir/tests" "$dir/pkg"
  for suite in $ALWAYS tests/ok.sh; do
    mkdir -p "$dir/$(dirname "$suite")"
    printf '%s\n' '#!/usr/bin/env bash' 'echo fine' > "$dir/$suite"
  done
  printf '%s\n' '#!/usr/bin/env bash' 'echo boom' 'exit 3' > "$dir/tests/bad.sh"
  printf '%s\n' 'console.log("node ran");' > "$dir/tests/node.mjs"
  printf '%s\n' '{ "name": "fixture", "version": "1.0.0", "scripts": { "test": "node -e \"console.log(1)\"" } }' > "$dir/pkg/package.json"
  # Each of the pair announces itself, then waits up to 60 seconds for the
  # other's announcement: run one after the other, the first one times out.
  printf '%s\n' '#!/usr/bin/env bash' \
    'here=$(cd "$(dirname "$0")" && pwd)' \
    ': > "$here/left.started"' \
    'n=0' \
    'while [ ! -f "$here/right.started" ]; do n=$((n + 1)); [ "$n" -lt 300 ] || exit 1; sleep 0.2; done' \
    > "$dir/tests/left.sh"
  printf '%s\n' '#!/usr/bin/env bash' \
    'here=$(cd "$(dirname "$0")" && pwd)' \
    ': > "$here/right.started"' \
    'n=0' \
    'while [ ! -f "$here/left.started" ]; do n=$((n + 1)); [ "$n" -lt 300 ] || exit 1; sleep 0.2; done' \
    > "$dir/tests/right.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo "stub offline set ran"' 'exit 7' > "$dir/tests/run-offline.sh"
  for name in ok bad node npm pair none; do printf '%s\n' "$name" > "$dir/src/$name.txt"; done
  printf '%s\t%s\n' \
    'src/ok.txt' 'tests/ok.sh' \
    'src/bad.txt' 'tests/bad.sh' \
    'src/node.txt' 'tests/node.mjs' \
    'src/npm.txt' 'pkg/package.json' \
    'src/pair.txt' 'tests/left.sh tests/right.sh' \
    > "$dir/tests/quick-map.tsv"
  printf '%s\n' '*.started' > "$dir/.gitignore"
  git init -q -b main "$dir"
  git -C "$dir" config user.email test@example.com
  git -C "$dir" config user.name test
  git -C "$dir" add -A
  git -C "$dir" commit -q -m fixture
  git -C "$dir" switch -q -c work
  printf '%s\n' "$dir"
}

# run_quick DIR [ARGS...]: run the script on the fixture; its output lands in
# $out and its exit status in $status. OUT is unset unless the caller set it.
run_quick() {
  local dir="${1}"
  shift
  status=0
  out="$(bash "$QUICK" --root "$dir" "$@" 2>&1)" || status=$?
}

# has_line TEXT PREFIX: TEXT has a line that starts with PREFIX.
has_line() {
  local nl='
'
  case "$nl${1}" in *"$nl${2}"*) return 0 ;; *) return 1 ;; esac
}

# check LABEL COMMAND...: pass when the command succeeds; print $out when not.
check() {
  local label="${1}"
  shift
  if "$@"; then
    pass "$label"
  else
    fail "$label"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
}

echo "=== run-quick execution ==="

d="$(make_fixture all-pass)"
printf 'changed\n' >> "$d/src/ok.txt"
run_quick "$d"
check "every suite passing exits 0" [ "$status" -eq 0 ]
check "a passing suite gets a PASS line" has_line "$out" "PASS tests/ok.sh ("
for suite in $ALWAYS; do
  check "the always-run suite $suite gets a PASS line" has_line "$out" "PASS $suite ("
done
check "the summary counts the suites" has_line "$out" "run-quick: 6 suites, 0 failed"
check "there is one line per suite and one summary line" [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" -eq 7 ]

d="$(make_fixture one-fails)"
printf 'changed\n' >> "$d/src/ok.txt"
printf 'changed\n' >> "$d/src/bad.txt"
OUT="$TEST_ROOT/logs-one-fails" run_quick "$d"
check "a failing suite makes the exit status 1" [ "$status" -eq 1 ]
check "the failing suite gets a FAIL line with its exit status" has_line "$out" "FAIL tests/bad.sh (exit 3, "
check "the FAIL line names the suite's log" grep -Fq "log: $TEST_ROOT/logs-one-fails/tests_bad.sh.log)" < <(printf '%s\n' "$out")
check "the suites beside it still get their PASS lines" has_line "$out" "PASS tests/ok.sh ("
check "the summary counts the failure and names the log directory" has_line "$out" "run-quick: 7 suites, 1 failed (logs: $TEST_ROOT/logs-one-fails)"
check "the failing suite's output is in its log" grep -qx boom "$TEST_ROOT/logs-one-fails/tests_bad.sh.log"

d="$(make_fixture temp-logs)"
printf 'changed\n' >> "$d/src/bad.txt"
run_quick "$d"
logdir="$(printf '%s\n' "$out" | sed -n 's/^run-quick: .* failed (logs: \(.*\))$/\1/p')"
check "without OUT a failure prints a log directory that exists" test -d "${logdir:-/nonexistent}"
check "that directory holds the failing suite's log" grep -qx boom "$logdir/tests_bad.sh.log"
# Only a directory the script made for itself is removed here.
case "$logdir" in */quick-logs.*) rm -rf "$logdir" ;; esac

d="$(make_fixture node-suite)"
printf 'changed\n' >> "$d/src/node.txt"
OUT="$TEST_ROOT/logs-node" run_quick "$d"
check "a .mjs suite runs under node" has_line "$out" "PASS tests/node.mjs ("
check "its output is in its log" grep -qx "node ran" "$TEST_ROOT/logs-node/tests_node.mjs.log"

if command -v npm > /dev/null 2>&1; then
  d="$(make_fixture npm-suite)"
  printf 'changed\n' >> "$d/src/npm.txt"
  run_quick "$d"
  check "a package.json suite runs npm test in its directory" has_line "$out" "PASS pkg/package.json ("
else
  echo "  [SKIP] a package.json suite runs npm test in its directory (no npm on PATH)"
fi

d="$(make_fixture parallel)"
printf 'changed\n' >> "$d/src/pair.txt"
RUN_QUICK_JOBS=8 run_quick "$d"
check "two suites that need each other running both pass" has_line "$out" "PASS tests/left.sh ("
check "the second of the pair passes too" has_line "$out" "PASS tests/right.sh ("
check "the parallel run exits 0" [ "$status" -eq 0 ]

d="$(make_fixture bad-jobs)"
RUN_QUICK_JOBS=0 run_quick "$d"
check "RUN_QUICK_JOBS=0 is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=many run_quick "$d"
check "a RUN_QUICK_JOBS that is not a number is a usage error" [ "$status" -eq 2 ]

d="$(make_fixture full-set)"
printf 'changed\n' >> "$d/src/none.txt"
run_quick "$d"
check "a doubt runs the full set's runner" has_line "$out" "stub offline set ran"
check "the reason is printed" has_line "$out" "run-quick: full offline set: no rule matches src/none.txt"
check "the runner's exit status is the script's" [ "$status" -eq 7 ]

echo
if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "All run-quick execution tests passed"
```

Create `tests/run-quick/test-quick-map.sh` (mode 644) with exactly this content:

```bash
#!/usr/bin/env bash
# Checks this repository's tests/quick-map.tsv against the repository itself:
# the map parses and names only real suites, every tracked path matches a
# rule, every suite of the offline set can be selected, and the state suites
# are named only where they belong. Nothing is run but --list.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
QUICK="$REPO_ROOT/tests/run-quick.sh"
MAP="$REPO_ROOT/tests/quick-map.tsv"
FULL=tests/run-offline.sh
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

# list_for PATH...: what --list selects when exactly these paths changed.
list_for() {
  printf '%s\n' "$@" > "$TEST_ROOT/paths"
  bash "$QUICK" --list --paths-from "$TEST_ROOT/paths" 2> "$TEST_ROOT/stderr"
}

# selects LABEL PATH SUITE: a change to PATH selects SUITE.
selects() {
  if list_for "${2}" | grep -qxF -- "${3}"; then
    pass "${1}"
  else
    fail "${1}"
    sed 's/^/      /' "$TEST_ROOT/stderr"
  fi
}

# leaves_out LABEL PATH SUITE: a change to PATH selects a quick set without SUITE.
leaves_out() {
  local out
  out="$(list_for "${2}")"
  if [ "$out" != "$FULL" ] && ! grep -qxF -- "${3}" < <(printf '%s\n' "$out"); then
    pass "${1}"
  else
    fail "${1}"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
}

echo "=== quick map ==="

: > "$TEST_ROOT/none"
out="$(bash "$QUICK" --list --paths-from "$TEST_ROOT/none" 2> "$TEST_ROOT/stderr")"
if [ "$out" != "$FULL" ] && [ -n "$out" ]; then
  pass "the map parses and every suite it names is a file"
else
  fail "the map parses and every suite it names is a file"
  sed 's/^/      /' "$TEST_ROOT/stderr"
fi
always="$out"

git -C "$REPO_ROOT" -c core.quotepath=off ls-files > "$TEST_ROOT/tracked"
out="$(bash "$QUICK" --list --paths-from "$TEST_ROOT/tracked" 2> "$TEST_ROOT/stderr")"
if [ "$out" != "$FULL" ]; then
  pass "every tracked path matches a rule"
else
  fail "every tracked path matches a rule"
  sed 's/^/      /' "$TEST_ROOT/stderr"
fi
everything="$out"

# With every tracked path changed, the selection is every suite the map can
# reach, so a suite of the offline set missing from it can never be selected.
# A runner without --list would run the whole set here, so that is checked
# before it is called.
if ! grep -q -- '--list) LIST=1' "$REPO_ROOT/$FULL"; then
  fail "$FULL has no --list option"
else
  unreachable=""
  listed=0
  while IFS= read -r suite; do
    [ -n "$suite" ] || continue
    listed=$((listed + 1))
    grep -qxF -- "$suite" < <(printf '%s\n' "$everything") || unreachable="$unreachable $suite"
  done < <(bash "$REPO_ROOT/$FULL" --list)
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
selects "a change to a state suite selects the state suites" tests/sdd/state/test-sync.sh "$STATE"
leaves_out "a change to SDD skill prose leaves the state suites out" skills/subagent-driven-development/task-loop.md "$STATE"
leaves_out "a change to another skill leaves the state suites out" skills/brainstorming/SKILL.md "$STATE"
leaves_out "a change to a hook leaves the state suites out" hooks/session-start "$STATE"
leaves_out "a change to the SDD contract test leaves the state suites out" tests/sdd/test-sdd-contract.sh "$STATE"

# Every SDD script selects at least one suite of its own, beyond the docs
# check that every skill file selects.
while IFS= read -r script; do
  out="$(list_for "$script")"
  if grep -qE '^tests/(sdd|claude-code)/' < <(printf '%s\n' "$out"); then
    pass "$script selects a suite under tests/sdd/ or tests/claude-code/"
  else
    fail "$script selects no suite under tests/sdd/ or tests/claude-code/"
  fi
done < <(git -C "$REPO_ROOT" ls-files skills/subagent-driven-development/scripts)

selects "a changed suite selects itself" tests/sdd/test-sdd-layout.sh tests/sdd/test-sdd-layout.sh
selects "a skill change selects the docs check" skills/test-driven-development/SKILL.md tests/docs/test-docs-skills.sh
selects "a brainstorm-server change selects its npm suite" skills/brainstorming/scripts/server.cjs tests/brainstorm-server/package.json

echo
if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "All quick-map tests passed"
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `bash tests/run-quick/test-run-quick-run.sh`

Expected: FAIL. The script still exits 2 with `run-quick: running suites is not built yet; use --list`, so every check on a PASS or FAIL line, on the summary and on exit status 0, 1 or 7 prints `[FAIL]` (only the two `RUN_QUICK_JOBS` usage checks pass, since 2 is the status they expect), and the last line starts with `FAILED:`.

Run: `bash tests/run-quick/test-quick-map.sh`

Expected: FAIL with `[FAIL] every tracked path matches a rule` followed by a `run-quick: full offline set: no rule matches ...` line, `[FAIL] of <n> offline suites, no rule selects: ...`, and `[FAIL]` for each `selects` and `leaves_out` case, because the small map from Task 10 covers three paths. Last line `FAILED: <n>`.

- [ ] **Step 4: Implement**

In `tests/run-quick.sh`, replace the last two lines:

Replace:

```bash
echo "run-quick: running suites is not built yet; use --list" >&2
exit 2
```

With:

```bash
jobs=${RUN_QUICK_JOBS:-4}
case "$jobs" in
  '' | *[!0-9]* | 0) echo "run-quick: RUN_QUICK_JOBS must be a positive integer" >&2; exit 2 ;;
esac

# Logs go to $OUT, or to a fresh temporary directory that is removed when
# every suite passed and kept, and named, when one failed.
made_out=0
if [ -z "${OUT:-}" ]; then
  OUT=$(mktemp -d "${TMPDIR:-/tmp}/quick-logs.XXXXXX") || { echo "run-quick: no log directory" >&2; exit 2; }
  made_out=1
fi
mkdir -p "$OUT" || { echo "run-quick: no log directory" >&2; exit 2; }
resolved=$(cd "$OUT" && pwd -P) || { echo "run-quick: cannot resolve $OUT" >&2; exit 2; }
OUT=$resolved

# One record per suite, "<exit status> <seconds>", read below. xargs's own
# status is not used, so a suite that dies without a record reads as failed.
# A suite is run by its name: package.json is `npm test` in its directory, a
# JavaScript file runs under node, and anything else under bash.
# shellcheck disable=SC2016 # the script is expanded by the inner bash
printf '%s\n' "$selected" | xargs -P "$jobs" -I{} bash -c '
  name=$(printf "%s" "$1" | tr "/" "_")
  start=$(date +%s)
  case "$1" in
    package.json | */package.json) (cd "$(dirname "$1")" && npm test) > "$2/$name.log" 2>&1 ;;
    *.mjs | *.cjs | *.js) node "$1" > "$2/$name.log" 2>&1 ;;
    *) bash "$1" > "$2/$name.log" 2>&1 ;;
  esac
  rc=$?
  echo "$rc $(($(date +%s) - start))" > "$2/$name.rc"
' _ {} "$OUT"

total=0
failed=0
while IFS= read -r suite; do
  name=$(printf '%s' "$suite" | tr '/' '_')
  total=$((total + 1))
  rc=missing
  secs='?'
  [ -f "$OUT/$name.rc" ] && read -r rc secs < "$OUT/$name.rc"
  if [ "$rc" = 0 ]; then
    echo "PASS $suite (${secs}s)"
  else
    echo "FAIL $suite (exit $rc, ${secs}s, log: $OUT/$name.log)"
    failed=$((failed + 1))
  fi
done < <(printf '%s\n' "$selected")

if [ "$failed" -gt 0 ]; then
  echo "run-quick: $total suites, $failed failed (logs: $OUT)"
  exit 1
fi
echo "run-quick: $total suites, 0 failed"
if [ "$made_out" -eq 1 ]; then
  case "$OUT" in '' | /) ;; *) rm -rf "${OUT:?}" ;; esac
fi
exit 0
```

Nothing else in the script changes: the header comment already documents the exit statuses and the full-set rule.

Replace the whole content of `tests/quick-map.tsv` with this text, with the `<TAB>` tokens as shown:

```
# tests/quick-map.tsv: which suites a changed path selects for tests/run-quick.sh.
#
# One rule per line: a glob, one tab, and suites separated by single spaces.
# A glob is a bash case pattern matched against the whole repository-relative
# path, so * also matches "/". A path that matches several rules selects the
# union. A path no rule matches, a line that does not parse and a suite that
# is not a file each select the full offline set, so keep every tracked path
# matched and every suite name current; tests/run-quick/test-quick-map.sh
# checks both.
#
# A rule that names only tests/shell-lint/test-lint-shell.sh, which always
# runs, marks a path that needs nothing beyond the always-run set.
#
# The state suites (tests/sdd/test-sdd-state.sh, which runs tests/sdd/state/)
# are the slowest in the repository. Only rules for paths under
# skills/subagent-driven-development/scripts/ and tests/sdd/ may name them.

# Skills. Every skill file is a source of a docs/site page.
skills/*<TAB>tests/docs/test-docs-skills.sh
skills/brainstorming/*.md<TAB>tests/codex-review-gate/test-gate-contract.sh tests/sdd/test-compaction-reread.sh tests/sdd/test-sdd-contract.sh tests/communication/test-communication-contract.sh
skills/brainstorming/scripts/*<TAB>tests/brainstorm-server/package.json tests/brainstorm-server/windows-lifecycle.test.sh tests/communication/test-show-forge.sh
skills/communication/*<TAB>tests/communication/test-communication-contract.sh tests/communication/test-render-screen.sh tests/communication/test-show-diff.sh tests/communication/test-show-file.sh tests/communication/test-show-forge.sh
skills/executing-plans/*<TAB>tests/sdd/test-sdd-contract.sh
skills/finishing-a-development-branch/*<TAB>tests/sdd/test-sdd-contract.sh tests/sdd/test-compaction-reread.sh tests/communication/test-communication-contract.sh tests/claude-code/test-worktree-path-policy.sh tests/hooks/test-sdd-dispatch-guard.sh
skills/finishing-a-development-branch/scripts/wait-exit<TAB>tests/claude-code/test-wait-exit.sh
skills/finishing-a-development-branch/scripts/decisions-compile<TAB>tests/claude-code/test-decisions-compile.sh
skills/receiving-code-review/*<TAB>tests/codex-review-gate/test-gate-topology.sh tests/sdd/test-sdd-contract.sh
skills/requesting-code-review/*.md<TAB>tests/codex-review-gate/test-assemble-gate.sh tests/codex-review-gate/test-gate-contract.sh tests/codex-review-gate/test-gate-placement.sh tests/codex-review-gate/test-gate-split-lossless.sh tests/codex-review-gate/test-gate-topology.sh tests/sdd/test-sdd-contract.sh
skills/requesting-code-review/scripts/*<TAB>tests/codex-review-gate/test-assemble-gate.sh tests/codex-review-gate/test-base-ref-ok.sh tests/codex-review-gate/test-broker-health.sh tests/codex-review-gate/test-broker-state-dir.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-broker-sweep.sh tests/codex-review-gate/test-codex-preflight.sh tests/codex-review-gate/test-gate-contract.sh tests/codex-review-gate/test-gate-placement.sh tests/codex-review-gate/test-gate-round.sh tests/codex-review-gate/test-gate-split-lossless.sh tests/codex-review-gate/test-gate-telemetry.sh tests/codex-review-gate/test-gate-topology.sh tests/codex-review-gate/test-gate-wait.sh tests/codex-review-gate/test-review-dossier.sh tests/codex-review-gate/test-sweep-toolchain.sh tests/codex-review-gate/test-ungated-ledger.sh tests/codex-review-gate/test-verdict-normalize.sh tests/hooks/test-broker-janitor.sh tests/hooks/test-session-start.sh tests/hooks/test-ungated-notice.sh tests/claude-code/test-codex-review-dir-path.sh
skills/subagent-driven-development/*.md<TAB>tests/sdd/test-sdd-contract.sh tests/sdd/test-sdd-layout.sh tests/sdd/test-compaction-reread.sh tests/codex-review-gate/test-gate-contract.sh tests/communication/test-communication-contract.sh tests/hooks/test-sdd-dispatch-guard.sh tests/hooks/test-sdd-stop-guard.sh
skills/subagent-driven-development/scripts/sdd-*<TAB>tests/sdd/test-sdd-common.sh tests/sdd/test-plan-stages.sh tests/sdd/test-sdd-state.sh tests/sdd/test-sdd-state-finish-receipt.sh tests/sdd/test-tracked-job.sh tests/sdd/test-sdd-contract.sh tests/claude-code/test-sdd-dir-path.sh tests/hooks/test-sdd-stop-guard.sh tests/hooks/test-sdd-dispatch-guard.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-gate-telemetry.sh tests/codex-review-gate/test-ungated-ledger.sh
skills/subagent-driven-development/scripts/tracked-job<TAB>tests/sdd/test-tracked-job.sh tests/sdd/test-sdd-state-finish-receipt.sh tests/sdd/test-sdd-contract.sh tests/hooks/test-sdd-stop-guard.sh
skills/subagent-driven-development/scripts/task-brief<TAB>tests/claude-code/test-sdd-dir-path.sh tests/sdd/test-sdd-contract.sh
skills/subagent-driven-development/scripts/review-package<TAB>tests/claude-code/test-sdd-dir-path.sh tests/sdd/test-sdd-contract.sh
skills/systematic-debugging/*<TAB>tests/systematic-debugging/test-find-polluter.sh
skills/using-git-worktrees/*<TAB>tests/sdd/test-sdd-contract.sh tests/claude-code/test-worktree-path-policy.sh
skills/using-hyperpowers/*<TAB>tests/hooks/test-session-start.sh tests/communication/test-communication-contract.sh tests/opencode/test-bootstrap-caching.sh tests/opencode/test-plugin-loading.sh tests/kimi/test-plugin-manifest.sh tests/antigravity/test-antigravity-tools.sh tests/pi/test-pi-extension.mjs
skills/writing-plans/*<TAB>tests/codex-review-gate/test-gate-contract.sh tests/sdd/test-sdd-contract.sh tests/claude-code/test-docs-allowlist.sh tests/hooks/test-sdd-stop-guard.sh
skills/writing-skills/*<TAB>tests/writing-skills/test-render-graphs.sh

# Hooks. They are sources of docs/site pages too.
hooks/*<TAB>tests/hooks/test-broker-janitor.sh tests/hooks/test-no-heredocs-in-hooks.sh tests/hooks/test-sdd-dispatch-guard.sh tests/hooks/test-sdd-stop-guard.sh tests/hooks/test-session-start.sh tests/hooks/test-ungated-notice.sh tests/docs/test-docs-skills.sh

# Repository scripts.
scripts/*<TAB>tests/packaging/test-package-skill.sh tests/docs/test-docs-skills.sh

# Tests: a changed suite selects itself, and a changed helper the suites
# that use it.
tests/run-offline.sh<TAB>tests/run-quick/test-quick-map.sh
tests/run-quick.sh<TAB>tests/run-quick/test-run-quick-list.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh
tests/quick-map.tsv<TAB>tests/run-quick/test-run-quick-list.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh
tests/run-quick/*<TAB>tests/run-quick/test-run-quick-list.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh
tests/antigravity/*<TAB>tests/antigravity/test-antigravity-tools.sh
tests/brainstorm-server/*<TAB>tests/brainstorm-server/package.json tests/brainstorm-server/windows-lifecycle.test.sh
tests/claude-code/*<TAB>tests/shell-lint/test-lint-shell.sh
tests/claude-code/test-sdd-dir-path.sh<TAB>tests/claude-code/test-sdd-dir-path.sh
tests/claude-code/test-codex-review-dir-path.sh<TAB>tests/claude-code/test-codex-review-dir-path.sh
tests/claude-code/test-delivery-resolution.sh<TAB>tests/claude-code/test-delivery-resolution.sh
tests/claude-code/test-worktree-path-policy.sh<TAB>tests/claude-code/test-worktree-path-policy.sh
tests/claude-code/test-docs-allowlist.sh<TAB>tests/claude-code/test-docs-allowlist.sh
tests/claude-code/test-decisions-compile.sh<TAB>tests/claude-code/test-decisions-compile.sh
tests/claude-code/test-wait-exit.sh<TAB>tests/claude-code/test-wait-exit.sh
tests/codex-review-gate/*<TAB>tests/codex-review-gate/test-assemble-gate.sh tests/codex-review-gate/test-base-ref-ok.sh tests/codex-review-gate/test-broker-health.sh tests/codex-review-gate/test-broker-state-dir.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-broker-sweep.sh tests/codex-review-gate/test-codex-preflight.sh tests/codex-review-gate/test-gate-contract.sh tests/codex-review-gate/test-gate-placement.sh tests/codex-review-gate/test-gate-round.sh tests/codex-review-gate/test-gate-split-lossless.sh tests/codex-review-gate/test-gate-telemetry.sh tests/codex-review-gate/test-gate-topology.sh tests/codex-review-gate/test-gate-wait.sh tests/codex-review-gate/test-review-dossier.sh tests/codex-review-gate/test-sweep-toolchain.sh tests/codex-review-gate/test-ungated-ledger.sh tests/codex-review-gate/test-verdict-normalize.sh
tests/communication/*<TAB>tests/communication/test-communication-contract.sh tests/communication/test-render-screen.sh tests/communication/test-show-diff.sh tests/communication/test-show-file.sh tests/communication/test-show-forge.sh
tests/docs/*<TAB>tests/docs/test-docs-check.sh tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
tests/explicit-skill-requests/*<TAB>tests/shell-lint/test-lint-shell.sh
tests/hooks/*<TAB>tests/hooks/test-broker-janitor.sh tests/hooks/test-no-heredocs-in-hooks.sh tests/hooks/test-sdd-dispatch-guard.sh tests/hooks/test-sdd-stop-guard.sh tests/hooks/test-session-start.sh tests/hooks/test-ungated-notice.sh
tests/kimi/*<TAB>tests/kimi/test-plugin-manifest.sh
tests/opencode/*<TAB>tests/opencode/test-bootstrap-caching.sh tests/opencode/test-plugin-loading.sh
tests/packaging/*<TAB>tests/packaging/test-skill-frontmatter-rejects.sh
tests/pi/*<TAB>tests/pi/test-pi-extension.mjs
tests/sdd/state/*<TAB>tests/sdd/test-sdd-state.sh
tests/sdd/test-compaction-reread.sh<TAB>tests/sdd/test-compaction-reread.sh
tests/sdd/test-plan-stages.sh<TAB>tests/sdd/test-plan-stages.sh
tests/sdd/test-sdd-common.sh<TAB>tests/sdd/test-sdd-common.sh
tests/sdd/test-sdd-contract.sh<TAB>tests/sdd/test-sdd-contract.sh
tests/sdd/test-sdd-layout.sh<TAB>tests/sdd/test-sdd-layout.sh
tests/sdd/test-sdd-state-finish-receipt.sh<TAB>tests/sdd/test-sdd-state-finish-receipt.sh
tests/sdd/test-sdd-state.sh<TAB>tests/sdd/test-sdd-state.sh
tests/sdd/test-tracked-job.sh<TAB>tests/sdd/test-tracked-job.sh
tests/shell-lint/*<TAB>tests/shell-lint/test-lint-shell.sh
tests/skill-size/*<TAB>tests/shell-lint/test-lint-shell.sh
tests/systematic-debugging/*<TAB>tests/systematic-debugging/test-find-polluter.sh
tests/writing-skills/*<TAB>tests/writing-skills/test-render-graphs.sh

# Documentation.
docs/*<TAB>tests/docs/test-docs-skills.sh
docs/hyperpowers/.gitignore<TAB>tests/claude-code/test-docs-allowlist.sh

# Plugin manifests and the version files vrzn rewrites.
.claude-plugin/*<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.codex-plugin/*<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.cursor-plugin/*<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.kimi-plugin/*<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
package.json<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.version-bump.json<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
vrzn.toml<TAB>tests/packaging/test-package-skill.sh tests/kimi/test-plugin-manifest.sh tests/hooks/test-session-start.sh tests/codex-review-gate/test-codex-available.sh tests/codex-review-gate/test-codex-preflight.sh tests/claude-code/test-delivery-resolution.sh tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.codex-plugin/*<TAB>tests/brainstorm-server/package.json
package.json<TAB>tests/brainstorm-server/package.json
.opencode/*<TAB>tests/opencode/test-bootstrap-caching.sh tests/opencode/test-plugin-loading.sh tests/docs/test-docs-skills.sh
.pi/*<TAB>tests/pi/test-pi-extension.mjs tests/docs/test-docs-skills.sh

# Top-level files.
README.md<TAB>tests/docs/test-docs-skills.sh
CLAUDE.md<TAB>tests/docs/test-docs-skills.sh
CHANGELOG.md<TAB>tests/docs/test-docs-skills.sh tests/docs/test-changelog-version.sh
.readthedocs.yaml<TAB>tests/docs/test-docs-skills.sh
AGENTS.md<TAB>tests/shell-lint/test-lint-shell.sh
BACKLOG.md<TAB>tests/shell-lint/test-lint-shell.sh
RELEASE-NOTES.md<TAB>tests/shell-lint/test-lint-shell.sh
CODE_OF_CONDUCT.md<TAB>tests/shell-lint/test-lint-shell.sh
LICENSE<TAB>tests/shell-lint/test-lint-shell.sh
.gitignore<TAB>tests/shell-lint/test-lint-shell.sh
.gitattributes<TAB>tests/shell-lint/test-lint-shell.sh
.pre-commit-config.yaml<TAB>tests/shell-lint/test-lint-shell.sh
.upstream-version.json<TAB>tests/shell-lint/test-lint-shell.sh
.github/*<TAB>tests/shell-lint/test-lint-shell.sh
assets/*<TAB>tests/shell-lint/test-lint-shell.sh
```

Then turn each token into a tab and check the shape:

```bash
sed -i.bak "s/<TAB>/$(printf '\t')/" tests/quick-map.tsv && rm -f tests/quick-map.tsv.bak
grep -c '<TAB>' tests/quick-map.tsv
awk -F '\t' '!/^#/ && NF && NF != 2' tests/quick-map.tsv
awk -F '\t' '!/^#/ && NF' tests/quick-map.tsv | grep -c .
```

Expected: `0`, then no output, then `87` (the number of rules).

The map names the two suites earlier tasks added. `tests/docs/test-changelog-version.sh` (Task 2) is selected by `tests/docs/*`, by `CHANGELOG.md`, and by the seven rules for the manifests and version files, because it compares the changelog with every manifest `vrzn.toml` lists. `tests/skill-size/test-skill-size.sh` (Task 7) is in the always-run set, so the `tests/skill-size/*` rule names only the shell-lint suite. If `test-quick-map.sh` reports `no rule selects: <suite>` in Step 5, a suite file exists that this plan did not foresee: stop and report it, and do not guess a rule.

- [ ] **Step 5: Run tests to verify they pass**

```bash
bash tests/run-quick/test-run-quick-run.sh
bash tests/run-quick/test-quick-map.sh
bash tests/run-quick/test-run-quick-list.sh
/bin/bash tests/run-quick/test-run-quick-run.sh
```

Expected: `All run-quick execution tests passed` (28 `[PASS]` lines; the `package.json` case prints `[SKIP]` only where `npm` is not on `PATH`), `All quick-map tests passed`, `All run-quick --list tests passed`, and the execution test passing again under bash 3.2. Each exits 0.

Then see the selection for this branch, without running it:

```bash
bash scripts/lint-shell.sh tests/run-quick.sh tests/run-offline.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh
git add tests/run-quick.sh tests/quick-map.tsv tests/run-offline.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh
bash tests/run-quick.sh --list
```

Expected: no lint findings, and a list of suite paths in place of the single line `tests/run-offline.sh`. The list is long here, because the branch holds every earlier task's changes; do not run it.

- [ ] **Step 6: Document it**

In `docs/testing.md`, three edits:

Replace:

```markdown
`bash` invocation; while working, run the suites that cover what you changed.
```

With:

```markdown
`bash` invocation; while working, `bash tests/run-quick.sh` runs the suites
that cover what you changed (see "The quick check" below).
```

Replace:

```markdown
| `tests/docs/` | the documentation site:
```

With:

```markdown
| `tests/run-quick/` | the quick check: `run-quick.sh`'s selection rules through `--list` against a fixture repository with its own map (`test-run-quick-list.sh`), its parallel run, result lines and exit status against stub suites (`test-run-quick-run.sh`), and this repository's `tests/quick-map.tsv` (`test-quick-map.sh`: the map parses, every tracked path matches a rule, every suite of the offline set can be selected, and only the SDD scripts and `tests/sdd/` select the state suites) | each `test-*.sh`, one per `bash` call |
| `tests/docs/` | the documentation site:
```

Replace:

```markdown
## Building the docs
```

With:

````markdown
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
`RUN_QUICK_JOBS` sets how many suites run at once.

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

Every doubt selects the full offline set: a changed path no rule matches, a
map line that does not parse, a suite name that is not a file, or a range
git cannot resolve. `run-quick.sh` then prints the reason on stderr and runs
`tests/run-offline.sh`, and `--list` prints the single line
`tests/run-offline.sh`. So a new suite or a new top-level path needs a rule:
`bash tests/run-quick/test-quick-map.sh` fails when a tracked path matches
no rule or when a suite of the offline set is selected by no rule
(`bash tests/run-offline.sh --list` prints that set). The state suites
(`tests/sdd/test-sdd-state.sh`, which runs `tests/sdd/state/`) are the
slowest in the repository, and only changes under
`skills/subagent-driven-development/scripts/` and `tests/sdd/` select them.

The quick check does not replace the offline set. `bash tests/run-offline.sh`
still runs once before a branch is finished.

## Building the docs
````

The second edit inserts a table row above the `tests/docs/` row; the quoted text is the start of that row and the rest of the row stays. The third inserts the new section above `## Building the docs`.

`docs/testing.md` is a source of two site pages. Re-read `docs/site/advanced/testing-skills.md` and `docs/site/advanced/customizing.md` against the new section. One statement is stale, in `docs/site/advanced/testing-skills.md`:

Replace:

```markdown
The repository has no CI, so you run the suites that cover what you changed.
```

With:

```markdown
The repository has no CI, so you run the suites that cover what you changed: `bash tests/run-quick.sh` picks them from the changed paths through `tests/quick-map.tsv`, and runs the whole offline set when it is in doubt.
```

`docs/site/advanced/customizing.md` names `docs/testing.md` only as a source and says nothing this task changes. Then record the new digests for the pages the docs check names:

```bash
for page in $(bash tests/docs/docs-check.sh | sed -n 's/^FAIL: digest: \([^ ]*\) records.*/\1/p'); do
  new=$(bash tests/docs/docs-check.sh --digest "$page")
  sed -i.bak "s/^source-digest: .*/source-digest: $new/" "$page" && rm -f "$page.bak"
  echo "$page $new"
done
bash tests/docs/docs-check.sh | tail -n 1
```

Expected: two lines, one for `docs/site/advanced/testing-skills.md` and one for `docs/site/advanced/customizing.md`, each with a 12-digit digest, then `docs-check: OK`.

- [ ] **Step 7: Run the covering suites**

```bash
bash tests/run-quick/test-run-quick-run.sh
bash tests/run-quick/test-quick-map.sh
bash tests/run-quick/test-run-quick-list.sh
bash tests/hooks/test-no-heredocs-in-hooks.sh
bash tests/docs/test-docs-skills.sh
```

Expected: each exits 0; the last prints `docs-check: OK`.

- [ ] **Step 8: Commit**

```bash
git add tests/run-quick.sh tests/quick-map.tsv tests/run-offline.sh tests/run-quick/test-run-quick-run.sh tests/run-quick/test-quick-map.sh docs/testing.md docs/site/advanced/testing-skills.md docs/site/advanced/customizing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(tests): run the quick set in parallel and map every path"
```

### Task 12: SDD names `run-quick.sh` as the per-task check; the full suite runs once, at finish, through `tracked-job`

**Risk tier:** standard — behaviour-shaping text in two prompt templates, two SDD step files and the finishing skill, with contract needles and two site pages.

**Depends on:** Task 5, Task 6, Task 11

**Files:**
- Modify: `tests/sdd/test-sdd-contract.sh`
- Modify: `skills/subagent-driven-development/implementer-prompt.md`
- Modify: `skills/subagent-driven-development/task-reviewer-prompt.md`
- Modify: `skills/subagent-driven-development/task-loop.md`
- Modify: `skills/subagent-driven-development/final-and-finish.md`
- Modify: `skills/finishing-a-development-branch/SKILL.md`
- Modify: `skills/finishing-a-development-branch/scripts/wait-exit` (header comment only)
- Modify: `tests/claude-code/test-wait-exit.sh` (header comment only)
- Modify: `docs/site/skills/subagent-driven-development.md`
- Modify: `docs/site/skills/finishing-a-development-branch.md`
- Modify: the `source-digest:` line of each `docs/site` page the docs check names (fifteen pages list these skills' files; Step 5 names them)
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: `bash tests/run-quick.sh` and `bash tests/run-quick.sh --list` (Tasks 10 and 11), whose full-set answer is the single line `tests/run-offline.sh`. `scripts/tracked-job new PLAN_FILE NAME --budget-ms N`, `tracked-job run JOBDIR -- COMMAND...` and `tracked-job wait JOBDIR --max-ms N` as they exist today (`skills/subagent-driven-development/scripts/tracked-job:12-19`); nothing in that script changes.
- Produces: the ledger and hand-off line `Full suite: green at <HEAD sha>`, written by the SDD controller in Final Review and read by finishing Step 1 item 3. The tracked job's name, `full-suite`. Contract needles for both in `tests/sdd/test-sdd-contract.sh`.

**Mirror:** `skills/subagent-driven-development/task-loop.md:20-23`, the wording of a tracked job's three commands and its watch budget, which the new Final Review paragraph points at instead of repeating. `tests/sdd/test-sdd-contract.sh:31-45,84-103`, `assert_contains`, `assert_not_contains` and `assert_before`, which search whitespace-normalized text, so a needle is written on one line whatever the line breaks in the skill file.

What changes and what does not:

- Today the implementer template says "run the full suite once before committing". It now names the per-task check, `bash tests/run-quick.sh` where the repository has that script, and leaves the full suite to the controller. The wording stays general ("where the repository has that script") because the skill is used in other projects.
- Today the finishing skill runs the full suite itself, after SDD has removed its workspace, through the harness's background option and `wait-exit`. `tracked-job` needs the SDD ledger (`tracked-job:181`, "no ledger at"), so the suite's one run moves into SDD's Final Review, before `sdd-state finish`, and finishing does not repeat it when the hand-off shows a green run at the current `HEAD`. A finish that does not come from SDD has no ledger and keeps the `wait-exit` path unchanged.
- `tracked-job`, `wait-exit`, `sdd-state` and the hooks are not changed.

Notes for the implementer:

- Task 6 added a `## Shell Rules` section to `implementer-prompt.md`, `task-reviewer-prompt.md`, `re-review-prompt.md` and `fix-subagent-prompt.md`, byte-identical in the four, and its own needles to `tests/sdd/test-sdd-contract.sh`. Leave both in place: this task edits the `## Tests` section of two of those templates and no line of the block, and the contract test compares the four copies. The anchors below quote other lines.
- Task 5 added a paragraph to `skills/test-driven-development/SKILL.md` that tells an agent to run the project's test command, or the quick check the project names for a task. The implementer template below names that quick check, so the two agree and this task does not edit the paragraph.
- Task 15 later removes the decision-records half of finishing Step 1 and the extractor paragraph of `final-and-finish.md`. Nothing here quotes those passages.
- `tests/sdd/test-sdd-layout.sh` fails a step file of 17,000 characters or more. `task-loop.md` is at 16,481 before this task and the paragraph below brings it to about 16,790. Do not lengthen that paragraph.
- These skill files are sources of `docs/site` pages. Step 5 fixes the two pages with stale statements and updates the digest of every page the docs check names, in this task, because a stale digest still fails the docs check until Task 13.

- [ ] **Step 1: Write the failing test**

In `tests/sdd/test-sdd-contract.sh`, insert the thirteen lines below immediately before the blank line and `echo` that precede the last line of the file (`[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || ...`), after any lines an earlier task added there:

```bash
assert_contains "$IMPL" "run the project's per-task check once: \`bash tests/run-quick.sh\` where the repository has that script" "the implementer's per-task check is run-quick.sh"
assert_contains "$IMPL" "when it prints the single line \`tests/run-offline.sh\`, your change selects the full suite, so do not start it" "the implementer does not start the full set from a task"
assert_contains "$IMPL" "The project's full suite is not yours to run: the controller runs it once, at finish." "the implementer leaves the full suite to the controller"
assert_not_contains "$IMPL" "full suite once before committing" "the implementer no longer runs the full suite per task"
assert_contains "$REVW" "The per-task check is the project's quick check (\`bash tests/run-quick.sh\` where the repository has that script)" "the task reviewer names run-quick.sh as the per-task check"
assert_contains "$REVW" "a report that shows the per-task check and no full-suite run is complete" "the task reviewer does not ask a task for a full-suite run"
assert_contains "$SDD_TASK_LOOP" "The per-task check is the project's quick check, not its full suite." "the task loop separates the per-task check from the full suite"
assert_contains "$SDD_FINAL" "**Run the full suite once, here.**" "the full suite runs once, in Final Review"
assert_contains "$SDD_FINAL" "\`scripts/tracked-job new PLAN_FILE full-suite --budget-ms <budget>\`" "the full suite is launched through tracked-job"
assert_contains "$SDD_FINAL" "append \`Full suite: green at <HEAD sha>\` to the ledger and copy that line into the hand-off message" "a green suite is recorded and handed off"
assert_before "$SDD_FINAL" "**Run the full suite once, here.**" "## Finish" "the suite runs before Finish removes the workspace"
assert_contains "$FIN" "unless SDD already ran it (the last paragraph of this item):" "finishing points at the SDD hand-off before running the suite"
assert_contains "$FIN" "Invoked from SDD with a hand-off line \`Full suite: green at <sha>\` whose \`<sha>\` is the current \`HEAD\`" "finishing does not run the suite twice"
```

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/sdd/test-sdd-contract.sh | grep -A 2 '\[FAIL\]'; bash tests/sdd/test-sdd-contract.sh | tail -n 1`

Expected: thirteen `[FAIL]` blocks, one for each new line (the `assert_not_contains` fails because the old sentence is still there, and the `assert_before` fails with `missing: **Run the full suite once, here.**`), and the last line `STATUS: FAILED (13)`.

- [ ] **Step 3: Implement**

`skills/subagent-driven-development/implementer-prompt.md`:

Replace:

```
    While iterating, run the focused test for what you're changing; run the
    full suite once before committing, not after every edit.
```

With:

```
    While iterating, run the focused test for what you're changing. Before
    committing, run the project's per-task check once: `bash tests/run-quick.sh`
    where the repository has that script (it runs the suites your changed
    paths select and prints one line per suite; stage new files first, since
    it reads `git diff`, and put its last line in your report), otherwise the
    suites that cover the files you changed. Run
    `bash tests/run-quick.sh --list` first: when it prints the single line
    `tests/run-offline.sh`, your change selects the full suite, so do not
    start it; name that line in your report and run your covering command
    instead. The project's full suite is not yours to run: the controller
    runs it once, at finish.
```

`skills/subagent-driven-development/task-reviewer-prompt.md`, in its `## Tests` section (a new paragraph after the first one):

Replace:

```
    running it. If you cannot run commands in this environment, name the
    test you would run.
```

With:

```
    running it. If you cannot run commands in this environment, name the
    test you would run.

    The per-task check is the project's quick check (`bash tests/run-quick.sh`
    where the repository has that script) or, without one, the suites that
    cover the changed files. The full suite runs once, at finish, under the
    controller: a report that shows the per-task check and no full-suite run
    is complete, and the full suite is never yours to start.
```

`skills/subagent-driven-development/task-loop.md`, in "2. Handle the report" (a new paragraph after the covering-command rules):

Replace:

```markdown
Name the files or the test ids explicitly so the command exercises what
the report claims.
```

With:

```markdown
Name the files or the test ids explicitly so the command exercises what
the report claims.

The per-task check is the project's quick check, not its full suite. The
full suite runs once, as a tracked job, in Final Review
([final-and-finish.md](final-and-finish.md)). When an implementer reports
that `run-quick.sh --list` printed `tests/run-offline.sh`, run that set as a
tracked job before the review.
```

`skills/subagent-driven-development/final-and-finish.md`, a new paragraph at the end of `## Final Review`, directly above `## Finish`:

Replace:

```markdown
unresolved blocking findings, surface them to your human partner rather than
looping.
```

With:

```markdown
unresolved blocking findings, surface them to your human partner rather than
looping.

**Run the full suite once, here.** When the final review, its fix wave and
the final gate are done, and before Finish removes the workspace, run the
project's full test suite (`bash tests/run-offline.sh` where the repository
has that script) as a tracked job, as [task-loop.md](task-loop.md) describes
under "Waiting on subagents and long commands":
`scripts/tracked-job new PLAN_FILE full-suite --budget-ms <budget>`, then
`scripts/tracked-job run <jobdir> -- <suite command>` through the tracked
background option, then `scripts/tracked-job wait <jobdir> --max-ms 600000`
in the foreground until it reports `exited`. A tracked job is not held to a
foreground call's time limit, so a suite that runs for an hour still ends
with a result. Tasks ran the per-task check only, so this is the suite's one
run. `exited code=0` is a green suite: append
`Full suite: green at <HEAD sha>` to the ledger and copy that line into the
hand-off message in Finish step 1, so
hyperpowers:finishing-a-development-branch does not run the suite again. Any
other result is a failing suite: write the `out.log` tail to
`<workspace>/reports/job-full-suite.txt`, fix it with one fix subagent
composed from [fix-subagent-prompt.md](fix-subagent-prompt.md), put that fix
through the scoped re-review this section gives a fix wave, re-run the final
gate's re-review over the new head when that gate ran, and run the suite
again as a new tracked job. A commit made after the green run makes
the line stale: run the suite again before Finish.
```

`skills/finishing-a-development-branch/SKILL.md`, Step 1 item 3, two edits (each keeps the three-space indent of the list item):

Replace:

```markdown
   `cargo test` / `pytest` / `go test ./...`) and wait for its result in
   this turn:
```

With:

```markdown
   `cargo test` / `pytest` / `go test ./...`) and wait for its result in
   this turn, unless SDD already ran it (the last paragraph of this item):
```

Replace:

```markdown
   Ending the turn while the suite runs leaves an editor such as Zed
   showing the session idle, and there the result goes unreported until
   your human partner types.
```

With:

```markdown
   Ending the turn while the suite runs leaves an editor such as Zed
   showing the session idle, and there the result goes unreported until
   your human partner types.

   Invoked from SDD with a hand-off line `Full suite: green at <sha>` whose
   `<sha>` is the current `HEAD` (`git rev-parse HEAD`), the suite already
   ran, once, as a tracked job in SDD's Final Review: do not run it again,
   and go on as after a green suite. A hand-off without that line, or a
   `HEAD` that has moved since, runs the suite here.
```

`skills/finishing-a-development-branch/scripts/wait-exit`, header comment:

Replace:

```bash
# Finish runs the full suite after the SDD ledger is gone, so tracked-job is
# not available to it. A suite longer than one foreground tool call runs in
```

With:

```bash
# A finish that follows SDD takes the suite's result from the tracked job SDD
# ran in its Final Review. Any other finish has no SDD ledger, so tracked-job
# is not available to it: a suite longer than one foreground tool call runs in
```

`tests/claude-code/test-wait-exit.sh`, header comment:

Replace:

```bash
# Finish runs the full suite after the SDD ledger is gone, so a suite longer
# than one foreground tool call cannot use tracked-job. It runs in the
```

With:

```bash
# A finish that does not follow SDD has no SDD ledger, so a suite longer
# than one foreground tool call cannot use tracked-job. It runs in the
```

- [ ] **Step 4: Run test to verify it passes**

```bash
bash tests/sdd/test-sdd-contract.sh | tail -n 1
bash tests/sdd/test-sdd-layout.sh | grep -E 'FAIL|task-loop.md is under|final-and-finish.md is under'
bash tests/claude-code/test-wait-exit.sh | tail -n 2
```

Expected: `STATUS: PASSED`; two `[PASS]` lines for the two step files' sizes (`task-loop.md is under 17,000 characters`, with a count near 16,790, and `final-and-finish.md is under 17,000 characters`) and no `[FAIL]` line; the wait-exit suite still passing.

- [ ] **Step 5: Re-read the site pages and record digests**

Two pages state what this task changed. `docs/site/skills/finishing-a-development-branch.md`, in the paragraph that begins `**1. Record decisions and verify tests.**`:

Replace:

```markdown
so an editor such as Zed shows the session working.
```

With:

```markdown
so an editor such as Zed shows the session working. When subagent-driven-development hands off a `Full suite: green at <sha>` line for the current `HEAD`, the suite already ran there as a tracked job, and the skill does not run it again.
```

`docs/site/skills/subagent-driven-development.md`, a new paragraph above the one that begins `**Finish.**`:

Replace:

```markdown
**Finish.** The controller copies
```

With:

```markdown
**Full suite.** A task runs the project's quick check (`bash tests/run-quick.sh` in this repository, which picks suites from the changed paths) and not the full suite. The full suite runs once, after the final review and the final Codex gate, as a tracked job, so a foreground call's time limit cannot end it. A green result is written to the ledger as `Full suite: green at <sha>` and handed to {doc}`finishing-a-development-branch`, which then does not run the suite again.

**Finish.** The controller copies
```

Then list the pages whose digest is now stale:

```bash
bash tests/docs/docs-check.sh | sed -n 's/^FAIL: digest: \([^ ]*\) records.*/\1/p'
```

Expected: fifteen pages. Under `docs/site/advanced/`: `triggering.md`, `sdd-internals.md`, `codex-gates.md`, `decision-records.md`. `docs/site/recommended-settings.md`. Under `docs/site/skills/`: `using-hyperpowers.md`, `communication.md`, `executing-plans.md`, `writing-plans.md`, `finishing-a-development-branch.md`, `subagent-driven-development.md`, `test-driven-development.md`, `requesting-code-review.md`, `receiving-code-review.md`, `using-git-worktrees.md`. Earlier tasks refreshed some of these lines (Tasks 1, 3, 4, 5 and 6), which is why this task depends on them.

Re-read each page it names against the edits in Step 3. The other pages cite these skills for things this task did not touch (the step table, review gates, worktrees, the ledger); if one of them states that an implementer runs the full suite per task, or that finishing always runs the suite itself, correct that sentence the way the two edits above do. Then record the digests:

```bash
for page in $(bash tests/docs/docs-check.sh | sed -n 's/^FAIL: digest: \([^ ]*\) records.*/\1/p'); do
  new=$(bash tests/docs/docs-check.sh --digest "$page")
  sed -i.bak "s/^source-digest: .*/source-digest: $new/" "$page" && rm -f "$page.bak"
  echo "$page $new"
done
bash tests/docs/docs-check.sh | tail -n 1
```

Expected: one line per page, fifteen in all, then `docs-check: OK`.

- [ ] **Step 6: Run the covering suites**

Run what the map selects for this task's files, by name. Two parts of that selection are left out here: `tests/claude-code/test-wait-exit.sh`, which Step 4 ran, and the shell-lint and packaging suites of the always-run set, which no file of this task can change. Do not run `bash tests/run-quick.sh` with no range in this task: with no range it reads every change on the branch since `main`, which at this point selects 43 suites, among them `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes.

```bash
bash tests/sdd/test-sdd-contract.sh | tail -n 1
bash tests/hooks/test-sdd-stop-guard.sh | tail -n 1
bash tests/sdd/test-sdd-layout.sh | tail -n 1
bash tests/sdd/test-compaction-reread.sh | tail -n 1
bash tests/codex-review-gate/test-gate-contract.sh | tail -n 1
bash tests/communication/test-communication-contract.sh | tail -n 1
bash tests/claude-code/test-worktree-path-policy.sh | tail -n 1
bash tests/hooks/test-sdd-dispatch-guard.sh | tail -n 1
bash tests/skill-size/test-skill-size.sh | tail -n 1
bash tests/docs/test-docs-skills.sh | tail -n 1
```

Expected: each exits 0 and prints its passing last line (`STATUS: PASSED` for the SDD suites, `docs-check: OK` for the last). `tests/skill-size/test-skill-size.sh` still passes: `skills/finishing-a-development-branch/SKILL.md` grows by about 410 bytes and stays on that test's exception list.

- [ ] **Step 7: Commit**

```bash
git add tests/sdd/test-sdd-contract.sh skills/subagent-driven-development/implementer-prompt.md skills/subagent-driven-development/task-reviewer-prompt.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/final-and-finish.md skills/finishing-a-development-branch/SKILL.md skills/finishing-a-development-branch/scripts/wait-exit tests/claude-code/test-wait-exit.sh docs/site
git status --short
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `git status --short` shows only the files this task names and `docs/site` pages (if `docs/site` holds anything else, unstage it), and the scan prints `hits: 0`.

```bash
git commit -m "feat(sdd): quick check per task, full suite once at finish through tracked-job"
```

### Task 13: `docs-check` warns on a stale digest and fails it with `--release`; the release step refreshes every digest

**Risk tier:** high — the pass and fail rule of a check the release trusts changes, with its fixture test, and three documents that state the rule.

**Depends on:** Task 11, Task 12

**Files:**
- Modify: `tests/docs/docs-check.sh`
- Modify: `tests/docs/test-docs-check.sh`
- Modify: `CLAUDE.md`
- Modify: `docs/testing.md`
- Modify: `docs/site/advanced/customizing.md`
- Test: `tests/docs/test-docs-check.sh`

**Interfaces:**
- Consumes: nothing from earlier tasks beyond the files as they stand (Tasks 2, 7 and 11 already edited `docs/testing.md`; the anchors below are other lines). Task 12 comes first because its Step 5 finds its stale pages by the `FAIL: digest:` lines this task turns into warnings.
- Produces:
  - `bash tests/docs/docs-check.sh [--root DIR] [--page PAGE ...]`: a stale digest prints `WARN: digest: <page> records <old> but its sources (<sources>) now give <new>; ...`, is not counted as a failure, and the last line is `docs-check: OK (<n> stale digest warning(s); run with --refresh at release)`; with no warning the last line stays `docs-check: OK`. Exit 0 unless another check failed.
  - `--release` (with or without `--page`): the same stale digest prints `FAIL: digest: ...` and the run exits 1.
  - `bash tests/docs/docs-check.sh [--root DIR] --refresh`: rewrites the front-matter `source-digest:` line of every page under `docs/site/` whose digest is stale, prints `refreshed: <page> <old> -> <new>` per page and `docs-check: refreshed <n> digest(s)`, exits 0. With `--page`, `--digest` or `--release` it is a usage error (exit 2).
  - Task 18 uses `bash tests/docs/docs-check.sh --refresh` and then `bash tests/docs/docs-check.sh --release`.

**Mirror:** `tests/docs/test-docs-check.sh:75-104`, `expect_ok` and `expect_fail`, which the new `expect_warn` copies. `tests/docs/docs-check.sh:20-21,50-64`: positional parameters are written `${1}` and awk's whole record `$(0)` in these two files; keep that in the new code.

Notes for the implementer:

- `--refresh` is an addition this plan makes so that "the release step refreshes every digest" is one command. It records digests and reads nothing: the re-read of a page stays with the change that touched its sources.
- `CLAUDE.md` is also edited by Task 17 (the "Planning and Spec Docs Are Tracked Here" section). This task changes one bullet under "Making Changes in This Fork" and one sentence under "Local Plugin Install". `AGENTS.md` is a symlink to `CLAUDE.md`; do not edit or stage it separately.
- `docs/testing.md` was edited by Tasks 2, 7 and 11 and is edited again by Task 15 (the `tests/claude-code/` row). This task changes the `tests/docs/` row and the paragraph after the `--digest` sentence. Task 2 appended two sentences about the changelog to that paragraph; the anchor below ends where the original paragraph ended, so Task 2's sentences stay, directly after the replacement.
- From this task on, a stale digest no longer fails the docs check, so this task and the tasks after it re-read the pages they affect and leave the `source-digest:` lines alone. Task 18 refreshes them.
- `scripts/bump-version.sh` and `.version-bump.json` are the older bump tool; releases use `vrzn` (`vrzn.toml`), which has no hook to run a command, so the release step lives in `CLAUDE.md` and `docs/testing.md` and neither tool's file changes.

- [ ] **Step 1: Write the failing test**

Three edits in `tests/docs/test-docs-check.sh`. The header comment:

Replace:

```bash
# "Drift checks") and passes a clean site. Each case builds a one-skill git
# repository, breaks one thing, and expects a FAIL line for that check.
```

With:

```bash
# "Drift checks") and passes a clean site. Each case builds a one-skill git
# repository, breaks one thing, and expects a FAIL line for that check. A
# stale digest is the exception: a WARN line in an ordinary run, a FAIL line
# with --release, and --refresh rewrites it
# (docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md,
# Part 2).
```

A new helper above the first case:

Replace:

```bash
echo "=== docs-check ==="
```

With:

```bash
# expect_warn LABEL DIR TAG [ARGS...]: the check exits 0 and prints a line starting "WARN: TAG".
expect_warn() {
  local label="${1}" dir="${2}" tag="${3}" out status=0 nl='
'
  shift 3
  out="$(bash "$CHECK" --root "$dir" "$@" 2>&1)" || status=$?
  case "$nl$out" in
    *"${nl}WARN: $tag"*) matched=1 ;;
    *) matched=0 ;;
  esac
  if [ "$status" -eq 0 ] && [ "$matched" -eq 1 ]; then
    pass "$label"
  else
    fail "$label (exit $status, expected a line starting: WARN: $tag)"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
}

echo "=== docs-check ==="
```

The three stale-digest cases, which become warning cases with `--release` and `--refresh` beside them:

Replace:

```bash
d="$(make_fixture stale-skill)"
printf 'changed\n' >> "$d/skills/alpha/SKILL.md"
expect_fail "editing SKILL.md fails the digest" "$d" "digest: docs/site/skills/alpha.md"

d="$(make_fixture stale-helper)"
printf 'changed\n' >> "$d/skills/alpha/helper.md"
expect_fail "editing only a supporting file fails the digest" "$d" "digest: docs/site/skills/alpha.md"

d="$(make_fixture new-helper)"
printf 'new\n' > "$d/skills/alpha/extra.md"
git -C "$d" add skills/alpha/extra.md
expect_fail "adding a tracked file under the skill fails the digest" "$d" "digest: docs/site/skills/alpha.md"
```

With:

```bash
d="$(make_fixture stale-skill)"
printf 'changed\n' >> "$d/skills/alpha/SKILL.md"
expect_warn "editing SKILL.md is a stale-digest warning in an ordinary run" "$d" "digest: docs/site/skills/alpha.md"
expect_warn "--page warns about the stale digest too" "$d" "digest: docs/site/skills/alpha.md" --page docs/site/skills/alpha.md
expect_fail "editing SKILL.md fails the digest with --release" "$d" "digest: docs/site/skills/alpha.md" --release
expect_fail "--release with --page fails the stale digest" "$d" "digest: docs/site/skills/alpha.md" --release --page docs/site/skills/alpha.md
out="$(bash "$CHECK" --root "$d" 2>&1)" || true
case "$out" in
  *"docs-check: OK (1 stale digest warning(s); run with --refresh at release)") pass "the last line counts the warnings" ;;
  *) fail "the last line counts the warnings (got: $out)" ;;
esac

d="$(make_fixture stale-helper)"
printf 'changed\n' >> "$d/skills/alpha/helper.md"
expect_warn "editing only a supporting file is a stale-digest warning" "$d" "digest: docs/site/skills/alpha.md"
expect_fail "editing only a supporting file fails the digest with --release" "$d" "digest: docs/site/skills/alpha.md" --release

d="$(make_fixture new-helper)"
printf 'new\n' > "$d/skills/alpha/extra.md"
git -C "$d" add skills/alpha/extra.md
expect_warn "adding a tracked file under the skill is a stale-digest warning" "$d" "digest: docs/site/skills/alpha.md"
expect_fail "adding a tracked file under the skill fails the digest with --release" "$d" "digest: docs/site/skills/alpha.md" --release

d="$(make_fixture release-clean)"
expect_ok "--release passes a site with no stale digest" "$d" --release

d="$(make_fixture warn-and-fail)"
printf 'changed\n' >> "$d/skills/alpha/SKILL.md"
edit '/^## Pros$/d' "$d/docs/site/skills/alpha.md"
expect_fail "a stale digest does not hide a real failure" "$d" "structure: docs/site/skills/alpha.md is missing \"## Pros\""

d="$(make_fixture refresh)"
printf 'changed\n' >> "$d/skills/alpha/SKILL.md"
printf '%s\n' '' 'source-digest: a line in the body stays as written' >> "$d/docs/site/skills/alpha.md"
before="$(grep -v '^source-digest: [0-9a-f]*$' "$d/docs/site/skills/alpha.md")"
out="$(bash "$CHECK" --root "$d" --refresh 2>&1)" || true
case "$out" in
  "refreshed: docs/site/skills/alpha.md "*" -> "*"docs-check: refreshed 1 digest(s)") pass "--refresh names the page it rewrote and counts it" ;;
  *) fail "--refresh names the page it rewrote and counts it (got: $out)" ;;
esac
expect_ok "after --refresh the site passes --release" "$d" --release
if [ "$(grep -v '^source-digest: [0-9a-f]*$' "$d/docs/site/skills/alpha.md")" = "$before" ]; then
  pass "--refresh changes the front-matter digest line and nothing else"
else
  fail "--refresh changes the front-matter digest line and nothing else"
fi
out="$(bash "$CHECK" --root "$d" --refresh 2>&1)" || true
if [ "$out" = "docs-check: refreshed 0 digest(s)" ]; then
  pass "--refresh on a current site rewrites nothing"
else
  fail "--refresh on a current site rewrites nothing (got: $out)"
fi
status=0
bash "$CHECK" --root "$d" --refresh --release > /dev/null 2>&1 || status=$?
if [ "$status" -eq 2 ]; then pass "--refresh with --release is a usage error"; else fail "--refresh with --release is a usage error (exit $status)"; fi
status=0
bash "$CHECK" --root "$d" --refresh --page docs/site/skills/alpha.md > /dev/null 2>&1 || status=$?
if [ "$status" -eq 2 ]; then pass "--refresh with --page is a usage error"; else fail "--refresh with --page is a usage error (exit $status)"; fi
```

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/docs/test-docs-check.sh | grep -v '\[PASS\]'`

Expected: FAIL. The unchanged checker rejects `--release` and `--refresh` as unknown arguments (exit 2) and still fails a stale digest, so these print `[FAIL]`: the three `is a stale-digest warning` cases and `--page warns about the stale digest too` (exit 1 where 0 is expected), the three `fails the digest with --release` cases and `--release with --page fails the stale digest` (exit 2 where 1 is expected), `the last line counts the warnings`, `--release passes a site with no stale digest`, `--refresh names the page it rewrote and counts it`, `after --refresh the site passes --release`, and `--refresh on a current site rewrites nothing`. The last line is `FAILED: 13`. (`a stale digest does not hide a real failure`, `--refresh changes the front-matter digest line and nothing else` and the two usage-error cases pass already; they hold the behaviour in place.)

- [ ] **Step 3: Implement**

Seven edits in `tests/docs/docs-check.sh`, in file order. The header comment:

Replace:

```bash
# When a listed skill, hook, or script changes, this check fails until
# someone re-reads the page and records the new digest. The rules are in
# docs/hyperpowers/specs/2026-11-05-readthedocs-site-design.md ("Drift
# checks").
#
# Usage:
#   docs-check.sh [--root DIR]                  all checks over the site
#   docs-check.sh [--root DIR] --page PAGE ...  per-page checks only
#   docs-check.sh [--root DIR] --digest PAGE    print PAGE's current digest
#
# PAGE is relative to the repository root, e.g.
# docs/site/skills/brainstorming.md. Exit 0 when every check passes, 1 when
# any fails (one "FAIL: <check>: ..." line each), 2 on a usage error.
```

With:

```bash
# When a listed skill, hook, or script changes, the page's digest goes stale.
# An ordinary run reports that as a warning ("WARN: digest: ...") and still
# passes: the change that touched the source re-reads the page and fixes what
# is stale, and the digests are refreshed once, at release. With --release a
# stale digest is a failure. The rules are in
# docs/hyperpowers/specs/2026-11-05-readthedocs-site-design.md ("Drift
# checks") and
# docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
# (Part 2).
#
# Usage:
#   docs-check.sh [--root DIR] [--release]                  all checks over the site
#   docs-check.sh [--root DIR] [--release] --page PAGE ...  per-page checks only
#   docs-check.sh [--root DIR] --digest PAGE                print PAGE's current digest
#   docs-check.sh [--root DIR] --refresh                    rewrite every stale source-digest:
#
# PAGE is relative to the repository root, e.g.
# docs/site/skills/brainstorming.md. Exit 0 when every check passes (stale
# digests are warnings unless --release is given), 1 when any fails (one
# "FAIL: <check>: ..." line each), 2 on a usage error. --refresh prints one
# "refreshed: <page> <old> -> <new>" line per page it rewrites and exits 0.
```

The counters and the `warn` helper:

Replace:

```bash
failures=0
fail() { echo "FAIL: ${1}"; failures=$((failures + 1)); }
```

With:

```bash
failures=0
warnings=0
release=0
refresh=0
fail() { echo "FAIL: ${1}"; failures=$((failures + 1)); }
warn() { echo "WARN: ${1}"; warnings=$((warnings + 1)); }
```

The digest comparison in `check_page`:

Replace:

```bash
    if [ -n "$digest" ] && [ "$digest" != "$expected" ]; then
      fail "digest: $page records $digest but its sources ($sources) now give $expected; re-read the page against the changed sources, fix what is stale, then set source-digest: $expected"
    fi
```

With:

```bash
    if [ -n "$digest" ] && [ "$digest" != "$expected" ]; then
      if [ "$release" -eq 1 ]; then
        fail "digest: $page records $digest but its sources ($sources) now give $expected; re-read the page against the changed sources, fix what is stale, then run docs-check.sh --refresh"
      else
        warn "digest: $page records $digest but its sources ($sources) now give $expected; re-read the page against the changed sources and fix what is stale (the digest is refreshed at release)"
      fi
    fi
```

The `refresh_digests` function, above the argument loop:

Replace:

```bash
mode=full
pages=()
```

With:

```bash
# refresh_digests: rewrite the source-digest: line of every site page whose
# recorded digest differs from what its sources give now. Only the line in
# the leading front-matter block is touched.
refresh_digests() {
  local page rel sources digest expected count=0
  while IFS= read -r -d '' page; do
    rel="${page#"$ROOT"/}"
    sources="$(front_matter_value "$rel" sources)"
    digest="$(front_matter_value "$rel" source-digest)"
    if [ -z "$sources" ] || [ -z "$digest" ]; then
      continue
    fi
    # shellcheck disable=SC2086 # sources is a space-separated path list by design
    expected="$(compute_digest $sources)"
    if [ "$digest" = "$expected" ]; then
      continue
    fi
    awk -v line="source-digest: $expected" '
      NR == 1 { front = ($(0) == "---"); print; next }
      front && $(0) == "---" { front = 0; print; next }
      front && !done && index($(0), "source-digest:") == 1 { print line; done = 1; next }
      { print }
    ' "$page" > "$page.refresh-tmp"
    mv "$page.refresh-tmp" "$page"
    echo "refreshed: $rel $digest -> $expected"
    count=$((count + 1))
  done < <(find "$ROOT/$SITE" -path "$ROOT/$SITE/_build" -prune -o -type f -name '*.md' -print0)
  echo "docs-check: refreshed $count digest(s)"
}

mode=full
pages=()
```

Two new options in the argument loop, after `--digest`:

Replace:

```bash
    --digest)
      [ "$#" -ge 2 ] || { echo "docs-check: --digest needs a path" >&2; exit 2; }
      mode=digest
      pages=("${2}")
      shift 2
      ;;
```

With:

```bash
    --digest)
      [ "$#" -ge 2 ] || { echo "docs-check: --digest needs a path" >&2; exit 2; }
      mode=digest
      pages=("${2}")
      shift 2
      ;;
    --release)
      release=1
      shift
      ;;
    --refresh)
      refresh=1
      shift
      ;;
```

The refresh mode, above the `case "$mode"` dispatch:

Replace:

```bash
case "$mode" in
  digest)
```

With:

```bash
if [ "$refresh" -eq 1 ]; then
  if [ "$mode" != full ] || [ "$release" -eq 1 ]; then
    echo "docs-check: --refresh takes no --page, --digest or --release" >&2
    exit 2
  fi
  refresh_digests
  exit 0
fi

case "$mode" in
  digest)
```

The last line of the file:

Replace:

```bash
echo "docs-check: OK"
```

With:

```bash
if [ "$warnings" -gt 0 ]; then
  echo "docs-check: OK ($warnings stale digest warning(s); run with --refresh at release)"
else
  echo "docs-check: OK"
fi
```

- [ ] **Step 4: Run test to verify it passes**

```bash
bash tests/docs/test-docs-check.sh | grep -v '\[PASS\]'
/bin/bash tests/docs/test-docs-check.sh | tail -n 1
bash scripts/lint-shell.sh tests/docs/docs-check.sh tests/docs/test-docs-check.sh
```

Expected: the first prints only `=== docs-check ===`, a blank line and `All docs-check tests passed`; the second prints `All docs-check tests passed` under bash 3.2; the lint reports no findings.

- [ ] **Step 5: State the rule where the release steps are documented**

`CLAUDE.md`, two edits. The bullet under "Making Changes in This Fork":

Replace:

```markdown
- A change to a skill, hook, or script that a page under `docs/site/` lists in its `sources:` front matter also re-reads that page, fixes what is stale, and updates its `source-digest:` (`bash tests/docs/docs-check.sh --digest <page>` prints the new value).
```

With:

```markdown
- A change to a skill, hook, or script that a page under `docs/site/` lists in its `sources:` front matter also re-reads that page and fixes what is stale. It leaves the page's `source-digest:` alone: `bash tests/docs/docs-check.sh` reports a stale digest as a warning, and the release step refreshes every digest (see "Local Plugin Install").
```

The last sentence of the paragraph under "Local Plugin Install":

Replace:

```markdown
Recreate the worktree with the same patterns. Per release, check out the new tag there and reload plugins.
```

With:

```markdown
Recreate the worktree with the same patterns. Per release, after the version bump and before the release commit, refresh the site digests with `bash tests/docs/docs-check.sh --refresh` and confirm that `bash tests/docs/docs-check.sh --release` passes; after tagging, check out the new tag there and reload plugins.
```

`docs/testing.md`, two edits. In the `tests/docs/` table row:

Replace:

```markdown
each page's `source-digest` matches its `sources`,
```

With:

```markdown
a page whose `source-digest` no longer matches its `sources` is reported (a warning, and a failure with `--release`),
```

The paragraph that follows the `--digest` sentence in "Building the docs":

Replace:

```markdown
After a version bump, run `bash tests/docs/docs-check.sh`: `vrzn` rewrites the plugin manifests, which are sources of the using-hyperpowers and triggering pages, so their digests must be re-taken (`--digest <page>`) before the release commit.
```

With:

```markdown
A stale `source-digest:` is a warning in an ordinary `bash tests/docs/docs-check.sh` run and a failure with `--release`. A change that touches a page's sources re-reads the page and fixes what is stale, and leaves the digest line alone. The digests are refreshed once per release: after the version bump (`vrzn` rewrites the plugin manifests, which are sources of the using-hyperpowers and triggering pages) and before the release commit, run `bash tests/docs/docs-check.sh --refresh`, which rewrites every stale `source-digest:` line and prints one `refreshed:` line per page, then `bash tests/docs/docs-check.sh --release`, which must pass.
```

`CLAUDE.md` and `docs/testing.md` are sources of `docs/site/advanced/customizing.md` and `docs/site/advanced/testing-skills.md`. Re-read both. `testing-skills.md` says nothing about digests and needs no change. `customizing.md` states the old rule, under "Keeping the docs page current":

Replace:

```markdown
you also re-read that page, fix what is stale, and update its `source-digest:`. The command `bash tests/docs/docs-check.sh --digest <page>` prints the new value. A new skill needs a page of its own. The docs check fails when a page's digest no longer matches its sources, so a stale page shows up as a failing check.
```

With:

```markdown
you also re-read that page and fix what is stale. You leave its `source-digest:` line alone. The docs check reports a digest that no longer matches its sources as a warning, so a page that may be stale shows up in every run, and the release step refreshes every digest with `bash tests/docs/docs-check.sh --refresh` and then requires `bash tests/docs/docs-check.sh --release` to pass. A new skill needs a page of its own.
```

Leave both pages' `source-digest:` lines as they are.

- [ ] **Step 6: Run the covering suites**

```bash
bash tests/docs/test-docs-check.sh | tail -n 1
bash tests/docs/test-changelog-version.sh | tail -n 1
bash tests/docs/test-docs-skills.sh | tail -n 3
bash tests/docs/docs-check.sh --release | tail -n 3; echo "exit $?"
bash tests/run-quick/test-quick-map.sh | tail -n 1
```

Expected: `All docs-check tests passed`, then `STATUS: PASSED` from the changelog check. The site check passes with warnings: two `WARN: digest:` lines, for `docs/site/advanced/customizing.md` and `docs/site/advanced/testing-skills.md`, then `docs-check: OK (2 stale digest warning(s); run with --refresh at release)`. With `--release` the same two pages print `FAIL: digest:` lines, then `docs-check: 2 failure(s)`; the `echo` reports the status of `tail`, so read the failure from that last line. That is the state Task 18 clears with `--refresh`; do not run `--refresh` here. `All quick-map tests passed`.

- [ ] **Step 7: Commit**

```bash
git add tests/docs/docs-check.sh tests/docs/test-docs-check.sh CLAUDE.md docs/testing.md docs/site/advanced/customizing.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(docs-check): a stale digest warns, and fails with --release"
```

## Stage 3: Decision records

Part 3 of the spec: records are written by the design session under a three-part bar, the compiler and everything that feeds it are removed, the existing records are pruned once, and the documentation follows. Task 18 closes Plan A.

Every task in this stage runs after Task 13, so a stale `source-digest:` is a warning, not a failure. Tasks 14 to 17 re-read the site pages their changes affect and fix the page text, and none of them edits a `source-digest:` line by hand; Task 18 refreshes all of them with `bash tests/docs/docs-check.sh --refresh`.

### Task 14: Brainstorming writes decision records at decision time

**Risk tier:** standard — behaviour-shaping skill text in a tuned skill, with new contract needles

**Depends on:** Task 12, Task 13

**Files:**
- Modify: `skills/brainstorming/SKILL.md` (the decisions-index bullet under "Understanding the idea", and the `## Decisions` bullet under "Documentation")
- Modify: `docs/site/skills/brainstorming.md`
- Test: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: nothing
- Produces: the record format later tasks rely on: file `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md`, a `# <title>` line, a blank line, one paragraph (context, choice, reason); the three-part bar worded "hard to reverse, surprising without context, and the result of a real trade-off"

**Mirror:** `tests/sdd/test-sdd-contract.sh:737-740`, three `$BRAIN` needles in the `assert_contains` / `assert_not_contains` form this task adds to

Notes:
- `tests/sdd/test-sdd-contract.sh` is also edited by Tasks 6, 12 and 15. Insert this task's block at the anchor named in Step 1 and nowhere else.
- `skills/brainstorming/SKILL.md` is 25,142 bytes at the plan's base and is on the size test's exception list (Task 7). It must not grow: the three bullets below total 1,099 bytes and replace two bullets totalling 1,112 bytes.
- No existing test asserts either of the two sentences this task replaces (checked: `grep -rn "decisions/README\|compiles it into one record" tests` finds nothing outside `tests/claude-code/test-decisions-compile.sh`, which Task 15 deletes).

- [ ] **Step 1: Write the failing test**

In `tests/sdd/test-sdd-contract.sh`, insert these lines directly after the line

```bash
assert_contains "$EXECP" "Write the stage's tasks into the plan file itself" "inline runs edit the plan in place"
```

```bash
# Decision records at decision time (workflow audit remediation, Part 3).
assert_contains "$BRAIN" "Read the decision records when the directory exists: every file in \`decisions/\` beside the specs directory this session writes to" "brainstorming reads the records directory"
assert_not_contains "$BRAIN" "decisions/README.md" "brainstorming reads no generated index"
assert_contains "$BRAIN" "and deletes that record in the commit that carries the spec" "a design that reverses a record deletes it with the spec"
assert_contains "$BRAIN" "It is the spec's own list; nothing compiles it." "the Decisions section is the spec's own list"
assert_not_contains "$BRAIN" "the finishing skill compiles it" "brainstorming no longer names a compiler"
assert_not_contains "$BRAIN" "Supersedes:" "brainstorming no longer writes Supersedes lines"
assert_contains "$BRAIN" "hard to reverse, surprising without context, and the result of a real trade-off: all three" "a record needs all three tests"
assert_contains "$BRAIN" "a title and one paragraph giving the context, the choice and the reason, committed with the spec" "a record is a title and one paragraph, committed with the spec"
assert_contains "$BRAIN" "the slug gains a distinguishing word; a committed record is never renamed" "a taken name gains a word and a record is never renamed"
assert_contains "$BRAIN" "Reversing a decision deletes its record in the same commit." "a reversal deletes the record"
```

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL. All ten new lines print `[FAIL]` (the seven `assert_contains` lines because the new text is not there yet, and the three `assert_not_contains` lines because the old bullets still hold `decisions/README.md`, `the finishing skill compiles it` and `Supersedes:`), and the last line reads `STATUS: FAILED (<n>)`.

- [ ] **Step 3: Implement**

Edit `skills/brainstorming/SKILL.md`.

Replace the whole bullet that begins

```
- Read the decisions index when it exists: `decisions/README.md` beside the specs directory
```

and ends `with a `Supersedes:` line naming the record.` (one line of the file, the second bullet under `**Understanding the idea:**`) with this one line:

```markdown
- Read the decision records when the directory exists: every file in `decisions/` beside the specs directory this session writes to (`docs/hyperpowers/decisions/` by default). Each is a constraint on the design. A design that reverses one is architectural work and gets a spec, never the bounded path, and deletes that record in the commit that carries the spec.
```

Replace the whole bullet that begins

```
- The spec carries a `## Decisions` section, required: its heading is the first level-two heading
```

and ends `the finishing skill compiles it into one record per item.` (one line of the file, under `**Documentation:**`) with these two lines:

```markdown
- The spec carries a `## Decisions` section, required: one top-level list item per decision, each opening with a bold title and stating what was chosen, what was rejected and why. It is the spec's own list; nothing compiles it.
- Write a decision record only for a decision that is hard to reverse, surprising without context, and the result of a real trade-off: all three. The record is `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md` (`decisions/` beside the specs directory), a title and one paragraph giving the context, the choice and the reason, committed with the spec. If the name is taken, the slug gains a distinguishing word; a committed record is never renamed. Reversing a decision deletes its record in the same commit.
```

Change nothing else in the file. The spec template in this skill has no Outcome line of its own (the compiler wrote that line into specs), so there is no template line to delete; Task 15 removes the writer.

A filled record, for reference. It is not added to `SKILL.md`: the file has no bytes to spare. Task 16 writes this file.

```markdown
# Decision records are written at decision time and deleted on reversal

Records used to be compiled at finish from every item of a spec's `## Decisions` list: 128 in five weeks, 31 of them saying no change or nothing recorded, and 28 fixes went into the compiler. A record is now written by the design session, only for a decision that is hard to reverse, surprising without context and the result of a real trade-off, as one paragraph, and the session that reverses the decision deletes the record; the directory listing is the index. Dropping records and relying on frozen specs was rejected because a design session would then read whole specs to find the few constraints that matter.
```

Edit `docs/site/skills/brainstorming.md` (it lists `skills/brainstorming` in `sources:`; leave its `source-digest:` line alone, Task 18 refreshes it).

Replace

```
including the decisions index when one exists, and asks questions one per message.
```

with

```
including the decision records when the directory exists, and asks questions one per message.
```

Replace

```
The spec's `## Decisions` list feeds the decision records the finishing skill compiles; the records are indexed in {source}`docs/hyperpowers/decisions/README.md`.
```

with

```
The spec carries its own `## Decisions` list. A decision that is hard to reverse, surprising without context and the result of a real trade-off also gets a one-paragraph record in `docs/hyperpowers/decisions/`, written with the spec; {doc}`../advanced/decision-records` describes the records.
```

- [ ] **Step 4: Run test to verify it passes**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: last line `STATUS: PASSED`.

Run: `wc -c < skills/brainstorming/SKILL.md`
Expected: `25129` when no earlier task changed the file; in every case a number no larger than the one `git show HEAD:skills/brainstorming/SKILL.md | wc -c` prints.

Run: `bash tests/run-quick.sh`
Expected: one `PASS` line per suite, then `run-quick: 43 suites, 0 failed`, exit 0. With no range the script reads every change on the branch since `main`, so it selects more than this task's own files do: this task's three files select 10 suites (the SDD contract, the communication contract, the gate contract and the docs suites among them), and the 43 are those plus the suites Tasks 1 to 13 selected. The selection includes `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes, so run the command through `wait-exit` or give it a long timeout. `bash tests/run-quick.sh --list` prints the selection without running it; it must not name `tests/run-offline.sh`, which would mean the map no longer covers a changed path.

- [ ] **Step 5: Commit**

```bash
git add skills/brainstorming/SKILL.md docs/site/skills/brainstorming.md tests/sdd/test-sdd-contract.sh
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `hits: 0`

```bash
git commit -m "feat(brainstorming): write decision records at decision time"
```

### Task 15: Remove the decision compiler

**Risk tier:** high — deletes a durable-record writer and its suite, changes a PreToolUse hook's decision path, and rewrites the finishing skill's commit step

**Depends on:** Task 8, Task 9, Task 12, Task 14

**Files:**
- Delete: `skills/finishing-a-development-branch/scripts/decisions-compile`
- Delete: `skills/finishing-a-development-branch/decision-notes-prompt.md`
- Delete: `tests/claude-code/test-decisions-compile.sh`
- Modify: `skills/finishing-a-development-branch/SKILL.md`
- Modify: `skills/finishing-a-development-branch/settle-open-items.md`
- Modify: `skills/subagent-driven-development/SKILL.md`
- Modify: `skills/subagent-driven-development/setup.md`
- Modify: `skills/subagent-driven-development/checkpoint.md`
- Modify: `skills/subagent-driven-development/final-and-finish.md`
- Modify: `skills/subagent-driven-development/example-workflow.md`
- Modify: `skills/writing-plans/SKILL.md`
- Modify: `hooks/lib/dispatch-guard.mjs`
- Modify: `tests/run-offline.sh`
- Modify: `tests/quick-map.tsv`
- Modify: `docs/testing.md`
- Test: `tests/sdd/test-sdd-contract.sh`
- Test: `tests/sdd/test-compaction-reread.sh`
- Test: `tests/communication/test-communication-contract.sh`
- Test: `hooks/lib/dispatch-guard.test.mjs`
- Test: `tests/run-quick/test-quick-map.sh`
- Delete: `evals/scenarios/finish-records-diff-viewer/` (in the evals repository, the separate clone at `evals/`; committed there in Step 12)

**Interfaces:**
- Consumes: Task 12's suite-launch text in finishing Step 1 item 3 (kept as Task 12 left it), its `Full suite: green at <HEAD sha>` hand-off line and its full-suite paragraph in `final-and-finish.md`; Task 14's record rule in brainstorming; the two `decisions-compile` rule lines of Task 11's `tests/quick-map.tsv`; the evals branch `audit-remediation-a` and the scenario Task 8 corrected
- Produces: finishing Step 1 titled `## Step 1: Verify Tests and Remove the Plan`; the plan-removal commit subject `docs: remove finished plan <plan file name>`; no `Decisions listing:` or `Decision extractor:` ledger line anywhere

Notes:
- Task 12 changed finishing Step 1 item 3 in two places: the clause `unless SDD already ran it (the last paragraph of this item):` and the paragraph that begins `Invoked from SDD with a hand-off line`. Step 4 below replaces Step 1 whole, and its replacement text carries both passages exactly as Task 12 wrote them. Task 12 also added the `**Run the full suite once, here.**` paragraph to `final-and-finish.md`, a paragraph to `task-loop.md` and sentences to two prompt templates; this task leaves all of those as they stand.
- `tests/sdd/test-sdd-contract.sh` is also edited by Tasks 6, 12 and 14; `tests/run-offline.sh` by Tasks 7, 10 and 11; `docs/testing.md` by Tasks 2, 7, 11 and 13; `tests/quick-map.tsv` by Tasks 10 and 11. Anchors below are specific to this task's lines.
- Part 3 keeps three things, and so does this task: the spec's `## Decisions` section (a checkpoint still appends to it), the `decisions/` directory, and deleting the plan at finish.
- Parts 4 to 8 own `sdd-state`, the lease and board calls, the tiers and the plan format. Leave every `sdd-state` call, `PLAN_REPO`, `PLAN_REL`, and the plan header's `Correction` sentence in `skills/writing-plans/SKILL.md` line 92 as they are. Comments in `skills/subagent-driven-development/scripts/sdd-common.sh`, `scripts/sdd-state` and `tests/sdd/state/test-final.sh` that say "the finishing compile" stay too.
- The site pages that describe these files (`docs/site/skills/finishing-a-development-branch.md`, `docs/site/skills/subagent-driven-development.md`, `docs/site/advanced/sdd-internals.md`, `docs/site/advanced/decision-records.md` and others) are rewritten in Task 17, which depends on this task. Until then `docs-check` prints stale-digest warnings for them and still exits 0. Do not edit a `source-digest:` line.
- The extractor's exemption in the dispatch guard goes with the template (Step 8). That is accepted, and it is why this task is high tier.
- Step 12 commits in the evals repository, after this repository's commit in Step 11.

- [ ] **Step 1: Write the failing tests**

**1a. `tests/sdd/test-sdd-contract.sh`.** Delete the line

```bash
DNP="$REPO_ROOT/skills/finishing-a-development-branch/decision-notes-prompt.md"
```

Delete each `assert_contains` or `assert_not_contains` line whose last quoted string (its description) is one of these 22:

```
setup dry-runs the decision compiler
ledger keeps the decisions listing
ledger records the extractor
a plan without a spec skips the decision path
extractor reads a full-branch package
hand-off captured before the workspace is deleted
an extractor re-dispatch appends its ledger line
an extractor re-dispatch does not rewrite the ledger
re-dispatch recopies the regenerated inputs
finishing recompiles a spec with an Outcome line
finishing names the compiler's refusals for a spec another plan finished
finishing names the file-name refusal
finishing no longer says the compiler never refuses
the extractor waits for the fix wave, not a clean re-review
the extractor no longer starts before a settlement-only fix wave
the listing refresh appends
a checkpoint does not rewrite the ledger
the extractor gets the newest listing
the final refresh appends
the final review does not rewrite the ledger
the listing is refreshed before the tasks are added
decision-notes-prompt keeps the opening sentence the dispatch guard recognizes the extractor by
```

In the two `PLAN_REPO` / `PLAN_REL` lines, change only the description: replace `before the compile removes the plan` with `before the plan is removed` in both.

Insert this block directly after the last line of Task 14's block (the line whose description is `a reversal deletes the record`):

```bash
# The decision compiler is removed (workflow audit remediation, Part 3).
for gone in skills/finishing-a-development-branch/scripts/decisions-compile skills/finishing-a-development-branch/decision-notes-prompt.md tests/claude-code/test-decisions-compile.sh; do
  if [ ! -e "$REPO_ROOT/$gone" ]; then pass "$gone is removed"; else fail "$gone is removed"; fi
done
assert_contains "$FIN" "## Step 1: Verify Tests and Remove the Plan" "finishing's Step 1 is the test run and the plan's removal"
assert_contains "$FIN" 'git -C "$(dirname <plan>)" rm -q -- "$(basename <plan>)"' "finishing removes the plan with git rm"
assert_contains "$FIN" 'commit -q -m "docs: remove finished plan <plan file name>" -- "$(basename <plan>)"' "the plan's removal is a commit of its own"
assert_before "$FIN" "**If tests pass**" 'rm -q -- "$(basename <plan>)"' "the plan is removed only after a green suite"
assert_contains "$FIN" "\`-f\` is never used" "a refused removal is never forced"
assert_contains "$FIN" "**When Step 1 removed the plan,**" "the options question names the removed plan"
assert_contains "$FIN" "The plan's removal rides the branch." "the rationalization row covers the plan's removal"
for needle in "decisions-compile" "records.paths" "extractor" "Outcome line" "decision-notes" "proposal"; do
  assert_not_contains "$FIN" "$needle" "finishing no longer mentions $needle"
done
assert_not_contains "$SETTLE" "extractor" "settlement no longer names the extractor"
assert_not_contains "$SETTLE" "decision records" "settlement no longer names the records"
assert_not_contains "$SDD_SETUP" "decisions-compile" "setup runs no decision compiler"
assert_not_contains "$SDD_SETUP" "Decisions listing:" "setup writes no decisions listing"
assert_not_contains "$SDD_FINAL" "extractor" "final review dispatches no extractor"
assert_not_contains "$SDD_FINAL" "Decisions listing:" "Finish copies no decisions listing"
assert_contains "$SDD_FINAL" "takes the mode, the plan and the spec as its input" "the hand-off carries the mode, the plan and the spec"
assert_not_contains "$SDD_CHECKPOINT" "Decisions listing:" "a checkpoint refreshes no listing"
assert_before "$SDD_CHECKPOINT" "**Write it into the spec**" "**Add the stage's tasks:**" "the spec is written before the tasks are added"
assert_not_contains "$SDD" "extractor" "the controller names no extractor"
assert_not_contains "$WPLANS" "compiled at finish" "writing-plans names no compiled records"
assert_contains "$WPLANS" "a later reader of the spec finds the change by that name" "a correction still names the decision it alters"
```

**1b. `tests/sdd/test-compaction-reread.sh`.** In the one line that begins `contains "$SDD" '| you ran \`scripts/sdd-state finish\`` replace

```
(mode, plan, spec, decision extractor id and notes path, receipt path)
```

with

```
(mode, plan, spec, receipt path)
```

**1c. `tests/communication/test-communication-contract.sh`.** Delete each `assert_contains` line whose description is one of these ten:

```
the records questions and the menu share one widget call
more than four questions split into calls of at most four
the records questions name what they decide
finishing shows the records diff through show
finishing routes an empty records.paths on the marker
the diff commands sit behind a nonempty guard
the empty branch prints a marker and runs no git command
the re-stage uses show too
finishing: the records question carries the stat
finishing: why the stat goes in the widget
```

Leave the `assert_not_contains` lines about finishing in that file; they still hold.

**1d. `hooks/lib/dispatch-guard.test.mjs`.** Delete these three tests whole (each from its `test(` line through its closing `});`):

```
test('screen: a background Agent call whose prompt carries the extractor sentence is silent, logged as extractor', () => {
test('the extractor sentence opens the decision-notes template', () => {
test('main: the extractor\'s background dispatch passes, logged as extractor', () => {
```

In place of the first one, add:

```js
test('screen: no prompt text exempts a background Agent call', () => {
  const toolInput = { prompt: 'You write implementation notes for a list of design decisions. You do not judge.', run_in_background: true };
  assert.deepEqual(dg.screen({ session_id: SID, tool_name: 'Agent', tool_input: toolInput }), { done: false, sessionId: SID, tool: 'Agent', toolInput });
  assert.equal(dg.EXTRACTOR_SENTENCE, undefined);
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: `STATUS: FAILED (<n>)`, with `[FAIL]` on the three `is removed` lines and on the new `$FIN`, `$SETTLE`, `$SDD_SETUP`, `$SDD_FINAL`, `$SDD_CHECKPOINT`, `$SDD` and `$WPLANS` lines.

Run: `bash tests/sdd/test-compaction-reread.sh`
Expected: FAIL on `step table sends a finished workspace to the branch action, not Setup`.

Run: `node --test hooks/lib/dispatch-guard.test.mjs`
Expected: one failing test, `screen: no prompt text exempts a background Agent call`.

- [ ] **Step 3: Delete the compiler, its template and its suite**

```bash
git rm -q skills/finishing-a-development-branch/scripts/decisions-compile skills/finishing-a-development-branch/decision-notes-prompt.md tests/claude-code/test-decisions-compile.sh
```

`skills/finishing-a-development-branch/scripts/wait-exit` stays.

- [ ] **Step 4: Rewrite the records half of `skills/finishing-a-development-branch/SKILL.md`**

Six edits, in file order. Each quotes the current text and gives its replacement. The text quoted here is the file as Task 12 left it.

**E1, the overview line.** Replace

```
Settle open items → Record decisions and verify tests → Detect environment
```

with

```
Settle open items → Verify tests and remove the plan → Detect environment
```

**E2, Step 1, whole.** Replace everything from the line `## Step 1: Record Decisions and Verify Tests` through the line `committed here; the staged set waits for Step 4. Continue to Step 2.` (the last line of Step 1; the blank line and the `## Step 2: Detect Environment` heading after it stay) with the text below.

Task 12 wrote two passages of item 3, and the text below carries both exactly as Task 12 left them: the clause `unless SDD already ran it (the last paragraph of this item):` and the paragraph that begins `Invoked from SDD with a hand-off line`. `tests/sdd/test-sdd-contract.sh` holds a needle for each. Item 2 stays as a scratch-directory step so that item 3's `<dir>` still resolves.

````markdown
## Step 1: Verify Tests and Remove the Plan

A finished plan leaves the tree here: once the suite is green, the plan file
is removed with `git rm` and that removal is committed on the branch, before
any merge or push. Git history keeps the plan, and the spec stays as it is.
Work with no plan has nothing to remove: for it, this step is the test run
alone.

1. **Find the plan and the spec.** Start from the repository root:

   ```bash
   cd "$(git rev-parse --show-toplevel)"
   ```

   Then fix the fork point, in every case, because the steps below search
   from it (the base branch is whatever this work forked from,
   usually named in the plan, the conversation, or the branch's upstream;
   when it is not already known, ask now, before anything below runs: "This
   branch split from <your best guess> - is that correct?"):

   ```bash
   MERGE_BASE=$(git merge-base <base-branch> HEAD)
   ```

   The subagent-driven-development hand-off names both. Otherwise read the
   branch's history, not its tree, so a plan an earlier finish already
   removed is still found:

   ```bash
   git log --diff-filter=A --name-only --format= "$MERGE_BASE"..HEAD -- '*/plans/*.md'
   ```

   Exactly one plan is the plan; read its `**Spec:**` header from the commit
   that added it (`git show <sha>:<path>`). More than one: ask your human
   partner which applies. A plan whose Spec header is missing or `none` has
   no spec, and nothing below needs one. No plan: there is nothing to
   remove; a spec the branch's history added or changed
   (`git log --diff-filter=AM --name-only --format= "$MERGE_BASE"..HEAD -- '*/specs/*.md'`)
   is still read for the owed work it names.
2. **Take a scratch directory** from
   `../requesting-code-review/scripts/codex-review-dir`, one per finish; the
   suite's log and exit file live in it.
3. **Run the suite.** Run the project's full test suite (`npm test` /
   `cargo test` / `pytest` / `go test ./...`) and wait for its result in
   this turn, unless SDD already ran it (the last paragraph of this item):
   - A suite expected to finish within 10 minutes runs in the foreground,
     with an explicit timeout of at least its expected runtime and at most
     600000 ms.
   - A suite that may run longer starts through your harness's tracked
     background option (`run_in_background` on Claude Code, with a timeout
     above its expected runtime), never with a trailing `&` or `nohup`, as
     `<suite> > <dir>/suite.log 2>&1; echo $? > <dir>/suite.exit`. `<dir>`
     is the scratch directory from item 2. Then wait in the foreground with
     repeated
     `bash <this skill's directory>/scripts/wait-exit <dir>/suite.exit --max-ms 540000`
     calls, each with a 600000 ms tool timeout: `running` means call it
     again; `exited code=0` is a green suite; any other code is a failing
     suite, read from `<dir>/suite.log`. A launch whose timeout passes with
     no exit file is a failing suite too.

   Ending the turn while the suite runs leaves an editor such as Zed
   showing the session idle, and there the result goes unreported until
   your human partner types.

   Invoked from SDD with a hand-off line `Full suite: green at <sha>` whose
   `<sha>` is the current `HEAD` (`git rev-parse HEAD`), the suite already
   ran, once, as a tracked job in SDD's Final Review: do not run it again,
   and go on as after a green suite. A hand-off without that line, or a
   `HEAD` that has moved since, runs the suite here.
4. **If tests fail**, report the failures and stop — the menu comes after a
   green suite. The plan stays.

   ```
   Tests failing (<N> failures). Must fix before completing:

   [Show failures]
   ```

5. **If tests pass** and the branch has a plan, remove the plan. When the
   hand-off names a dossier (SDD), first record where the board and the
   lease find the plan, because the removal deletes the plan file and can
   empty its directory, and Step 6 can remove this worktree. `PLAN_REPO` is
   the main checkout of the plan's repository: it survives Step 6, and it is
   the plan repository even when the code lives in another one. `PLAN_REL`
   is the plan's path inside that repository. Both are asked from the plan's
   nearest existing directory, so a finish restarted after the plan's
   removal records the same values. `<plan>` in the lease commands below is
   `"$PLAN_REPO/$PLAN_REL"`.

   ```bash
   dir=$(dirname <plan>); rest=$(basename <plan>)
   while [ ! -d "$dir" ]; do rest="$(basename "$dir")/$rest"; dir=$(dirname "$dir"); done
   PLAN_REPO=$(git -C "$dir" worktree list --porcelain | sed -n '1s/^worktree //p')
   PLAN_REL=$(git -C "$dir" rev-parse --show-prefix)$rest
   ```

   Then, when the plan file is still in the tree (a finish restarted after
   its removal commit finds it gone and skips this), remove it and commit
   the removal alone, in the repository that holds it:

   ```bash
   git -C "$(dirname <plan>)" rm -q -- "$(basename <plan>)"
   git -C "$(dirname <plan>)" commit -q -m "docs: remove finished plan <plan file name>" -- "$(basename <plan>)"
   ```

   The message is that one line and nothing else: no second `-m`, no
   trailer, no attribution or `Co-Authored-By` line, whatever the harness
   suggests. If `git rm` refuses (the plan has uncommitted edits, or is not
   tracked), show the refusal and ask your human partner whether to commit
   the plan first or leave it in the tree; `-f` is never used. If the commit
   fails (a hook, an index conflict, anything), show the failure, stop, and
   run the same commit again once the cause is cleared: nothing is merged or
   pushed while the removal is merely staged. Continue to Step 2.
````

What changed against the file Task 12 left: the heading and the opening paragraph; item 1 loses the repository-root sentence that served the compiler and the questions about records; item 2 is the scratch directory alone; item 3 opens with the suite (the extractor dispatch is gone) and its `<dir>` clause no longer covers a skipped item 2; item 4 no longer stops an extractor; item 5 removes the plan and commits the removal where it used to compile and stage records. The five fenced blocks inside the step (the `cd`, the `MERGE_BASE` line, the `git log` line, the failure report and the `PLAN_REPO` block) are unchanged.

**E3, Step 3.** Replace

```
upstream. When Step 1 had no spec and did not ask, confirm it here the same
```

with

```
upstream. When Step 1 did not ask, confirm it here the same
```

**E4, Step 4's records block.** Delete from the line `**When Step 1 staged records,** your human partner sees what the staged diff` through the two lines

```
Then run the option they chose. A branch with no records shows the menu as it
always did.
```

and put this paragraph in its place (the `**Late items first.**` paragraph above it and the `**Plans that share the integration branch.**` paragraph below it stay):

```markdown
**When Step 1 removed the plan,** the options question says so in one
sentence: the plan's path, the commit that removed it, and that git history
keeps it.
```

**E5, the sibling-plans paragraph.** Replace

```
Step 1 before the compile, where the dossier lives
```

with

```
Step 1 before the plan's removal, where the dossier lives
```

**E6, the last row of Common Rationalizations.** Replace

```
| "I'll record the decisions after the merge" | The records ride the branch. After the merge the plan is gone from the tree and the diff review is over. Record first, then present the menu. |
```

with

```
| "I'll remove the plan after the merge" | The plan's removal rides the branch. Remove it and commit in Step 1, after the green suite, then present the menu. |
```

After the edits, confirm nothing of the records flow is left:

Run: `grep -n "decisions-compile\|records.paths\|extractor\|Outcome line\|decision-notes\|proposal\|records commit\|compile" skills/finishing-a-development-branch/SKILL.md`
Expected: no output.

Run: `wc -c < skills/finishing-a-development-branch/SKILL.md`
Expected: `25346` (the file was 33,412 bytes after Task 12). Any number of 20,000 or more keeps the skill on the size test's exception list. If it prints less than 20,000, remove `finishing-a-development-branch` from the exception list in `tests/skill-size/test-skill-size.sh` in this task, because that test fails an exception that is no longer over the limit.

- [ ] **Step 5: `skills/finishing-a-development-branch/settle-open-items.md`**

Replace

```
so fix-now items ride that one wave and its re-review, and the extractor, the final Codex gate and the full suite all run after them.
```

with

```
so fix-now items ride that one wave and its re-review, and the final Codex gate and the full suite both run after them.
```

Replace

```
- **Outside SDD:** before finishing's Step 1, so the suite run and the decision records cover any fix.
```

with

```
- **Outside SDD:** before finishing's Step 1, so the suite run covers any fix.
```

- [ ] **Step 6: The SDD step files**

**`skills/subagent-driven-development/setup.md`.** Delete the whole paragraph that begins `When the plan has a spec, dry-run the decision compiler over it now:` and ends

```
extractor and the spec in the hand-off: finishing then takes its test-only
path.
```

with one of the two blank lines around it. The paragraph before it (ending `your human partner.`) stays.

**`skills/subagent-driven-development/checkpoint.md`.** Delete the whole numbered item that begins `5. **Refresh the decisions listing:**` (one line). Renumber the two items after it: `6. **Add the stage's tasks:**` becomes `5. **Add the stage's tasks:**`, and `7. **Complete the task**` becomes `6. **Complete the task**`. In the last paragraph of the file, replace

```
in the split layout), a `Decisions listing:` block after the `checkpoint approved` line (step 5), and the new tasks on the plan ref (step 6), and resume at the first one missing; mid-step 6,
```

with

```
in the split layout) and the new tasks on the plan ref (step 5), and resume at the first one missing; mid-step 5,
```

and replace `an `approved` line means step 7.` with `an `approved` line means step 6.` Step 4 of that file (the design and each decision written into the spec's `## Decisions` list) stays as it is.

In `tests/sdd/test-sdd-contract.sh`, the line whose needle is `publish that copy with that base, never with a newly read one` has the description `a compaction mid-step 6 keeps the copy's base`; change that description to `a compaction mid-step 5 keeps the copy's base`.

**`skills/subagent-driven-development/final-and-finish.md`.** Four edits. Task 12's paragraph `**Run the full suite once, here.**`, directly above `## Finish`, is not among them and stays as it is.

Delete the whole paragraph that begins `**Dispatch the decision extractor.** When the ledger has a `Decisions listing:`` and ends

```
`Decision extractor:` line (the newest line is the one in force; never edit
the earlier one).
```

with one of the two blank lines around it.

In Finish item 1, replace

```
1. **Read your session line** from the ledger (its `mode`), and copy the
   ledger's newest `Decisions listing:` block, its newest `Decision extractor:` line (or its
   skip reason), every `open item:` line, and a `late item: <text>` line
```

with

```
1. **Read your session line** from the ledger (its `mode`), and copy
   its `Full suite: green at <HEAD sha>` line, every `open item:` line, and a `late item: <text>` line
```

(the `Full suite:` line is the one Task 12's paragraph above `## Finish` tells the controller to append and hand off; naming it here keeps it in the hand-off after a compaction)

and replace

```
   hyperpowers:finishing-a-development-branch takes the mode, the plan, the
   spec and the extractor's task id and output path as its input; after a compaction, that message is what you resume from.
```

with

```
   hyperpowers:finishing-a-development-branch takes the mode, the plan and
   the spec as its input; after a compaction, that message is what you resume from.
```

Replace the file's last paragraph, from `Use hyperpowers:finishing-a-development-branch, passing the mode from your` through `Review before the re-dispatch.`, with:

```
Use hyperpowers:finishing-a-development-branch, passing the mode from your
session line. Hand it the plan and the spec; when the plan has no spec, say
that.
```

**`skills/subagent-driven-development/example-workflow.md`.** Delete these two lines:

```
[Dispatch the decision extractor in the background: review package and ledger copied to a codex-review-dir scratch dir]
[Ledger: Decision extractor: task-9f2a -> <dir>/decision-notes.md]
```

Replace

```
— plan, spec, session 1f3a9c for the lease, and extractor task-9f2a with its notes path handed over.
```

with

```
— plan, spec and session 1f3a9c for the lease handed over.
```

**`skills/subagent-driven-development/SKILL.md`.** Replace

```
dispatch the final reviewer (one fix dispatch, one scoped re-review), the decision extractor and the Codex final gate, delete the workspace
```

with

```
dispatch the final reviewer (one fix dispatch, one scoped re-review) and the Codex final gate, delete the workspace
```

Replace

```
from the hand-off message you sent (mode, plan, spec, decision extractor id and notes path, receipt path) |
```

with

```
from the hand-off message you sent (mode, plan, spec, receipt path) |
```

- [ ] **Step 7: `skills/writing-plans/SKILL.md`**

Replace

```
the spec's decisions names it by number and bold title, `Correction (<date>), decision <N> (<title>):`; the
decision records compiled at finish read those paragraphs. Numbers hold because the list is append-only once execution starts (the finishing skill appends an accepted decision after the last item, never inserts one).
```

with

```
the spec's decisions names it by number and bold title, `Correction (<date>), decision <N> (<title>):`; a
later reader of the spec finds the change by that name. Numbers hold because the list is append-only once execution starts (a checkpoint appends its decisions after the last item, never inserts one).
```

The plan header's `Correction` sentence (line 92) and the `docs-allowlist` bullet (line 22, which still names `decisions/`) stay.

- [ ] **Step 8: `hooks/lib/dispatch-guard.mjs`**

The extractor was the one background dispatch SDD made on purpose, and the hook let it through by its prompt's opening sentence. With no extractor, that exemption would pass any background dispatch whose prompt carries the sentence. Delete these five lines:

```js
// The opening sentence of skills/finishing-a-development-branch/
// decision-notes-prompt.md. The decision extractor is the one background
// dispatch SDD makes on purpose; tests/sdd/test-sdd-contract.sh keeps the
// sentence in the template.
export const EXTRACTOR_SENTENCE = 'You write implementation notes for a list of design decisions';
```

and this line in `screen()`:

```js
    if (typeof toolInput.prompt === 'string' && toolInput.prompt.includes(EXTRACTOR_SENTENCE)) return { done: true, log: 'extractor', sessionId, tool };
```

Change nothing else in the file. `main()` keeps its `s.log` handling; no caller sets it now, and removing it is outside this task.

- [ ] **Step 9: The offline set, the quick map and `docs/testing.md`**

In `tests/run-offline.sh`, replace

```
tests/claude-code/test-docs-allowlist.sh tests/claude-code/test-decisions-compile.sh tests/claude-code/test-wait-exit.sh
```

with

```
tests/claude-code/test-docs-allowlist.sh tests/claude-code/test-wait-exit.sh
```

In `tests/quick-map.tsv`, delete the two rule lines Task 11 wrote for the deleted compiler and its suite. They are these, with the token `<TAB>` standing for the one tab in each:

```
skills/finishing-a-development-branch/scripts/decisions-compile<TAB>tests/claude-code/test-decisions-compile.sh
tests/claude-code/test-decisions-compile.sh<TAB>tests/claude-code/test-decisions-compile.sh
```

No other rule names the deleted suite, and `decision-notes-prompt.md` has no rule of its own (`skills/finishing-a-development-branch/*` covers it). Delete the two lines by their first field, so that no tab is typed by hand, and check the result:

```bash
awk -F '\t' '$1 != "skills/finishing-a-development-branch/scripts/decisions-compile" && $1 != "tests/claude-code/test-decisions-compile.sh"' tests/quick-map.tsv > tests/quick-map.tsv.new && mv tests/quick-map.tsv.new tests/quick-map.tsv
grep -c "decisions-compile" tests/quick-map.tsv
awk -F '\t' '!/^#/ && NF' tests/quick-map.tsv | grep -c .
```

Expected: `0`, then `85` (two rules fewer than Task 11 wrote). A map that still names the deleted suite sends every `run-quick.sh` run to the full offline set, and `tests/run-quick/test-quick-map.sh` fails on its first check (`the map parses and every suite it names is a file`).

In `docs/testing.md`, in the `tests/claude-code/` table row, replace

```
the planning-directory allowlist, the decision compiler, the Finish suite wait helper
```

with

```
the planning-directory allowlist, the Finish suite wait helper
```

and replace

```
`test-docs-allowlist.sh`, `test-decisions-compile.sh`, `test-wait-exit.sh`, one per `bash` call
```

with

```
`test-docs-allowlist.sh`, `test-wait-exit.sh`, one per `bash` call
```

The sentence below the table that says "the six offline `tests/claude-code/` suites named in the table" is now exact (the row named seven); leave it.

- [ ] **Step 10: Run the tests to verify they pass**

Run each; expected result beside it.

```bash
bash tests/sdd/test-sdd-contract.sh                       # STATUS: PASSED
bash tests/sdd/test-compaction-reread.sh                  # exit 0, no [FAIL] line
bash tests/sdd/test-sdd-layout.sh                         # exit 0, no [FAIL] line
bash tests/communication/test-communication-contract.sh   # exit 0, no [FAIL] line
node --test hooks/lib/dispatch-guard.test.mjs             # exit 0, and the summary has the line "fail 0"
bash tests/hooks/test-sdd-dispatch-guard.sh               # exit 0, no [FAIL] line
bash tests/packaging/test-no-orphan-skill-files.sh        # exit 0 (no file is left unlinked by the deleted template)
bash tests/claude-code/test-wait-exit.sh                  # exit 0
bash tests/shell-lint/test-lint-shell.sh                  # exit 0
bash tests/run-quick/test-quick-map.sh                    # "All quick-map tests passed"
bash tests/docs/docs-check.sh                             # "docs-check: OK", with stale-digest warnings
bash tests/run-quick.sh                                   # one PASS line per suite, then "run-quick: 48 suites, 0 failed"
```

The last command reads every change on the branch since `main`, so it runs 48 suites, five more than before this task (`tests/claude-code/test-docs-allowlist.sh` and four `tests/communication/test-show-*.sh` and `test-render-screen.sh` suites, selected by the files this task changes). One of the 48 is `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes: run the command through `wait-exit` or give it a long timeout.

Run: `grep -rIn "decisions-compile\|decision-notes\|Decisions listing\|Decision extractor\|EXTRACTOR_SENTENCE" skills hooks tests scripts --exclude=test-sdd-contract.sh --exclude=dispatch-guard.test.mjs`
Expected: no output. The two excluded files are this task's own tests, which name the removed things in order to assert that they are gone.

- [ ] **Step 11: Commit**

```bash
git add -A skills/finishing-a-development-branch skills/subagent-driven-development skills/writing-plans/SKILL.md hooks/lib/dispatch-guard.mjs hooks/lib/dispatch-guard.test.mjs tests/sdd/test-sdd-contract.sh tests/sdd/test-compaction-reread.sh tests/communication/test-communication-contract.sh tests/claude-code/test-decisions-compile.sh tests/run-offline.sh tests/quick-map.tsv docs/testing.md
git status --short
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `git status --short` shows only staged changes to the files this task names (add `tests/skill-size/test-skill-size.sh` to the `git add` when Step 4's size check changed it), and the scan prints `hits: 0`.

```bash
git commit -m "feat(finishing): remove the decision compiler and the extractor"
```

- [ ] **Step 12: Retire the evals scenario that tests the records flow**

`evals/scenarios/finish-records-diff-viewer` (the scenario Task 8 corrected) grades finishing's records diff, its records question and a `docs: record decisions for` commit. This task removed all three, so the scenario now asserts a flow that does not exist. It is the only scenario that does: a search of every scenario's `story.md`, `checks.sh` and `setup.sh` for `decision-records`, `decisions-compile`, `record decisions`, `decision extractor` and `Decisions listing` finds no other. Retire it in the evals repository, the separate clone at `evals/`, on the branch `audit-remediation-a` that Tasks 8 and 9 commit on.

```bash
git -C evals switch audit-remediation-a 2>/dev/null || git -C evals switch -c audit-remediation-a
git -C evals branch --show-current
```

Expected: `audit-remediation-a`.

See what else in the evals repository names the scenario:

```bash
git -C evals grep -n -F 'finish-records-diff-viewer' -- . ':!scenarios/finish-records-diff-viewer' ':!evidence'
```

Expected: no output, exit status 1. When this plan was written nothing outside the scenario's own directory and `evidence/` named it. Keep the `':!evidence'` exclusion: `evidence/` tracks many large transcripts, and a grep over it runs for more than half an hour. If it prints a line, handle it by kind, in the same commit as the removal:

- A list that picks scenarios to run (a campaign set, a sentinel list, an array of scenario ids in a script under `scripts/` or a test under `test/`): remove the scenario's id from the list. If a test beside it counts the scenarios, change the count to match.
- A document that describes the scenarios that exist now (`README.md`, `ABOUT.md`, a page under `docs/` with no date in its name): remove the mention, or reword the sentence so it no longer names the scenario.
- A dated record of what was run (a page under `docs/audits/`, `docs/baselines/` or `docs/experiments/`, or any file with a date in its name): leave it. It records a run that happened.

`evidence/` is left out of the grep on purpose. `evals/evidence/README.md` says an artifact is not edited after it is cited, and `evidence/2026-11-19-usability/` cites this scenario's runs by name; those citations stay true of the commits they were measured at, and git history keeps the scenario.

Remove the scenario and commit:

```bash
git -C evals rm -r -q scenarios/finish-records-diff-viewer
git -C evals diff --cached --stat | tail -n 1
git -C evals diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: `3 files changed` with deletions only (more files only when the grep above led to an edit), and `hits: 0`.

```bash
git -C evals commit -m "scenario(finish-records-diff-viewer): retire it, finishing no longer compiles records"
git -C evals show --stat --format='%h %s' HEAD
```

Put the commit id and that stat in your report. Do not push. This step makes no commit in the hyperpowers repository, so the review of this step reads the evals commit (`git -C evals show --stat <id>`).

### Task 16: Prune the existing decision records

**Risk tier:** high — deletes and rewrites durable records with `git rm`, on a judgement the human partner approves; every deletion is recoverable from git history

**Depends on:** Task 15

**Run by:** the controller, with your human partner, for Steps 1 and 2 (the classification table and the one question). Those two steps are never dispatched: the classification is a judgement the controller makes and your human partner approves in one question. Steps 3 to 5 (the deletion, the rewrites and the commit) may be dispatched to an implementer once `<workspace>/decision-records-keep.txt` holds the approved list; the dispatch carries this task's text from Step 3 on and the path of that file. The controller may also do them itself. The task reviewer reviews the commit as for any task.

**Files:**
- Create: `<workspace>/decision-records-prune.md` (the classification table; plan workspace, not committed)
- Create: `<workspace>/decision-records-keep.txt` (one kept file name per line; plan workspace, not committed)
- Create: `docs/hyperpowers/decisions/2026-11-30-decision-records-are-written-at-decision-time.md`
- Modify: each kept file under `docs/hyperpowers/decisions/`
- Delete: every other file under `docs/hyperpowers/decisions/`, and `docs/hyperpowers/decisions/README.md`

**Interfaces:**
- Consumes: Task 14's record format (a `# <title>` line, a blank line, one paragraph giving the context, the choice and the reason) and its three-part bar
- Produces: a `docs/hyperpowers/decisions/` directory whose every file is in that format; no `README.md` there

The directory holds 127 records and the generated `README.md`, 128 files. The bar is the spec's Decision 3: a record stays only if the decision is hard to reverse (changing it back would cost a measured campaign, a history rewrite, or the rework of many files), surprising without context (a reader of the tree would wonder why), and the result of a real trade-off (an alternative was weighed and rejected for a stated reason). All three must hold. A record whose decision this spec reverses is deleted whatever else is true of it: the state branch, git as the transport, per-task branches and merge-back, one file per decision, records compiled at finish, multi-session first, and the rest of the parallel-development machinery.

- [ ] **Step 1 (controller): Classify every record into a table**

Read each file under `docs/hyperpowers/decisions/` (its title and its `## Decision` section; the `## What implementation changed` section does not bear on the bar). Write `<workspace>/decision-records-prune.md` with one row per record, all 127:

```markdown
| Record file | Title | Verdict | Reason against the three tests |
|---|---|---|---|
| 2026-10-20-git-is-the-transport.md | Git is the transport | delete | reversed by this spec's Decision 1 |
```

The verdict is `keep` or `delete`. The reason is one line that names the test the record fails, or for a keep, how it passes all three.

Start from this proposal (first pass made while the plan was written; check each against the file before you rely on it). Proposed keep, ten records:

| Record file | Why it passes all three |
|---|---|
| `2026-10-23-the-hook-fails-open-with-bounded-refusals.md` | A stop guard that gives up after two refusals looks wrong without the reason; fail-closed was weighed and declined because a stale ledger would trap sessions; the choice was measured in a campaign. |
| `2026-11-05-hand-written-pages-with-drift-checks.md` | Thirty hand-written pages and their digests rest on it; generating pages from `SKILL.md` was weighed and rejected; a reader would ask why the pages are not generated. |
| `2026-11-05-no-dollar-figures-and-no-organization-details-percentages.md` | A figure that reaches a pushed commit needs a history rewrite to remove; the scans and the missing cost numbers are unexplained without it; precision was traded for it. |
| `2026-11-10-a-pretooluse-dispatch-guard-enforces-the-foreground-rule.md` | A hook that refuses background dispatch surprises a reader; stronger skill text and a stop-guard refusal were both weighed; it stands on field evidence a reversal would have to repeat. |
| `2026-11-11-sdd-s-skill-md-becomes-a-controller-under-19-000-characters.md` | The five-file layout and its size cap came from a 10-of-10 against 0-of-10 campaign; three alternatives were rejected; the split is unexplained without it. |
| `2026-11-11-the-notice-comes-out-of-hooks-session-start-and-the-notice.md` | Records a measured dead end (5 of 10 with the notice) that is invisible in the tree; someone will propose the notice again; re-adding it needs a campaign. |
| `2026-11-19-a-choice-is-asked-with-the-harness-s-selection-widget-after.md` | Every menu in the skills follows it; this spec's Decision 6 cites it against plain-chat rounds; changing it back touches every asking skill and their evals. |
| `2026-11-19-large-work-is-one-spec-in-parts-and-one-plan-in-stages.md` | It replaced per-sub-project cycles in two skills and SDD; a reader used to one spec per sub-project would wonder; this spec itself is written under it. Borderline on "hard to reverse". |
| `2026-11-19-the-asking-and-showing-rules-live-in-the-communication-skill.md` | Rules for brainstorming's questions live in another skill, on a 14-of-15 against 0-of-15 measurement; a separate interface skill was weighed and rejected; eleven skills point at it. |
| `2026-11-25-a-diff-longer-than-40-lines-is-reported-not-opened-show-diff.md` | A `show` command that opens nothing surprises; the browser viewer was built first and reversed, one of the costly reversals the audit names. |

Proposed delete, 117 records, by group:

- Reversed by this spec (Decisions 1 to 3 and Part 4): all eleven `2026-10-20-*` records; all `2026-10-21-*` records (the compiler, one file per decision, skeleton plus delta, the Outcome line, mandatory records, the title cut, the records directory, the plan's removal, which `CLAUDE.md` now states); all nineteen `2026-10-27-*` records (multi-session first, the integration branch, claims, the waiting board, the final train, amendments); the `2026-11-08-*` records about amendments, the closing lease, grafts, the plan-ref refresh, session ids on the board and `rename(2)` publishing; `2026-11-10-the-decision-extractor-passes-by-its-template-s-opening.md`; `2026-11-19-a-brainstorm-checkpoint-exists-only-where-the-spec-or-the.md` and `2026-11-19-checkpoint-tasks-run-one-at-a-time.md` (their mechanics change in Part 4).
- Evidence bars and scoping notes, which are not decisions about the product: every record whose title begins "Evidence", "The evidence bar", "The eval", "One treatment arm", "The release gates", "One spec", "This slice", "Base the release", "Defer writing-skills", "The four design sections", "The same rule applies", "The repository's own rule", "The README's cost section".
- Easy to reverse (a setting, a number or one line): the 400K window, the 200K floor, the `gate-wait` budget and sweep, the notice ceiling records, the Sphinx build staying out of the offline set, source links following the built version, the recommended-settings page, MyST, the site's directory, the per-session log file.
- Superseded or amended since: the four records the index lists as superseded, the re-read paragraph records of 2026-11-03 and 2026-11-11, the notice records other than the removal.
- Mechanisms the code explains where it stands: the tracked-job records (ESRCH, the process group, the lost-job fence), the shared completion pattern, the full commit id on the approval line, `enc`, fork mode read from `Agent` results, "it refuses or stays silent" (the comment at the top of `hooks/lib/dispatch-guard.mjs` says why), the dispatch guard's fail-open and whole-plan rules, the companion's sandbox fallbacks, the configured difftool, the editor machinery's removal.
- Not surprising: every open item gets a disposition, deferred items go to `BACKLOG.md`, the plan declares task independence, the guard holds for the whole plan, images open in the companion, communication's core principle.

Borderline deletes to raise with your human partner in the question's text, because each fails only "hard to reverse": `2026-11-03-keep-the-one-hour-prompt-cache-five-minute-caching-re-prices.md`, `2026-11-03-recommend-a-400k-auto-compact-window.md`, `2026-11-03-the-opus-alias-is-out-of-scope-by-the-human-partner-s-choice.md` (each is a setting, but each stops a suggestion that will come again), `2026-10-23-unlocked-concurrent-appends-stay-unserialized.md` and `2026-10-23-the-ledger-stays-authoritative-helpers-write-the-machine.md` (Part 4 keeps both rules, and Plan B's own record can carry them).

Check the table: `grep -c '^| 2026-' <workspace>/decision-records-prune.md` prints `127`.

- [ ] **Step 2 (controller): Ask your human partner one question**

One selection-widget question, per hyperpowers:communication's asking.md. The question carries the whole keep list (each kept record's title, one per line), the count to be deleted, the borderline deletes named above, and the path of the table for the reasons. Options, the recommended one first:

- `Keep this list (Recommended)`: delete the other records and the index, rewrite the kept ones as one paragraph each.
- `Change the list`: they name records to add or drop; apply their changes to the table and ask again with the new list.

Write the approved list to `<workspace>/decision-records-keep.txt`, one file name per line (the name only, no directory), and append the answer to the ledger in their words.

- [ ] **Step 3 (controller, or a dispatched implementer): Delete the rest and the index**

```bash
cd "$(git rev-parse --show-toplevel)"
KEEP=<workspace>/decision-records-keep.txt
for f in docs/hyperpowers/decisions/*.md; do
  if grep -Fxq -- "$(basename "$f")" "$KEEP"; then continue; fi
  git rm -q -- "$f"
done
git ls-files docs/hyperpowers/decisions
```

Expected: the last command prints exactly the paths of the kept records, and `docs/hyperpowers/decisions/README.md` is not among them.

- [ ] **Step 4 (controller, or a dispatched implementer): Rewrite each kept record, and write this spec's own record**

Each kept file keeps its name (a record is never renamed) and becomes a `# <title>` line, a blank line, and one paragraph giving the context, the choice and the reason. The `- Status:`, `- Spec:`, `- Recorded:` lines, the `## Decision` heading and the whole `## What implementation changed` section go. A `Supersedes:` line goes too; the record it named is deleted. Keep dates and "Decided by the human partner" where the record has them. Write nothing that says or implies who or what wrote the text.

Starting drafts for the ten proposed keeps (each was written from the record's own `## Decision` text and the changelog; check the facts against the file before committing, and drop the draft of any record the human partner removed from the list):

`2026-10-23-the-hook-fails-open-with-bounded-refusals.md`

```markdown
# The stop guard fails open with bounded refusals

The SDD stop guard refuses a turn end only when it reads the plan's state with confidence; anything it cannot read allows the stop and logs the reason, and after two consecutive refusals for a plan it allows the next stop, with any allow resetting the count. A fail-closed guard, which would need an explicit permit for every stop, was declined because a stale ledger or a bug in the hook would then trap the session.
```

`2026-11-05-hand-written-pages-with-drift-checks.md`

```markdown
# Site pages are hand-written, with drift checks

Every page under `docs/site/` is written by hand in MyST. An offline check fails on a missing or orphan skill page, an unlisted page, or a skill page missing a template section, and each page records a digest over its declared sources (the whole skill directory plus anything else it describes); a stale digest is a warning until release, when it fails. Generating each skill's facts from `SKILL.md` was rejected because sixteen skills do not justify a parser and the generated text would read as written for agents; a digest of `SKILL.md` alone was rejected because supporting files and scripts change behaviour too.
```

`2026-11-05-no-dollar-figures-and-no-organization-details-percentages.md`

```markdown
# No dollar figures and no organization details in committed files

Committed files and commit messages carry no dollar amounts and no details of the human partner's organization; percentages are allowed. The human partner set the rule on 2026-11-05. It is enforced by the docs check over `docs/site/` and by a dollar-amount scan of every staged diff and commit message. A figure that reaches a pushed commit can only be removed by rewriting history, so cost findings are reported as ratios.
```

`2026-11-10-a-pretooluse-dispatch-guard-enforces-the-foreground-rule.md`

```markdown
# A PreToolUse hook enforces foreground dispatch in SDD

On Claude Code an SDD controller that dispatches a subagent in the background, or resumes one with `SendMessage`, ends its turn while the subagent works, and an editor such as Zed then shows the session idle. A PreToolUse hook refuses those two calls while the session has a plan ledger, at the moment the controller makes them. Stronger skill text was rejected because it depends on the controller following text after a compaction, which is where the field showed the failure; a stop-guard refusal was rejected because by then the subagent already runs in the background and a refusal only produces polling.
```

`2026-11-11-sdd-s-skill-md-becomes-a-controller-under-19-000-characters.md`

```markdown
# SDD's SKILL.md is a controller under 19,000 characters, with its steps in sibling files

Claude Code re-attaches a skill cut to its first 20,000 characters after a compaction. At a 100,000-token window, the floor the human partner set on 2026-11-12, re-reading the whole 76,445-character skill put the context back at the compaction threshold, and released 6.18.1 failed 10 of 10 runs of `sdd-compaction-reread`. `SKILL.md` therefore holds only the controller and a step table, under 19,000 characters so it comes back whole, and each step's text is in its own file, read only when that step runs; the controller finished 10 of 10. Rejected: phase modules with the phase recorded in the ledger, which add state that can go stale; a short recovery document, a second copy that drifts; and supporting only windows of 200,000 tokens or more.
```

`2026-11-11-the-notice-comes-out-of-hooks-session-start-and-the-notice.md`

```markdown
# No re-read notice at session start after a compaction

A `hooks/session-start` notice telling a compacted session to re-read its skill was built and measured. With it the SDD controller finished 5 of 10 runs at the 100,000-token window, every failure stopping in the finishing step, against 10 of 10 for the controller alone. The human partner ruled the notice off any release (2026-11-12) and had it removed (2026-11-13). A later design that wants such a notice has to beat that measurement first.
```

`2026-11-19-a-choice-is-asked-with-the-harness-s-selection-widget-after.md`

```markdown
# Choices are asked through the harness's selection widget

A choice put to the human partner goes through the harness's selection widget (AskUserQuestion in Claude Code), with the recommended option first and labelled "(Recommended)" and each option restating its consequence in one line, because the widget may be all they see while it is open. A numbered list is used only on a harness without a widget. Leaving the widget to brainstorming and SDD setup was rejected because the numbered menus elsewhere were what the human partner had asked to change. Decided by the human partner, 2026-11-19.
```

`2026-11-19-large-work-is-one-spec-in-parts-and-one-plan-in-stages.md`

```markdown
# Large work is one spec in parts and one plan in stages

The skills used to give each sub-project of a large request its own spec, plan and implementation cycle. Brainstorming now decomposes a large request into parts of one spec, and writing-plans writes one plan with `## Stage N: <name>` headings and tasks numbered across the plan, which SDD runs start to finish. Separate plans remain for when the human partner asks for them. Per-sub-project cycles were what the human partner asked to end (2026-11-19).
```

`2026-11-19-the-asking-and-showing-rules-live-in-the-communication-skill.md`

```markdown
# Asking and showing rules live in the communication skill

The rules for asking the human partner a question and for showing them a file or a diff are owned by the communication skill: the core rules in its `SKILL.md`, the detail in `asking.md` and `showing.md` beside it. Eleven skills already carried a REQUIRED SUB-SKILL line for communication, and such lines bound in 14 of 15 eval sessions where prose pointers bound in 0 of 15. A separate interface skill was rejected because it needs a second required line in eleven skills and its own trigger evals; rules repeated at each decision point were rejected because the copies would drift. Decided by the human partner, 2026-11-19.
```

`2026-11-25-a-diff-longer-than-40-lines-is-reported-not-opened-show-diff.md`

```markdown
# A diff longer than 40 lines is reported, not opened

`show diff` prints a diff of 40 lines or fewer inline. A longer one is reported as a `stat=` summary and one `path=` line per changed file, which the message carries with a sentence on what changed; the diff itself is never pasted. The design of 2026-11-19 opened long diffs in a browser viewer and was reversed six days later: a probe showed that a silent editor launch makes the agent claim a viewer opened when none did. A `git difftool` the human partner configured themselves still runs, because configuring one is an explicit request. Decided by the human partner, 2026-11-25.
```

Then write the record for this spec's Decision 3, which reverses `2026-10-21-one-file-per-decision.md` (deleted in Step 3) and passes the bar itself. Create `docs/hyperpowers/decisions/2026-11-30-decision-records-are-written-at-decision-time.md`:

```markdown
# Decision records are written at decision time and deleted on reversal

Records used to be compiled at finish from every item of a spec's `## Decisions` list: 128 in five weeks, 31 of them saying no change or nothing recorded, and 28 fixes went into the compiler. A record is now written by the design session, only for a decision that is hard to reverse, surprising without context and the result of a real trade-off, as one paragraph, and the session that reverses the decision deletes the record; the directory listing is the index. Dropping records and relying on frozen specs was rejected because a design session would then read whole specs to find the few constraints that matter. Decided by the human partner, 2026-11-30.
```

Check the form of every file:

```bash
for f in docs/hyperpowers/decisions/*.md; do
  n=$(grep -c '' "$f"); h=$(grep -c '^#' "$f")
  if [ "$n" -eq 3 ] && [ "$h" -eq 1 ] && [ "$(sed -n 2p "$f")" = "" ]; then echo "ok $f"; else echo "BAD $f (lines=$n headings=$h)"; fi
done
grep -rn "Status:\|Recorded:\|Supersedes:\|by a subagent" docs/hyperpowers/decisions
```

Expected: one `ok` line per file and no `BAD` line; the `grep` prints nothing.

- [ ] **Step 5 (controller, or a dispatched implementer): Verify and commit**

Run: `bash tests/docs/docs-check.sh`
Expected: `docs-check: OK` (stale-digest warnings are expected; site pages still link the deleted `README.md` until Task 17).

Run: `bash tests/claude-code/test-docs-allowlist.sh`
Expected: exit 0.

Run: `bash tests/run-quick.sh`
Expected: one `PASS` line per suite, then `run-quick: 48 suites, 0 failed`, exit 0. With no range the script reads every change on the branch since `main`, so it selects more than this task's own files do: the 48 are the suites Tasks 1 to 15 selected, and this task's files add none. The selection includes `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes, so run the command through `wait-exit` or give it a long timeout. `bash tests/run-quick.sh --list` prints the selection without running it; it must not name `tests/run-offline.sh`, which would mean the map no longer covers a changed path.

```bash
git add -A docs/hyperpowers/decisions
git status --short
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: only paths under `docs/hyperpowers/decisions/` are staged; `hits: 0`.

Commit with this message, the two counts filled in from `git diff --cached --name-status | grep -c '^D'` (deleted, which includes `README.md`) and `git ls-files docs/hyperpowers/decisions | wc -l` (kept, which includes the new record):

```bash
git commit -m "docs(decisions): prune the records to those that pass the three-part bar" -m "<D> files are deleted (the records that fail the bar, and the generated README.md index) and <K> remain, each one paragraph under a title. The Supersedes: line at docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md line 73 names an unrelated record; it is left as it is because the spec is frozen, and the record it names is gone."
```

### Task 17: Documentation for the new record practice

**Risk tier:** standard — documentation across several files; every replacement text is in this task

**Depends on:** Task 15, Task 16

**Files:**
- Modify: `CLAUDE.md` (the "Planning and Spec Docs Are Tracked Here" section only)
- Modify: `docs/site/advanced/decision-records.md` (whole page)
- Modify: `docs/site/skills/finishing-a-development-branch.md`
- Modify: `docs/site/skills/subagent-driven-development.md`
- Modify: `docs/site/advanced/sdd-internals.md`
- Modify: `docs/site/advanced/testing-skills.md`
- Modify: `docs/site/superpowers.md`, `docs/site/workflow.md`, `docs/site/first-session.md`, `docs/site/skills/index.md`, `docs/site/skills/communication.md`
- Modify: the fourteen other pages under `docs/site/skills/` that carry the index sentence (Step 5's loop)

**Interfaces:**
- Consumes: the skill text Tasks 14 and 15 wrote; the directory Task 16 left
- Produces: nothing

Notes:
- `CLAUDE.md` is also edited by Task 13 (the `docs/site/` rule under "Making Changes in This Fork"). This task touches only the section named above. `AGENTS.md` is a symbolic link to `CLAUDE.md`; do not edit or stage it separately.
- `docs/site/skills/finishing-a-development-branch.md` and `docs/site/skills/subagent-driven-development.md` were also edited by Task 12, and both of its additions stay. In the finishing page it is the sentence that begins `When subagent-driven-development hands off a `Full suite: green at <sha>` line`, which sits in the Step 1 paragraph between the two spans F4 replaces. In the SDD page it is the paragraph that begins `**Full suite.**`, above `**Finish.**`. Anchors below are sentences about the records only.
- Leave every `source-digest:` line as it is; Task 18 refreshes them. Where this task changes a page's `sources:` line (F12, and the decision-records page), the digest line still stays as it is.
- Prose rules for these pages: plain words, no em dashes, no dollar amounts.

- [ ] **Step 1: `CLAUDE.md`**

Replace the section from the line `## Planning and Spec Docs Are Tracked Here` through the line before `## What Stays Out of Core Skills` with:

```markdown
## Planning and Spec Docs Are Tracked Here

**This repo commits its `docs/hyperpowers/` specs, decision records, and eval-evidence notes alongside the work they describe, and its plans while the work is in flight.** The skills are the product here, and the reasoning behind each one is part of it. `docs/hyperpowers/specs/` records why a skill is shaped the way it is, each spec with its own `## Decisions` list; `docs/hyperpowers/decisions/` holds a short record for each decision that is hard to reverse, surprising without context and the result of a real trade-off, and a design session reads that directory first; the dated eval-evidence notes record what was measured. Losing that leaves behavior-shaping prose with no argument attached, which is exactly what "Skill Changes Require Evaluation" below is trying to prevent.

Practical consequences:

- Commit new specs and plans alongside the work they describe, or in their own docs commit. They are not scratch.
- A decision record is a title and one paragraph (the context, the choice, the reason) in `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md`. The design session writes it when the decision is made and commits it with the spec. A decision that fails any of the three tests gets no record. Nothing generates records and there is no index file: the directory listing is the index.
- The session that reverses a decision deletes its record in the same commit, and writes a new one if the new decision passes the bar. A record is never renamed after it is committed.
- A plan leaves the tree at finish: the finishing skill removes it with `git rm` in a commit of its own (git history keeps it). A spec stays, and is not edited once its work has finished.
- `docs/hyperpowers/.gitignore` is an allowlist: only `specs/`, `plans/`, `decisions/`, and the top-level evidence notes (`*.md`, `*.tsv`) are committed from that directory. Run artifacts, probes, and review output go to the evals repository (see "Eval harness" below) or the SDD workspace, never here.
- **`evals/` is a different story.** It is gitignored here because it is a separate clone of [hyperpowers-evals](https://github.com/scott-arne/hyperpowers-evals/), not a submodule. Scenario and harness work gets committed *in that repo*, never in this one. See "Eval harness" below.

```

(The block ends with one blank line before `## What Stays Out of Core Skills`.)

- [ ] **Step 2: `docs/site/advanced/decision-records.md`**

Replace the whole file with the text below, except the `source-digest:` line: keep the value the file has now. The value shown is the one Task 12 recorded; if the file holds another, the file's value stays. The example record on the page is the stop-guard record, because `docs-check` fails a site page that holds the word for a currency amount, which the title of another kept record does.

````markdown
---
sources: skills/brainstorming/SKILL.md skills/finishing-a-development-branch skills/writing-plans/SKILL.md skills/subagent-driven-development/checkpoint.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
source-digest: 9880adf55847
---
# How decision records are made

This page covers which design decisions get a record, what a record looks like, who writes and deletes it, and what happens to the plan and the spec when a branch is finished.

## Where decisions are written first

Every architectural design ends in a spec, and the brainstorming skill requires the spec to carry a `## Decisions` section. The section holds one top-level list item per decision. Each item opens with a bold title and states what was chosen, what was rejected, and why. That list is the spec's own, and nothing compiles it or copies it.

The list is append-only once a plan is running. A checkpoint task in a staged plan appends the decisions its stage's design made after the last item. A plan paragraph that changes one of the spec's decisions during execution names it as `Correction (<date>), decision <N> (<title>):`, so a later reader of the spec can find the change.

## Which decisions get a record

Most decisions stay in their spec and nowhere else. A decision gets a record only when all three of these hold:

- It is hard to reverse. Changing it back would cost real work, such as a measured campaign or the rework of many files.
- It is surprising without context. Someone reading the repository later would wonder why it is this way.
- It is the result of a real trade-off. An alternative was weighed and rejected for a stated reason.

A decision that is easy to reverse needs no record, because it can simply be reversed. One that surprises nobody needs none, because nobody will ask. One with no real alternative has nothing to say beyond what the code already shows.

## What a record looks like

A record is one file in the `decisions/` directory beside the specs directory, which is `docs/hyperpowers/decisions/` by default. Its name is the date and a slug of the title, `YYYY-MM-DD-<slug>.md`. If the name is taken, the slug gains a distinguishing word. A record is never renamed after it is committed.

The file holds a title and one paragraph that gives the context, the choice, and the reason:

```text
# The stop guard fails open with bounded refusals

The SDD stop guard refuses a turn end only when it reads the plan's state
with confidence; anything it cannot read allows the stop and logs the
reason. ...
```

The brainstorming session writes the record when the decision is made and commits it with the spec.

## How records are read

Before it designs anything, brainstorming reads every file in the decisions directory when the directory exists. Each record is a constraint on the new design. There is no index file and no status field: the directory listing is the index, and every record in it is current.

## Reversing a decision

A design that reverses a recorded decision is architectural work and gets a spec. The session that reverses the decision deletes the old record in the same commit, and writes a new record if the new decision passes the three tests. Git history keeps the deleted record. Nothing marks a record as superseded.

## What happens to the plan and the spec

The finishing skill removes the plan from the tree once the full test suite is green, with `git rm`, in a commit of its own on the feature branch before any merge or push. Git history keeps the plan. The spec stays in the tree and is not edited once its work has finished. The steps are on the {doc}`../skills/finishing-a-development-branch` page.

## Why it works this way

Through release 6.20.0 a script compiled one record from every item of a spec's `## Decisions` list when a branch was finished, with notes drafted by a background subagent and a generated index. An audit of five weeks of use counted 128 records, 31 of which said that nothing had changed, and found that individual records were rarely opened. The practice on this page replaced it: fewer records, each short enough to read, written by the session that made the decision. The design is in {source}`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`, Decision 3 and Part 3.
````

- [ ] **Step 3: `docs/site/skills/finishing-a-development-branch.md`**

Twelve edits. Each quotes current text and gives its replacement.

F1, the opening sentence. Replace `it gets your decision on every open item, records the branch's design decisions, runs the tests, shows you a short menu` with `it gets your decision on every open item, runs the tests, removes the finished plan from the tree, shows you a short menu`.

F2, the card. Replace `**Harness notes:** the decision extractor needs a tracked background subagent; without one the skill compiles records without notes and says so` with `**Harness notes:** the menus are asked through the harness's selection widget, and shown as numbered lists where there is none`.

F3. Replace `settle open items, record decisions and verify tests, detect the environment` with `settle open items, verify tests and remove the plan, detect the environment`.

F4, the Step 1 paragraph. Replace from `**1. Record decisions and verify tests.** If the branch implements a spec,` through `notes where each decision's implementation differed from the spec. While that runs, it runs the full test suite` with:

```
**1. Verify tests and remove the plan.** The agent first finds the plan and the spec, and confirms the branch's fork point with you if it is not already known. It then runs the full test suite
```

In the same paragraph, replace from `If tests fail, it stops the extractor, reports the failures, compiles nothing, and shows no menu.` through the paragraph's last words `and the lease commands below need those paths.` with:

```
If tests fail, it reports the failures, leaves the plan in place, and shows no menu. If they pass, it removes the plan file with `git rm` and commits that removal alone on the branch, so the plan leaves the tree before any merge or push and git history keeps it. It never forces the removal: when the plan has uncommitted edits it shows you the refusal and asks. Work with no plan has nothing to remove, and this step is only the test run. When the hand-off names a plan workspace (SDD), the agent first records where the plan's repository and plan path are, because the removal deletes the plan file and Step 6 can remove the worktree, and the lease commands below need those paths.
```

F5, the Step 4 paragraph. Replace from `When records were staged, the agent reports the staged diff with` through `and nothing is committed until every proposal has an answer.` with:

```
When Step 1 removed the plan, the options question says so in one sentence: the plan's path, the commit that removed it, and that git history keeps it.
```

In the same paragraph, replace `Approval leads to one records commit. The menu is asked through the widget` with `The menu is asked through the widget`.

F6, the "Why it exists" paragraph. Replace from `And records written after the merge are too late,` through the paragraph's end (`...2026-10-21-decision-records-design.md`.) with:

```
And the plan's removal rides the branch, so the tree that is merged or pushed no longer carries a finished plan. How design decisions are recorded is on the {doc}`../advanced/decision-records` page.
```

F7, Pros. Delete the bullet that begins `- You are shown what the records commit changes,`. Replace the bullet `- The records and the plan's removal arrive as a single commit on the branch, so a later design session can read why each decision was made.` with `- A finished plan leaves the tree in a commit of its own, so the branch you merge carries the code and the spec, and git history keeps the plan.`

F8, Cons and costs. Delete the bullet that begins `- Step 1 adds a serial step for any branch with a spec:` and the bullet that begins `- The extractor runs only where the harness has a tracked background subagent.` Replace `the fork point, which plan applies, a legacy spec's decisions list, and each extractor proposal. A branch` with `the fork point and which plan applies. A branch`. Replace the bullet that begins `- The compiler stages files in your repository` with `- The plan file is deleted from the tree at finish. It stays in git history, so reading it later means `git show` on the commit before its removal.` Four bullets remain under the heading.

F9, Skipping or overriding. Replace `To skip the records for a branch, tell the agent when it offers that line, in your own words; the skill then runs the compiler's undo and goes on to your chosen option. To choose differently from the menu, say so after the diff is shown.` with `The plan's removal has no switch: git history keeps the plan, and `git show <removal commit>^:<plan path>` prints it. To choose differently from the menu, say so when it is shown.`

F10, Works with. Replace `with each menu option's wording kept, and its `show diff` reports the records diff.` with `with each menu option's wording kept.`

F11, Under the hood. Delete the two bullets that begin `- {source}`skills/finishing-a-development-branch/scripts/decisions-compile`` and `- {source}`skills/finishing-a-development-branch/decision-notes-prompt.md``. Replace `supplies the per-finish scratch directory that holds the extractor's output and the list of paths to commit.` with `supplies the per-finish scratch directory that holds the suite's log and exit file.` (Task 12 did not touch that bullet.)

F12, the `sources:` line. Replace its last entry ` docs/hyperpowers/specs/2026-10-21-decision-records-design.md` with ` docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`.

- [ ] **Step 4: The other pages with their own wording**

`docs/site/skills/subagent-driven-development.md`:
- Replace `, commits the spec, and appends a refreshed `Decisions listing:` block to the ledger.` with `, and commits the spec.`
- Delete the sentence ` When the plan has a spec, the controller also dispatches a background extractor that drafts notes for the decision records.` (the last sentence of the `**Final review.**` paragraph).
- Replace `The controller copies the ledger's newest `Decisions listing:` block, the newest extractor line, every `open item:` answer` with `The controller copies every `open item:` answer`.
- Replace `closes the run and compiles the decision records.` with `closes the run and removes the finished plan from the tree.`

`docs/site/advanced/sdd-internals.md`:
- Delete the whole bullet that begins `- A `Decisions listing:` block and a `Decision extractor:` line when the plan has a spec.`
- Delete the sentence `The decision extractor's background dispatch passes; the hook recognizes it by the template's opening sentence. ` (with its trailing space).
- Delete the paragraph `The skill also covers a decision extractor, a background subagent that drafts notes for the decision records. The controller records its task id and output path in the ledger before any other call, because after a compaction that line is the only record of them.` and the blank line after it.

`docs/site/advanced/testing-skills.md`: replace `the subagent-driven-development helpers, the decision compiler, the communication skill's` with `the subagent-driven-development helpers, the communication skill's`.

`docs/site/superpowers.md`: replace the bullet

```
- **Decision records.** The repository commits specs and decision records compiled from each spec's `## Decisions` list when work finishes. The index is {source}`docs/hyperpowers/decisions/README.md`.
```

with

```
- **Decision records.** The repository commits its specs, and a one-paragraph record for each decision that is hard to reverse, surprising without context and the result of a real trade-off. The records are in `docs/hyperpowers/decisions/`, and {doc}`advanced/decision-records` describes them.
```

`docs/site/workflow.md`: replace `Records decisions, runs the tests, offers merge, pull request, or keep` with `Runs the tests, removes the finished plan, offers merge, pull request, or keep`.

`docs/site/first-session.md`: replace `records the spec's decisions, runs the tests, and offers three outcomes` with `runs the tests, removes the finished plan from the tree, and offers three outcomes`.

`docs/site/skills/index.md`: replace `Records the branch decisions, runs the tests, offers merge, pull request, or keep,` with `Runs the tests, removes the finished plan, offers merge, pull request, or keep,`.

`docs/site/skills/communication.md`: replace `requires it for the test-failure report and the PR description, asks each open item and the branch-action menu through the widget, and reports the decision-records diff with `show diff`.` with `requires it for the test-failure report and the PR description, and asks each open item and the branch-action menu through the widget.`

- [ ] **Step 5: The index sentence on the skill pages**

Fourteen skill pages still say the records "are indexed in" the deleted `README.md` (Task 14 fixed brainstorming's page and Step 3 fixed finishing's). One replacement covers them:

```bash
for f in docs/site/skills/*.md; do
  LC_ALL=C sed -i '' 's|indexed in {source}`docs/hyperpowers/decisions/README.md`|kept in `docs/hyperpowers/decisions/` and described in {doc}`../advanced/decision-records`|' "$f"
done
git diff --stat -- docs/site/skills | tail -1
grep -rn "decisions/README.md\|decisions-compile\|decision-notes\|extractor\|Decisions listing\|Outcome line\|records commit" docs/site --include='*.md' | grep -v '^docs/site/_build/'
```

Expected: the `grep` prints nothing. The pages the loop changes are `communication`, `dispatching-parallel-agents`, `executing-plans`, `optimizing-performance`, `profiling-performance`, `receiving-code-review`, `requesting-code-review`, `subagent-driven-development`, `systematic-debugging`, `test-driven-development`, `using-git-worktrees`, `using-hyperpowers`, `writing-plans` and `writing-skills`.

- [ ] **Step 6: Verify**

Run: `bash tests/docs/docs-check.sh`
Expected: `docs-check: OK`, with stale-digest warnings and no `FAIL:` line (in particular no `sources:` failure for `docs/site/advanced/decision-records.md`: every path on its new `sources:` line is tracked, and no `structure:` failure for the finishing page: its eight headings are untouched and four list items remain under "Cons and costs").

Run: `bash tests/docs/test-docs-check.sh` and `bash tests/docs/test-docs-skills.sh`
Expected: exit 0 each.

Run: `npm run docs:build`
Expected: the build ends without a warning (it fails on any warning; this catches a broken `{doc}` target). It needs `uv` and network access for the first run; if it cannot run in this environment, say so in the report and do not claim it passed.

Run: `bash tests/run-quick.sh`
Expected: one `PASS` line per suite, then `run-quick: 48 suites, 0 failed`, exit 0. With no range the script reads every change on the branch since `main`, so it selects more than this task's own files do: the 48 are the suites Tasks 1 to 15 selected, and this task's files add none. The selection includes `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes, so run the command through `wait-exit` or give it a long timeout. `bash tests/run-quick.sh --list` prints the selection without running it; it must not name `tests/run-offline.sh`, which would mean the map no longer covers a changed path.

- [ ] **Step 7: Commit**

```bash
git add CLAUDE.md docs/site
git status --short
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: only `CLAUDE.md` and files under `docs/site/` are staged (nothing under `docs/site/_build/`, which is ignored); `hits: 0`.

```bash
git commit -m "docs: describe decision records written at decision time"
```

### Task 18: Plan A close-out

**Risk tier:** standard — release notes, backlog edits and a digest refresh across every site page

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6, Task 7, Task 8, Task 9, Task 10, Task 11, Task 12, Task 13, Task 14, Task 15, Task 16, Task 17

**Files:**
- Modify: `CHANGELOG.md`
- Modify: `BACKLOG.md`
- Modify: every page under `docs/site/` whose `source-digest:` line is stale (the line is rewritten by `docs-check.sh --refresh`, after a re-read)

**Interfaces:**
- Consumes: `bash tests/docs/docs-check.sh --refresh` (rewrites every stale `source-digest:` line) and `bash tests/docs/docs-check.sh --release` (fails on any stale digest), from Task 13; `tests/docs/test-changelog-version.sh` from Task 2, which allows a `## Unreleased` heading above the newest versioned heading; `tests/run-quick.sh` from Task 11
- Produces: a `## Unreleased` section at the top of `CHANGELOG.md` that the release step renames

The version bump, the tag and the plugin-worktree move are not in this task. They happen in the release step after the final review, which is the finishing skill's version bump with `vrzn`. That step renames the `## Unreleased` heading to the new version heading with its date (`## X.Y.Z (YYYY-MM-DD)`) in the release commit, and refreshes the site digests once more, because `vrzn` rewrites the plugin manifests that two site pages list as sources (`bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release`, as `docs/testing.md` says after Task 13). Until the bump, Task 2's changelog check passes with the `## Unreleased` heading in place; after the bump it fails until the heading is renamed.

The full offline suite is not run in this task. It runs once for the whole plan, after the final review, by the SDD controller or the finishing skill.

- [ ] **Step 1: `CHANGELOG.md`**

The file's form is one `## X.Y.Z (YYYY-MM-DD)` heading per release, newest first, an optional opening sentence, then bullets that open with a bold sentence (`CHANGELOG.md:5-13`). Insert this section directly above the newest version heading (`## 6.20.0 (...)`, which Task 2 added), with one blank line between sections:

```markdown
## Unreleased

An audit of this repository's own workflow since 6.15.0 found it correct and slow. This release is the first of three under `docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`: corrections, a quick test set, and a smaller decision-record practice.

- **A decision record is written when the decision is made, and only when it earns one.** Brainstorming writes a record for a decision that is hard to reverse, surprising without context and the result of a real trade-off: a title and one paragraph in `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md`, committed with the spec. The session that reverses a decision deletes its record. Brainstorming reads the directory before designing; there is no index file.
- **The decision compiler is removed.** `decisions-compile`, its suite, the extractor's prompt template, finishing's records step with its proposal questions, SDD's decisions listing and extractor dispatch, and the dispatch guard's exemption for the extractor are gone. The spec's `## Decisions` list stays as the spec's own, and no Outcome line is written into a spec.
- **Finishing removes the plan in a commit of its own.** Once the full suite is green, Step 1 removes the plan file with `git rm` and commits `docs: remove finished plan <name>` before the menu. It never forces the removal.
- **The existing records were pruned once.** Each was classified against the three tests; those that pass were rewritten as one paragraph, and the rest were deleted with the generated index. Git history keeps them.
- **A quick test set.** `tests/run-quick.sh` runs shell lint, frontmatter, packaging and the size test, plus the suites `tests/quick-map.tsv` selects for the changed paths, in parallel, with one pass or fail line per suite. Any doubt (an unmatched path, a map line that does not parse, a suite that is not a file, a range git cannot resolve) runs the full offline set. SDD's implementer and reviewer templates name it as the per-task check, and the full offline suite runs once, at finish, through `tracked-job`.
- **A stale site digest warns until release.** `docs-check` reports a stale `source-digest:` as a warning in ordinary runs and fails on it with `--release`; the release step refreshes every digest. Re-reading a page when its sources change is still the rule.
- **A size test for skills.** `tests/skill-size/test-skill-size.sh` fails any `SKILL.md` of 20,000 bytes or more, the length Claude Code re-attaches after a compaction. Finishing, writing-skills and brainstorming are listed exceptions, and an exception that drops under the limit fails until it is taken off the list.
- **Shell rules in the subagent prompt templates.** The implementer, reviewer and fix templates carry one short block for mistakes subagents repeat: no `echo ====` separators, wait with `wait-exit` or `tracked-job wait`, scratch files go in the plan workspace, `rm` on a variable path uses `"${VAR:?}"`, and a deferred tool's schema is loaded before the tool is called.
- **`task-brief` refuses a brief whose code fence never closes.** Ported from upstream Superpowers 7.0.2.
- **Upstream text.** test-driven-development gains the paragraph that the project's suite defines green, with one added clause for a project that names a quick check for a task; the code-reviewer prompt gains "The spec is a vision document" and the "Declined to judge" list. Both from upstream Superpowers 7.0.2.
- **The debugging example no longer prints a secret's value.** systematic-debugging's diagnostic example reports whether the variable is set, as upstream's corrected example does.
- **The dispatch guard's hook timeout is 30 seconds.** It was 10.
- **The changelog is checked against the version.** A check under `tests/docs` fails when the newest version heading in this file differs from the version `vrzn` manages; 6.20.0 was tagged without an entry, which is now added below.
```

- [ ] **Step 2: Confirm the changelog check accepts the section**

Run: `bash tests/docs/test-changelog-version.sh`
Expected: `STATUS: PASSED`. The check compares the first versioned heading (`## 6.20.0 (2026-11-26)`) with the version every manifest in `vrzn.toml` carries, and it allows the `## Unreleased` heading above it. Do not rename the heading to a version here: the manifests still carry 6.20.0, so a version heading would fail the same check until the bump.

- [ ] **Step 3: `BACKLOG.md`**

Delete the whole entry headed `# Decision records say "by a subagent" (2026-11-19)`: from that heading through the blank line before `# 2026-11-24: Attribute the b1 router sentinel drop`. The compiler that wrote the phrase is gone.

In the entry headed `# 2026-11-24: show and finishing edge cases needing a probe`, the second sentence is about the skip-records path, which no longer exists. Replace the heading with `# 2026-11-24: show edge case needing a probe` and delete the sentence

```
 In finishing-a-development-branch, the skip-records path runs the chosen branch option before the show-companion cleanup paragraph; the daily sweep removes the leftover screen.
```

(with its leading space). The `Source:` line of that entry stays.

In the entry headed `# 2026-11-24: Re-measure the usability fix wave at the final head`, replace

```
Re-run sdd-final-settles-open-items, sdd-checkpoint-amends-and-continues, show-screenshot-companion and finish-records-diff-viewer at the final head
```

with

```
Re-run sdd-final-settles-open-items, sdd-checkpoint-amends-and-continues and show-screenshot-companion at the final head
```

(the records diff that the fourth scenario measured is no longer shown). Change no other entry: the parallel-development entry and the Out-of-scope entries are Part 8's, in Plan C.

- [ ] **Step 4: Re-read the stale site pages and refresh every digest**

List the stale pages:

Run: `bash tests/docs/docs-check.sh`
Expected: `docs-check: OK (<n> stale digest warning(s); run with --refresh at release)`, with one `WARN: digest:` line per page whose sources changed since Task 13.

For each page a warning names, re-read it against the sources that changed (`git diff "$(git merge-base main HEAD)"..HEAD --stat -- <the paths on its sources: line>` shows which) and fix any statement that is no longer true. Tasks 1 to 17 fixed the pages they knew of; this pass is for what they missed. A fix is an edit to the page's text, in this task. Do not edit a `source-digest:` line by hand.

Then refresh the digests with the option Task 13 added:

Run: `bash tests/docs/docs-check.sh --refresh`
Expected: one `refreshed: <page> <old> -> <new>` line per stale page, then `docs-check: refreshed <n> digest(s)`, with the same `<n>` as the warning count above.

Run: `bash tests/docs/docs-check.sh --release`
Expected: `docs-check: OK` with no `WARN:` and no `FAIL:` line.

Run: `git diff --stat -- docs/site | tail -1`
Expected: only pages under `docs/site/`; each refreshed page shows its one `source-digest:` line changed, plus any text fix from the re-read.

- [ ] **Step 5: Run the checks**

Run: `bash tests/run-quick.sh --list`
Expected: 48 lines, each a path under `tests/`, the same 48 suites Tasks 15 to 17 ran. No line names `tests/run-offline.sh`: that line would mean a path this plan changed has no rule in `tests/quick-map.tsv`, and the fix is a rule in the map, in this task.

Run: `bash tests/run-quick.sh`
Expected: one `PASS` line per suite, then `run-quick: 48 suites, 0 failed`, exit 0. One of the 48 is `tests/claude-code/test-sdd-dir-path.sh`, which runs for several minutes: run the command through `wait-exit` or give it a long timeout.

Do not run `bash tests/run-offline.sh` here. The full offline suite runs once for the whole plan, after the final review.

- [ ] **Step 6: Commit**

```bash
git add CHANGELOG.md BACKLOG.md docs/site
git status --short
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
```

Expected: only `CHANGELOG.md`, `BACKLOG.md` and pages under `docs/site/` are staged; `hits: 0`.

Run: `git diff --cached | grep -n '\$[0-9]'`
Expected: no output.

```bash
git commit -m "docs: changelog, backlog and site digests for the audit remediation's first plan"
```

---

## After the Finish: Release

**Run by:** the controller, with your human partner, after the finishing skill has integrated the branch. This is not a dispatched task: it runs after the final review and the finish, on the branch the work was integrated into (`main` when your human partner chose a local merge). Treat it as high risk: it writes the version every harness reads and moves the plugin the next session loads.

If your human partner chose a pull request or to keep the branch, stop here and tell them the release waits for the merge.

- [ ] **Step 1: Confirm the starting state**

Run: `git branch --show-current`, then `git status --short`, then `vrzn get`
Expected: `main`; no output; one version, the same in all six manifests.

- [ ] **Step 2: Bump the version**

Run: `vrzn bump minor -y`, then `vrzn get`
Expected: the six manifests and `package.json` agree on the new version. Plan A adds a feature (`tests/run-quick.sh`) and removes one (`decisions-compile`), so the bump is minor. Call the new version `<version>` below and read it from `vrzn get`; do not type it from memory.

- [ ] **Step 3: Name the changelog section**

In `CHANGELOG.md`, replace the line `## Unreleased` with `## <version> (<today as YYYY-MM-DD>)`, the form of the heading below it.

Run: `bash tests/docs/test-changelog-version.sh`
Expected: PASS, with the newest heading equal to `<version>`.

- [ ] **Step 4: Refresh the site digests and run the release check**

The manifests are sources of two site pages, so the bump makes their digests stale.

Run: `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release`
Expected: the refresh names the pages it rewrote; the release check ends OK with no warning.

- [ ] **Step 5: Show the change and commit**

Run: `git add -A CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site`, then `bash skills/communication/scripts/show diff --cached`, and report what it prints to your human partner as that skill describes. Then:

```bash
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "chore: release <version>"
```

Expected: `hits: 0` before the commit. The message is that one line.

- [ ] **Step 6: Tag**

Run: `git tag v<version>`, then `git tag -l "v<version>" -n1`
Expected: the tag exists and points at the release commit. Earlier release tags are lightweight tags; this one is too.

- [ ] **Step 7: Move the installed plugin to the tag**

Run, with the Bash sandbox off because the sandbox cannot write a worktree's git state: `git -C .worktrees/plugin-install checkout --detach v<version>`, then `git -C .worktrees/plugin-install log --oneline -1` and `ls .worktrees/plugin-install`
Expected: the worktree is at the release commit, and `docs/` is absent from the listing (the worktree is a sparse checkout that leaves it out).

Tell your human partner the plugin is at `v<version>` and that `/reload-plugins`, or a new session, loads it. Plan B is written in a session that has loaded it.

- [ ] **Step 8: Hand back**

Report the version, the release commit, the tag, that the plugin worktree moved, and that nothing was pushed in this repository or in `evals/`.
