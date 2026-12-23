#!/bin/sh
# Build the Nateli live ISO with Void's void-mklive. Run as root (homelab or privileged CI).
#   iso/build.sh [nateli-repo-dir|online] [output.iso]
# <nateli-repo-dir>: directory with Nateli's .xbps files + x86_64-repodata (CI artifact or published repo).
# "online" or nothing: download the published Nateli packages first (no local build needed).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=${2:-$PWD/nateli-live-x86_64-$(date +%Y%m%d).iso}
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
# Needs a Void Linux host (xbps, and void-mklive runs xbps-install).
miss=""
for t in xbps-install xbps-query xbps-rindex curl openssl git mksquashfs xorriso; do command -v "$t" >/dev/null 2>&1 || miss="$miss $t"; done
[ -z "$miss" ] || { echo "missing:$miss. Build on Void Linux, with: xbps-install -S xbps curl openssl git squashfs-tools xorriso dosfstools mtools e2fsprogs grub-x86_64-efi grub-i386-efi liblz4 kmod" >&2; exit 1; }
if [ -z "${1:-}" ] || [ "$1" = online ]; then
	url=https://github.com/ddddaaaattttoooo/nateli/releases/download/repo-x86_64
	repo=$(dirname "$out")/nateli-repo-online
	echo "Downloading the Nateli packages from $url"
	rm -rf "$repo"; mkdir -p "$repo"
	curl -fsSL -o "$repo/x86_64-repodata" "$url/x86_64-repodata" || { echo "could not download $url/x86_64-repodata" >&2; exit 1; }
	# Every package must carry a valid signature from the Nateli key pinned in this repo (nateli-repo).
	key=$(ls "$here"/../srcpkgs/nateli-repo/files/*.plist | head -1)
	sed -n '/<key>public-key<\/key>/,/<\/data>/p' "$key" | sed '1,2d;$d' | tr -d ' \t' | base64 -d > "$repo/nateli.pem"
	# Names come from the downloaded index: only plain package file names are used.
	set -f
	xbps-query -i --repository="$repo" -Rs '' | awk '{print $2}' | while read -r p; do
		case $p in ''|.*|*[!A-Za-z0-9._+-]*) echo "bad package name in the index: $p" >&2; exit 1 ;; esac
		f=$repo/$p.x86_64.xbps
		curl -fsSL -o "$f" "$url/$p.x86_64.xbps" && curl -fsSL -o "$f.sig2" "$url/$p.x86_64.xbps.sig2" || { echo "could not download $p" >&2; exit 1; }
		openssl dgst -sha256 -verify "$repo/nateli.pem" -signature "$f.sig2" "$f" >/dev/null || { echo "$p: bad signature, stopping" >&2; exit 1; }
	done
	set +f
	rm -f "$repo/x86_64-repodata" "$repo"/*.sig2 "$repo/nateli.pem"; (cd "$repo" && xbps-rindex -a ./*.xbps >/dev/null)
else
	[ -d "$1" ] || { echo "no such folder: $1 (or use: iso/build.sh online)" >&2; exit 1; }
	repo=$(cd "$1" && pwd)
fi
[ -e "$repo/x86_64-repodata" ] || { echo "$repo has no x86_64-repodata: run xbps-rindex -a $repo/*.xbps, or use: iso/build.sh online" >&2; exit 1; }

# Build on disk, not /tmp: /tmp is often RAM and too small for the root filesystem + squashfs.
work=$(mktemp -d "${NATELI_WORKDIR:-$(dirname "$out")}/nateli-iso-work.XXXXXX"); trap 'rm -rf "$work"' EXIT
git clone --depth 1 https://github.com/void-linux/void-mklive.git "$work/mklive"

# Nvidia boot entry: normal entries blacklist the proprietary driver, the extra
# entry blacklists nouveau instead. Both menus mklive writes come from its
# templates, so patch them and stop if upstream changed them under us.
patch=$here/patches/mklive-nvidia-entry.diff
git -C "$work/mklive" apply "$patch" || {
	echo "mklive templates changed: update $patch" >&2
	exit 1
}

# Live session hostname: nateli-live instead of void-live (stop if the line moved upstream).
sed -i 's/^echo void-live > /echo nateli-live > /' "$work/mklive/dracut/vmklive/adduser.sh"
grep -q '^echo nateli-live > ' "$work/mklive/dracut/vmklive/adduser.sh" || { echo "mklive adduser.sh changed: update the hostname patch" >&2; exit 1; }
# Live user password: nateli instead of voidlinux.
sed -i 's/\$USERNAME:voidlinux/$USERNAME:nateli/; s/root:voidlinux/root:nateli/' "$work/mklive/dracut/vmklive/adduser.sh"
grep -q 'USERNAME:nateli' "$work/mklive/dracut/vmklive/adduser.sh" || { echo "mklive adduser.sh changed: update the password patch" >&2; exit 1; }
# Boot menu waits 5 s instead of 15 (GRUB for UEFI, isolinux for BIOS).
sed -i 's/^timeout=15$/timeout=5/' "$work/mklive/grub/grub_void.cfg.pre"
sed -i 's/^TIMEOUT 150$/TIMEOUT 50/' "$work/mklive/isolinux/isolinux.cfg.in"
grep -q '^timeout=5$' "$work/mklive/grub/grub_void.cfg.pre" && grep -q '^TIMEOUT 50$' "$work/mklive/isolinux/isolinux.cfg.in" || { echo "mklive boot menus changed: update the timeout patch" >&2; exit 1; }

# Live root extras: live session config (theme, rofi menus come from nateli-theme).
inc="$work/include"
cp -a "$here/include" "$inc"
# The Nateli packages ride along as a local repo, so installs work before (and without) the online repo.
mkdir -p "$inc/usr/share/nateli/repo"
cp "$repo"/*.xbps "$repo"/x86_64-repodata "$inc/usr/share/nateli/repo/"

# Live desktop: Sway with the Nateli shell (lighter than Plasma: smaller ISO, faster start).
pkgs="calamares opendoas gparted nateli-installer nateli-hw nateli-repo nateli-theme nateli-shell nateli-tweaks
	 sway xorg-server-xwayland qt6-wayland kitty fastfetch
	 nautilus gvfs udisks2 firefox
 noto-fonts-ttf noto-fonts-cjk font-hack-ttf nerd-fonts-symbols-ttf NetworkManager bluez linux-base dbus elogind polkit
 pipewire wireplumber mesa-dri mesa-vulkan-radeon mesa-vulkan-intel mesa-vulkan-nouveau
 xmirror curl btrfs-progs cryptsetup ntfs-3g os-prober
 nvidia linux7.3-headers"

# Packages are downloaded once into a cache that survives builds; NATELI_MIRROR picks the mirror.
cache=${NATELI_CACHE:-$(dirname "$out")/xbps-cache}
mkdir -p "$cache"
mirror=${NATELI_MIRROR:-https://mirrors.cicku.me/voidlinux}

# Boot menu background: plain black until the Nateli logo exists.
export SPLASH_IMAGE="$here/splash.png"

cd "$work/mklive"
./mklive.sh -a x86_64 \
	-r "$repo" \
	-r "$mirror/current" \
	-r "$mirror/current/nonfree" \
	-c "$cache" \
	-v linux7.3 \
	-s zstd \
	-p "$(echo $pkgs)" \
	-S "dbus elogind polkitd NetworkManager bluetoothd" \
	-I "$inc" \
	-x "$here/postsetup-nvidia.sh" \
	-T "Nateli Linux" \
	-C "live.autologin live.user=nateli quiet loglevel=3" \
	-o "$out"
# mklive goes on when a mount fails (no loop devices) and still reports success: the ISO then has an empty system.
size=$(stat -c %s "$out")
[ "$size" -gt "${NATELI_MIN_ISO:-1500000000}" ] || { mv "$out" "$out.broken"; echo "the ISO is only $((size / 1000000)) MB: something failed above (loop devices?)" >&2; exit 1; }
echo "ISO: $out"
