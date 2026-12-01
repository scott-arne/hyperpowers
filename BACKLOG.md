# Backgrounding and TODO Lists (2026-10-13)

I use Zed as one of my primary editors and I see that often it appears that SDD within hyperpowers causes Zed to look like nothing is happening (i.e. there is no longer an indicator by the task). This can be confusing and the user will often ask to "resume" when the task is running. Please investigate and address this.

Status (2026-11-16): fixed across 6.17.0 to 6.18.1 (the SDD stop guard and the dispatch guard keep the turn open while work runs).

# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-11-16): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) and the question relay are still deferred; see the parallel-development spec's deferred items.

# Stale brokers

I sometimes get asked to rename stale brokers. Can we allow this through permissions? Is there a risk to doing this that might be unacceptable?

e.g.
mv ~/.claude/plugins/data/codex-openai-codex/state/predict-before-structure-6ad0890d6c0327f3/broker.json ~/.claude/plugins/data/codex-openai-codex/state/predict-before-structure-6ad0890d6c0327f3/broker.json.stale-$(date +%s)

Status (2026-11-16): answered, do not allow the rename. Renaming a live broker record orphans its broker and its jobs. 1669b4a3 and the 6.19.0 companion-sandbox fix remove the cause: the prompt came from companion calls running inside the Bash sandbox, which misread a live broker as stale.

# User Questions (2026-11-12)

Now when the user is posed a question when using hyperpowers in Zed, it looks as if it is still busy. It should show a dot indicator to indicate there's a message for the user.

Status (2026-11-16): closed, not a hyperpowers problem. Investigated with Fable 5.2: Zed's dot does not signal a question to the user; it means something else. Next steps are outside this repo: update Zed, and file an issue with the Zed developers.

# 2026-11-24: Attribute the b1 router sentinel drop

The brainstorming-router-escalates-b1-userid-param sentinel read 3/20 against a control of 9/20 in the usability plan's Stage 3 (bar 9; Stage 1 had passed 8/10 against 7/10). Every failure took the bounded path after the grader picked the agent's recommended option, and the control is also below its record of 13/20. Run b1 on the Stage 1 treatment head (`62954a1b`) under Claude Code 2.1.331: near 3/20 points to the asking rules plus the CLI version, near 9/20 to the Stage 2 or Stage 3 text. Due before the next release.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 14; evidence note, Stage 3)

# 2026-11-24: Settlement paths the design leaves open

Three paths in settle-open-items.md and finishing-a-development-branch have no rule. Discard deletes the branch that holds the committed BACKLOG.md deferrals while the hand-back still calls them deferred. A branch with no spec has no valid `Source:` form for a BACKLOG.md entry. An after-the-branch-action item that itself fails (a release, a live check) has no still-owed path. Each needs a design choice and its own eval.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 11)

# 2026-11-24: Test coverage gaps from the usability plan

Six gaps, none a known bug: tests/communication/test-show-forge.sh has a narrow vacuous-pass window in its negative case and no liveness check after the visit loop's last sleep; tests/communication/test-show-diff.sh never exercises the `<A> <B>` two-revision form; tests/sdd/test-plan-stages.sh runs its malformed fixtures only with `--meta` and has no case of a Kind line between a stage heading and the next task heading; the checkpoint's stale retry and controller steps have no behavioral test.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Tasks 6, 7, 10, 13)

# 2026-11-24: show edge case needing a probe

With `diff.tool` set, `skills/communication/scripts/show` runs `git difftool --dir-diff` before its `plain_path` check, so a crafted tree with `..` paths reaches difftool; a probe hung in difftool for over five minutes and the case is unverified.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Tasks 7, 8)

# 2026-11-24: hyperpowers-evals cleanups from the usability campaign

Eight items in the evals repository: tally.py does not add a refused fourth grader-void row to its replacement set, so a later same-origin row escapes the repeated-origin check; a test_tally test name no longer matches its assertion; archive-runs.sh `shape()` knows three run shapes and refuses stopped, pre-check and runner-exception runs; `comm/todo-*.txt` scratch is committed; `check_reasons` accepts setup-void for a no-record launch; the usability evidence README omits the transcript-less control router p8; `task-5-runs/probe.md` names only the nohup decision, not the 250 ms polling one; `check-transcript skill-called` reads only its first argument.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), hyperpowers-evals `evidence/2026-11-19-usability/` (Tasks 3, 4, 5, 9, 14)

# 2026-11-24: Re-measure the usability fix wave at the final head

The final review's fix wave (3203d902..9517c6ff) changed skill text after the last live campaign. Re-run sdd-final-settles-open-items, sdd-checkpoint-amends-and-continues and show-screenshot-companion at the final head, 10 treatment sessions each, against the bars of decision 11, before the next release, alongside the b1 attribution run above.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (final review, Codex final gate)

# 2026-12-01: Changelog check reads one vrzn.toml form

`tests/docs/test-changelog-version.sh` finds the manifests through `file = "..."` lines only; another TOML form for the same key (single quotes, a trailing comment) would be read as no file and fail the check.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 2)

# 2026-12-01: Skill-size exception list can grow back

`tests/skill-size/test-skill-size.sh` fails a listed skill that drops under 20,000 bytes, but nothing stops a new name being added to the exception list instead of shrinking the skill.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 7)

# 2026-12-01: run-quick log directory removal is untested

`tests/run-quick.sh` removes the log directory it made itself after an all-pass run; no case in `tests/run-quick/test-run-quick-run.sh` checks that it does.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 11)

# 2026-12-01: Duplicate quick-map rules have no comment

`tests/quick-map.tsv` carries two pairs of rules for the same paths (the `.codex-plugin/*` and `package.json` lines); rules union, so it is harmless, but no comment says the duplication is deliberate.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 11)

# 2026-12-01: Stale suite log in a reused run-quick OUT

When `tests/run-quick.sh` is pointed at an output directory a previous run used, a suite that is not selected this time leaves its old `<suite>.log` beside the new records.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 11)

# 2026-12-01: RUN_QUICK_JOBS=00 passes the check

`tests/run-quick.sh` accepts `RUN_QUICK_JOBS=00` as a job count; the check should reject zero written with leading zeros.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 11)

# 2026-12-01: Full suite runs twice when run-quick falls back

When `bash tests/run-quick.sh --list` selects `tests/run-offline.sh` (a path no map rule covers), an implementer following the SDD templates runs the full suite per task and the controller runs it again at finish. Plan B rewrites the SDD process.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 12)

# 2026-12-01: Full suite line is not a resume guard

A resumed SDD Final Review does not check for an existing `Full suite: green at <HEAD sha>` ledger line and can run the full suite again. Plan B rewrites the SDD process.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 12)

# 2026-12-01: docs-check --refresh drops a page's file mode

`tests/docs/docs-check.sh --refresh` writes a temporary file and moves it over the page, so the page takes the default mode instead of its own. Site pages are 644, so it is cosmetic today.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 13)

# 2026-12-01: The --refresh fixture can mask a failed refresh

The `--refresh` case in `tests/docs/test-docs-check.sh` does not fail on a non-zero refresh exit and does not prove every stale page in the fixture was rewritten.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 13)

# 2026-12-01: Record layout is not spelled out in brainstorming

Brainstorming's record instruction says a title and one paragraph but does not state the `# <title>` line, blank line, paragraph layout the eleven records follow.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (Task 14)

# 2026-12-01: task-loop does not point task-brief exit 4 at amend

`task-brief` now exits 4 on an unclosed code fence and tells the caller to fix the plan; under SDD fixing the plan means `sdd-state amend`, and `task-loop.md` does not say so. Plan B rewrites `sdd-state`.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (final review, Minor 5)

# 2026-12-01: Full suite runs in the sandboxed background

SDD's final review runs the full suite through the tracked background option, which is sandboxed on this host, while `docs/testing.md` says the brainstorm-server suite needs an unsandboxed shell; an environment failure can then start a fix round. Plan B rewrites the SDD process.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (final review, Minor 6)

# 2026-12-01: Six SDD wording slips left by the final fix wave

The sdd-internals site page shows the ruling ledger line as `<entry> -> <ruling>` where final-and-finish.md writes `<behavior> - stands: <reason>` or `- finding: <severity>`, and its Finish section opens with a dangling "Before that". The SDD site page puts the ruling sentence before "Once it returns", and says a project without a quick check runs its test command "and not the full suite". task-loop.md ("the project's quick check, not its full suite") and final-and-finish.md ("the suite's one run") still assume a quick check exists. example-workflow.md reuses the finish commit's sha in "Full suite: green at" and says the suite wait runs in the background, where final-and-finish.md runs it in the foreground. Plan B rewrites these files.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (late items from the final re-reviews)

# 2026-12-01: Old-form record directories miss records the index does not list

The brainstorming clause for repositories still on the old decision-records format (skills/brainstorming/SKILL.md, mirrored in docs/site/advanced/decision-records.md) says to read the index and the current records for the area. Nothing regenerates that index now, so a new-form record written into such a directory is not listed and a later design session can miss it. One clause saying an unlisted record is current too, or a one-time prune to the new form, closes it.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (late item from the final-reviewer re-run)

# 2026-12-01: Plan-removal retry and run-quick untracked files

If the finishing skill's plan-removal commit fails and only its commit line is re-run in a fresh shell, `$top` and `$rel` are empty and the command fails loudly. tests/run-quick.sh's default selection ignores untracked files (documented: a new file counts once staged). Both fail safe.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (late items from the fix-wave re-review and the final Codex gate)

# 2026-12-01: Pre-existing state-suite failures and full-suite length

tests/sdd/state test-creation, test-hostile-tree and test-verify-handoff fail checks in the sdd-dir plain-backend materialization, identically at base d72aa600 and at the Plan A head, so the failures predate the branch. The plain backend is a real fallback path, so this may be a live bug. An unconfirmed lead is the Homebrew upgrade to Node 26.14.0 on 2026-12-01. Separately, the full offline suite no longer fits one 2-hour tracked job on this host: the Plan A run needed three.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md (late items from the full-suite run)
