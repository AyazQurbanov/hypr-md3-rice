#!/usr/bin/env bash
# ==============================================================================
# Windows 11 Snipping Tool Style Screenshot Suite for Hyprland
# Stack: wayfreeze (instant screen freeze) + slurp + grim + satty + gradia
#
# Modes:
#   snip      (Super + Shift + S) -> Freeze screen -> select region -> Satty editor (copy & save)
#   copy      (Print)             -> Freeze screen -> select region -> instant clipboard copy
#   gradia    (Super + Print)     -> Gradia GTK4/MD3 interactive studio (region/window/full)
#   full      (Shift + Print)     -> Instant fullscreen capture -> save + clipboard
# ==============================================================================
set -euo pipefail

MODE="${1:-snip}"
OUT_DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$OUT_DIR"

TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
SLURP_ARGS=(-b "#11111188" -c "#e2e2e2ee" -w 2)

FREEZE_PID=""
cleanup() {
  if [[ -n "$FREEZE_PID" ]]; then
    kill "$FREEZE_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

freeze_select() {
  if command -v wayfreeze >/dev/null 2>&1; then
    wayfreeze --hide-cursor &
    FREEZE_PID=$!
    sleep 0.08
  fi
  slurp "${SLURP_ARGS[@]}" || true
}

case "$MODE" in
  snip)
    # Windows 11 Win+Shift+S flow: freeze screen -> select region -> Satty annotation/copy/save
    REGION="$(freeze_select)"
    [[ -z "$REGION" ]] && exit 0
    FILE="$OUT_DIR/snip_${TIMESTAMP}.png"
    grim -g "$REGION" - | {
      cleanup
      satty \
        --filename - \
        --output-filename "$FILE" \
        --copy-command wl-copy \
        --save-after-copy \
        --early-exit
    }
    ;;
  copy)
    # Quick frozen snip straight into clipboard
    REGION="$(freeze_select)"
    [[ -z "$REGION" ]] && exit 0
    grim -g "$REGION" - | wl-copy
    cleanup
    notify-send -a "Snipping Tool" "Screenshot Copied" "Selected region copied to clipboard" || true
    ;;
  gradia)
    # Full GTK4 / Material Design 3 screenshot studio (Gradia)
    if command -v gradia >/dev/null 2>&1; then
      exec gradia --screenshot=INTERACTIVE
    else
      # Graceful fallback to Satty snip mode if Gradia is not installed
      exec "$0" snip
    fi
    ;;
  full)
    FILE="$OUT_DIR/screenshot_${TIMESTAMP}.png"
    grim "$FILE"
    wl-copy < "$FILE"
    notify-send -a "Snipping Tool" -i "$FILE" "Full Screen Captured" "$(basename "$FILE") (copied)" || true
    ;;
  *)
    echo "Usage: $0 {snip|copy|gradia|full}" >&2
    exit 1
    ;;
esac
