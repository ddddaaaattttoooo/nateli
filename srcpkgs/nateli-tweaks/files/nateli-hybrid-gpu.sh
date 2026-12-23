# Hybrid laptops (Intel/AMD + Nvidia): the desktop draws on the built-in GPU, so it loads only that
# GPU's EGL driver instead of Nvidia's too (~40 MB less per window manager, bar and X11 bridge), and
# KDE leaves the Nvidia GPU closed so it can sleep. Not when a screen is plugged into an Nvidia port
# at login: that screen needs the Nvidia driver (one plugged in later works after logging in again).
# Games still get Nvidia through game-performance (Steam) or prime-run.
_v=$(cat /sys/class/drm/renderD*/device/vendor 2>/dev/null | sort -u)
if printf '%s\n' "$_v" | grep -qx 0x10de && printf '%s\n' "$_v" | grep -qvx 0x10de \
	&& [ -d /sys/module/nvidia ] && [ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ]; then
	_kc=; _nv=0
	for _c in /sys/class/drm/card[0-9]*; do
		case $_c in *-*) continue ;; esac
		if [ "$(cat "$_c/device/vendor" 2>/dev/null)" = 0x10de ]; then
			grep -qx connected "$_c"-*/status 2>/dev/null && _nv=1
		else
			_kc=${_kc:+$_kc:}/dev/dri/${_c##*/}
		fi
	done
	if [ $_nv = 0 ]; then
		export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
		[ -n "$_kc" ] && export KWIN_DRM_DEVICES="$_kc"
	fi
	unset _kc _nv _c
fi
unset _v
