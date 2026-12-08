#!/bin/sh
# Build the Nateli live ISO with Void's void-mklive. Run as root (homelab or privileged CI).
#   iso/build.sh <nateli-repo-dir> [output.iso]
# <nateli-repo-dir>: directory with Nateli's .xbps files + x86_64-repodata (CI artifact or published repo).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$1" && pwd)
out=${2:-$PWD/nateli-live-x86_64-$(date +%Y%m%d).iso}
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ -e "$repo/x86_64-repodata" ] || { echo "$repo has no x86_64-repodata" >&2; exit 1; }

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
git clone --depth 1 https://github.com/void-linux/void-mklive.git "$work/mklive"

# Live root extras: live session config + rofi theme and menus from theme/rofi.
inc="$work/include"
cp -a "$here/include" "$inc"
install -Dm644 "$here/../theme/rofi/config.rasi" "$inc/etc/skel/.config/rofi/config.rasi"
for m in "$here"/../theme/rofi/bin/*; do install -Dm755 "$m" "$inc/usr/bin/${m##*/}"; done

pkgs="driftwm calamares nateli-installer nateli-hw nateli-repo kitty rofi
 font-hack-ttf nerd-fonts-symbols-ttf libnotify swaylock NetworkManager dbus elogind polkit
 pipewire wireplumber mesa-dri mesa-vulkan-radeon mesa-vulkan-intel mesa-vulkan-nouveau
 xmirror curl btrfs-progs cryptsetup ntfs-3g os-prober"

cd "$work/mklive"
./mklive.sh -a x86_64 \
	-r "$repo" \
	-r https://repo-default.voidlinux.org/current \
	-r https://repo-default.voidlinux.org/current/nonfree \
	-v linux7.3 \
	-p "$(echo $pkgs)" \
	-S "dbus elogind NetworkManager" \
	-I "$inc" \
	-T "Nateli Linux" \
	-C "live.autologin live.user=nateli" \
	-o "$out"
echo "ISO: $out"
