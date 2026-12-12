#!/usr/bin/env bash
# arch-mono installer. Run it as your normal user on a fresh Arch install
# (for example right after archinstall), from inside this folder:
#
#   bash install.sh
#
# It installs the packages, turns on NetworkManager / Bluetooth / power
# profiles, backs up any config it would replace, and copies the new one in.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
ask()  { local a=""; read -r -p "    $1 [y/N] " a || true; [[ $a == [yYsS]* ]]; }

[[ -f /etc/arch-release ]] || { echo "This installer is for Arch Linux."; exit 1; }
[[ $EUID -ne 0 ]] || { echo "Run it as your normal user; it uses sudo when it needs to."; exit 1; }
command -v sudo >/dev/null || { echo "sudo is required."; exit 1; }
[[ -z ${WALLPAPER_GAP-} || $WALLPAPER_GAP =~ ^[0-9]+$ ]] || { echo "WALLPAPER_GAP must be a number."; exit 1; }

# ------------------------------------------------------------------ packages
say "Installing packages"
mapfile -t pkgs < <(grep -vE '^[[:space:]]*(#|$)' "$here/packages.txt")
sudo pacman -Syu --needed --noconfirm "${pkgs[@]}"

# ------------------------------------------------------------------ services
say "Enabling NetworkManager, Bluetooth and power profiles"
sudo systemctl enable --now NetworkManager.service bluetooth.service power-profiles-daemon.service
for svc in iwd.service systemd-networkd.service dhcpcd.service; do
  if systemctl is-enabled --quiet "$svc" 2>/dev/null; then
    note "$svc is enabled too. The bar's network menu needs NetworkManager to be the only one in charge."
    if ask "Disable $svc now?"; then sudo systemctl disable --now "$svc"; fi
  fi
done

# ------------------------------------------------------------------ backup
stamp="$(date +%Y%m%d-%H%M%S)"
backup="$config/arch-mono-backup-$stamp"
say "Backing up config that will be replaced"
saved=0
for d in hypr quickshell/mono foot gtk-3.0/settings.ini gtk-4.0/settings.ini; do
  if [[ -e "$config/$d" ]]; then
    mkdir -p "$backup/$(dirname "$d")"
    cp -a "$config/$d" "$backup/$d"
    note "saved $d"
    saved=1
  fi
done
if [[ $saved == 1 ]]; then note "→ $backup"; else note "nothing to back up"; fi

# ------------------------------------------------------------------ copy
say "Copying config"
mkdir -p "$config/hypr" "$config/quickshell" "$config/foot" "$config/gtk-3.0" "$config/gtk-4.0"
cp -f  "$here/config/hypr/hyprland.lua" "$config/hypr/hyprland.lua"
rm -rf "$config/quickshell/mono"
cp -a  "$here/config/quickshell/mono" "$config/quickshell/mono"
chmod +x "$config/quickshell/mono/scripts/"*
# The wallpaper is drawn live by the shell from this dot-art text.
mkdir -p "$config/quickshell/mono/assets"
cp -f  "$here/wallpaper/creation-of-adam.txt" "$config/quickshell/mono/assets/creation-of-adam.txt"
# Space between the fingertips on the wallpaper, in dot columns (default 3).
if [[ -n ${WALLPAPER_GAP-} ]]; then
  sed -i "s/wallpaperGap: [0-9]*/wallpaperGap: $WALLPAPER_GAP/" "$config/quickshell/mono/Commons/Theme.qml"
  note "wallpaper gap: $WALLPAPER_GAP"
fi
cp -f  "$here/config/foot/foot.ini" "$config/foot/foot.ini"
cp -f  "$here/config/gtk-3.0/settings.ini" "$config/gtk-3.0/settings.ini"
cp -f  "$here/config/gtk-4.0/settings.ini" "$config/gtk-4.0/settings.ini"
xdg-user-dirs-update || true

# ------------------------------------------------------------------ keyboard
# Default: US International with dead keys (us + intl). Override without
# prompts with KB_LAYOUT=latam KB_VARIANT= bash install.sh
say "Keyboard layout"
layout="${KB_LAYOUT-}"
variant="${KB_VARIANT-intl}"
if [[ -z ${KB_LAYOUT+x} ]]; then
  read -r -p "    Layout [us] (us, latam, es...): " answer || answer=""
  layout="${answer:-us}"
  if [[ $layout == us ]]; then
    read -r -p "    Variant [intl] (intl = dead keys for accents, \"none\" = plain US): " answer || answer=""
    variant="${answer:-intl}"
  else
    variant=""
  fi
fi
[[ $variant == none ]] && variant=""
sed -i "s/^local kb_layout  = \".*\"/local kb_layout  = \"$layout\"/" "$config/hypr/hyprland.lua"
sed -i "s/^local kb_variant = \".*\"/local kb_variant = \"$variant\"/" "$config/hypr/hyprland.lua"
note "Hyprland keyboard: $layout${variant:+ ($variant)}"

# ------------------------------------------------------------------ autostart
say "Starting Hyprland"
case "$(basename "${SHELL:-bash}")" in
  zsh) profile="$HOME/.zprofile" ;;
  *)   profile="$HOME/.bash_profile" ;;
esac
line='[ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ] && exec start-hyprland'
if grep -qxF "$line" "$profile" 2>/dev/null; then
  note "Already starts automatically on TTY1."
elif ask "Start Hyprland automatically when you log in on TTY1?"; then
  printf '\n# arch-mono: start Hyprland on TTY1\n%s\n' "$line" >> "$profile"
  note "Added to $profile"
else
  note "Start it yourself with: start-hyprland"
fi

say "Done"
note "Log out and back in on TTY1 (or run start-hyprland)."
note "Super+Space apps · Super+Enter terminal · Super+Esc Arch menu · Super+W close"
