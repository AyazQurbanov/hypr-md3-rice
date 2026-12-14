#!/usr/bin/env bash
# ==============================================================================
# Launch floating Kitty (100x25 cells) with a random Fastfetch logo
# Ported from mangowm-violet-rice for Hyprland MD3 Rice (Super + Return)
# ==============================================================================
set -euo pipefail

exec kitty \
  --class kitty-float \
  -o remember_window_size=no \
  -o initial_window_width=100c \
  -o initial_window_height=25c \
  sh -c '
    if command -v fastfetch >/dev/null 2>&1; then
      LOGO_DIR="$HOME/.config/fastfetch/logos"
      if [ -d "$LOGO_DIR" ] && [ -n "$(find "$LOGO_DIR" -maxdepth 1 -type f 2>/dev/null | head -n 1)" ]; then
        LOGO="$(find "$LOGO_DIR" -maxdepth 1 -type f | shuf -n 1)"
        fastfetch --logo "$LOGO"
      else
        BUILTIN="$(fastfetch --list-logos 2>/dev/null | sed -n "s/^[0-9]\+) \"\([^\"]*\)\".*/\1/p" | shuf -n 1)"
        if [ -n "$BUILTIN" ]; then
          fastfetch --logo "$BUILTIN"
        else
          fastfetch
        fi
      fi
    fi
    exec "${SHELL:-/bin/bash}"
  '
