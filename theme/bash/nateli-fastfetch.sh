# Nateli: show fastfetch once in each new terminal window (not on a text console, not over SSH,
# not in shells started from that terminal). Turn off: touch ~/.config/nateli/no-fastfetch
case $- in *i*) ;; *) return ;; esac
if [ -z "$NATELI_FASTFETCH" ] && [ -n "$WAYLAND_DISPLAY$DISPLAY" ] && [ -z "$SSH_CONNECTION" ] \
	&& [ ! -e "$HOME/.config/nateli/no-fastfetch" ] && command -v fastfetch >/dev/null; then
	export NATELI_FASTFETCH=1
	# Logo next to the info needs about 120 columns; narrower windows get it on top if they are tall
	# enough (about 45 lines), otherwise no logo, so nothing wraps or scrolls out of view.
	if [ "$(tput cols 2>/dev/null || echo 200)" -ge 120 ]; then fastfetch
	elif [ "$(tput lines 2>/dev/null || echo 50)" -ge 45 ]; then fastfetch --logo-position top
	else fastfetch --logo none
	fi
fi
