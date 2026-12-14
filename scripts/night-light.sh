#!/usr/bin/env bash
# ==============================================================================
# Night Light Controller via hyprsunset
# Usage: night-light.sh [status|toggle|on|off]
# ==============================================================================
set -euo pipefail

TEMP="${HYPR_NIGHT_TEMP:-4200}"
CMD="${1:-status}"

is_running() {
  pgrep -x hyprsunset >/dev/null 2>&1
}

case "$CMD" in
  status)
    if is_running; then
      echo "on"
    else
      echo "off"
    fi
    ;;
  on)
    if ! is_running && command -v hyprsunset >/dev/null 2>&1; then
      nohup hyprsunset -t "$TEMP" >/dev/null 2>&1 &
    fi
    echo "on"
    ;;
  off)
    pkill -x hyprsunset >/dev/null 2>&1 || true
    echo "off"
    ;;
  toggle)
    if is_running; then
      pkill -x hyprsunset >/dev/null 2>&1 || true
      echo "off"
    else
      if command -v hyprsunset >/dev/null 2>&1; then
        nohup hyprsunset -t "$TEMP" >/dev/null 2>&1 &
      fi
      echo "on"
    fi
    ;;
  *)
    echo "Usage: $0 {status|toggle|on|off}" >&2
    exit 1
    ;;
esac
