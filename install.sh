#!/usr/bin/env bash
# Adds the Hyprland hook that feeds this widget, then reloads Hyprland.
# Safe to run twice: it only appends the line when it is missing.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK="$DIR/keystrokes.lua"
CONF="${HOME}/.config/hypr/hyprland.lua"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/omarchy-keystrokes"
MARKER="zhong.keys/keystrokes.lua"

if [[ ! -f "$HOOK" ]]; then
  echo "keystrokes.lua is missing next to this script ($DIR)" >&2
  exit 1
fi
if [[ ! -f "$CONF" ]]; then
  echo "No Hyprland Lua config at $CONF — this plugin is for Omarchy 4.5+." >&2
  exit 1
fi

mkdir -p "$CACHE"
chmod 700 "$CACHE"

if grep -qF "$MARKER" "$CONF"; then
  echo "Hyprland config already loads the hook."
else
  cp -n "$CONF" "$CONF.bak-keystrokes" 2>/dev/null || true
  {
    printf '\n-- Keystroke feed for the zhong.keys bar widget (key display).\n'
    printf 'pcall(dofile, (os.getenv("HOME") or "") .. "/.config/omarchy/plugins/%s")\n' "$MARKER"
  } >> "$CONF"
  echo "Appended the hook line to $CONF (backup: $CONF.bak-keystrokes)."
fi

if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null && echo "Hyprland reloaded: the hook is live."
else
  echo "Run 'hyprctl reload' (or log back in) to load the hook."
fi

cat <<'NEXT'

Next steps:
  omarchy bar put zhong.keys --section right
  omarchy-restart-shell      # bar widgets are only rebuilt when the shell starts
NEXT
