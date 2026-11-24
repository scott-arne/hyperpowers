# Showing Your Human Partner

Part of the communication skill: [SKILL.md](SKILL.md) holds the two rules for showing. This file holds the detail of `scripts/show`, in this skill's directory.

## Diffs

```bash
bash <communication skill directory>/scripts/show diff [--cached] [<rev> | <A>..<B> | <A>...<B> | <A> <B>] [-- <path>...]
```

`show` counts the diff's lines. At 40 or fewer it prints `viewer=inline` and the diff, which goes in your message. Otherwise it opens the first viewer that works: a side-by-side page in the browser companion, then the configured `git difftool` (a terminal tool such as vimdiff is skipped), then VS Code (`code`), then Zed (`zed`). Its first line names the viewer:

- `viewer=difftool`, or `viewer=companion url=<url>`: the message carries `git diff --stat` with the same arguments, a sentence on what changed, and the viewer (the URL as a link). When a selection widget asks about the diff, its question carries the stat's summary line, the sentence and the viewer's name instead, as [SKILL.md](SKILL.md) says.
- `viewer=code cleanup=<dir>` or `viewer=zed cleanup=<dir>`: the same, and keep `<dir>` for cleanup. A `binary=<n>` field and `binary-path=<path>` lines name binary files the editor was not given; name them in the message.
- `viewer=none`, exit 3: no viewer opened. The full diff goes in the message, as it would without `show`. `show` also prints `viewer=none` for a diff with an unresolved merge conflict; for a diff with a path that is absolute or has a `.` or `..` component, when neither the companion nor the difftool opened it; and, when the companion did not open it, for a diff that changes a file's mode or adds or deletes an executable, symlink or submodule, because the difftool and the editors compare file contents only.

A difftool counts as opened when it exits 0, so one configured to wait for its window (such as `code --wait`) holds the call until the window closes: run `show diff` with a 10-minute Bash timeout. Paths go after `--`; `show` takes no other git diff options (exit 2). Editors get files written from git objects, so they show exactly what `git diff` reports; the working tree is read only when the diff compares against it.

## Images and Pages

```bash
bash <communication skill directory>/scripts/show file <path>
```

A png, jpg, jpeg, gif or svg image, or an html or htm page, opens in the browser companion without asking. It prints `viewer=companion url=<url>`; give the URL as a link and say what they are looking at. A page is shown inside a sandbox that runs none of its scripts, so an interactive page shows its static content only. The companion shows only its newest screen, so a second `show file` replaces the first at the same URL: images to compare go together on one HTML page that you show once. Other types, or a companion that cannot start, print `viewer=none` (exit 3): describe the file, or give its path.

## Starting the Companion

`show` starts its own display companion when none is running and reuses it after that; it stays up until four hours pass with no activity. Under `CODEX_CI` or in a Windows-like shell (Git Bash, MSYS2, Cygwin), detached processes are reaped, so `show` does not start a companion there. It reuses one that is already running, such as one started in a persistent terminal with `--foreground` and `--project-dir ~/.cache/hyperpowers/show-companion`, the only place `show` looks for a running companion; otherwise `show file` prints `viewer=none`, and `show diff` goes on to the difftool and the editors.

Brainstorming's companion for mockups and click-to-choose screens is the same server run for its own session, and under `CODEX_CI` it does start, because its start runs in the foreground there. Start the server with `--open` so your human partner's browser opens to the first screen, and tell them what you are doing in the same message, with no separate approval step:

> "I'll sketch this in a browser tab so it's easier to see — opening it now at <URL>. (It's token-intensive, so say the word if you'd rather keep things in the terminal.)"

Where the browser cannot be opened from your shell, the URL in the message is how they get there. The mockup details are in `skills/brainstorming/visual-companion.md`.

## Cleanup

An editor may return before your human partner has read the files, so `show` never removes a `cleanup=<dir>` directory itself. Once they have answered the question the diff was shown for, run:

```bash
bash <communication skill directory>/scripts/show cleanup <dir>
```

It refuses (exit 4) anything that is not a directory `show` created. A cleanup lost to a compaction does no lasting harm: every `show` call removes its own directories older than a day.
