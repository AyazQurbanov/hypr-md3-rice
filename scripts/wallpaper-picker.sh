#!/usr/bin/env bash
# ==============================================================================
# Wallpaper Picker via Fuzzel + swww (Super + Shift + W)
# Scans ~/Pictures/Wallpapers and bundled MD3 theme wallpapers
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RICE_DIR="${HYPR_MD3_DIR:-$(cd -- "$SCRIPT_DIR/.." && pwd)}"
USER_WP_DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Wallpapers"
RICE_WP_DIR="$RICE_DIR/wallpapers"

mkdir -p "$USER_WP_DIR"

declare -A PATH_MAP=()
MENU=""

add_dir() {
  local dir="$1"
  local tag="$2"
  [[ -d "$dir" ]] || return 0
  while IFS= read -r -d '' file; do
    local base
    base="$(basename "$file")"
    local key="[$tag] $base"
    PATH_MAP["$key"]="$file"
    MENU+="${key}\n"
  done < <(find "$dir" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print0 | sort -z)
}

add_dir "$USER_WP_DIR" "Custom"
add_dir "$RICE_WP_DIR" "MD3"

if [[ -z "$MENU" ]]; then
  notify-send -a "Wallpapers" "No wallpapers found" "Add images to $USER_WP_DIR" || true
  exit 0
fi

CHOICE="$(printf "%b" "$MENU" | fuzzel --dmenu --prompt="Wallpaper  " --lines=10 --width=48)" || exit 0
[[ -z "$CHOICE" ]] && exit 0

SELECTED="${PATH_MAP[$CHOICE]:-}"
[[ -f "$SELECTED" ]] || exit 0

if command -v swww >/dev/null 2>&1; then
  swww img "$SELECTED" \
    --transition-type grow \
    --transition-pos 0.85,0.15 \
    --transition-duration 0.7 \
    --transition-fps 60 \
    --transition-bezier 0.2,0.0,0.0,1.0
  notify-send -a "Wallpapers" -i "$SELECTED" "Wallpaper Applied" "$(basename "$SELECTED")" || true
fi
