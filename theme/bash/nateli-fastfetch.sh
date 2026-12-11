# Nateli: show fastfetch once in each new terminal window (not on a text console, not over SSH,
# not in shells started from that terminal). Turn off: touch ~/.config/nateli/no-fastfetch
case $- in *i*) ;; *) return ;; esac
if [ -z "$NATELI_FASTFETCH" ] && [ -n "$WAYLAND_DISPLAY$DISPLAY" ] && [ -z "$SSH_CONNECTION" ] \
	&& [ ! -e "$HOME/.config/nateli/no-fastfetch" ] && command -v fastfetch >/dev/null; then
	export NATELI_FASTFETCH=1
	# A new window often starts small and gets its real size from the window manager a moment later:
	# wait until the size stops changing (at most about 0.3 s) before picking the layout.
	_s=$(stty size 2>/dev/null); _i=0
	while [ $_i -lt 6 ]; do
		sleep 0.05; _n=$(stty size 2>/dev/null)
		[ "$_n" = "$_s" ] && [ $_i -gt 0 ] && break
		_s=$_n; _i=$((_i + 1))
	done
	unset _s _n _i
	# Logo next to the info needs about 120 columns; narrower windows get it on top if they are tall
	# enough (about 45 lines), otherwise no logo, so nothing wraps or scrolls out of view.
	if [ "$(tput cols 2>/dev/null || echo 200)" -ge 100 ]; then fastfetch
	elif [ "$(tput lines 2>/dev/null || echo 50)" -ge 38 ]; then fastfetch --logo-position top
	else fastfetch --logo none
	fi
fi
