#!/usr/bin/env bash
# Claude Code PostToolUse hook (Edit|Write|MultiEdit|NotebookEdit).
# When Claude edits a file, nudge the panes in the same Herdr workspace that show files, so they
# pick up the change without a manual reload:
#
# herdr-file-viewer ("Files" pane), in the same tab first, else anywhere in the workspace:
# - viewer >= 1.18.0: send a focus-in event (ESC [ I). From 1.18.0 the viewer reloads the open
#   file on focus when it changed, keeping scroll and search. It is not a key press, so nothing
#   gets typed into an open prompt (search, finder).
# - viewer <  1.18.0: focus does not re-render the preview, so send the `r` (refresh) key.
#   Scroll resets to the top, and an open prompt receives the letter `r`.
#
# Neovim (any pane whose foreground process is nvim):
# - send a focus-in event. With `autoread` and a FocusGained -> :checktime autocmd (LazyVim has
#   both by default) Neovim reloads unmodified buffers whose file changed, and warns before
#   touching a buffer with unsaved edits.
#
# Does nothing outside Herdr or when no such pane is open.

cat >/dev/null 2>&1   # hook input (JSON) is not used
[ -n "${HERDR_ENV:-}" ] && [ -n "${HERDR_WORKSPACE_ID:-}" ] || exit 0

herdr_bin="${HERDR_BIN_PATH:-herdr}"
command -v "$herdr_bin" >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0

focus_in() { "$herdr_bin" pane send-text "$1" $'\e[I' >/dev/null 2>&1; }

(
  panes=$("$herdr_bin" pane list --workspace "$HERDR_WORKSPACE_ID" 2>/dev/null) || exit 0

  # herdr-file-viewer
  viewers=$(printf '%s' "$panes" | jq -r --arg tab "${HERDR_TAB_ID:-}" '
    [.result.panes[] | select(.label == "Files")]
    | (map(select(.tab_id == $tab)) | if length > 0 then . else empty end) // .
    | .[].pane_id' 2>/dev/null)
  if [ -n "$viewers" ]; then
    version=$("$herdr_bin" plugin list --json 2>/dev/null \
      | jq -r '.result.plugins[] | select(.plugin_id == "herdr-file-viewer") | .version' 2>/dev/null)
    newest=$(printf '%s\n1.18.0\n' "${version:-0}" | sort -V | tail -1)
    for pid in $viewers; do
      if [ "$newest" = "${version:-0}" ]; then
        focus_in "$pid"
      else
        "$herdr_bin" pane send-keys "$pid" r >/dev/null 2>&1
      fi
    done
  fi

  # Neovim: every other pane in the workspace, except the one Claude runs in
  others=$(printf '%s' "$panes" | jq -r --arg self "${HERDR_PANE_ID:-}" '
    .result.panes[] | select(.label != "Files" and .pane_id != $self) | .pane_id' 2>/dev/null)
  for pid in $others; do
    if "$herdr_bin" pane process-info --pane "$pid" 2>/dev/null \
      | jq -e 'any(.result.process_info.foreground_processes[]?; .name == "nvim")' >/dev/null 2>&1; then
      focus_in "$pid"
    fi
  done
) >/dev/null 2>&1 &

exit 0
