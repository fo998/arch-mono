#!/usr/bin/env bash
# arch-mono installer. Run it as your normal user on a fresh Arch install
# (for example right after archinstall), from inside this folder:
#
#   bash install.sh
#
# It installs the desktop, the graphics drivers for your GPU and the apps in
# apps.txt / apps-aur.txt / webapps.txt, backs up any config it would replace,
# and copies the new one in. Running it again updates everything.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
warn() { printf '    \033[1m!\033[0m %s\n' "$*"; }
ask()  { local a=""; read -r -p "    $1 [y/N] " a || true; [[ $a == [yYsS]* ]]; }
has()  { pacman -Qq "$1" >/dev/null 2>&1; }
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }

# Package names from a list file: drops comments and blank lines.
list() { [[ -f $1 ]] && sed -e 's/#.*//' "$1" | tr -s ' \t' '\n' | grep -v '^$' || true; }

[[ -f /etc/arch-release ]] || { echo "This installer is for Arch Linux."; exit 1; }
[[ $EUID -ne 0 ]] || { echo "Run it as your normal user; it uses sudo when it needs to."; exit 1; }
command -v sudo >/dev/null || { echo "sudo is required."; exit 1; }
[[ -z ${WALLPAPER_GAP-} || $WALLPAPER_GAP =~ ^[0-9]+$ ]] || { echo "WALLPAPER_GAP must be a number."; exit 1; }

# Ask for the password once and keep sudo awake while long AUR builds run.
sudo -v
( while sleep 50; do sudo -n true 2>/dev/null || exit; kill -0 "$$" 2>/dev/null || exit; done ) &
keepalive=$!
trap 'kill "$keepalive" 2>/dev/null || true' EXIT

failed=()

mapfile -t apps     < <(list "$here/apps.txt")
mapfile -t aur_apps < <(list "$here/apps-aur.txt")
wants_steam=0
for p in "${apps[@]}"; do [[ $p == steam ]] && wants_steam=1; done

# ------------------------------------------------------------------ multilib
# Steam and the 32-bit graphics drivers live in the multilib repo.
if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
  say "Turning on the multilib repo"
  sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
fi

# ------------------------------------------------------------------ graphics
# Read the GPUs from sysfs (vendor, PCI class 0x03xxxx = display, device id).
say "Detecting graphics"
gpu_pkgs=() gpu_aur=() intel=0 amd=0 nvidia=0 nvidia_legacy=0 virtual=0
for dev in "${ARCH_MONO_PCI:-/sys/bus/pci/devices}"/*; do
  [[ -r $dev/class && $(<"$dev/class") == 0x03* ]] || continue
  id=$(<"$dev/device")
  case $(<"$dev/vendor") in
    0x8086) intel=1 ;;
    0x1002) amd=1 ;;
    0x10de)
      if (( id >= 0x1e00 )); then nvidia=1                     # RTX 20 / GTX 16 and newer
      elif (( id >= 0x1340 )); then nvidia=1; nvidia_legacy=1  # GTX 900 / 10 series
      else warn "This NVIDIA card is too old for the current drivers; it will use nouveau."
      fi ;;
    0x1af4|0x15ad|0x1234|0x80ee) virtual=1 ;;                  # QEMU/virtio, VMware, VirtualBox
  esac
done

if (( intel )); then
  note "Intel graphics"
  gpu_pkgs+=(vulkan-intel intel-media-driver)
  (( wants_steam )) && gpu_pkgs+=(lib32-vulkan-intel)
fi
if (( amd )); then
  note "AMD graphics"
  gpu_pkgs+=(vulkan-radeon)
  (( wants_steam )) && gpu_pkgs+=(lib32-vulkan-radeon)
fi
nvidia_mode=""
if (( nvidia )); then
  if (( intel || amd )); then nvidia_mode="hybrid"; gpu_pkgs+=(nvidia-prime); else nvidia_mode="display"; fi
  # DKMS builds the driver for every installed kernel, so add their headers.
  for k in linux linux-lts linux-zen linux-hardened; do has "$k" && gpu_pkgs+=("$k-headers"); done
  if (( nvidia_legacy )); then
    note "NVIDIA graphics (GTX 900/10 series, 580xx driver from the AUR)"
    nvidia_mode+="-legacy"
    gpu_aur+=(nvidia-580xx-dkms nvidia-580xx-utils)
    (( wants_steam )) && gpu_aur+=(lib32-nvidia-580xx-utils)
  else
    note "NVIDIA graphics ($nvidia_mode)"
    gpu_pkgs+=(nvidia-open-dkms nvidia-utils libva-nvidia-driver)
    (( wants_steam )) && gpu_pkgs+=(lib32-nvidia-utils)
  fi
fi
if (( virtual )) && ! (( intel || amd || nvidia )); then
  note "Virtual machine graphics"
  gpu_pkgs+=(vulkan-virtio vulkan-swrast)
  (( wants_steam )) && gpu_pkgs+=(lib32-vulkan-virtio lib32-vulkan-swrast)
fi
(( intel || amd || nvidia || virtual )) || note "No known GPU found; using the generic drivers."

# ------------------------------------------------------------------ packages
# Install a list of packages; if the whole batch fails, try them one by one so
# one bad name doesn't stop the rest. $1 = pacman | yay.
install_list() {
  local tool=$1; shift
  (( $# )) || return 0
  local cmd=(sudo pacman -S --needed --noconfirm)
  [[ $tool == yay ]] && cmd=(yay -S --needed --noconfirm --answerclean None --answerdiff None --removemake)
  "${cmd[@]}" "$@" && return 0
  warn "Retrying one by one..."
  local p
  for p in "$@"; do "${cmd[@]}" "$p" || { warn "Couldn't install $p"; failed+=("$p"); }; done
}

say "Installing the desktop"
mapfile -t pkgs < <(list "$here/packages.txt")
sudo pacman -Syu --needed --noconfirm "${pkgs[@]}"

say "Installing graphics drivers"
install_list pacman "${gpu_pkgs[@]}"

say "Installing apps (apps.txt)"
install_list pacman "${apps[@]}"

say "Installing AUR apps (apps-aur.txt)"
if ! command -v yay >/dev/null; then
  note "Installing yay, the AUR helper"
  tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
fi
install_list yay "${gpu_aur[@]}" "${aur_apps[@]}"

# NVIDIA: load the driver early so Hyprland gets the screen from the start.
if (( nvidia )) && { has nvidia-utils || has nvidia-580xx-utils; }; then
  say "Setting up the NVIDIA driver"
  echo 'options nvidia_drm modeset=1' | sudo tee /etc/modprobe.d/nvidia.conf >/dev/null
  sudo mkdir -p /etc/mkinitcpio.conf.d
  echo 'MODULES+=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)' | sudo tee /etc/mkinitcpio.conf.d/nvidia.conf >/dev/null
  sudo mkinitcpio -P
fi

# External monitor brightness from the display panel goes over DDC/CI (ddcutil).
if has ddcutil && [[ ! -e /etc/modules-load.d/i2c-dev.conf ]]; then
  note "Loading i2c-dev for monitor brightness (DDC/CI)"
  echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
  sudo modprobe i2c-dev || true
fi

# ------------------------------------------------------------------ services
say "Enabling NetworkManager, Bluetooth and power profiles"
sudo systemctl enable --now NetworkManager.service bluetooth.service power-profiles-daemon.service
for svc in iwd.service systemd-networkd.service dhcpcd.service; do
  if systemctl is-enabled --quiet "$svc" 2>/dev/null; then
    note "$svc is enabled too. The bar's network menu needs NetworkManager to be the only one in charge."
    if ask "Disable $svc now?"; then sudo systemctl disable --now "$svc"; fi
  fi
done

# DNS for every network: Cloudflare (1.1.1.1), with Google (8.8.8.8) as backup.
# Change them in etc/NetworkManager/conf.d/arch-mono-dns.conf.
sudo install -Dm644 "$here/etc/NetworkManager/conf.d/arch-mono-dns.conf" /etc/NetworkManager/conf.d/arch-mono-dns.conf
sudo systemctl reload NetworkManager.service || true
note "DNS: 1.1.1.1 (Cloudflare), backup 8.8.8.8 (Google)"

# Firewall: block connections from outside, let everything out. The virbr0
# rules let virtual machines (virt-manager / QEMU) reach the internet.
if has ufw; then
  say "Turning on the firewall (ufw)"
  sudo ufw default deny incoming >/dev/null
  sudo ufw default allow outgoing >/dev/null
  sudo ufw allow in on virbr0 >/dev/null
  sudo ufw route allow in on virbr0 >/dev/null
  sudo ufw route allow out on virbr0 >/dev/null
  sudo ufw --force enable >/dev/null
  sudo systemctl enable ufw.service
fi

# Unlock the keyring at login, so apps (Claude, Bitwarden, Discord...) remember
# their sign-in without asking for a keyring password.
if has gnome-keyring && ! grep -q pam_gnome_keyring /etc/pam.d/login; then
  note "Unlocking the keyring at login"
  printf '%s\n' 'auth       optional     pam_gnome_keyring.so' \
                'session    optional     pam_gnome_keyring.so auto_start' | sudo tee -a /etc/pam.d/login >/dev/null
fi

# ------------------------------------------------------------------ backup
stamp="$(date +%Y%m%d-%H%M%S)"
backup="$config/arch-mono-backup-$stamp"
say "Backing up config that will be replaced"
saved=0
for d in hypr quickshell/mono foot gtk-3.0/settings.ini gtk-4.0/settings.ini warp-terminal/settings.toml; do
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
cp -f  "$here/config/hypr/hyprlock.conf" "$config/hypr/hyprlock.conf"
cp -f  "$here/config/hypr/hypridle.conf" "$config/hypr/hypridle.conf"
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
# Display panel choices, the lock screen picture and the text size live here.
state="${XDG_STATE_HOME:-$HOME/.local/state}/arch-mono"
mkdir -p "$state"

# Terminal: Warp with the monochrome theme, or foot if Warp isn't installed.
if command -v warp-terminal >/dev/null; then
  term=warp-terminal
  mkdir -p "$config/warp-terminal" "$data/warp-terminal/themes"
  cp -f "$here/config/warp-terminal/settings.toml" "$config/warp-terminal/settings.toml"
  cp -f "$here/config/warp-terminal/themes/mono.yaml" "$data/warp-terminal/themes/mono.yaml"
else
  term=foot
fi
sed -i "s/^local terminal = \"[^\"]*\"/local terminal = \"$term\"/" "$config/hypr/hyprland.lua"
sed -i "s/property string terminal: \"[^\"]*\"/property string terminal: \"$term\"/" "$config/quickshell/mono/Commons/Theme.qml"
note "terminal: $term"

# Keep a text size chosen earlier in the display panel (the copies above reset it).
if [[ -r $state/text-size ]]; then
  "$config/quickshell/mono/scripts/textsize" "$(head -c 3 "$state/text-size")" || true
fi

# NVIDIA settings for Hyprland (see the top of hyprland.lua).
sed -i "s/^local nvidia = \"[^\"]*\"/local nvidia = \"$nvidia_mode\"/" "$config/hypr/hyprland.lua"

# ------------------------------------------------------------------ defaults
say "Default apps"
if [[ -f /usr/share/applications/zen.desktop ]]; then
  xdg-settings set default-web-browser zen.desktop && note "browser: Zen"
fi
if [[ -f /usr/share/applications/org.gnome.Nautilus.desktop ]]; then
  xdg-mime default org.gnome.Nautilus.desktop inode/directory && note "files: Nautilus"
fi
if command -v konvert >/dev/null; then
  if konvert --install-all >/dev/null 2>&1; then note "Konvert: right-click menu in Nautilus"
  else warn "Konvert: open Konvert once to set up its right-click menu."; fi
fi

# ------------------------------------------------------------------ web apps
# Each line of webapps.txt becomes a launcher entry that opens the site in its
# own Chromium window.
if [[ -f $here/webapps.txt ]] && grep -qv '^[[:space:]]*\(#\|$\)' "$here/webapps.txt"; then
  say "Web apps (webapps.txt)"
  if command -v chromium >/dev/null; then
    icons="$data/icons/hicolor/256x256/apps"
    mkdir -p "$data/applications" "$icons"
    while IFS='|' read -r name url icon_url; do
      name="$(trim "$name")"; url="$(trim "${url-}")"; icon_url="$(trim "${icon_url-}")"
      [[ -z $name || $name == \#* || -z $url ]] && continue
      slug="$(echo "$name" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//; s/-$//')"
      icon="web-browser"
      if [[ -n $icon_url ]] && curl -fsSL --max-time 20 -o "$icons/webapp-$slug.png" "$icon_url"; then
        icon="webapp-$slug"
      fi
      cat > "$data/applications/webapp-$slug.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Comment=$name (web app)
Exec=chromium --app=$url --no-first-run --no-default-browser-check
Icon=$icon
Terminal=false
StartupNotify=true
Categories=Network;
EOF
      note "$name → $url"
    done < "$here/webapps.txt"
  else
    warn "Chromium isn't installed, so the web apps were skipped (add chromium to apps.txt)."
  fi
fi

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

# Skip the text login: TTY1 logs in by itself and Hyprland opens on the lock
# screen, which asks for the password (and unlocks the keyring).
dropin=/etc/systemd/system/getty@tty1.service.d/arch-mono-autologin.conf
me="$(id -un)"
if grep -qxF "$line" "$profile" 2>/dev/null; then
  if [[ -f $dropin ]]; then
    note "The computer starts on the lock screen."
  elif [[ $me =~ ^[a-z_][a-z0-9_-]*$ ]] && ask "Start on the lock screen instead of the text login?"; then
    sudo mkdir -p "$(dirname "$dropin")"
    sudo tee "$dropin" >/dev/null <<EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty -o '-p -f -- \\\\u' --noclear --autologin $me %I \$TERM
EOF
    note "Next time the computer starts, it opens on the lock screen."
  fi
fi

say "Done"
if (( ${#failed[@]} )); then
  warn "These packages couldn't be installed: ${failed[*]}"
  note "Check the names in apps.txt / apps-aur.txt and run bash install.sh again."
fi
(( nvidia )) && note "Restart the computer to load the NVIDIA driver."
note "Log out and back in on TTY1 (or run start-hyprland)."
note "Super+Space apps · Super+Enter terminal · Super+Esc Arch menu · Super+L lock · Super+W close"
