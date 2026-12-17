# Live ISO only: start Sway when the live user is auto-logged in on tty1.
if [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(id -u)" != 0 ]; then
	export XDG_RUNTIME_DIR=/run/user/$(id -u)
	# elogind normally creates it at login; if it didn't (or it's not ours), create it.
	# The live user has passwordless sudo on the ISO only.
	if [ ! -d "$XDG_RUNTIME_DIR" ] || [ ! -w "$XDG_RUNTIME_DIR" ]; then
		sudo install -d -m 0700 -o "$(id -u)" -g "$(id -g)" "$XDG_RUNTIME_DIR"
	fi
	export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway
	# Nvidia boot entry: Sway only starts on Nvidia's driver with --unsupported-gpu.
	_gpu=; [ -d /sys/module/nvidia ] && _gpu=--unsupported-gpu
	exec dbus-run-session sway $_gpu -c /etc/nateli-live/sway.conf > "$HOME/.sway-start.log" 2>&1
fi
