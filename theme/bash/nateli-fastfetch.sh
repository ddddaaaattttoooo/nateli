# Nateli: show fastfetch once in each new terminal window (not on a text console, not over SSH,
# not in shells started from that terminal). Turn off: touch ~/.config/nateli/no-fastfetch
case $- in *i*) ;; *) return ;; esac
if [ -z "$NATELI_FASTFETCH" ] && [ -n "$WAYLAND_DISPLAY$DISPLAY" ] && [ -z "$SSH_CONNECTION" ] \
	&& [ ! -e "$HOME/.config/nateli/no-fastfetch" ] && command -v fastfetch >/dev/null; then
	export NATELI_FASTFETCH=1
	# Big logo next to the info needs 100 columns and 20 lines; a small one fits plain 80x24 terminals
	# (76+ columns, 12+ lines); other windows get a logo on top (big if tall enough, else small).
	# fastfetch draws the logo, then moves the cursor back up for the info: if the logo makes the window
	# scroll, the info lands on top of it, so always start from a cleared window.
	# --logo-type file is needed: a --logo path alone makes fastfetch fall back to the Void logo.
	_nateli_ff() {
		local c r l=/usr/share/nateli/nateli-ascii-small.txt
		c=$(tput cols 2>/dev/null || echo 200); r=$(tput lines 2>/dev/null || echo 50)
		printf '\033[H\033[2J\033[3J'
		if [ "$c" -ge 100 ] && [ "$r" -ge 20 ]; then fastfetch
		elif [ ! -r "$l" ]; then fastfetch --logo-position top
		elif [ "$c" -ge 76 ] && [ "$r" -ge 12 ]; then fastfetch --logo-type file --logo "$l"
		elif [ "$r" -ge 38 ]; then fastfetch --logo-position top
		else fastfetch --logo-type file --logo "$l" --logo-position top
		fi
	}
	# Tiling window managers resize a new window after it opens (and again when more windows open), which
	# scrambles the printed logo. Until the first command runs, draw it again for the new size.
	# The history counter is read at the first prompt (bash loads the history after its startup files).
	PROMPT_COMMAND="_nateli_ff_hist=\${_nateli_ff_hist:-\$HISTCMD}${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
	_nateli_ff_resize() {
		if [ -z "$_nateli_ff_hist" ] || [ "$HISTCMD" != "$_nateli_ff_hist" ]; then
			trap - WINCH; unset -f _nateli_ff _nateli_ff_resize; return
		fi
		_nateli_ff; printf '%s' "${PS1@P}"
	}
	trap _nateli_ff_resize WINCH
	_nateli_ff
fi
