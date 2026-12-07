#!/usr/bin/env bash
# Removes the Hyprland hook line added by install.sh and stops the capture.
set -euo pipefail

CONF="${HOME}/.config/hypr/hyprland.lua"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/omarchy-keystrokes"
MARKER="zhong.keys/keystrokes.lua"

if [[ -f "$CONF" ]] && grep -qF "$MARKER" "$CONF"; then
  cp -n "$CONF" "$CONF.bak-keystrokes-remove" 2>/dev/null || true
  grep -vF -e "$MARKER" -e "Keystroke feed for the zhong.keys bar widget" "$CONF" > "$CONF.tmp"
  mv "$CONF.tmp" "$CONF"
  echo "Removed the hook line from $CONF."
else
  echo "No hook line found in $CONF."
fi

rm -rf "$CACHE"
echo "Removed $CACHE."

if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null && echo "Hyprland reloaded."
fi

echo "Now remove the widget itself: omarchy plugin remove zhong.keys --yes"
