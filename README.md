# Hyperpowers

Hyperpowers is a fork of [Superpowers](https://github.com/obra/superpowers) by Jesse Vincent and [Prime Radiant](https://primeradiant.com), maintained at [`scott-arne/hyperpowers`](https://github.com/scott-arne/hyperpowers). It is renamed so the package, its plugin manifests, and its skill namespace are distinct from upstream, allowing local customization of the skills and prompts without colliding with an installed copy of Superpowers.

Like the original, it is a complete software development methodology for your coding agents, built on a set of composable skills plus some initial instructions that make sure your agent uses them.

> **Relationship to upstream.** This is a personal fork for customization. The skill *design*, methodology, and most prose are the work of the upstream Superpowers project; credit for the approach belongs there. The capability the agent is told it has is still called "superpowers" in agent-facing prompts on purpose — only the package, configuration, and skill-invocation namespace are renamed to `hyperpowers`.

> **Attribution policy.** Package `author` fields and the visual companion's brand link credit the upstream author (Jesse Vincent / [`obra/superpowers`](https://github.com/obra/superpowers)). Fork maintainer identity — marketplace `owner` and each manifest's `interface.developerName` — is Scott Johnson. Keep these consistent when bumping versions or adding new manifests.

Fork release history lives in [CHANGELOG.md](CHANGELOG.md); upstream's release notes are preserved unchanged in [RELEASE-NOTES.md](RELEASE-NOTES.md).

## How it works

It starts from the moment you fire up your coding agent. As soon as it sees that you're building something, it *doesn't* just jump into trying to write code. Instead, it steps back, classifies how much process the request needs — a quick feasibility spike, a bounded change to existing code, or genuinely architectural work — and asks you what you're really trying to do. The ceremony scales with the classification; the approval gate before implementation never does.

For architectural work, once it's teased a spec out of the conversation, it shows it to you in chunks short enough to actually read and digest. Bounded changes get a short design right in the chat instead of a spec document.

After you've signed off on the design, your agent puts together an implementation plan that's clear enough for an enthusiastic junior engineer with poor taste, no judgement, no project context, and an aversion to testing to follow. It emphasizes true red/green TDD, YAGNI (You Aren't Gonna Need It), and DRY.

Next up, once you say "go", it launches a *subagent-driven-development* process, having agents work through each engineering task, inspecting and reviewing their work, and continuing forward. It's not uncommon for your agent to work autonomously for a couple hours at a time without deviating from the plan you put together.

There's a bunch more to it, but that's the core of the system. And because the skills trigger automatically, you don't need to do anything special.

## Installation

**This fork is distributed only from its GitHub repository ([`scott-arne/hyperpowers`](https://github.com/scott-arne/hyperpowers)).** It is *not* published to any public or official plugin marketplace — not Anthropic's official Claude marketplace, not OpenAI's Codex plugin store, not Cursor's, and not the upstream `superpowers` marketplaces. Install it directly from the repo using the per-harness commands below. If you want the original, marketplace-distributed project instead, install [Superpowers](https://github.com/obra/superpowers).

Install separately for each harness you use. The marketplace name bundled in this repo is `hyperpowers` and the plugin name is `hyperpowers`; the install commands below reflect those.

### Claude Code

- Add this repository as a plugin marketplace:

  ```bash
  /plugin marketplace add scott-arne/hyperpowers
  ```

- Install the plugin from it:

  ```bash
  /plugin install hyperpowers@hyperpowers
  ```

- **Prerequisite for Codex review gates:** Hyperpowers' spec, plan, and code review
  steps will additionally ask [codex-plugin-cc](https://github.com/openai/codex-plugin-cc)
  to review the work when it is installed. Without it, the skills work normally but
  skip the Codex review (you'll see a one-line notice). To enable it:

  ```bash
  /plugin marketplace add openai/codex-plugin-cc
  /plugin install codex@openai-codex
  /reload-plugins
  /codex:setup
  ```

  Requires Node 18.18+ and the Codex CLI (`npm install -g @openai/codex`) with
  ChatGPT or OpenAI API authentication.

  To choose the review model and reasoning effort, set `HYPERPOWERS_CODEX_REVIEW_MODEL`
  and `HYPERPOWERS_CODEX_REVIEW_EFFORT` in the `env` block of your Claude Code settings.

  > **Overlap note:** codex-plugin-cc also offers its own optional Stop-time review
  > gate (`/codex:setup --enable-review-gate`). Hyperpowers' gates are independent of
  > it. Enabling both means code is reviewed by Codex twice at stop time.

### Antigravity

Install as a plugin straight from the repository:

```bash
agy plugin install https://github.com/scott-arne/hyperpowers
```

Antigravity runs the plugin's session-start hook, so the skills are active from the first message. Reinstall with the same command to update.

### Codex (CLI / App)

This fork is not in OpenAI's official Codex plugin marketplace, so the in-app store and `/plugins` search will not find it. The repo does ship a Codex manifest (`.codex-plugin/plugin.json`) and Codex session hooks, so you can use it by cloning the repository and loading it as a local plugin checkout. (Upstream Superpowers *is* available through the official Codex marketplace if you want the store install.)

### Cursor

This fork is not on Cursor's plugin marketplace, so marketplace search will not find it. The repo ships a Cursor manifest (`.cursor-plugin/plugin.json`) and `hooks/hooks-cursor.json`; install it by pointing Cursor at a local checkout of this repository.

### Factory Droid

- Register this repository as a marketplace:

  ```bash
  droid plugin marketplace add https://github.com/scott-arne/hyperpowers
  ```

- Install the plugin:

  ```bash
  droid plugin install hyperpowers@hyperpowers
  ```

### GitHub Copilot CLI

- Register this repository as a marketplace:

  ```bash
  copilot plugin marketplace add scott-arne/hyperpowers
  ```

- Install the plugin:

  ```bash
  copilot plugin install hyperpowers@hyperpowers
  ```

### Kimi Code

Install directly from the repository:

```text
/plugins install https://github.com/scott-arne/hyperpowers
```

Detailed docs: [docs/README.kimi.md](docs/README.kimi.md)

### OpenCode

Add the git-backed package spec to the `plugin` array in your `opencode.json`:

```json
{
  "plugin": ["hyperpowers@git+https://github.com/scott-arne/hyperpowers.git"]
}
```

Detailed docs: [docs/README.opencode.md](docs/README.opencode.md)

### Pi

Install as a Pi package from the repository:

```bash
pi install git:github.com/scott-arne/hyperpowers
```

For local development, run Pi with this checkout loaded as a temporary package:

```bash
pi -e /path/to/hyperpowers
```

The Pi package loads the skills and a small extension that injects the `using-hyperpowers` bootstrap at session startup and again after compaction. Pi has native skills, so no compatibility `Skill` tool is required. Subagent and task-list tools remain optional Pi companion packages.

### Claude Desktop / claude.ai

Build a single uploadable skill bundle from this repository:

```bash
bash scripts/package-claude-skill.sh
```

The zip is written to `dist/hyperpowers-<version>.zip`. Upload it via Claude Desktop or claude.ai Settings → Customize → Skills → upload zip (requires code execution enabled).

The bundle includes all skills with a router `SKILL.md` that guides skill selection and loading. Codex review gates self-disable in this environment (skills emit a one-line notice and proceed without Codex).

## The Basic Workflow

1. **brainstorming** - Activates before writing code. Classifies the request (spike / bounded / architectural) and announces the path. Refines rough ideas through questions, explores alternatives, presents the design for validation — a short in-chat design for bounded changes, a sectioned design saved as a spec document for architectural work.

2. **using-git-worktrees** - Activates after design approval. The agent creates or keeps a branch or worktree before the spec is written and says which; a plan started from the default branch still asks. Before a plan is executed, it runs project setup and verifies a clean test baseline.

3. **writing-plans** - Activates with approved design. Breaks work into bite-sized tasks (2-5 minutes each). Every task has exact file paths, interfaces and test assertions, verification steps.

4. **subagent-driven-development** or **executing-plans** - Activates with plan. Dispatches a fresh subagent per task with a task review (spec-compliance and quality verdicts) after each, a broad whole-branch review at the end, and optional Codex gates throughout — or executes in batches with human checkpoints.

5. **test-driven-development** - Activates during implementation. Enforces RED-GREEN-REFACTOR: write failing test, watch it fail, write minimal code, watch it pass, commit. Deletes code written before tests.

6. **requesting-code-review** - Activates between tasks. Reviews against plan, reports issues by severity. Critical issues block progress.

7. **finishing-a-development-branch** - Activates when tasks complete. Verifies tests, presents options (merge/PR/keep/discard), cleans up worktree.

**The agent checks for relevant skills before any task.** Mandatory workflows, not suggestions.

## Cost and Context

Long hyperpowers sessions cost more than their tasks suggest, because every model call re-sends the whole conversation. Over a month of heavy use, nine tenths of the cost was reading and writing cached context, and main sessions averaged over 400K tokens of context per call. On models with a 1M-token window, Claude Code compacts only near 968K tokens, so a session that runs brainstorming, planning and subagent-driven development for days spends most of its cost on calls between 500K and 968K (about two thirds of main-session cost in that month).

Recommended setting in `~/.claude/settings.json` (the environment variable `CLAUDE_CODE_AUTO_COMPACT_WINDOW` does the same):

```json
{
  "autoCompactWindow": 400000
}
```

Replaying that month of sessions, a 400K window cut cost by about 28%. A 300K or 200K window saved only 4 or 7 points more, while adding 1.5 or 2.6 times as many extra compactions as the 400K window, and each compaction drops detail.

Do not set the window below about 200K. After each compaction, brainstorming is told to re-read its full text and subagent-driven-development is told to read one step file of up to about 17,000 characters, and at very small windows (the eval used 100K) a session can re-compact right after that re-read and loop.

If you set `ENABLE_PROMPT_CACHING_1H=1`, keep it. With a five-minute cache the same replay cost about 56% more: long sessions pause for five to sixty minutes while subagents, reviews or you are busy, and every pause past five minutes rewrites the whole context.

When a plan is written, run `/clear` before starting subagent-driven development. The spec and plan are on disk, so the execution session starts small.

After a compaction, Claude Code re-attaches each skill the session used, cut to its first 20,000 characters. The brainstorming skill tells the agent to Read its full text after every compaction. subagent-driven-development keeps its `SKILL.md` under 19,000 characters, so it comes back whole, and the agent is told to read the one step file it needs. The writing-skills skill is also longer than 20,000 characters and does not yet carry that re-read paragraph.

## What's Inside

### Skills Library

**Testing**
- **test-driven-development** - RED-GREEN-REFACTOR cycle (includes testing anti-patterns reference)

**Debugging**
- **systematic-debugging** - 4-phase root cause process (includes root-cause-tracing, defense-in-depth, condition-based-waiting techniques)

**Collaboration**
- **brainstorming** - Three-path (spike / bounded / architectural) design refinement
- **writing-plans** - Detailed implementation plans
- **executing-plans** - Batch execution with checkpoints
- **dispatching-parallel-agents** - Concurrent subagent workflows
- **requesting-code-review** - Pre-review checklist
- **receiving-code-review** - Responding to feedback
- **using-git-worktrees** - Parallel development branches
- **finishing-a-development-branch** - Merge/PR decision workflow
- **subagent-driven-development** - Fresh subagent per task, task review after each, final whole-branch review
- **communication** - Plain, specific prose for your human partner: lead with the answer, name the thing instead of the metaphor, no AI tells (includes the pattern catalogue)

**Interfaces**
- **developing-user-interfaces** - UI contract before editing, rendered evidence per item, `ui-measure` for web layout checks

**Performance**
- **profiling-performance** - Measure, find the bound, and rank bottlenecks before optimizing (language packs: C++, Python, JS)
- **optimizing-performance** - Benchmark-driven fix workflow with keep/revert tie-break, via SDD + Codex gates

**Meta**
- **writing-skills** - Create new skills following best practices (includes testing methodology)
- **using-hyperpowers** - Introduction to the skills system

## Philosophy

- **Test-Driven Development** - Write tests first, always
- **Systematic over ad-hoc** - Process over guessing
- **Complexity reduction** - Simplicity as primary goal
- **Evidence over claims** - Verify before declaring success

For background on the methodology, read the upstream project's [original release announcement](https://blog.fsck.com/2025/10/09/superpowers/).

## Customizing this fork

This fork exists so the skills and prompts can be modified locally. To work on them:

1. Create a branch for your change.
2. Follow the `writing-skills` skill for creating and testing new or modified skills — skills are behavior-shaping code, not prose, so changes should be evaluated.
3. Run the plugin-infrastructure tests under `tests/` (each directory has a `run-*.sh`, or use `npm test` where present).

Skill-behavior tests use the quorum eval harness from [hyperpowers-evals](https://github.com/scott-arne/hyperpowers-evals/) — this fork's fork of upstream [superpowers-evals](https://github.com/prime-radiant-inc/superpowers-evals/) — cloned into `evals/` (see `evals/README.md` for setup). Plugin-infrastructure tests live at `tests/` and run via the relevant `run-*.sh` or `npm test`.
See `skills/writing-skills/SKILL.md` for the complete guide.

## Merging upstream Superpowers changes

This fork tracks [`obra/superpowers`](https://github.com/obra/superpowers) as a read-only `upstream` remote so improvements there — evolved prompts, new skills, new harness support — can be pulled in selectively.

### One-time setup (per clone)

```bash
git remote add upstream https://github.com/obra/superpowers.git
git remote set-url --push upstream DISABLE   # fetch-only; prevents accidental pushes to upstream
git config rerere.enabled true               # record conflict resolutions...
git config rerere.autoupdate true            # ...and replay them automatically next time
```

`rerere` matters here: because the rebrand renamed `superpowers` → `hyperpowers` across manifests, the skill namespace, and file paths, upstream edits to those same lines conflict on **every** sync. With `rerere` on, you resolve each recurring identity conflict **once** and Git replays the resolution from then on.

### Syncing a release

**Current upstream base: `v6.3.0`** (`obra/superpowers` @ `b36e082`, merged 2026-08-20). This is the last upstream release merged into the fork; the machine-readable record lives in [`.upstream-version.json`](.upstream-version.json). Update both whenever you merge a newer upstream release. Note this is independent of the fork's own version — they may share a number by coincidence without sharing content.

Work tag-to-tag (`v6.0.0` → `v6.0.2` → …), not off the moving `upstream/main` — releases are coherent, reviewable units.

```bash
git fetch upstream                                  # read-only; pulls branches + tags
git log --oneline --no-merges <your-base>..v6.0.2   # review what's new
git diff <your-base>..v6.0.2 -- <path>              # inspect a specific change
```

Then choose the granularity that fits:

- **Take most of a release** — `git merge v6.0.2` (or rebase this fork's commits onto it). Let `rerere` auto-resolve the identity conflicts; review the rest.
- **Take one specific improvement** — `git cherry-pick <sha>`. Best for pulling a single evolved prompt or bug fix without the rest of a release.
- **Skip something** — simply don't merge or cherry-pick it.

### Fork-specific things to re-check on every sync

- **Rebrand conflicts are expected.** When upstream writes `superpowers` where this fork has `hyperpowers` (manifest `name` fields, the `hyperpowers:<skill>` namespace, renamed paths), keep the `hyperpowers` side. `rerere` learns these after the first time.
- **Deleted publishing infrastructure may return.** `scripts/sync-to-codex-plugin.sh` and `tests/codex-plugin-sync/` were removed from this fork on purpose; upstream still has them, and `rerere` does **not** remember deletions. Re-run `git rm` on them after a merge that reintroduces them.
- **Skill-content prose vs. package identity.** Upstream changes to skill *behavior* are usually what you want; resist auto-renaming the agent-facing word "superpowers" in skill bodies back to "hyperpowers" — that capability phrasing is kept deliberately (see the note at the top of this README).
- **The `evals` submodule.** Upstream may add, move, or drop it; decide once per sync whether this fork follows.

Always review the complete merged diff before committing.

## License

MIT License - see [LICENSE](LICENSE) for details. Copyright for the original work belongs to the upstream Superpowers authors.

## Visual companion telemetry

This fork has none. Upstream Superpowers loads a Prime Radiant logo from primeradiant.com in the header of brainstorming's optional visual companion, and that request carries the package version. Hyperpowers replaces the logo with a plain-text "Meridian Moon Hyperpowers" header that links to this repository, so the companion makes no outside request, and the `SUPERPOWERS_DISABLE_TELEMETRY` opt-out is gone with it.

## Credits

Hyperpowers is a fork of [Superpowers](https://github.com/obra/superpowers), built by [Jesse Vincent](https://blog.fsck.com) and [Prime Radiant](https://primeradiant.com). For the canonical project, community, and support, see the upstream repository.

- **This fork's issues**: https://github.com/scott-arne/hyperpowers/issues
- **Upstream project**: https://github.com/obra/superpowers