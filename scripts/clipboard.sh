#!/usr/bin/env bash
# ==============================================================================
# Clipboard Manager Helper (cliphist + wl-clipboard + fuzzel)
# Usage: clipboard.sh [list-json [limit] | copy <id> | delete <id> | clear | menu]
# ==============================================================================
set -euo pipefail

CMD="${1:-menu}"

case "$CMD" in
  list-json)
    LIMIT="${2:-8}"
    if ! command -v cliphist >/dev/null 2>&1; then
      echo "[]"
      exit 0
    fi
    cliphist list | head -n "$LIMIT" | jq -Rn '[inputs | split("\t") | select(length >= 2) | {id: .[0], preview: (.[1:] | join(" ") | .[0:72])}]'
    ;;
  copy)
    ID="${2:-}"
    [[ "$ID" =~ ^[0-9]+$ ]] || exit 1
    cliphist list | awk -F'\t' -v id="$ID" '$1 == id {print; exit}' | cliphist decode | wl-copy
    ;;
  delete)
    ID="${2:-}"
    [[ "$ID" =~ ^[0-9]+$ ]] || exit 1
    cliphist list | awk -F'\t' -v id="$ID" '$1 == id {print; exit}' | cliphist delete
    ;;
  clear)
    cliphist wipe
    ;;
  menu)
    cliphist list | fuzzel --dmenu --prompt="Clipboard  " --lines=10 --width=56 | cliphist decode | wl-copy
    ;;
  *)
    echo "Usage: $0 {list-json|copy <id>|delete <id>|clear|menu}" >&2
    exit 1
    ;;
esac
