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
	# narrower windows get a logo on top (big if tall enough, else small), so the logo always shows.
	# --logo-type file is needed: a --logo path alone makes fastfetch fall back to the Void logo.
	_c=$(tput cols 2>/dev/null || echo 200); _l=/usr/share/nateli/nateli-ascii-small.txt
	if [ "$_c" -ge 100 ]; then fastfetch
	elif [ ! -r "$_l" ]; then fastfetch --logo-position top
	elif [ "$_c" -ge 76 ]; then fastfetch --logo-type file --logo "$_l"
	elif [ "$(tput lines 2>/dev/null || echo 50)" -ge 38 ]; then fastfetch --logo-position top
	else fastfetch --logo-type file --logo "$_l" --logo-position top
	fi
	unset _c _l
fi
