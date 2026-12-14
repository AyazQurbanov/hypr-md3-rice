#!/usr/bin/env bash
# ==============================================================================
# System Telemetry Collector for AGS Desktop Dashboard
# Outputs compact JSON: cpu, ram, gpu (NVIDIA/AMD/Intel), temps, root disk
# ==============================================================================
set -euo pipefail

# 1. CPU usage (delta across /proc/stat cached in private user runtime/cache dir)
STATE_BASE="${XDG_RUNTIME_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/hypr-md3}"
mkdir -p "$STATE_BASE"
chmod 700 "$STATE_BASE" 2>/dev/null || true
STAT_CACHE="$STATE_BASE/hypr-md3-cpu.stat"
read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
TOTAL1=$((u1 + n1 + s1 + i1 + w1 + q1 + sq1 + st1))
IDLE1=$((i1 + w1))

CPU_PCT=0
if [[ -f "$STAT_CACHE" ]]; then
  read -r TOTAL0 IDLE0 < "$STAT_CACHE" || true
  DT=$((TOTAL1 - ${TOTAL0:-0}))
  DI=$((IDLE1 - ${IDLE0:-0}))
  if (( DT > 0 )); then
    CPU_PCT=$(( (100 * (DT - DI)) / DT ))
  fi
fi
printf "%s %s\n" "$TOTAL1" "$IDLE1" > "$STAT_CACHE"

# 2. RAM usage (from /proc/meminfo)
MEM_TOTAL_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
MEM_AVAIL_KB=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
MEM_USED_KB=$((MEM_TOTAL_KB - MEM_AVAIL_KB))
RAM_PCT=$(( (100 * MEM_USED_KB) / (MEM_TOTAL_KB > 0 ? MEM_TOTAL_KB : 1) ))
RAM_USED_GB=$(awk -v k="$MEM_USED_KB" 'BEGIN {printf "%.1f", k/1048576}')
RAM_TOTAL_GB=$(awk -v k="$MEM_TOTAL_KB" 'BEGIN {printf "%.1f", k/1048576}')

# 3. CPU temperature (coretemp / k10temp / zenpower / acpitz fallback)
CPU_TEMP=0
for hw in /sys/class/hwmon/hwmon*; do
  [[ -r "$hw/name" ]] || continue
  hname=$(<"$hw/name")
  if [[ "$hname" =~ ^(coretemp|k10temp|zenpower|amdgpu_cpu)$ ]]; then
    if [[ -r "$hw/temp1_input" ]]; then
      raw=$(<"$hw/temp1_input")
      CPU_TEMP=$((raw / 1000))
      break
    fi
  fi
done
if (( CPU_TEMP == 0 )) && [[ -r /sys/class/thermal/thermal_zone0/temp ]]; then
  raw=$(</sys/class/thermal/thermal_zone0/temp)
  CPU_TEMP=$((raw / 1000))
fi

# 4. GPU usage & temperature (NVIDIA -> AMDGPU -> Intel)
GPU_PCT=0
GPU_TEMP=0
GPU_VENDOR="none"

if command -v nvidia-smi >/dev/null 2>&1; then
  nv_out=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 || true)
  if [[ -n "$nv_out" ]]; then
    GPU_VENDOR="NVIDIA"
    GPU_PCT=$(awk -F',' '{gsub(/ /,"",$1); print $1}' <<< "$nv_out")
    GPU_TEMP=$(awk -F',' '{gsub(/ /,"",$2); print $2}' <<< "$nv_out")
  fi
else
  # AMDGPU sysfs
  for card in /sys/class/drm/card*/device; do
    if [[ -r "$card/gpu_busy_percent" ]]; then
      GPU_VENDOR="AMD"
      GPU_PCT=$(<"$card/gpu_busy_percent")
      for hw in "$card"/hwmon/hwmon*; do
        if [[ -r "$hw/temp1_input" ]]; then
          raw=$(<"$hw/temp1_input")
          GPU_TEMP=$((raw / 1000))
          break
        fi
      done
      break
    fi
  done

  # Intel i915/xe frequency ratio fallback
  if [[ "$GPU_VENDOR" == "none" ]]; then
    for card in /sys/class/drm/card*; do
      if [[ -r "$card/gt_cur_freq_mhz" && -r "$card/gt_max_freq_mhz" ]]; then
        GPU_VENDOR="Intel"
        cur=$(<"$card/gt_cur_freq_mhz")
        max=$(<"$card/gt_max_freq_mhz")
        (( max > 0 )) && GPU_PCT=$(( (100 * cur) / max ))
        GPU_TEMP=$CPU_TEMP
        break
      fi
    done
  fi
fi

# 5. Root disk usage
read -r DISK_TOTAL_GB DISK_USED_GB DISK_PCT < <(
  df -BG --output=size,used,pcent / | awk 'NR==2 {gsub(/G/,"",$1); gsub(/G/,"",$2); gsub(/%/,"",$3); print $1, $2, $3}'
)

printf '{"cpu":%d,"cpu_temp":%d,"ram":%d,"ram_used":"%s","ram_total":"%s","gpu":%d,"gpu_temp":%d,"gpu_vendor":"%s","disk":%d,"disk_used":"%s","disk_total":"%s"}\n' \
  "$CPU_PCT" "$CPU_TEMP" "$RAM_PCT" "$RAM_USED_GB" "$RAM_TOTAL_GB" \
  "$GPU_PCT" "$GPU_TEMP" "$GPU_VENDOR" \
  "${DISK_PCT:-0}" "${DISK_USED_GB:-0}" "${DISK_TOTAL_GB:-0}"
