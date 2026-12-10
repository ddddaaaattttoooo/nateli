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
	exec dbus-run-session /etc/ly/setup.sh "$@"
fi
exec /etc/ly/setup.sh "$@"
