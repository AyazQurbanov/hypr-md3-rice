#!/usr/bin/env bash
# ==============================================================================
# Hyprland Material Design 3 — Unified Theme Switcher
# Source of truth: themes/<theme_name>/tokens.json
# Usage: theme-switch.sh <graphite|amethyst|slate|sage|mocha> [--no-reload] [--quiet]
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RICE_DIR="${HYPR_MD3_DIR:-$(cd -- "$SCRIPT_DIR/.." && pwd)}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-md3"
STATE_FILE="$STATE_DIR/current-theme"

THEME="${1:-graphite}"
NO_RELOAD=false
QUIET=false

shift || true
for arg in "$@"; do
  case "$arg" in
    --no-reload) NO_RELOAD=true ;;
    --quiet)     QUIET=true ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

VALID_THEMES=("graphite" "amethyst" "slate" "sage" "mocha")
IS_VALID=false
for t in "${VALID_THEMES[@]}"; do
  if [[ "$t" == "$THEME" ]]; then
    IS_VALID=true
    break
  fi
done

if [[ "$IS_VALID" != "true" ]]; then
  echo "Error: Unknown theme '$THEME'. Available: ${VALID_THEMES[*]}" >&2
  exit 1
fi

TOKENS_FILE="$RICE_DIR/themes/$THEME/tokens.json"
if [[ ! -f "$TOKENS_FILE" ]]; then
  echo "Error: Tokens file not found: $TOKENS_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "Error: 'jq' is required by theme-switch.sh" >&2
  exit 1
fi

mkdir -p "$STATE_DIR" \
  "$CONFIG_DIR/ags/style" \
  "$CONFIG_DIR/hypr" \
  "$CONFIG_DIR/gtk-3.0" \
  "$CONFIG_DIR/gtk-4.0" \
  "$CONFIG_DIR/fuzzel" \
  "$CONFIG_DIR/qt5ct/colors" \
  "$CONFIG_DIR/qt6ct/colors" \
  "$CONFIG_DIR/kitty" \
  "$CONFIG_DIR/foot" \
  "$CONFIG_DIR/starship"

# Helper to read JSON key
tok() {
  jq -r "$1" "$TOKENS_FILE"
}

# Strip leading '#' for tools expecting bare RRGGBB
strip_hash() {
  echo "${1#\#}"
}

# Convert #RRGGBB to "R, G, B"
hex_to_rgb() {
  local h="${1#\#}"
  printf "%d, %d, %d" "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"
}

# Load metadata
LABEL="$(tok '.label')"
WALLPAPER_FILE="$(basename -- "$(tok '.wallpaper')")"
if [[ ! "$WALLPAPER_FILE" =~ ^[a-zA-Z0-9._-]+$ ]]; then
  echo "Error: Invalid wallpaper filename in $TOKENS_FILE" >&2
  exit 1
fi
WALLPAPER_PATH="$RICE_DIR/wallpapers/$WALLPAPER_FILE"

# Load MD3 color tokens
C_SURFACE="$(tok '.colors.surface')"
C_SURFACE_DIM="$(tok '.colors.surface_dim')"
C_SURFACE_BRIGHT="$(tok '.colors.surface_bright')"
C_SURFACE_LOWEST="$(tok '.colors.surface_container_lowest')"
C_SURFACE_LOW="$(tok '.colors.surface_container_low')"
C_SURFACE_CONTAINER="$(tok '.colors.surface_container')"
C_SURFACE_HIGH="$(tok '.colors.surface_container_high')"
C_SURFACE_HIGHEST="$(tok '.colors.surface_container_highest')"

C_PRIMARY="$(tok '.colors.primary')"
C_ON_PRIMARY="$(tok '.colors.on_primary')"
C_PRIMARY_CONTAINER="$(tok '.colors.primary_container')"
C_ON_PRIMARY_CONTAINER="$(tok '.colors.on_primary_container')"

C_SECONDARY="$(tok '.colors.secondary')"
C_ON_SECONDARY="$(tok '.colors.on_secondary')"
C_SECONDARY_CONTAINER="$(tok '.colors.secondary_container')"
C_ON_SECONDARY_CONTAINER="$(tok '.colors.on_secondary_container')"

C_TERTIARY="$(tok '.colors.tertiary')"
C_ON_TERTIARY="$(tok '.colors.on_tertiary')"
C_TERTIARY_CONTAINER="$(tok '.colors.tertiary_container')"
C_ON_TERTIARY_CONTAINER="$(tok '.colors.on_tertiary_container')"

C_ERROR="$(tok '.colors.error')"
C_ON_ERROR="$(tok '.colors.on_error')"
C_ERROR_CONTAINER="$(tok '.colors.error_container')"
C_ON_ERROR_CONTAINER="$(tok '.colors.on_error_container')"

C_SUCCESS="$(tok '.colors.success')"
C_WARNING="$(tok '.colors.warning')"

C_ON_SURFACE="$(tok '.colors.on_surface')"
C_ON_SURFACE_VARIANT="$(tok '.colors.on_surface_variant')"
C_OUTLINE="$(tok '.colors.outline')"
C_OUTLINE_VARIANT="$(tok '.colors.outline_variant')"
C_INVERSE_SURFACE="$(tok '.colors.inverse_surface')"
C_INVERSE_ON_SURFACE="$(tok '.colors.inverse_on_surface')"
C_INVERSE_PRIMARY="$(tok '.colors.inverse_primary')"
C_SCRIM="$(tok '.colors.scrim')"
C_SHADOW="$(tok '.colors.shadow')"

# Terminal tokens
T_BG="$(tok '.terminal.background')"
T_FG="$(tok '.terminal.foreground')"
T_CURSOR="$(tok '.terminal.cursor')"
T_CURSOR_TEXT="$(tok '.terminal.cursor_text')"
T_SEL_BG="$(tok '.terminal.selection_bg')"
T_SEL_FG="$(tok '.terminal.selection_fg')"
T_C0="$(tok '.terminal.color0')"
T_C1="$(tok '.terminal.color1')"
T_C2="$(tok '.terminal.color2')"
T_C3="$(tok '.terminal.color3')"
T_C4="$(tok '.terminal.color4')"
T_C5="$(tok '.terminal.color5')"
T_C6="$(tok '.terminal.color6')"
T_C7="$(tok '.terminal.color7')"
T_C8="$(tok '.terminal.color8')"
T_C9="$(tok '.terminal.color9')"
T_C10="$(tok '.terminal.color10')"
T_C11="$(tok '.terminal.color11')"
T_C12="$(tok '.terminal.color12')"
T_C13="$(tok '.terminal.color13')"
T_C14="$(tok '.terminal.color14')"
T_C15="$(tok '.terminal.color15')"

# ------------------------------------------------------------------------------
# 1. AGS / Astal (and Waybar / SwayNC compatible) active-theme.scss
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/ags/style/active-theme.scss" <<EOF
// Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)
// Do not edit manually; edit themes/$THEME/tokens.json instead.

\$theme-name: "$THEME";
\$surface: $C_SURFACE;
\$surface-dim: $C_SURFACE_DIM;
\$surface-bright: $C_SURFACE_BRIGHT;
\$surface-container-lowest: $C_SURFACE_LOWEST;
\$surface-container-low: $C_SURFACE_LOW;
\$surface-container: $C_SURFACE_CONTAINER;
\$surface-container-high: $C_SURFACE_HIGH;
\$surface-container-highest: $C_SURFACE_HIGHEST;

\$primary: $C_PRIMARY;
\$on-primary: $C_ON_PRIMARY;
\$primary-container: $C_PRIMARY_CONTAINER;
\$on-primary-container: $C_ON_PRIMARY_CONTAINER;

\$secondary: $C_SECONDARY;
\$on-secondary: $C_ON_SECONDARY;
\$secondary-container: $C_SECONDARY_CONTAINER;
\$on-secondary-container: $C_ON_SECONDARY_CONTAINER;

\$tertiary: $C_TERTIARY;
\$on-tertiary: $C_ON_TERTIARY;
\$tertiary-container: $C_TERTIARY_CONTAINER;
\$on-tertiary-container: $C_ON_TERTIARY_CONTAINER;

\$error: $C_ERROR;
\$on-error: $C_ON_ERROR;
\$error-container: $C_ERROR_CONTAINER;
\$on-error-container: $C_ON_ERROR_CONTAINER;

\$success: $C_SUCCESS;
\$warning: $C_WARNING;

\$on-surface: $C_ON_SURFACE;
\$on-surface-variant: $C_ON_SURFACE_VARIANT;
\$outline: $C_OUTLINE;
\$outline-variant: $C_OUTLINE_VARIANT;

\$inverse-surface: $C_INVERSE_SURFACE;
\$inverse-on-surface: $C_INVERSE_ON_SURFACE;
\$inverse-primary: $C_INVERSE_PRIMARY;

\$scrim: $C_SCRIM;
\$shadow: $C_SHADOW;

// RGB triplets for alpha-blended state layers (MD3 hover 8%, focus/press 12%)
\$primary-rgb: $(hex_to_rgb "$C_PRIMARY");
\$on-surface-rgb: $(hex_to_rgb "$C_ON_SURFACE");
\$surface-rgb: $(hex_to_rgb "$C_SURFACE");
\$surface-container-rgb: $(hex_to_rgb "$C_SURFACE_CONTAINER");
\$outline-variant-rgb: $(hex_to_rgb "$C_OUTLINE_VARIANT");
EOF

# ------------------------------------------------------------------------------
# 2. Hyprland & Hyprlock active-theme.conf
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/hypr/active-theme.conf" <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)

\$md3_theme = $THEME
\$md3_wallpaper = $WALLPAPER_PATH

\$md3_surface = rgb($(strip_hash "$C_SURFACE"))
\$md3_surface_lowest = rgb($(strip_hash "$C_SURFACE_LOWEST"))
\$md3_surface_low = rgb($(strip_hash "$C_SURFACE_LOW"))
\$md3_surface_container = rgb($(strip_hash "$C_SURFACE_CONTAINER"))
\$md3_surface_high = rgb($(strip_hash "$C_SURFACE_HIGH"))
\$md3_surface_highest = rgb($(strip_hash "$C_SURFACE_HIGHEST"))

\$md3_primary = rgb($(strip_hash "$C_PRIMARY"))
\$md3_on_primary = rgb($(strip_hash "$C_ON_PRIMARY"))
\$md3_primary_container = rgb($(strip_hash "$C_PRIMARY_CONTAINER"))
\$md3_on_primary_container = rgb($(strip_hash "$C_ON_PRIMARY_CONTAINER"))

\$md3_secondary = rgb($(strip_hash "$C_SECONDARY"))
\$md3_secondary_container = rgb($(strip_hash "$C_SECONDARY_CONTAINER"))
\$md3_tertiary = rgb($(strip_hash "$C_TERTIARY"))
\$md3_error = rgb($(strip_hash "$C_ERROR"))

\$md3_on_surface = rgb($(strip_hash "$C_ON_SURFACE"))
\$md3_on_surface_variant = rgb($(strip_hash "$C_ON_SURFACE_VARIANT"))
\$md3_outline = rgb($(strip_hash "$C_OUTLINE"))
\$md3_outline_variant = rgb($(strip_hash "$C_OUTLINE_VARIANT"))

# Alpha variants for Hyprland borders, shadows & hyprlock overlays
\$md3_border_active = rgba($(strip_hash "$C_PRIMARY")cc)
\$md3_border_active_alt = rgba($(strip_hash "$C_TERTIARY")99)
\$md3_border_inactive = rgba($(strip_hash "$C_OUTLINE_VARIANT")bb)
\$md3_shadow_color = rgba($(strip_hash "$C_SHADOW")88)
\$md3_lock_card = rgba($(strip_hash "$C_SURFACE_CONTAINER")d9)
\$md3_lock_input = rgba($(strip_hash "$C_SURFACE_HIGH")ee)
EOF

# ------------------------------------------------------------------------------
# 3. GTK3 & GTK4 active-theme.css (adw-gtk3-dark / Libadwaita overrides)
# ------------------------------------------------------------------------------
GTK_CSS="$(cat <<EOF
/* Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME) */

@define-color accent_color $C_PRIMARY;
@define-color accent_bg_color $C_PRIMARY_CONTAINER;
@define-color accent_fg_color $C_ON_PRIMARY_CONTAINER;

@define-color destructive_color $C_ERROR;
@define-color destructive_bg_color $C_ERROR_CONTAINER;
@define-color destructive_fg_color $C_ON_ERROR_CONTAINER;

@define-color success_color $C_SUCCESS;
@define-color warning_color $C_WARNING;
@define-color error_color $C_ERROR;

@define-color window_bg_color $C_SURFACE;
@define-color window_fg_color $C_ON_SURFACE;

@define-color view_bg_color $C_SURFACE_LOW;
@define-color view_fg_color $C_ON_SURFACE;

@define-color headerbar_bg_color $C_SURFACE_CONTAINER;
@define-color headerbar_fg_color $C_ON_SURFACE;
@define-color headerbar_border_color $C_OUTLINE_VARIANT;
@define-color headerbar_backdrop_color $C_SURFACE_LOW;
@define-color headerbar_shade_color rgba(0, 0, 0, 0.32);

@define-color card_bg_color $C_SURFACE_CONTAINER;
@define-color card_fg_color $C_ON_SURFACE;
@define-color card_shade_color rgba(0, 0, 0, 0.28);

@define-color dialog_bg_color $C_SURFACE_HIGH;
@define-color dialog_fg_color $C_ON_SURFACE;

@define-color popover_bg_color $C_SURFACE_HIGH;
@define-color popover_fg_color $C_ON_SURFACE;

@define-color sidebar_bg_color $C_SURFACE_LOW;
@define-color sidebar_fg_color $C_ON_SURFACE;
@define-color sidebar_backdrop_color $C_SURFACE_LOWEST;
@define-color sidebar_shade_color rgba(0, 0, 0, 0.22);

@define-color secondary_sidebar_bg_color $C_SURFACE_LOWEST;
@define-color secondary_sidebar_fg_color $C_ON_SURFACE_VARIANT;

@define-color shade_color rgba(0, 0, 0, 0.32);
@define-color scrollbar_outline_color $C_OUTLINE_VARIANT;
EOF
)"
printf "%s\n" "$GTK_CSS" > "$CONFIG_DIR/gtk-3.0/active-theme.css"
printf "%s\n" "$GTK_CSS" > "$CONFIG_DIR/gtk-4.0/active-theme.css"

# ------------------------------------------------------------------------------
# 4. Fuzzel active-theme.ini (MD3 Search Bar palette)
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/fuzzel/active-theme.ini" <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)

[colors]
background=$(strip_hash "$C_SURFACE_CONTAINER")f5
text=$(strip_hash "$C_ON_SURFACE")ff
prompt=$(strip_hash "$C_PRIMARY")ff
placeholder=$(strip_hash "$C_ON_SURFACE_VARIANT")cc
input=$(strip_hash "$C_ON_SURFACE")ff
match=$(strip_hash "$C_PRIMARY")ff
selection=$(strip_hash "$C_PRIMARY_CONTAINER")ff
selection-text=$(strip_hash "$C_ON_PRIMARY_CONTAINER")ff
selection-match=$(strip_hash "$C_PRIMARY")ff
counter=$(strip_hash "$C_ON_SURFACE_VARIANT")ff
border=$(strip_hash "$C_OUTLINE_VARIANT")ff
EOF

# ------------------------------------------------------------------------------
# 5. Qt5ct & Qt6ct active-theme.ini (20-role QPalette ColorScheme)
# ------------------------------------------------------------------------------
QT_ON_SURF="#ff$(strip_hash "$C_ON_SURFACE")"
QT_ON_VAR="#ff$(strip_hash "$C_ON_SURFACE_VARIANT")"
QT_DIS_FG="#ff$(strip_hash "$C_OUTLINE")"
QT_SURF="#ff$(strip_hash "$C_SURFACE")"
QT_LOW="#ff$(strip_hash "$C_SURFACE_LOW")"
QT_CONT="#ff$(strip_hash "$C_SURFACE_CONTAINER")"
QT_HIGH="#ff$(strip_hash "$C_SURFACE_HIGH")"
QT_HIGHEST="#ff$(strip_hash "$C_SURFACE_HIGHEST")"
QT_LOWEST="#ff$(strip_hash "$C_SURFACE_LOWEST")"
QT_PRIM="#ff$(strip_hash "$C_PRIMARY")"
QT_ON_PRIM="#ff$(strip_hash "$C_ON_PRIMARY")"
QT_PCONT="#ff$(strip_hash "$C_PRIMARY_CONTAINER")"
QT_ON_PCONT="#ff$(strip_hash "$C_ON_PRIMARY_CONTAINER")"
QT_TERT="#ff$(strip_hash "$C_TERTIARY")"
QT_OUTV="#ff$(strip_hash "$C_OUTLINE_VARIANT")"

QT_SCHEME="$(cat <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)
[ColorScheme]
active_colors=$QT_ON_SURF, $QT_CONT, $QT_HIGHEST, $QT_HIGH, $QT_LOWEST, $QT_OUTV, $QT_ON_SURF, $QT_ON_SURF, $QT_ON_SURF, $QT_LOW, $QT_SURF, $QT_LOWEST, $QT_PCONT, $QT_ON_PCONT, $QT_PRIM, $QT_TERT, $QT_CONT, $QT_LOWEST, $QT_HIGH, $QT_ON_SURF, $QT_ON_VAR
disabled_colors=$QT_DIS_FG, $QT_CONT, $QT_HIGHEST, $QT_HIGH, $QT_LOWEST, $QT_OUTV, $QT_DIS_FG, $QT_DIS_FG, $QT_DIS_FG, $QT_LOW, $QT_SURF, $QT_LOWEST, $QT_HIGH, $QT_DIS_FG, $QT_DIS_FG, $QT_DIS_FG, $QT_CONT, $QT_LOWEST, $QT_HIGH, $QT_DIS_FG, $QT_DIS_FG
inactive_colors=$QT_ON_SURF, $QT_CONT, $QT_HIGHEST, $QT_HIGH, $QT_LOWEST, $QT_OUTV, $QT_ON_SURF, $QT_ON_SURF, $QT_ON_SURF, $QT_LOW, $QT_SURF, $QT_LOWEST, $QT_HIGH, $QT_ON_SURF, $QT_PRIM, $QT_TERT, $QT_CONT, $QT_LOWEST, $QT_HIGH, $QT_ON_SURF, $QT_ON_VAR
EOF
)"
printf "%s\n" "$QT_SCHEME" > "$CONFIG_DIR/qt5ct/colors/active-theme.ini"
printf "%s\n" "$QT_SCHEME" > "$CONFIG_DIR/qt6ct/colors/active-theme.ini"

# ------------------------------------------------------------------------------
# 6. Kitty active-theme.conf
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/kitty/active-theme.conf" <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)

foreground              $T_FG
background              $T_BG
selection_foreground    $T_SEL_FG
selection_background    $T_SEL_BG

cursor                  $T_CURSOR
cursor_text_color       $T_CURSOR_TEXT
url_color               $C_PRIMARY

active_border_color     $C_PRIMARY
inactive_border_color   $C_OUTLINE_VARIANT
bell_border_color       $C_WARNING

active_tab_foreground   $C_ON_PRIMARY_CONTAINER
active_tab_background   $C_PRIMARY_CONTAINER
inactive_tab_foreground $C_ON_SURFACE_VARIANT
inactive_tab_background $C_SURFACE_CONTAINER
tab_bar_background      $C_SURFACE_LOWEST

color0  $T_C0
color1  $T_C1
color2  $T_C2
color3  $T_C3
color4  $T_C4
color5  $T_C5
color6  $T_C6
color7  $T_C7
color8  $T_C8
color9  $T_C9
color10 $T_C10
color11 $T_C11
color12 $T_C12
color13 $T_C13
color14 $T_C14
color15 $T_C15
EOF

# ------------------------------------------------------------------------------
# 7. Foot active-theme.ini
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/foot/active-theme.ini" <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)

[cursor]
color=$(strip_hash "$T_CURSOR_TEXT") $(strip_hash "$T_CURSOR")

[colors]
alpha=0.96
background=$(strip_hash "$T_BG")
foreground=$(strip_hash "$T_FG")
selection-foreground=$(strip_hash "$T_SEL_FG")
selection-background=$(strip_hash "$T_SEL_BG")
urls=$(strip_hash "$C_PRIMARY")

regular0=$(strip_hash "$T_C0")
regular1=$(strip_hash "$T_C1")
regular2=$(strip_hash "$T_C2")
regular3=$(strip_hash "$T_C3")
regular4=$(strip_hash "$T_C4")
regular5=$(strip_hash "$T_C5")
regular6=$(strip_hash "$T_C6")
regular7=$(strip_hash "$T_C7")

bright0=$(strip_hash "$T_C8")
bright1=$(strip_hash "$T_C9")
bright2=$(strip_hash "$T_C10")
bright3=$(strip_hash "$T_C11")
bright4=$(strip_hash "$T_C12")
bright5=$(strip_hash "$T_C13")
bright6=$(strip_hash "$T_C14")
bright7=$(strip_hash "$T_C15")
EOF

# ------------------------------------------------------------------------------
# 8. Starship prompt (MD3 pill prompt with active palette)
# ------------------------------------------------------------------------------
cat > "$CONFIG_DIR/starship/starship.toml" <<EOF
# Auto-generated by theme-switch.sh — Theme: $LABEL ($THEME)
"\$schema" = 'https://starship.rs/config-schema.json'

add_newline = true
palette = 'md3'

format = """
[](surface_container)\
\$os\
\$directory\
[](fg:surface_container bg:primary_container)\
\$git_branch\
\$git_status\
[](fg:primary_container bg:surface_high)\
\$python\
\$nodejs\
\$rust\
\$golang\
[](fg:surface_high)\
\$fill\
\$cmd_duration\
\$time\
\$line_break\
\$character"""

[palettes.md3]
surface = '$C_SURFACE'
surface_container = '$C_SURFACE_CONTAINER'
surface_high = '$C_SURFACE_HIGH'
primary = '$C_PRIMARY'
on_primary = '$C_ON_PRIMARY'
primary_container = '$C_PRIMARY_CONTAINER'
on_primary_container = '$C_ON_PRIMARY_CONTAINER'
secondary = '$C_SECONDARY'
tertiary = '$C_TERTIARY'
on_surface = '$C_ON_SURFACE'
on_surface_variant = '$C_ON_SURFACE_VARIANT'
outline = '$C_OUTLINE'
error = '$C_ERROR'
success = '$C_SUCCESS'

[os]
disabled = false
style = 'bg:surface_container fg:primary'

[os.symbols]
EndeavourOS = ' '
Arch = ' '
Linux = ' '

[directory]
style = 'bg:surface_container fg:on_surface bold'
format = '[ \$path ](\$style)'
truncation_length = 3
truncation_symbol = '…/'

[git_branch]
symbol = ''
style = 'bg:primary_container fg:on_primary_container bold'
format = '[ \$symbol \$branch ](\$style)'

[git_status]
style = 'bg:primary_container fg:primary'
format = '[\$all_status\$ahead_behind ](\$style)'

[python]
symbol = ''
style = 'bg:surface_high fg:tertiary'
format = '[ \$symbol (\$version) ](\$style)'

[nodejs]
symbol = ''
style = 'bg:surface_high fg:success'
format = '[ \$symbol (\$version) ](\$style)'

[rust]
symbol = ''
style = 'bg:surface_high fg:secondary'
format = '[ \$symbol (\$version) ](\$style)'

[golang]
symbol = ''
style = 'bg:surface_high fg:primary'
format = '[ \$symbol (\$version) ](\$style)'

[fill]
symbol = ' '

[cmd_duration]
min_time = 1500
style = 'fg:on_surface_variant'
format = '[󱦟 \$duration ](\$style)'

[time]
disabled = false
time_format = '%H:%M'
style = 'fg:outline'
format = '[\$time](\$style)'

[character]
success_symbol = '[❯](bold primary)'
error_symbol = '[❯](bold error)'
vimcmd_symbol = '[❮](bold tertiary)'
EOF

# Persist current theme state
printf "%s\n" "$THEME" > "$STATE_FILE"

# ------------------------------------------------------------------------------
# 9. Live Reload (skipped when --no-reload is passed)
# ------------------------------------------------------------------------------
if [[ "$NO_RELOAD" == "true" ]]; then
  exit 0
fi

# Compile AGS SCSS & trigger instant CSS hot-reload
if command -v sass >/dev/null 2>&1 && [[ -f "$CONFIG_DIR/ags/style/main.scss" ]]; then
  sass "$CONFIG_DIR/ags/style/main.scss" "$CONFIG_DIR/ags/style/compiled.css" --no-source-map 2>/dev/null || true
fi

if command -v ags >/dev/null 2>&1 && pgrep -x gjs >/dev/null 2>&1; then
  ags request "theme-changed:$THEME" >/dev/null 2>&1 || true
  ags request "reload-css" >/dev/null 2>&1 || true
fi

# Reload Hyprland compositor config
if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  hyprctl reload >/dev/null 2>&1 || true
fi

# Live-reload running Kitty terminals
if command -v kitty >/dev/null 2>&1 && pgrep -x kitty >/dev/null 2>&1; then
  pkill -USR1 -x kitty >/dev/null 2>&1 || true
fi

# Smooth MD3 wallpaper transition via swww
if command -v swww >/dev/null 2>&1 && [[ -f "$WALLPAPER_PATH" ]]; then
  if pgrep -x swww-daemon >/dev/null 2>&1; then
    swww img "$WALLPAPER_PATH" \
      --transition-type grow \
      --transition-pos 0.85,0.15 \
      --transition-duration 0.7 \
      --transition-fps 60 \
      --transition-bezier 0.2,0.0,0.0,1.0 >/dev/null 2>&1 || true
  fi
fi

# Optional notification
if [[ "$QUIET" != "true" ]] && command -v notify-send >/dev/null 2>&1; then
  notify-send -a "Theme Engine" -i "preferences-desktop-theme" \
    "Material Design 3 Theme" "Switched palette to $LABEL" || true
fi
