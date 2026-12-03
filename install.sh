#!/usr/bin/env bash
# Install this Herdr setup on the current machine.
#   ./install.sh            everything: Herdr config, file viewer config, Neovim plugin, Claude Code hook
#   ./install.sh --hook     only the Claude Code hook
# An existing file that differs is backed up as <file>.bak-<timestamp> before it is replaced.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stamp="$(date +%Y%m%d%H%M%S)"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
herdr_dir="$config_home/herdr"
nvim_dir="$config_home/nvim"
claude_dir="$HOME/.claude"
hook_name="herdr-pane-refresh.sh"
old_hook_name="herdr-viewer-refresh.sh"   # earlier name of the same hook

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
  place "$repo/herdr/plugins/herdr-file-viewer/config.toml" \
    "$herdr_dir/plugins/config/herdr-file-viewer/config.toml"
  if command -v herdr >/dev/null 2>&1; then
    herdr server reload-config >/dev/null 2>&1 && echo "reloaded   Herdr config" || true
  fi

  # claudecode.nvim spec, for a lazy.nvim config such as LazyVim (lua/plugins/*.lua)
  if [ -d "$nvim_dir/lua/plugins" ]; then
    place "$repo/nvim/lua/plugins/claudecode.lua" "$nvim_dir/lua/plugins/claudecode.lua"
    echo "           (Neovim installs claudecode.nvim on its next start)"
  else
    echo "skipped    claudecode.nvim: no $nvim_dir/lua/plugins (copy nvim/lua/plugins/claudecode.lua by hand)"
  fi
fi

place "$repo/claude-code/$hook_name" "$claude_dir/scripts/$hook_name" 755

# Register the PostToolUse hook in ~/.claude/settings.json unless it is already there,
# and point an entry for the hook's earlier name at the new script.
settings="$claude_dir/settings.json"
command -v jq >/dev/null 2>&1 || { echo "jq not found: add claude-code/settings.snippet.json to $settings by hand"; exit 1; }
[ -s "$settings" ] || echo '{}' > "$settings"
registered() { jq -e --arg n "$1" '[.hooks.PostToolUse[]?.hooks[]?.command] | any(endswith($n))' "$settings" >/dev/null; }
if registered "$hook_name"; then
  echo "unchanged  $settings (hook already registered)"
elif registered "$old_hook_name"; then
  cp "$settings" "$settings.bak-$stamp"
  jq --arg o "$old_hook_name" --arg cmd "~/.claude/scripts/$hook_name" \
    '(.hooks.PostToolUse[].hooks[] | select(.command | endswith($o)) | .command) = $cmd' \
    "$settings.bak-$stamp" > "$settings"
  rm -f "$claude_dir/scripts/$old_hook_name"
  echo "renamed    hook $old_hook_name -> $hook_name in $settings (backup: $settings.bak-$stamp)"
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
