#!/usr/bin/env bash
# ==============================================================================
# Keyless Weather Fetcher (Open-Meteo primary, wttr.in fallback)
# Optional override: ~/.config/hypr-md3/weather.conf with LAT=..., LON=..., CITY=...
# ==============================================================================
set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/hypr-md3"
CACHE_FILE="$CACHE_DIR/weather.json"
CONF_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/hypr-md3/weather.conf"
TTL_SECONDS=1200

mkdir -p "$CACHE_DIR"

# Return cached JSON if fresh
if [[ -f "$CACHE_FILE" && "${1:-}" != "--force" ]]; then
  now=$(date +%s)
  mtime=$(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0)
  if (( now - mtime < TTL_SECONDS )); then
    cat "$CACHE_FILE"
    exit 0
  fi
fi

LAT=""
LON=""
CITY=""
if [[ -f "$CONF_FILE" ]]; then
  # Parse key=value safely without executing arbitrary shell code
  while IFS='=' read -r k v; do
    k="${k// /}"
    v="${v#\"}" ; v="${v%\"}"
    v="${v#\'}" ; v="${v%\'}"
    case "$k" in
      LAT)  [[ "$v" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] && LAT="$v" ;;
      LON)  [[ "$v" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] && LON="$v" ;;
      CITY) CITY="${v:0:48}" ;;
    esac
  done < "$CONF_FILE"
fi

# Auto-detect coordinates without API key if not configured
if [[ -z "$LAT" || -z "$LON" ]]; then
  geo=$(curl -fsS --max-time 5 "https://ipwho.is/" 2>/dev/null || true)
  if [[ -n "$geo" ]] && jq -e '.success == true' >/dev/null 2>&1 <<< "$geo"; then
    LAT=$(jq -r '.latitude' <<< "$geo")
    LON=$(jq -r '.longitude' <<< "$geo")
    CITY=$(jq -r '.city // "Local"' <<< "$geo")
  fi
fi

wmo_info() {
  local code="$1"
  local is_day="${2:-1}"
  case "$code" in
    0)       [[ "$is_day" == "1" ]] && echo "clear_day|Clear" || echo "bedtime|Clear night" ;;
    1|2)     [[ "$is_day" == "1" ]] && echo "partly_cloudy_day|Partly cloudy" || echo "partly_cloudy_night|Partly cloudy" ;;
    3)       echo "cloud|Overcast" ;;
    45|48)   echo "foggy|Fog" ;;
    51|53|55|56|57) echo "rainy_light|Drizzle" ;;
    61|63|65|66|67|80|81|82) echo "rainy|Rain" ;;
    71|73|75|77|85|86) echo "weather_snowy|Snow" ;;
    95|96|99) echo "thunderstorm|Thunderstorm" ;;
    *)       echo "cloud|Cloudy" ;;
  esac
}

# Primary: Open-Meteo
if [[ -n "$LAT" && -n "$LON" ]]; then
  url="https://api.open-meteo.com/v1/forecast?latitude=${LAT}&longitude=${LON}&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day&timezone=auto"
  resp=$(curl -fsS --max-time 6 "$url" 2>/dev/null || true)
  if [[ -n "$resp" ]] && jq -e '.current.temperature_2m != null' >/dev/null 2>&1 <<< "$resp"; then
    temp=$(jq -r '.current.temperature_2m | round' <<< "$resp")
    feels=$(jq -r '.current.apparent_temperature | round' <<< "$resp")
    hum=$(jq -r '.current.relative_humidity_2m | round' <<< "$resp")
    wind=$(jq -r '.current.wind_speed_10m | round' <<< "$resp")
    wcode=$(jq -r '.current.weather_code' <<< "$resp")
    is_day=$(jq -r '.current.is_day // 1' <<< "$resp")
    meta=$(wmo_info "$wcode" "$is_day")
    icon="${meta%%|*}"
    cond="${meta#*|}"

    jq -nc \
      --arg city "${CITY:-Local}" \
      --arg temp "${temp}" \
      --arg feels "${feels}" \
      --arg hum "${hum}" \
      --arg wind "${wind}" \
      --arg cond "$cond" \
      --arg icon "$icon" \
      '{city:$city, temp:($temp|tonumber), feels_like:($feels|tonumber), humidity:($hum|tonumber), wind_kmh:($wind|tonumber), condition:$cond, icon:$icon}' \
      | tee "$CACHE_FILE"
    exit 0
  fi
fi

# Fallback: wttr.in JSON
wttr=$(curl -fsS --max-time 6 "https://wttr.in/?format=j1" 2>/dev/null || true)
if [[ -n "$wttr" ]] && jq -e '.current_condition[0].temp_C != null' >/dev/null 2>&1 <<< "$wttr"; then
  city=$(jq -r '.nearest_area[0].areaName[0].value // "Local"' <<< "$wttr")
  temp=$(jq -r '.current_condition[0].temp_C' <<< "$wttr")
  feels=$(jq -r '.current_condition[0].FeelsLikeC' <<< "$wttr")
  hum=$(jq -r '.current_condition[0].humidity' <<< "$wttr")
  wind=$(jq -r '.current_condition[0].windspeedKmph' <<< "$wttr")
  cond=$(jq -r '.current_condition[0].weatherDesc[0].value // "Weather"' <<< "$wttr")
  jq -nc \
    --arg city "$city" \
    --arg temp "$temp" \
    --arg feels "$feels" \
    --arg hum "$hum" \
    --arg wind "$wind" \
    --arg cond "$cond" \
    '{city:$city, temp:($temp|tonumber), feels_like:($feels|tonumber), humidity:($hum|tonumber), wind_kmh:($wind|tonumber), condition:$cond, icon:"partly_cloudy_day"}' \
    | tee "$CACHE_FILE"
  exit 0
fi

# Offline fallback
echo '{"city":"Offline","temp":0,"feels_like":0,"humidity":0,"wind_kmh":0,"condition":"No connection","icon":"cloud_off"}'
