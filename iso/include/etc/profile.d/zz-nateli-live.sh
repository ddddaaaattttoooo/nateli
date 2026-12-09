# Live ISO only: start KDE Plasma when the live user is auto-logged in on tty1.
if [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(id -u)" != 0 ]; then
	export XDG_RUNTIME_DIR=/run/user/$(id -u)
	# elogind normally creates it at login; if it didn't (or it's not ours), create it.
	# The live user has passwordless sudo on the ISO only.
	if [ ! -d "$XDG_RUNTIME_DIR" ] || [ ! -w "$XDG_RUNTIME_DIR" ]; then
		sudo install -d -m 0700 -o "$(id -u)" -g "$(id -g)" "$XDG_RUNTIME_DIR"
	fi
	export XDG_SESSION_TYPE=wayland
	exec dbus-run-session startplasma-wayland > "$HOME/.plasma-start.log" 2>&1
fi
