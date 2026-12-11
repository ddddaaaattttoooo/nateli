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
	# Big logo next to the info needs 100 columns; a small one fits plain 80x24 terminals (76+ columns);
	# narrower but tall windows get the big logo on top, otherwise no logo, so nothing wraps.
	_c=$(tput cols 2>/dev/null || echo 200)
	if [ "$_c" -ge 100 ]; then fastfetch
	elif [ "$_c" -ge 76 ] && [ -r /usr/share/nateli/nateli-ascii-small.txt ]; then fastfetch --logo /usr/share/nateli/nateli-ascii-small.txt
	elif [ "$(tput lines 2>/dev/null || echo 50)" -ge 38 ]; then fastfetch --logo-position top
	else fastfetch --logo none
	fi
	unset _c
fi
