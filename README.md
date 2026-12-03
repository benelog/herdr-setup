# herdr-setup

My setup for [herdr](https://herdr.dev), the terminal workspace manager for coding agents:
its config, and a Claude Code hook that keeps the
[herdr-file-viewer](https://github.com/smarzban/herdr-file-viewer) pane in step with the files
Claude edits.

| Path | What it is |
| --- | --- |
| [herdr/config.toml](herdr/config.toml) | herdr config: keys for the file viewer, default shell |
| [claude-code/herdr-viewer-refresh.sh](claude-code/herdr-viewer-refresh.sh) | Claude Code `PostToolUse` hook that refreshes the file viewer |
| [claude-code/settings.snippet.json](claude-code/settings.snippet.json) | The hook entry for `~/.claude/settings.json` |
| [install.sh](install.sh) | Installs all of the above |

## Install

```
git clone git@github.com:benelog/herdr-setup.git
cd herdr-setup
./install.sh            # herdr config + Claude Code hook
./install.sh --hook     # only the Claude Code hook
```

Any existing file that differs is backed up as `<file>.bak-<timestamp>` first, and the hook is
added to `~/.claude/settings.json` next to the hooks already there. Running it again changes
nothing. It needs `jq`.

Install the file viewer itself with:

```
herdr plugin install smarzban/herdr-file-viewer
```

## Keys

| Key | Action |
| --- | --- |
| `prefix+f` | Open, focus or close the file viewer in a split |
| `prefix+shift+f` | Open, switch to or close the file viewer in its own tab |

## The file viewer follows Claude's edits

In an IDE, a file Claude edits changes in the open editor right away. herdr-file-viewer has no
file watcher (by its author's choice, see
[#180](https://github.com/smarzban/herdr-file-viewer/issues/180)), so a file shown in the viewer
used to stay stale until you went back to the tree and opened it again.

The hook fixes that. After every `Edit`, `Write`, `MultiEdit` or `NotebookEdit`, it finds the
viewer pane (label `Files`) in the same tab, or else in the same workspace, and nudges it through
herdr's pane API:

- **Viewer 1.18.0 or later:** it sends a focus-in event (`ESC [ I`). From 1.18.0 the viewer
  reloads the open file on focus when it changed, keeping your scroll position and search. It is
  not a key press, so nothing is typed into an open search or finder prompt.
- **Older viewers:** it sends the `r` (refresh) key. The view scrolls back to the top, and an open
  prompt receives the letter `r`. Update the viewer to avoid both.

The viewer refreshes the file it has selected; it does not jump to the file Claude edited.

### When it runs

The hook is registered in the user settings, so it runs for every edit in every project, but it
exits at once unless:

- Claude Code runs inside a herdr pane (herdr sets `HERDR_ENV` and `HERDR_WORKSPACE_ID`), and
- a file viewer pane is open in the same workspace.

It runs in the background, so it never slows Claude down.
