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
