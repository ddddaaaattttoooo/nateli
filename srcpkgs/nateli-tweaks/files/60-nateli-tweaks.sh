# Sourced by runit stage 1.
# Better performance for apps using tcmalloc (CachyOS thp.conf; Void has no tmpfiles.d at boot).
[ -w /sys/kernel/mm/transparent_hugepage/defrag ] && echo defer+madvise > /sys/kernel/mm/transparent_hugepage/defrag
# Speakers answer at once (in the background: the sound driver may come up later).
[ -x /usr/libexec/nateli/nateli-speaker-awake ] && setsid /usr/libexec/nateli/nateli-speaker-awake >/dev/null 2>&1 &
# Passwordless sudo from the settings app never survives a reboot.
rm -f /etc/sudoers.d/90-nateli-nopasswd
# System name: Nateli. Void's base-files owns /usr/lib/os-release and links /etc/os-release to it,
# and /etc/os-release wins over /usr/lib (os-release spec), so replace the link with our file.
if ! cmp -s /usr/share/nateli/os-release /etc/os-release 2>/dev/null; then
	rm -f /etc/os-release && cp /usr/share/nateli/os-release /etc/os-release
fi
# Boot menus made while the name was still Void's.
if grep -qs "'Void snapshots'" /boot/grub/grub.cfg; then
	sed -i "s/'Void snapshots'/'Nateli snapshots'/" /boot/grub/grub.cfg
fi
printf 'Nateli Linux \\r (\\l)\n\n' > /etc/issue
# Boot message: runit-void prints "Welcome to Void!" from /etc/runit/1; show Nateli from the next boot on
# (re-applied after runit-void updates).
[ -w /etc/runit/1 ] && sed -i 's/^msg "Welcome to Void!"$/msg "Welcome to Nateli!"/' /etc/runit/1

# Services, login screen and Nvidia KMS that an interrupted or broken install can leave out.
[ -x /usr/libexec/nateli/nateli-repair ] && /usr/libexec/nateli/nateli-repair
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
# Sway is an optional pack: show Nateli's Sway login entry only while sway is installed.
if [ -x /usr/bin/sway ]; then
	if [ -e /usr/share/nateli/wm/sessions/nateli-sway.desktop ]; then
		mkdir -p /usr/share/wayland-sessions
		ln -sf /usr/share/nateli/wm/sessions/nateli-sway.desktop /usr/share/wayland-sessions/nateli-sway.desktop
	fi
	# Nateli's own entry replaces Void's (30-nateli-sessions.conf).
	[ -e /usr/share/wayland-sessions/nateli-sway.desktop ] && rm -f /usr/share/wayland-sessions/sway.desktop
else
	rm -f /usr/share/wayland-sessions/nateli-sway.desktop
fi
# LXQt runs Openbox, whose default config takes Super+E for Konqueror (not installed): open Files instead.
# Every boot: an Openbox update restores the file.
[ -f /etc/xdg/openbox/rc.xml ] && sed -i 's|<command>kfmclient openProfile filemanagement</command>|<command>nautilus --new-window</command>|' /etc/xdg/openbox/rc.xml
# Cinnamon's sound applet takes Super+Shift+S, the screenshot key everywhere else: free it in the
# applet default (every boot: updates restore it).
f=/usr/share/cinnamon/applets/sound@cinnamon.org/settings-schema.json
[ -f "$f" ] && sed -i '/"keyOpen"/,/}/s|"default": "<Shift><Super>s"|"default": ""|' "$f"
# XFCE's Wayland session runs labwc with a copy of xfce4-session's default config, made at first login
# (~/.config/xfce4/labwc/rc.xml): Super+Enter opened xfce4-terminal, and it had no Ctrl+Alt+T, no
# screenshot keys and no tearing for games. Patch the default (every boot: updates restore it); people's
# old copies are replaced with it by nateli-user-fixups.
nateli_labwc() {
	[ -f "$1" ] && ! grep -q 'nateli-terminal' "$1" || return 0
	sed -i -e 's|command="xfce4-terminal"|command="nateli-terminal"|' \
		-e '0,/<keyboard>/s|<keyboard>|<keyboard>\n    <!-- Nateli: same terminal and screenshot keys as XFCE on X11 -->\n    <keybind key="C-A-t"><action name="Execute" command="nateli-terminal" /></keybind>\n    <keybind key="Print"><action name="Execute" command="xfce4-screenshooter -r" /></keybind>\n    <keybind key="S-Print"><action name="Execute" command="xfce4-screenshooter -f" /></keybind>\n    <keybind key="W-S-s"><action name="Execute" command="xfce4-screenshooter -r" /></keybind>\n    <keybind key="W-e"><action name="Execute" command="nautilus --new-window" /></keybind>|' \
		-e '0,/<labwc_config>/s|<labwc_config>|<labwc_config>\n  <core><allowTearing>yes</allowTearing></core>|' "$1"
}
nateli_labwc /usr/share/xfce4/labwc/labwc-rc.xml
# Super+L locks there too (added on its own: files patched before 0.3 already have the keys above).
f=/usr/share/xfce4/labwc/labwc-rc.xml
[ -f "$f" ] && ! grep -q 'key="W-l"' "$f" && sed -i '0,/<keyboard>/s|<keyboard>|<keyboard>\n    <keybind key="W-l"><action name="Execute" command="xflock4" /></keybind>|' "$f"
# Each person's own config files: fixed by nateli-user-fixups running as that person, never as root.
for h in /home/*/; do
	uid=$(stat -c %u "$h" 2>/dev/null) || continue
	[ "$uid" -ge 1000 ] 2>/dev/null || continue
	u=$(stat -c %U "$h")
	HOME=${h%/} setpriv --reuid="$uid" --regid="$(id -g "$u")" --init-groups /usr/libexec/nateli/nateli-user-fixups >/dev/null 2>&1
done
# ly appends to its log at every login and nothing rotates it: keep the newest part only (over 1 MB).
if [ -f /var/log/ly.log ] && [ "$(stat -c %s /var/log/ly.log)" -gt 1048576 ]; then
	tail -c 262144 /var/log/ly.log > /var/log/ly.log.new && mv /var/log/ly.log.new /var/log/ly.log
fi

# elogind is started only by its own service, also when something asks for it first (nateli-elogind-start).
if [ -x /usr/libexec/nateli/nateli-elogind-start ]; then
	d=/usr/local/share/dbus-1/system-services; mkdir -p "$d"
	printf '[D-BUS Service]\nName=org.freedesktop.login1\nExec=/usr/libexec/nateli/nateli-elogind-start\nUser=root\n' > "$d/org.freedesktop.login1.service"
fi
