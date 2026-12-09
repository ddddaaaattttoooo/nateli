#!/bin/sh
# mklive -x postsetup: build the Nvidia DKMS module inside the live rootfs.
# The ISO ships no compiler, so the module must be built here, before dracut
# makes the initramfs. Run by mklive as: postsetup-nvidia.sh <rootfs>
set -eu
ROOTFS=$1
PATH=/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin
[ -d "$ROOTFS/usr/lib/modules" ] || { echo "postsetup: no /usr/lib/modules in $ROOTFS" >&2; exit 1; }

# dkms and linux-headers come from the package list; this builds nvidia.ko,
# nvidia_drm.ko, ... for the ISO kernel and runs depmod.
chroot "$ROOTFS" env -i PATH="$PATH" xbps-reconfigure -f nvidia-dkms \
	|| { echo "postsetup: nvidia-dkms reconfigure failed" >&2; exit 1; }

before=$(du -sm "$ROOTFS/usr" | cut -f1)
missing=
for dir in "$ROOTFS"/usr/lib/modules/*; do
	[ -d "$dir" ] || continue
	kver=${dir##*/}
	# Void installs DKMS modules under kernel/, extra/ or updates/ depending on version: search them all.
	if [ -z "$(find "$dir" -name 'nvidia.ko*' -print -quit)" ]; then
		missing="$missing $kver"
		continue
	fi
	chroot "$ROOTFS" env -i PATH="$PATH" depmod -a "$kver"
done
[ -z "$missing" ] || { echo "postsetup: nvidia module missing for kernel(s):$missing" >&2; exit 1; }

# Void's nvidia package blacklists nouveau so the two drivers never fight over
# the card. The normal boot entries blacklist nvidia instead and let nouveau
# load, so that blacklist file must go.
rm -f "$ROOTFS"/etc/modprobe.d/nvidia.conf "$ROOTFS"/usr/lib/modprobe.d/nvidia.conf

# The module is in /usr/lib/modules now. DKMS build junk and the driver source
# are dead weight on a live ISO.
rm -rf "$ROOTFS"/var/lib/dkms
rm -rf "$ROOTFS"/usr/src/nvidia-*

# Build-only packages: nothing on the live system compiles. -F because dkms
# (kept, harmless) still lists gcc and headers as dependencies; -R drops what
# only the removed packages needed.
pkgs="gcc bc make pahole"
for p in $(xbps-query -r "$ROOTFS" -l |
	sed -n 's/^ii \([^ ]*\) .*/\1/p' |
	sed 's/-[^-]*$//' |
	grep -E '^(linux-headers|linux[0-9.]+-headers)$'); do
	pkgs="$pkgs $p"
done
echo "postsetup: removing build-only packages:$pkgs"
chroot "$ROOTFS" env -i PATH="$PATH" xbps-remove -F -R -y $pkgs

# Boot message: Nateli, not Void (installed systems get this from nateli-tweaks at boot).
sed -i 's/^msg "Welcome to Void!"$/msg "Welcome to Nateli!"/' "$ROOTFS/etc/runit/1"

echo "postsetup: nvidia module built, /usr $before MB -> $(du -sm "$ROOTFS/usr" | cut -f1) MB (uncompressed)"
