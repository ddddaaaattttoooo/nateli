# Live ISO only: start driftwm when the live user is auto-logged in on tty1.
if [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(id -u)" != 0 ]; then
	export DRIFTWM_CONFIG=/etc/nateli/live/driftwm.toml
	export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
	exec driftwm --backend udev
fi
