#!/usr/bin/env bash
# ==============================================================================
# Wayland Screenshot Helper (slurp + grim + wl-copy + satty)
# Modes aligned with mangowm-violet-rice:
#   area-save  (Super + Shift + S) -> clipboard + ~/Pictures/Screenshots/
#   area-copy  (Print)             -> clipboard only
#   area-satty (Super + Print)     -> annotate in satty editor
#   full       (Shift + Print)     -> full screen save + clipboard
# ==============================================================================
set -euo pipefail

MODE="${1:-area-copy}"
OUT_DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$OUT_DIR"

TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
SLURP_ARGS=(-b "#11111188" -c "#e2e2e2dd" -w 2)

case "$MODE" in
  area-save)
    REGION="$(slurp "${SLURP_ARGS[@]}")" || exit 0
    [[ -z "$REGION" ]] && exit 0
    FILE="$OUT_DIR/screenshot_${TIMESTAMP}.png"
    grim -g "$REGION" "$FILE"
    wl-copy < "$FILE"
    notify-send -a "Screenshot" -i "$FILE" "Screenshot saved" "$(basename "$FILE") (copied)" || true
    ;;
  area-copy)
    REGION="$(slurp "${SLURP_ARGS[@]}")" || exit 0
    [[ -z "$REGION" ]] && exit 0
    grim -g "$REGION" - | wl-copy
    notify-send -a "Screenshot" "Screenshot" "Область скопирована в буфер обмена" || true
    ;;
  area-satty)
    REGION="$(slurp "${SLURP_ARGS[@]}")" || exit 0
    [[ -z "$REGION" ]] && exit 0
    FILE="$OUT_DIR/satty_${TIMESTAMP}.png"
    grim -g "$REGION" - | satty \
      --filename - \
      --output-filename "$FILE" \
      --copy-command wl-copy
    ;;
  full)
    FILE="$OUT_DIR/screenshot_${TIMESTAMP}.png"
    grim "$FILE"
    wl-copy < "$FILE"
    notify-send -a "Screenshot" -i "$FILE" "Full screen captured" "$(basename "$FILE") (copied)" || true
    ;;
  *)
    echo "Usage: $0 {area-save|area-copy|area-satty|full}" >&2
    exit 1
    ;;
esac
