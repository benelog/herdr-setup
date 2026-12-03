# herdr-setup

My setup for [Herdr](https://herdr.dev), the terminal workspace manager for coding agents. It
makes Herdr work like an IDE around Claude Code: the
[herdr-file-viewer](https://github.com/smarzban/herdr-file-viewer) and Neovim panes follow the
files Claude edits, and Neovim connects to Claude Code the way VS Code does.

| Path | What it is |
| --- | --- |
| [herdr/config.toml](herdr/config.toml) | Herdr config: keys for the file viewer and a Neovim popup, default shell |
| [herdr/plugins/herdr-file-viewer/config.toml](herdr/plugins/herdr-file-viewer/config.toml) | File viewer config: Neovim as the `e` editor |
| [nvim/lua/plugins/claudecode.lua](nvim/lua/plugins/claudecode.lua) | [claudecode.nvim](https://github.com/coder/claudecode.nvim) spec for lazy.nvim / LazyVim |
| [claude-code/herdr-pane-refresh.sh](claude-code/herdr-pane-refresh.sh) | Claude Code `PostToolUse` hook that refreshes the file viewer and Neovim panes |
| [claude-code/settings.snippet.json](claude-code/settings.snippet.json) | The hook entry for `~/.claude/settings.json` |
| [install.sh](install.sh) | Installs all of the above |

## Install

```
git clone git@github.com:benelog/herdr-setup.git
cd herdr-setup
./install.sh            # everything
./install.sh --hook     # only the Claude Code hook
```

Any existing file that differs is backed up as `<file>.bak-<timestamp>` first, and the hook is
added to `~/.claude/settings.json` next to the hooks already there. Running it again changes
nothing. It needs `jq`. The Neovim plugin spec goes in only when `~/.config/nvim/lua/plugins`
exists (LazyVim and other lazy.nvim configs); Neovim downloads the plugin on its next start.

Install the file viewer itself with:

```
herdr plugin install smarzban/herdr-file-viewer
```

## Keys

The Herdr prefix is `ctrl+b` by default.

| Key | Action |
| --- | --- |
| `prefix+f` | Open, focus or close the file viewer in a split |
| `prefix+shift+f` | Open, switch to or close the file viewer in its own tab |
| `prefix+shift+e` | Open Neovim in a popup over the current tab; quitting Neovim closes it |
| `e` in the file viewer | Edit the selected file in Neovim, in the viewer's pane; quitting returns to the viewer |

In Neovim, with claudecode.nvim:

| Key | Action |
| --- | --- |
| `<leader>as` | Send the selection to Claude (visual mode), or add the file under the cursor (file tree) |
| `<leader>ab` | Add the current buffer to Claude's context |
| `<leader>aa` / `<leader>ad` | Accept / deny the diff Claude proposes |

## Panes follow Claude's edits

In an IDE, a file Claude edits changes in the open editor right away. In a terminal, the panes
around Claude don't know a file changed: herdr-file-viewer has no file watcher (by its author's
choice, see [#180](https://github.com/smarzban/herdr-file-viewer/issues/180)), and Neovim checks
files only when its pane gains focus.

The hook fixes that. After every `Edit`, `Write`, `MultiEdit` or `NotebookEdit`, it nudges the
panes in the same Herdr workspace through Herdr's pane API:

- **File viewer** (the pane labelled `Files`, in the same tab first): from viewer 1.18.0 it sends
  a focus-in event (`ESC [ I`), and the viewer reloads the open file if it changed, keeping your
  scroll position and search. It is not a key press, so nothing is typed into an open search or
  finder prompt. Older viewers get the `r` (refresh) key instead, which scrolls back to the top
  and types `r` into an open prompt; update the viewer to avoid both.
- **Neovim** (any other pane whose foreground process is `nvim`, the popup and the viewer's `e`
  included): it sends the same focus-in event. With `autoread` and a `FocusGained` → `:checktime`
  autocmd, both LazyVim defaults, Neovim reloads buffers you have not modified and warns before
  touching one with unsaved edits.

The viewer refreshes the file it has selected; it does not jump to the file Claude edited.

### When it runs

The hook is registered in the user settings, so it runs for every edit in every project, but it
exits at once unless Claude Code runs inside a Herdr pane (Herdr sets `HERDR_ENV` and
`HERDR_WORKSPACE_ID`), and does nothing when no viewer or Neovim pane is open in the workspace.
It runs in the background, so it never slows Claude down.

## Neovim as Claude Code's IDE

claudecode.nvim speaks the same protocol as the Claude Code extension for VS Code. The spec here
adapts it to Herdr, where Claude Code runs in its own pane:

- It starts the IDE server when Neovim starts, not on the first key press, so Claude can connect
  at any time.
- It opens no Claude terminal inside Neovim (`terminal.provider = "none"`).

In Claude Code, run `/ide` and pick Neovim. Once connected, Claude sees the file and selection
you have in Neovim, and shows its proposed edits there as diffs: accept with `<leader>aa` (or
`:w`), deny with `<leader>ad`. Claude waits for your answer, as it does with VS Code.
