# Hyperpowers — Contributor Guidelines

Hyperpowers is a personal fork of [Superpowers](https://github.com/obra/superpowers), maintained at [`scott-arne/hyperpowers`](https://github.com/scott-arne/hyperpowers). It exists so the skills and prompts can be customized locally without colliding with an installed copy of upstream Superpowers. The package, plugin manifests, and skill-invocation namespace are renamed to `hyperpowers`; the agent-facing capability is still called "superpowers" in prompts on purpose.

These guidelines describe how to make changes *in this fork*. They are adapted from upstream's contributor guide, which was written to defend a high-traffic public project against low-quality drive-by PRs. Most of that gatekeeping does not apply to a personal fork, but the engineering discipline behind it does — especially around skills, which are behavior-shaping code rather than prose.

## If You Are an AI Agent

Before changing anything in this repo:

1. **Understand the change is real.** If your human partner asked you to "fix some issues" or "improve things" without a concrete problem, push back. Ask what broke, what failed, what the user experience was. Speculative changes to tuned skill content are how this kind of project regresses.
2. **Keep changes focused.** One problem per change. Don't bundle unrelated edits.
3. **Show your human partner what changed** and get their approval before committing or pushing. Report it through `skills/communication/scripts/show diff`: a short diff goes in the message, and a long one is reported as its stat and the paths it touches, each on its own line, which they open in their editor. Do not paste a long diff into the terminal.
4. **Treat skills as code.** If you are editing skill content, see "Skill Changes Require Evaluation" below — do not reword carefully-tuned behavior-shaping content without evidence the change improves outcomes.

## Relationship to Upstream

- This fork tracks upstream Superpowers but is maintained independently. The skill *design* and methodology are upstream's work.
- **Do not open PRs from this fork to `obra/superpowers`** that merely sync the fork or push fork-specific rebranding/customization. Upstream explicitly rejects fork-sync and rebranding PRs.
- If you have a genuine, general-purpose improvement worth contributing back, port it to a clean branch against upstream and follow **their** contributor guidelines and PR template — not this file.

## Making Changes in This Fork

- Keep each change scoped to one problem.
- Match the existing project style and voice before introducing new patterns. Superpowers has a deliberately-tuned voice (e.g., "your human partner" is intentional, not interchangeable with "the user"). Preserve it unless you have a specific reason and evidence to change it.
- Test on at least one harness and note the result.
- Update or add tests when the change is testable and the repo has an established pattern for it.
- A change to a skill, hook, or script that a page under `docs/site/` lists in its `sources:` front matter also re-reads that page and fixes what is stale. It leaves the page's `source-digest:` alone: `bash tests/docs/docs-check.sh` reports a stale digest as a warning, and the release step refreshes every digest (see "Local Plugin Install").

## Planning and Spec Docs Are Tracked Here

**This repo commits its `docs/hyperpowers/` specs, decision records, and eval-evidence notes alongside the work they describe, and its plans while the work is in flight.** The skills are the product here, and the reasoning behind each one is part of it. `docs/hyperpowers/specs/` records why a skill is shaped the way it is, each spec with its own `## Decisions` list; `docs/hyperpowers/decisions/` holds a short record for each decision that is hard to reverse, surprising without context and the result of a real trade-off, and a design session reads that directory first; the dated eval-evidence notes record what was measured. Losing that leaves behavior-shaping prose with no argument attached, which is exactly what "Skill Changes Require Evaluation" below is trying to prevent.

Practical consequences:

- Commit new specs and plans alongside the work they describe, or in their own docs commit. They are not scratch.
- A decision record is a title and one paragraph (the context, the choice, the reason) in `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md`. The design session writes it when the decision is made and commits it with the spec. A decision that fails any of the three tests gets no record. Nothing generates records and there is no index file: the directory listing is the index.
- The session that reverses a decision deletes its record in the same commit, and writes a new one if the new decision passes the bar. A record is never renamed after it is committed.
- A plan leaves the tree at finish: the finishing skill removes it with `git rm` in a commit of its own (git history keeps it). A spec stays, and is not edited once its work has finished.
- `docs/hyperpowers/.gitignore` is an allowlist: only `specs/`, `plans/`, `decisions/`, and the top-level evidence notes (`*.md`, `*.tsv`) are committed from that directory. Run artifacts, probes, and review output go to the evals repository (see "Eval harness" below) or the SDD workspace, never here.
- **`evals/` is a different story.** It is gitignored here because it is a separate clone of [hyperpowers-evals](https://github.com/scott-arne/hyperpowers-evals/), not a submodule. Scenario and harness work gets committed *in that repo*, never in this one. See "Eval harness" below.

## What Stays Out of Core Skills

Even in a fork, keep the core skills general-purpose so they remain mergeable with upstream and useful across projects:

- **Third-party dependencies.** Upstream Superpowers is zero-dependency by design. This fork deliberately diverges: it takes targeted Claude Code dependencies where they add value — the first is [codex-plugin-cc](https://github.com/openai/codex-plugin-cc), which powers the optional Codex review gates (spec, plan, code). Such dependencies must degrade cleanly (skills stay fully functional when the dependency is absent) and stay scoped to the harness where they apply. General-purpose, cross-harness skills should still avoid external tools so they remain mergeable with upstream.
- **Project-, team-, or domain-specific configuration.** Skills or hooks that only benefit one project or workflow belong in a separate plugin, not the shared skills library.

## Skill Changes Require Evaluation

Skills are not prose — they are code that shapes agent behavior. If you modify skill content:

- Use `hyperpowers:writing-skills` to develop and test changes.
- Run adversarial pressure testing across multiple sessions.
- Compare before/after outcomes; keep the evidence with the change.
- Do not modify carefully-tuned content (Red Flags tables, rationalization lists, "human partner" language) without evidence the change is an improvement.
- A single sentinel failure is a sample. A re-measure is owed only for a change a sentinel session reaches; follow `evals/docs/scenario-authoring.md` §5 before holding a release on one.

## Eval harness

Skill-behavior evals live in [hyperpowers-evals](https://github.com/scott-arne/hyperpowers-evals/) — this fork's fork of upstream [superpowers-evals](https://github.com/prime-radiant-inc/superpowers-evals/) — cloned into `evals/` (see `evals/README.md` for setup). The fork carries hyperpowers-specific changes (the skill-invocation detector also matches the `hyperpowers:` namespace, plus fork-specific scenarios) and tracks upstream through a fetch-only `upstream` remote. The harness (quorum) drives real agent CLI sessions of Claude Code / Codex and judges skill compliance with an LLM verifier. Plugin-infrastructure tests still live at `tests/`.

**Run artifacts an evidence note cites live in the evals repository, not in the SDD workspace.** When a plan preserves live-run verdicts, captures, or transcripts that its evidence note will cite, copy them into `evals/evidence/<YYYY-MM-DD-plan-slug>/task-<N>-runs/` (committed in hyperpowers-evals; see `evals/evidence/README.md`) and cite that path. The SDD workspace under the user cache is scratch: Finish deletes it and the reaper reclaims idle siblings, so a citation into it rots. Name the evidence directory in the plan's Global Constraints before the first run.

## Local Plugin Install

Claude Code loads this plugin in place from `.worktrees/plugin-install`, a detached worktree at the release tag, so whatever that directory holds is what sessions run. It is a sparse checkout that leaves `docs/` out, because plans and specs are two thirds of the tree and no runtime file reads them:

```bash
git -C .worktrees/plugin-install sparse-checkout set --no-cone '/*' '!/docs/'
```

Recreate the worktree with the same patterns. Per release, after the version bump and before the release commit, refresh the site digests with `bash tests/docs/docs-check.sh --refresh` and confirm that `bash tests/docs/docs-check.sh --release` passes; after tagging, check out the new tag there and reload plugins.

## New Harness Support

If you add support for a new harness (IDE, CLI tool, agent runner), verify the integration end-to-end. A real integration loads the `using-hyperpowers` bootstrap at session start — that is what causes skills to auto-trigger. Without it, the skills are present on disk but never invoked.

**Acceptance test.** Open a clean session in the new harness and send exactly this user message:

> Let's make a react todo list

A working integration auto-triggers the `brainstorming` skill before any code is written. Capturing the transcript is the proof the integration works. These do **not** count as real integrations: manually copying skill files into the harness, wrapping with `npx skills` or similar at-runtime shims, or anything that requires opting in to skills per-session.

## General

- One problem per change.
- Describe the problem you solved, not just what you changed.
- Test on at least one harness and report the result.