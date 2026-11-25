# The companion starts and refreshes where the sandbox blocks `nohup` and `fs.watch`

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 12)
- Recorded: 2026-11-25; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**The companion starts and refreshes where the sandbox blocks `nohup`
and `fs.watch`.** `start-server.sh` launches the server without `nohup`
when `nohup` cannot detach, and `server.cjs` reads its screen directory
every 250 ms when `fs.watch` fails. Both change brainstorming's
companion as well as the one `show` starts. Task 5's sandbox probe found
that macOS `nohup` exits 127 in the Claude Code sandbox without running
its command, and that `fs.watch` fails there with `EMFILE`, so the
companion neither started nor refreshed. Decided by the human partner,
2026-11-20; recorded at finish, 2026-11-25.

## What implementation changed

Nothing recorded.
