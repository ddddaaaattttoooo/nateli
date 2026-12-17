# Easy Anti-Cheat and BattlEye for Proton games outside Steam (Lutris, umu, Heroic): point Proton at the
# runtimes Steam downloads (Steam > Library > Tools: "Proton EasyAntiCheat Runtime", "Proton BattlEye Runtime").
for _s in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
	_c="$_s/steamapps/common"
	[ -z "${PROTON_EAC_RUNTIME:-}" ] && [ -d "$_c/Proton EasyAntiCheat Runtime" ] && export PROTON_EAC_RUNTIME="$_c/Proton EasyAntiCheat Runtime"
	[ -z "${PROTON_BATTLEYE_RUNTIME:-}" ] && [ -d "$_c/Proton BattlEye Runtime" ] && export PROTON_BATTLEYE_RUNTIME="$_c/Proton BattlEye Runtime"
done
unset _s _c
