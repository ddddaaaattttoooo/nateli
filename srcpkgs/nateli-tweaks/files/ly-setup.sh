#!/bin/sh
# ly setup_cmd: give every session a D-Bus session bus (no systemd to start one; niri and portals
# hang without it), then run ly's own setup script.
# ly sets only XDG_SESSION_DESKTOP; the window managers leave XDG_CURRENT_DESKTOP empty, which
# portals and the Nateli autostart (wallpaper) need. Desktops (XFCE, KDE, ...) set their own value
# only when it is empty, so they are left alone.
if [ -z "$XDG_CURRENT_DESKTOP" ]; then
	case "$XDG_SESSION_DESKTOP" in
	river|niri|sway|driftwm) export XDG_CURRENT_DESKTOP="$XDG_SESSION_DESKTOP" ;;
	esac
fi
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && command -v dbus-run-session >/dev/null; then
	dbus-run-session /etc/ly/setup.sh "$@"
else
	/etc/ly/setup.sh "$@"
fi
rc=$?
# Logout: end what the session started (pipewire, swayidle, shell, ...). They detach from the
# window manager but keep ly's session id; left running, the next login found pipewire "already
# running" without its socket and had no sound. Only this user's processes; ly runs as root.
# elogind gives each login its own cgroup; everything the session started stays in it, also what
# Sway/River start with a new session id. Fallback without cgroups: ly's session id.
trap '' TERM
cg=$(sed -n 's/^0:://p' /proc/self/cgroup)
if [ -n "$cg" ] && [ "$cg" != / ] && [ -r "/sys/fs/cgroup$cg/cgroup.procs" ]; then
	# ly itself (root) is in there too; kill fails for it, which is what we want.
	for p in $(cat "/sys/fs/cgroup$cg/cgroup.procs"); do
		[ "$p" = $$ ] || kill -TERM "$p" 2>/dev/null
	done
else
	pkill -TERM -u "$(id -u)" -s "$(ps -o sid= -p $$ | tr -d ' ')"
fi
exit $rc
