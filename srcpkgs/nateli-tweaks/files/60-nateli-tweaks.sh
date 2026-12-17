# Sourced by runit stage 1.
# Better performance for apps using tcmalloc (CachyOS thp.conf; Void has no tmpfiles.d at boot).
[ -w /sys/kernel/mm/transparent_hugepage/defrag ] && echo defer+madvise > /sys/kernel/mm/transparent_hugepage/defrag
# Passwordless sudo from the settings app never survives a reboot.
rm -f /etc/sudoers.d/90-nateli-nopasswd
# System name: Nateli. Void's base-files owns /usr/lib/os-release and links /etc/os-release to it,
# and /etc/os-release wins over /usr/lib (os-release spec), so replace the link with our file.
if ! cmp -s /usr/share/nateli/os-release /etc/os-release 2>/dev/null; then
	rm -f /etc/os-release && cp /usr/share/nateli/os-release /etc/os-release
fi
printf 'Nateli Linux \\r (\\l)\n\n' > /etc/issue
# Boot message: runit-void prints "Welcome to Void!" from /etc/runit/1; show Nateli from the next boot on
# (re-applied after runit-void updates).
[ -w /etc/runit/1 ] && sed -i 's/^msg "Welcome to Void!"$/msg "Welcome to Nateli!"/' /etc/runit/1

# Login screen: an interrupted install could leave ly unlinked while the tty2 getty stays on,
# which is just a text login. Make sure the login screen runs on tty2 (and no getty fights it).
if [ -d /etc/sv/ly ]; then
	[ -d /etc/runit/runsvdir/default ] || mkdir -p /etc/runit/runsvdir/default
	[ -e /etc/runit/runsvdir/default/ly ] || ln -s /etc/sv/ly /etc/runit/runsvdir/default/ly || true
	rm -f /etc/runit/runsvdir/default/agetty-tty2
fi
# Nvidia (both the current and 580 branches): Wayland needs KMS. The 580 branch leaves
# modeset off unless told otherwise, and the installer only passed it on the live ISO entry.
if [ -e /usr/lib/modprobe.d/nvidia.conf ] || [ -e /etc/modprobe.d/nvidia.conf ]; then
	mkdir -p /etc/modprobe.d
	[ -e /etc/modprobe.d/90-nateli-nvidia.conf ] || printf 'options nvidia_drm modeset=1 fbdev=1\n' > /etc/modprobe.d/90-nateli-nvidia.conf || true
fi
# Battery charge limit chosen in Nateli Settings (laptops that support it): firmware forgets it on power loss.
command -v nateli-ctl >/dev/null && nateli-ctl battery apply 2>/dev/null
# elogind race fix: elogind's runit wrapper mounts a fresh tmpfs on /run/user if it isn't a mount yet.
# When D-Bus starts elogind first (at an early login), that mount hides /run/user/<uid> and graphical
# sessions can't start. Mount both here, in stage 1, so the wrapper finds them in place.
for d in /run/systemd /run/user; do
	mountpoint -q "$d" && continue
	mkdir -p "$d" && mount -t tmpfs -o nosuid,nodev,noexec,mode=0755 none "$d"
done
# 0.2.1: GameMode works without passwords only for its group; installs before 0.2.1 never added anyone.
# Once, for every person with a home (Settings adds them when the Gaming extra is installed).
if getent group gamemode >/dev/null && [ ! -e /var/lib/nateli/gamemode-group ]; then
	for h in /home/*/; do
		[ "$(stat -c %u "$h" 2>/dev/null)" -ge 1000 ] 2>/dev/null && usermod -aG gamemode "$(stat -c %U "$h")"
	done
	mkdir -p /var/lib/nateli && : > /var/lib/nateli/gamemode-group
fi
# Installs from before these noextract lines (30-nateli-sessions.conf) still have the files: remove them.
for f in xembedsniproxy kaccess gmenudbusmenuproxy at-spi-dbus-bus localsearch-3 \
	cinnamon-settings-daemon-housekeeping cinnamon-settings-daemon-clipboard; do
	rm -f "/etc/xdg/autostart/$f.desktop"
done
[ -e /usr/share/wayland-sessions/nateli-sway.desktop ] && rm -f /usr/share/wayland-sessions/sway.desktop
# ly appends to its log at every login and nothing rotates it: keep the newest part only (over 1 MB).
if [ -f /var/log/ly.log ] && [ "$(stat -c %s /var/log/ly.log)" -gt 1048576 ]; then
	tail -c 262144 /var/log/ly.log > /var/log/ly.log.new && mv /var/log/ly.log.new /var/log/ly.log
fi
