#!/usr/bin/env bash
# ==============================================================================
# Hyprland Material Design 3 Multi-Theme Rice — Idempotent EndeavourOS Installer
# Target OS: EndeavourOS / Arch Linux
# Usage: ./install.sh [--copy] [--skip-packages] [--theme <name>]
# ==============================================================================
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/hypr-md3-rice"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$HOME/.config.bak.$(date +%Y%m%d_%H%M%S)"

DEPLOY_MODE="symlink"
SKIP_PACKAGES=false
DEFAULT_THEME="graphite"

for ((i = 1; i <= $#; i++)); do
  case "${!i}" in
    --copy)          DEPLOY_MODE="copy" ;;
    --skip-packages) SKIP_PACKAGES=true ;;
    --theme)
      ((i++))
      DEFAULT_THEME="${!i:-graphite}"
      ;;
    -h|--help)
      cat <<EOF
Usage: ./install.sh [OPTIONS]
  --copy           Copy config files instead of symlinking
  --skip-packages  Skip pacman/yay package installation
  --theme <name>   Initial theme (graphite|amethyst|slate|sage|mocha)
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: ${!i}" >&2
      exit 1
      ;;
  esac
done

log()  { printf "\033[1;34m[MD3-RICE]\033[0m %s\n" "$*"; }
ok()   { printf "\033[1;32m[   OK   ]\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m[  WARN  ]\033[0m %s\n" "$*"; }
err()  { printf "\033[1;31m[ ERROR  ]\033[0m %s\n" "$*" >&2; }

if [[ "$EUID" -eq 0 ]]; then
  err "Do not run install.sh as root. Run as your regular user (sudo will be invoked when needed)."
  exit 1
fi

if [[ ! -f /etc/arch-release ]]; then
  warn "This script targets EndeavourOS / Arch Linux. Proceeding anyway..."
fi

# ------------------------------------------------------------------------------
# 1. Backup Existing Configuration Directories
# ------------------------------------------------------------------------------
CONFIG_TARGETS=(
  hypr
  ags
  fuzzel
  gtk-3.0
  gtk-4.0
  qt5ct
  qt6ct
  kitty
  foot
  starship
)

log "Checking existing configs for backup -> $BACKUP_DIR"
BACKUP_CREATED=false
for target in "${CONFIG_TARGETS[@]}"; do
  src="$CONFIG_DIR/$target"
  if [[ -e "$src" || -L "$src" ]]; then
    mkdir -p "$BACKUP_DIR"
    BACKUP_CREATED=true
    cp -aL "$src" "$BACKUP_DIR/$target" 2>/dev/null || cp -a "$src" "$BACKUP_DIR/$target"
  fi
done
if [[ -e "$CONFIG_DIR/starship.toml" || -L "$CONFIG_DIR/starship.toml" ]]; then
  mkdir -p "$BACKUP_DIR"
  BACKUP_CREATED=true
  cp -a "$CONFIG_DIR/starship.toml" "$BACKUP_DIR/starship.toml"
fi

if [[ "$BACKUP_CREATED" == "true" ]]; then
  ok "Backup saved to $BACKUP_DIR"
else
  log "No pre-existing configs found; skipping empty backup directory."
fi

# ------------------------------------------------------------------------------
# 2. Install Packages & Fonts via pacman + yay
# ------------------------------------------------------------------------------
PACMAN_PKGS=(
  # Hyprland ecosystem
  hyprland
  hyprlock
  hypridle
  hyprsunset
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk
  polkit-kde-agent

  # Launcher, terminal (foot), file manager (Nautilus GTK4), Snipping Tool stack & utilities
  fuzzel
  foot
  fastfetch
  nautilus
  ffmpegthumbnailer
  starship
  cliphist
  wl-clipboard
  wayfreeze
  grim
  slurp
  satty
  gradia
  jq
  curl
  dart-sass
  brightnessctl
  playerctl
  power-profiles-daemon
  network-manager-applet
  pavucontrol

  # GTK / Qt theming & icons
  adw-gtk-theme
  qt5ct
  qt6ct
  qt5-wayland
  qt6-wayland
  papirus-icon-theme

  # Required Fonts (Inter + JetBrainsMono Nerd Font)
  inter-font
  ttf-jetbrains-mono-nerd
  noto-fonts
  noto-fonts-emoji
)

AUR_PKGS=(
  # Wallpaper daemon
  swww

  # AGS v2 & Astal GTK3 runtime stack
  aylurs-gtk-shell
  libastal-meta
  libastal-hyprland-git
  libastal-mpris-git
  libastal-notifd-git
  libastal-tray-git
  libastal-wireplumber-git
  libastal-network-git
  libastal-bluetooth-git
  libastal-battery-git
  libastal-powerprofiles-git

  # Material Symbols Rounded icon font + Cursor theme + Apps (mangowm-violet-rice)
  ttf-material-symbols-variable-git
  bibata-cursor-theme-bin
  helium-browser-bin
  ayugram-desktop-bin
)

if [[ "$SKIP_PACKAGES" != "true" ]]; then
  log "Installing official repository packages via pacman..."
  sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"
  ok "Official packages installed."

  if command -v yay >/dev/null 2>&1; then
    log "Installing AUR packages (AGS/Astal, swww, Material Symbols Rounded) via yay..."
    yay -S --needed --noconfirm "${AUR_PKGS[@]}"
    ok "AUR packages installed."
  else
    warn "'yay' not found. Please install AUR packages manually: ${AUR_PKGS[*]}"
  fi

  # Refresh font cache & enable power-profiles-daemon if available
  fc-cache -f >/dev/null 2>&1 || true
  if systemctl list-unit-files | grep -q '^power-profiles-daemon.service'; then
    sudo systemctl enable --now power-profiles-daemon.service >/dev/null 2>&1 || true
  fi
else
  log "Skipping package installation (--skip-packages)."
fi

# ------------------------------------------------------------------------------
# 3. Sync Rice Files into ~/.local/share/hypr-md3-rice
# ------------------------------------------------------------------------------
log "Installing rice payload into $INSTALL_ROOT..."
mkdir -p "$INSTALL_ROOT"
if [[ "$REPO_DIR" != "$INSTALL_ROOT" ]]; then
  cp -a "$REPO_DIR/themes" "$INSTALL_ROOT/"
  cp -a "$REPO_DIR/wallpapers" "$INSTALL_ROOT/"
  cp -a "$REPO_DIR/scripts" "$INSTALL_ROOT/"
  cp -a "$REPO_DIR/config" "$INSTALL_ROOT/"
fi
chmod +x "$INSTALL_ROOT"/scripts/*.sh
ok "Scripts marked executable and payload synced."

# ------------------------------------------------------------------------------
# 4. GPU Detection (lspci) -> Automatic NVIDIA hardware.conf Activation
# ------------------------------------------------------------------------------
HW_CONF="$INSTALL_ROOT/config/hypr/conf.d/hardware.conf"
if command -v lspci >/dev/null 2>&1; then
  GPU_INFO="$(lspci | grep -iE 'vga|3d|display' || true)"
  log "Detected GPU(s): ${GPU_INFO:-unknown}"
  if grep -iq 'nvidia' <<< "$GPU_INFO"; then
    log "NVIDIA GPU detected — activating NVIDIA Wayland variables in hardware.conf..."
    awk '
      /^# --- NVIDIA_BLOCK_START ---/ { in_nv=1; print; next }
      /^# --- NVIDIA_BLOCK_END ---/   { in_nv=0; print; next }
      in_nv && /^# (env =|cursor \{|    no_hardware_cursors|\})/ {
        sub(/^# /, "")
      }
      { print }
    ' "$HW_CONF" > "${HW_CONF}.tmp" && mv "${HW_CONF}.tmp" "$HW_CONF"
    ok "NVIDIA hardware.conf profile enabled (LIBVA_DRIVER_NAME, GBM_BACKEND, NVD_BACKEND)."
  else
    log "Non-NVIDIA GPU detected — keeping default Mesa/Wayland hardware.conf."
  fi
else
  warn "'lspci' not found; leaving hardware.conf in default state."
fi

# Resolve absolute $HOME path inside qt5ct.conf & qt6ct.conf
sed -i "s|__HOME__|$HOME|g" "$INSTALL_ROOT/config/qt5ct/qt5ct.conf"
sed -i "s|__HOME__|$HOME|g" "$INSTALL_ROOT/config/qt6ct/qt6ct.conf"

# ------------------------------------------------------------------------------
# 5. Deploy Configurations to ~/.config (Symlink or Copy)
# ------------------------------------------------------------------------------
log "Deploying configurations to $CONFIG_DIR (mode: $DEPLOY_MODE)..."
mkdir -p "$CONFIG_DIR"

for target in "${CONFIG_TARGETS[@]}"; do
  src="$INSTALL_ROOT/config/$target"
  dst="$CONFIG_DIR/$target"
  if [[ -z "$CONFIG_DIR" || "$CONFIG_DIR" == "/" || -z "$target" ]]; then
    err "Unsafe target path detected: $dst"
    exit 1
  fi
  if [[ -e "$dst" && "$src" -ef "$dst" ]]; then
    continue
  fi
  rm -rf -- "$dst"
  if [[ "$DEPLOY_MODE" == "symlink" ]]; then
    ln -sfn "$src" "$dst"
  else
    cp -a "$src" "$dst"
  fi
done

# Convenience symlink for default Starship lookup path (~/.config/starship.toml)
ln -sfn "$CONFIG_DIR/starship/starship.toml" "$CONFIG_DIR/starship.toml"
ok "All configurations deployed to $CONFIG_DIR."

# Ensure shell initializes Starship (bash & zsh, idempotently)
for rc_file in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [[ -f "$rc_file" ]]; then
    shell_name="$(basename "$rc_file" | sed 's/^\.//;s/rc$//')"
    if ! grep -q 'starship init' "$rc_file"; then
      printf '\n# Material Design 3 Starship Prompt\neval "$(starship init %s)"\n' "$shell_name" >> "$rc_file"
      log "Added Starship init hook to $rc_file"
    fi
  fi
done

# Set GTK dark color-scheme preference via gsettings if available
if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface font-name 'Inter 10' 2>/dev/null || true
fi

# ------------------------------------------------------------------------------
# 6. Apply Default Material Design 3 Theme
# ------------------------------------------------------------------------------
log "Applying default theme: $DEFAULT_THEME"
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  HYPR_MD3_DIR="$INSTALL_ROOT" "$INSTALL_ROOT/scripts/theme-switch.sh" "$DEFAULT_THEME"
else
  HYPR_MD3_DIR="$INSTALL_ROOT" "$INSTALL_ROOT/scripts/theme-switch.sh" "$DEFAULT_THEME" --no-reload --quiet
  # Pre-compile AGS CSS if dart-sass is installed
  if command -v sass >/dev/null 2>&1; then
    sass "$CONFIG_DIR/ags/style/main.scss" "$CONFIG_DIR/ags/style/compiled.css" --no-source-map 2>/dev/null || true
  fi
fi

ok "Hyprland Material Design 3 Rice installed successfully!"
printf "\nNext steps:\n"
printf "  1. Log out and select 'Hyprland' in your display manager (SDDM/GDM/Ly).\n"
printf "  2. Press Super+N for Quick Settings (5-theme swatch picker) or Super+T for theme menu.\n"
printf "  3. Press Super+G (or Super+Tab) to toggle the Desktop Dashboard.\n\n"
