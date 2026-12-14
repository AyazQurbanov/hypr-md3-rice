#!/usr/bin/env bash
# ==============================================================================
# Quick MD3 Theme Picker via Fuzzel (Super + T)
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-md3/current-theme"
CURRENT="graphite"
[[ -f "$STATE_FILE" ]] && CURRENT="$(tr -d '[:space:]' < "$STATE_FILE")"

declare -a ENTRIES=(
  "graphite|Graphite — Monochrome Charcoal"
  "amethyst|Amethyst — Muted Plum & Lavender"
  "slate|Slate — Cool Steel & Glacier Blue"
  "sage|Sage — Calm Forest & Mint"
  "mocha|Mocha — Warm Espresso & Sand"
)

MENU=""
for item in "${ENTRIES[@]}"; do
  key="${item%%|*}"
  desc="${item#*|}"
  if [[ "$key" == "$CURRENT" ]]; then
    MENU+="● ${desc}  [active]\n"
  else
    MENU+="○ ${desc}\n"
  fi
done

CHOICE="$(printf "%b" "$MENU" | fuzzel --dmenu --prompt="Palette  " --lines=5 --width=42)" || exit 0
[[ -z "$CHOICE" ]] && exit 0

case "$CHOICE" in
  *"Graphite"*) SELECTED="graphite" ;;
  *"Amethyst"*) SELECTED="amethyst" ;;
  *"Slate"*)    SELECTED="slate" ;;
  *"Sage"*)     SELECTED="sage" ;;
  *"Mocha"*)    SELECTED="mocha" ;;
  *)            exit 0 ;;
esac

exec "$SCRIPT_DIR/theme-switch.sh" "$SELECTED"
