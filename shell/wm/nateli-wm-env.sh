# Window manager sessions only (desktops have their own theming): Qt apps use the Nateli colors
# through qt6ct and draw no titlebar of their own (the window manager handles windows).
case "${XDG_CURRENT_DESKTOP:-}" in
	KDE|XFCE|LXQt|X-Cinnamon|Cinnamon) ;;
	*)
		export QT_QPA_PLATFORMTHEME=qt6ct
		export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
		# No accessibility bus (at-spi) started by every GTK/Qt app: less RAM. Kept when the screen
		# reader (Orca, Settings > Accessibility) is installed, which needs it.
		command -v orca >/dev/null 2>&1 || export NO_AT_BRIDGE=1 GTK_A11Y=none
		# Cursor theme from Settings > Look, for apps that read it from the environment (X11 apps).
		_c=$(sed -n 's/^cursor=\([A-Za-z0-9._ -]*\)$/\1/p' "${XDG_CONFIG_HOME:-$HOME/.config}/nateli/look" 2>/dev/null | tail -1)
		[ -n "$_c" ] && export XCURSOR_THEME="$_c" XCURSOR_SIZE=24
		unset _c
		;;
esac
