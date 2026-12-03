#!/usr/bin/env bash
# Claude Code PostToolUse hook (Edit|Write|MultiEdit|NotebookEdit).
# When Claude edits a file, refresh the herdr-file-viewer ("Files") pane in the same
# herdr workspace, so the open file shows the change without reopening it.
#
# - viewer >= 1.18.0: send a focus-in event (ESC [ I). From 1.18.0 the viewer reloads the
#   open file on focus when it changed, keeping scroll and search. It is not a key press,
#   so nothing gets typed into an open prompt (search, finder).
# - viewer <  1.18.0: focus does not re-render the preview, so send the `r` (refresh) key.
#   Scroll resets to the top, and an open prompt receives the letter `r`.
#
# Does nothing outside herdr or when no viewer pane is open.

cat >/dev/null 2>&1   # hook input (JSON) is not used
[ -n "${HERDR_ENV:-}" ] && [ -n "${HERDR_WORKSPACE_ID:-}" ] || exit 0

herdr_bin="${HERDR_BIN_PATH:-herdr}"
command -v "$herdr_bin" >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0

(
  panes=$("$herdr_bin" pane list --workspace "$HERDR_WORKSPACE_ID" 2>/dev/null) || exit 0
  # The viewer in the same tab first; otherwise any viewer in the same workspace.
  targets=$(printf '%s' "$panes" | jq -r --arg tab "${HERDR_TAB_ID:-}" '
    [.result.panes[] | select(.label == "Files")]
    | (map(select(.tab_id == $tab)) | if length > 0 then . else empty end) // .
    | .[].pane_id' 2>/dev/null)
  [ -n "$targets" ] || exit 0

  version=$("$herdr_bin" plugin list --json 2>/dev/null \
    | jq -r '.result.plugins[] | select(.plugin_id == "herdr-file-viewer") | .version' 2>/dev/null)
  newest=$(printf '%s\n1.18.0\n' "${version:-0}" | sort -V | tail -1)

  for pid in $targets; do
    if [ "$newest" = "${version:-0}" ]; then
      "$herdr_bin" pane send-text "$pid" $'\e[I' >/dev/null 2>&1
    else
      "$herdr_bin" pane send-keys "$pid" r >/dev/null 2>&1
    fi
  done
) >/dev/null 2>&1 &

exit 0
