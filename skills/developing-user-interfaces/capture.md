# Capturing a UI

Each surface below has an ordered list of capture paths. Use the first one available, and say in the report which one you used. Whatever the path, the capture follows the contract's Setup, shows one contract state at one size, and is validated before it counts.

## Making the change visible

Restart the dev server or the app, rebuild compiled code, and hard-reload or clear the cache. Then confirm the new code is live: look for a value only the new code produces (a changed label, a new class in the DOM, the new color), or check the built asset for the change. A restart alone does not prove the running UI is current.

## Staging states

Hover, focus, open menus, selection, disabled and error states are brought about before the capture, through the browser tool's actions, `scripts/ui-measure` steps, or the toolkit's test API, following the contract's Setup. A capture of the resting state checks none of them.

## Naming captures

Name each capture after its contract state and size, `<state>-<width>.png` (`menu-open-390.png`), so the report and the reviewer can refer to it. Keep captures outside the working tree, in a directory the report names.

## Validating a capture

A capture counts when it shows the intended page or window, at the intended size, in the intended state, with no blank regions and no loading placeholder. Look at it before citing it. A capture that fails this is retaken, not reported.

## Web

1. **The harness's browser tool**, when one is configured. Set the viewport to each contract size, stage the state, and save a screenshot under the name above.
2. **`scripts/ui-measure`** in this skill's directory, which saves a full-page screenshot per width and state as well as measuring:

   ```
   scripts/ui-measure http://localhost:5173/orders --state menu-open --step 'click:#status-filter' --out <dir>
   ```

   This writes `menu-open-390.png`, `menu-open-900.png`, `menu-open-1440.png` and `findings-menu-open.json` to `<dir>`, and prints one `<check> width=<w> fail=<n> needs-review=<m>` line per check and width, then `out=<dir>`. Run it once per state into the same `<dir>`. `--scope <selector>` measures one region only; a scope that matches nothing exits 2. `--project <dir>` points at the project whose `node_modules` holds Playwright.

   If it exits 3 and prints `NOT measured`, ask your human partner whether to run `scripts/ui-measure --install`. It installs a pinned Playwright and a browser into `~/.cache/hyperpowers/ui-measure/`, and removing that directory undoes it. Wait for the answer; do not install anything else in its place. Until they agree, go to the next path.
3. **Ask your human partner for a screenshot**, naming the page, state and size you need. Items that only their screenshot shows count as checked by them, and items it does not show are NOT checked.

## Desktop

1. **Qt:** a small script that drives the window into each state and saves `QWidget.grab()` output, with `QT_QPA_PLATFORM=offscreen` where a display is unavailable. An OS window capture also works where a display is available.
2. **Electron** goes through the Web path, over its remote debugging port.
3. Otherwise ask your human partner for a screenshot, as in the Web path.

## Notebook widgets

Execute the notebook and render it in the host your human partner uses (JupyterLab, Marimo, VS Code), because hosts size and theme outputs differently. Capture through the Web path. Check the widget again after the notebook is saved and reopened.

## Terminal UIs

Run the program in a fixed-size terminal session, at a narrow and a wide width:

```
tmux new-session -d -s ui -x 80 -y 24
tmux send-keys -t ui '<command>' Enter
tmux capture-pane -p -e -t ui > running-80.txt
```

The session's shell outlives the program, so the pane can still be captured after it exits. `-e` keeps the color and style escapes, so states that differ only in color stay visible. Capture during the work, after it ends, and after an interrupt (`tmux send-keys -t ui C-c`), checking that the cursor and terminal state are restored. Name each capture after its state and width, as above.
