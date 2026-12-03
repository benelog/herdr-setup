#!/usr/bin/env bash
# Install this herdr setup on the current machine.
#   ./install.sh            herdr config + Claude Code hook
#   ./install.sh --hook     only the Claude Code hook
# An existing file that differs is backed up as <file>.bak-<timestamp> before it is replaced.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stamp="$(date +%Y%m%d%H%M%S)"
herdr_dir="${XDG_CONFIG_HOME:-$HOME/.config}/herdr"
claude_dir="$HOME/.claude"

place() { # place <src> <dest> [mode]
  local src="$1" dest="$2" mode="${3:-644}"
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ] && cmp -s "$src" "$dest"; then
    echo "unchanged  $dest"
    return
  fi
  if [ -e "$dest" ]; then
    cp "$dest" "$dest.bak-$stamp"
    echo "backed up  $dest.bak-$stamp"
  fi
  install -m "$mode" "$src" "$dest"
  echo "installed  $dest"
}

if [ "${1:-}" != "--hook" ]; then
  place "$repo/herdr/config.toml" "$herdr_dir/config.toml"
  if command -v herdr >/dev/null 2>&1; then
    herdr server reload-config >/dev/null 2>&1 && echo "reloaded   herdr config" || true
  fi
fi

place "$repo/claude-code/herdr-viewer-refresh.sh" "$claude_dir/scripts/herdr-viewer-refresh.sh" 755

# Register the PostToolUse hook in ~/.claude/settings.json unless it is already there.
settings="$claude_dir/settings.json"
command -v jq >/dev/null 2>&1 || { echo "jq not found: add claude-code/settings.snippet.json to $settings by hand"; exit 1; }
[ -s "$settings" ] || echo '{}' > "$settings"
if jq -e '[.hooks.PostToolUse[]?.hooks[]?.command] | any(test("herdr-viewer-refresh\\.sh"))' "$settings" >/dev/null; then
  echo "unchanged  $settings (hook already registered)"
else
  cp "$settings" "$settings.bak-$stamp"
  jq --slurpfile s "$repo/claude-code/settings.snippet.json" \
    '.hooks.PostToolUse = ((.hooks.PostToolUse // []) + $s[0].hooks.PostToolUse)' \
    "$settings.bak-$stamp" > "$settings"
  echo "registered hook in $settings (backup: $settings.bak-$stamp)"
fi

if ! command -v herdr >/dev/null 2>&1 || ! herdr plugin list --json 2>/dev/null | grep -q '"herdr-file-viewer"'; then
  echo
  echo "herdr-file-viewer is not installed. Install it with:"
  echo "  herdr plugin install smarzban/herdr-file-viewer"
fi
