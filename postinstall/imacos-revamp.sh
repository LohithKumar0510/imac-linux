#!/usr/bin/env bash
# iMacOS "revamp" - turn a STOCK Debian 12 KDE install into the Mac-style,
# HDD-friendly iMac setup. No custom ISO needed.
#
#   1. Install Debian 12 (bookworm) from the official KDE Plasma live ISO
#      (choose the "non-free firmware" live image if offered). Reboot into it.
#   2. In Konsole:
#        sudo apt install -y git
#        git clone https://github.com/LohithKumar0510/imac-linux
#        cd imac-linux && sudo bash postinstall/imacos-revamp.sh
#   3. Reboot, log in, wait ~10 s for the Mac look to apply.
#
# Debian 12 is used because it still packages the NVIDIA 470 driver that
# Kepler GPUs need, matched to its kernel. Safe to re-run.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INC="$ROOT/config/includes.chroot"
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo:  sudo bash $0"; exit 1; }
[ -d "$INC" ] || { echo "E: $INC not found - run this from a full clone of the repo"; exit 1; }
. /etc/os-release
if [ "${ID:-}" != debian ] || [ "${VERSION_ID:-}" != 12 ]; then
  echo "E: this script targets Debian 12 (found: ${PRETTY_NAME:-unknown})."
  echo "   Ubuntu has retired the NVIDIA 470 Kepler driver; see README."
  exit 1
fi
export DEBIAN_FRONTEND=noninteractive

step() { printf '\n==> %s\n' "$*"; }

step "Enabling contrib / non-free / non-free-firmware"
shopt -s nullglob
for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.list; do
  sed -Ei '/^deb(-src)? .*debian/ { /non-free-firmware/! s/ main( |$)/ main contrib non-free non-free-firmware\1/ }' "$f"
done
for f in /etc/apt/sources.list.d/*.sources; do
  grep -q '^Components:.*non-free-firmware' "$f" || sed -Ei '/^Components:/ s/$/ contrib non-free non-free-firmware/' "$f"
done
apt-get update

have_pkg() { apt-cache show --no-all-versions "$1" >/dev/null 2>&1; }
install_pkgs() {            # required: fail if any is missing
  local missing=()
  for p in "$@"; do have_pkg "$p" || missing+=("$p"); done
  [ ${#missing[@]} -eq 0 ] || { echo "E: not in the archive: ${missing[*]}"; exit 1; }
  apt-get install -y --no-install-recommends "$@"
}
install_optional() {        # best effort
  local ok=()
  for p in "$@"; do have_pkg "$p" && ok+=("$p") || echo "I: skipping unavailable $p"; done
  [ ${#ok[@]} -eq 0 ] || apt-get install -y --no-install-recommends "${ok[@]}" || true
}

step "Installing NVIDIA 470 (Kepler), X11 session and Mac-style dependencies"
install_pkgs linux-headers-amd64 dkms build-essential \
  nvidia-tesla-470-driver nvidia-tesla-470-kernel-dkms nvidia-settings-tesla-470 \
  xserver-xorg xserver-xorg-input-libinput x11-xserver-utils x11-utils vdpauinfo \
  kwin-x11 sddm plasma-desktop plasma-workspace \
  qt5-style-kvantum appmenu-gtk3-module appmenu-gtk2-module fonts-inter \
  zram-tools flatpak plasma-discover-backend-flatpak git curl xz-utils
install_optional nvidia-tesla-470-vdpau-driver broadcom-sta-dkms preload mbpfan \
  fonts-jetbrains-mono libreoffice-style-breeze mpv

step "Fetching WhiteSur themes at pinned commits"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
declare -A PIN=(
  [WhiteSur-kde]=cf4df59ce91004f7ea39358b1b8ff917d5c329f7
  [WhiteSur-gtk-theme]=d5782652d412137e26fb8ff55b55a5572e4c6995
  [WhiteSur-icon-theme]=73d8040da51a9ed74e47c7366e7e9ff437601a5c
  [WhiteSur-cursors]=e190baf618ed95ee217d2fd45589bd309b37672b
)
SRC="$WORK/src"
for repo in "${!PIN[@]}"; do
  git init -q "$WORK/$repo"
  git -C "$WORK/$repo" remote add origin "https://github.com/vinceliuice/$repo"
  git -C "$WORK/$repo" fetch -q --depth 1 origin "${PIN[$repo]}"
  mkdir -p "$SRC/$repo"
  if [ "$repo" = WhiteSur-gtk-theme ]; then
    git -C "$WORK/$repo" archive FETCH_HEAD release | tar -x -C "$SRC/$repo"
  else
    git -C "$WORK/$repo" archive FETCH_HEAD | tar -x -C "$SRC/$repo"
  fi
done

step "Installing WhiteSur system-wide"
export HOME=/root
mkdir -p /usr/share/Kvantum /usr/share/aurorae/themes /usr/share/color-schemes \
         /usr/share/plasma/desktoptheme /usr/share/plasma/look-and-feel \
         /usr/share/wallpapers /usr/share/icons /usr/share/themes /usr/share/sddm/themes
( cd "$SRC/WhiteSur-kde" && bash ./install.sh )
cp -r "$SRC/WhiteSur-kde/Kvantum/WhiteSur-opaque" "$SRC/WhiteSur-kde/Kvantum/WhiteSur" /usr/share/Kvantum/
for c in light dark; do
  d="/usr/share/sddm/themes/WhiteSur-$c"
  rm -rf "$d"; mkdir -p "$d"
  cp -rT "$SRC/WhiteSur-kde/sddm/WhiteSur-5.0" "$d"
  cp "$SRC/WhiteSur-kde/sddm/images/background-$c.jpeg" "$d/background.jpeg"
  cp "$SRC/WhiteSur-kde/sddm/images/preview-$c.jpeg" "$d/preview.jpeg"
  sed -i "/Name=/s/WhiteSur/WhiteSur-$c/; /Theme-Id=/s/WhiteSur/WhiteSur-$c/" "$d/metadata.desktop"
  sed -i "s/WhiteSur/WhiteSur-$c/g" "$d/Main.qml"
done
for v in Light Dark; do
  tar -xf "$SRC/WhiteSur-gtk-theme/release/WhiteSur-$v.tar.xz" -C /usr/share/themes
done
( cd "$SRC/WhiteSur-icon-theme" && bash ./install.sh -d /usr/share/icons -p )
cp -rT "$SRC/WhiteSur-cursors/dist" /usr/share/icons/WhiteSur-cursors
for need in /usr/share/color-schemes/WhiteSur.colors /usr/share/plasma/desktoptheme/WhiteSur \
            /usr/share/aurorae/themes/WhiteSur /usr/share/icons/WhiteSur/index.theme \
            /usr/share/icons/WhiteSur-cursors/index.theme /usr/share/themes/WhiteSur-Light \
            /usr/share/Kvantum/WhiteSur-opaque /usr/share/sddm/themes/WhiteSur-light/Main.qml \
            /usr/share/wallpapers/WhiteSur-light; do
  [ -e "$need" ] || { echo "E: theme install incomplete: $need"; exit 1; }
done

step "Copying iMacOS config, dock/menu-bar layout and tools"
cp -a "$INC/." /
# Firefox ESR config path only exists if firefox-esr is installed; harmless otherwise.
chmod +x /usr/local/bin/imac-displays /usr/local/bin/imacos-*

step "Services and HDD tuning"
[ -e /usr/share/systemd/tmp.mount ] && cp /usr/share/systemd/tmp.mount /etc/systemd/system/tmp.mount && systemctl enable tmp.mount
systemctl daemon-reload
systemctl enable zramswap.service sddm.service 2>/dev/null || true
systemctl mask NetworkManager-wait-online.service
f=/etc/xdg/autostart/org.kde.discover.notifier.desktop
if [ -e "$f" ] && ! grep -q '^Hidden=true' "$f"; then printf '\nHidden=true\n' >> "$f"; fi
rm -f /var/lib/imacos/firstboot-done
/usr/local/bin/imacos-firstboot || true     # noatime, flathub, preload/mbpfan
modprobe bfq 2>/dev/null || true
sysctl --system >/dev/null 2>&1 || true
update-initramfs -u

# Let every existing user re-run the look at next login
for h in /home/*; do rm -f "$h/.config/imacos/first-login-done"; done

dkms status | grep -qi nvidia || { echo "E: NVIDIA module was not built - check: dkms status"; exit 1; }

cat <<MSG

Done. Reboot now:  sudo reboot
After login the Mac look applies by itself (menu bar on top, dock at bottom).
Re-apply any time:  imacos-first-login --force
Dual displays:      imac-displays status   (set 2560x1440@60 or 4K@30 on the Dell)
MSG
