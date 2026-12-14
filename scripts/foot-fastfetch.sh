#!/usr/bin/env bash
# ==============================================================================
# Launch floating Foot (100x25 cells) with a random Fastfetch logo
# Primary terminal hotkey (Super + Return)
# ==============================================================================
set -euo pipefail

exec foot \
  --app-id=foot-float \
  --window-size-chars=100x25 \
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
