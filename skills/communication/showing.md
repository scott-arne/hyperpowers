# Showing Your Human Partner

Part of the communication skill: [SKILL.md](SKILL.md) holds the two rules for showing. This file holds the detail of `scripts/show`, in this skill's directory.

## Diffs

```bash
bash <communication skill directory>/scripts/show diff [--cached] [<rev> | <A>..<B> | <A>...<B> | <A> <B>] [-- <path>...]
```

`show` counts the diff's lines. At 40 or fewer it prints `viewer=inline` and the diff, which goes in your message. A longer diff opens nothing: `show` prints `viewer=files`, then `stat=<git's summary>`, then one `path=<path>` line per changed file, and your message carries the summary, a sentence on what changed, and those paths, each on its own line so your human partner can open it in their own editor and read the diff there. Put the paths in the message even when there are many; a count is not a list. The full diff does not go in the message, and neither does a pointer to the tool result: your human partner sees tool output collapsed, if at all.

A `path=` line is a file to open, so a file the diff removes gets a `deleted=<path>` line instead, after the paths: name those in your message as files the change deletes, not as paths to open. A name holding a newline is C-quoted the way git quotes it, so one path is always one line.

Two things change that. When a selection widget asks about the diff, its question carries the summary, the sentence and the paths instead, because the widget is read in full and the chat behind it may not be. And when your human partner has configured a `git difftool` themselves (`diff.tool`), `show` runs it and prints `viewer=difftool` ahead of the same `stat=`, `path=` and `deleted=` lines; say in the message that their difftool was started. Say started, not opened: `show` knows the tool exited 0, which is not the same as a window appearing, and the summary and the paths are what they read either way. A terminal tool such as vimdiff would draw nowhere they are looking, so it is skipped, and a diff with an unresolved merge conflict has no single old and new side, so no difftool runs for it. Nor does one for a diff that names a path with a `..` component or a leading `/`: git refuses to write such a path for the difftool, which then never returns.

A difftool configured to wait for its window (such as `code --wait`) holds the call until the window closes: run `show diff` with a 10-minute Bash timeout. The summary and the paths are read before the tool runs, so they describe the diff it was given however long it stays open. Paths go after `--`; `show` takes no other git diff options (exit 2). Exit 1 is a git failure, including a summary or path query that fails. `show diff` never starts the browser companion and never opens an editor on its own.

## Images and Pages

```bash
bash <communication skill directory>/scripts/show file <path>
```

A png, jpg, jpeg, gif or svg image, or an html or htm page, opens in the browser companion without asking. It prints `viewer=companion url=<url>`; give the URL as a link and say what they are looking at. A page is shown inside a sandbox that runs none of its scripts, so an interactive page shows its static content only. The companion shows only its newest screen, so a second `show file` replaces the first at the same URL: images to compare go together on one HTML page that you show once. Other types, or a companion that cannot start, print `viewer=none` (exit 3): describe the file, or give its path.

## Starting the Companion

`show file` starts its own display companion when none is running and reuses it after that; it stays up until four hours pass with no activity. Under `CODEX_CI` or in a Windows-like shell (Git Bash, MSYS2, Cygwin), detached processes are reaped, so `show` does not start a companion there. It reuses one that is already running, such as one started in a persistent terminal with `--foreground` and `--project-dir ~/.cache/hyperpowers/show-companion`, the only place `show` looks for a running companion; otherwise `show file` prints `viewer=none`.

Brainstorming's companion for mockups and click-to-choose screens is the same server run for its own session, and under `CODEX_CI` it does start, because its start runs in the foreground there. Start the server with `--open` so your human partner's browser opens to the first screen, and tell them what you are doing in the same message, with no separate approval step:

> "I'll sketch this in a browser tab so it's easier to see — opening it now at <URL>. (It's token-intensive, so say the word if you'd rather keep things in the terminal.)"

Where the browser cannot be opened from your shell, the URL in the message is how they get there. The mockup details are in `skills/brainstorming/visual-companion.md`.
