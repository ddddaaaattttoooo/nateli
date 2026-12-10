# Window manager sessions only (desktops have their own theming): Qt apps use the Nateli colors
# through qt6ct and draw no titlebar of their own (the window manager handles windows).
case "${XDG_CURRENT_DESKTOP:-}" in
	KDE|XFCE|LXQt|X-Cinnamon|Cinnamon) ;;
	*)
		export QT_QPA_PLATFORMTHEME=qt6ct
		export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
		# No accessibility bus (at-spi) started by every GTK/Qt app: less RAM. Screen readers need it;
		# remove these two lines to use one.
		export NO_AT_BRIDGE=1 GTK_A11Y=none
		;;
esac
