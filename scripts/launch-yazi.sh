#!/usr/bin/env bash
# ==============================================================================
# Launch floating Yazi inside Kitty sized to 75% of the focused Hyprland monitor
# Ported from mangowm-violet-rice for Hyprland MD3 Rice (Super + E)
# ==============================================================================
set -euo pipefail

WIDTH=1440
HEIGHT=810

if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
  read -r MON_W MON_H < <(
    hyprctl monitors -j 2>/dev/null \
      | jq -r '(.[] | select(.focused == true) // .[0]) | "\(.width) \(.height)"' \
      || true
  )
  if [[ "${MON_W:-}" =~ ^[0-9]+$ && "${MON_H:-}" =~ ^[0-9]+$ ]]; then
    WIDTH=$(( MON_W * 75 / 100 ))
    HEIGHT=$(( MON_H * 75 / 100 ))
  fi
fi

exec kitty \
  --class yazi-float \
  -o remember_window_size=no \
  -o initial_window_width="${WIDTH}" \
  -o initial_window_height="${HEIGHT}" \
  -e yazi
