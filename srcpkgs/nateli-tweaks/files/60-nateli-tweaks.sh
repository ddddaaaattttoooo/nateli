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
# 0.2.3: Files (GNOME Files) is the file manager on every desktop: Super+E opens it on XFCE and LXQt
# too, once per person (their shortcut files were copied from /etc/skel at install).
for f in /home/*/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml; do
	[ -f "$f" ] && sed -i 's|\(name="&lt;Super&gt;e" type="string" value="\)thunar"|\1nautilus --new-window"|' "$f"
done
for f in /home/*/.config/xfce4/helpers.rc; do
	[ -f "$f" ] && ! grep -q '^FileManager=' "$f" && echo 'FileManager=nautilus' >> "$f"
done
for f in /home/*/.config/lxqt/globalkeyshortcuts.conf; do
	[ -f "$f" ] && sed -i '/^\[Meta%2BE\.[0-9]*\]/,/^Exec=/s|^Exec=pcmanfm-qt$|Exec=nautilus, --new-window|' "$f"
done
# LXQt runs Openbox, whose default config takes Super+E for Konqueror (not installed): open Files instead.
# Every boot: an Openbox update restores the file.
[ -f /etc/xdg/openbox/rc.xml ] && sed -i 's|<command>kfmclient openProfile filemanagement</command>|<command>nautilus --new-window</command>|' /etc/xdg/openbox/rc.xml
# Cinnamon's sound applet takes Super+Shift+S, the screenshot key everywhere else: free it in the
# applet default (every boot: updates restore it) and in each person's copy, only while it is still that.
f=/usr/share/cinnamon/applets/sound@cinnamon.org/settings-schema.json
[ -f "$f" ] && sed -i '/"keyOpen"/,/}/s|"default": "<Shift><Super>s"|"default": ""|' "$f"
for f in /home/*/.config/cinnamon/spices/sound@cinnamon.org/*.json; do
	[ -f "$f" ] && sed -i '/"keyOpen"/,/}/{s|"default": "<Shift><Super>s"|"default": ""|;s|"value": "<Shift><Super>s"|"value": ""|}' "$f"
done
# 0.2.3: Ctrl+Alt+T on XFCE opened xfce4-terminal, not the terminal picked in the installer. Once per
# person: add it next to Super+Enter in their XFCE shortcuts (copied from /etc/skel at install).
for f in /home/*/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml; do
	[ -f "$f" ] || continue
	grep -q 'Primary&gt;&lt;Alt&gt;t' "$f" && continue
	sed -i 's|^\( *\)<property name="&lt;Super&gt;Return" type="string" value="nateli-terminal"/>|&\n\1<property name="\&lt;Primary\&gt;\&lt;Alt\&gt;t" type="string" value="nateli-terminal"/>|' "$f"
done
# XFCE's Wayland session runs labwc with a copy of xfce4-session's default config, made at first login
# (~/.config/xfce4/labwc/rc.xml): Super+Enter opened xfce4-terminal, and it had no Ctrl+Alt+T, no
# screenshot keys and no tearing for games. Patch the default (every boot: updates restore it) and copies.
nateli_labwc() {
	[ -f "$1" ] && ! grep -q 'nateli-terminal' "$1" || return 0
	sed -i -e 's|command="xfce4-terminal"|command="nateli-terminal"|' \
		-e '0,/<keyboard>/s|<keyboard>|<keyboard>\n    <!-- Nateli: same terminal and screenshot keys as XFCE on X11 -->\n    <keybind key="C-A-t"><action name="Execute" command="nateli-terminal" /></keybind>\n    <keybind key="Print"><action name="Execute" command="xfce4-screenshooter -r" /></keybind>\n    <keybind key="S-Print"><action name="Execute" command="xfce4-screenshooter -f" /></keybind>\n    <keybind key="W-S-s"><action name="Execute" command="xfce4-screenshooter -r" /></keybind>\n    <keybind key="W-e"><action name="Execute" command="nautilus --new-window" /></keybind>|' \
		-e '0,/<labwc_config>/s|<labwc_config>|<labwc_config>\n  <core><allowTearing>yes</allowTearing></core>|' "$1"
}
nateli_labwc /usr/share/xfce4/labwc/labwc-rc.xml
for f in /home/*/.config/xfce4/labwc/rc.xml; do nateli_labwc "$f"; done
# ly appends to its log at every login and nothing rotates it: keep the newest part only (over 1 MB).
if [ -f /var/log/ly.log ] && [ "$(stat -c %s /var/log/ly.log)" -gt 1048576 ]; then
	tail -c 262144 /var/log/ly.log > /var/log/ly.log.new && mv /var/log/ly.log.new /var/log/ly.log
fi
