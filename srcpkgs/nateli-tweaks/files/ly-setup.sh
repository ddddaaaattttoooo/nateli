#!/bin/sh
# ly setup_cmd: give every session a D-Bus session bus (no systemd to start one; niri and portals
# hang without it), then run ly's own setup script.
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && command -v dbus-run-session >/dev/null; then
	exec dbus-run-session /etc/ly/setup.sh "$@"
fi
exec /etc/ly/setup.sh "$@"
