# Images and rendered pages open in the companion without asking, and its scripts stay in `skills/brainstorming/scripts`

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 6)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**Images and rendered pages open in the companion without asking, and
its scripts stay in `skills/brainstorming/scripts`.** `show file
<path>` places an image or HTML page in the companion, whose server
already serves images. Other skills reach the scripts by relative path,
as every skill already reaches `requesting-code-review/scripts/`.
Brainstorming keeps its rule for when a design question is visual and its
Red Flags row; its launch instructions move to `showing.md`, and
`visual-companion.md` stays for mockups and click-to-choose screens.
Rejected: moving the server into the communication skill, because the
churn buys nothing the shared rule does not and makes upstream merges
harder.

## What implementation changed

`show file` wraps an image in an `<img>` and an HTML page in a sandboxed `<iframe srcdoc>`, and `test-show-file.sh` and `test-show-forge.sh` check that a shown page cannot forge a choice. The companion's scripts stay in `skills/brainstorming/scripts`, though two changes landed there: `start-server.sh` launches without `nohup` when `nohup` cannot detach, and `server.cjs` falls back to polling its screen directory every 250 ms when `fs.watch` fails with EMFILE (covered by `watch-fallback.test.js` and `start-server.test.sh`). Launch text moved to `showing.md`; show-screenshot-companion 10/10 against 0/10.
