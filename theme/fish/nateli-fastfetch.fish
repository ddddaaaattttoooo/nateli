# Nateli: fastfetch once in each new terminal window, same rules as the bash version
# (not on a text console, not over SSH, not in nested shells). Turn off: touch ~/.config/nateli/no-fastfetch
if status is-interactive; and not set -q NATELI_FASTFETCH; and test -n "$WAYLAND_DISPLAY$DISPLAY"; and not set -q SSH_CONNECTION; and not test -e ~/.config/nateli/no-fastfetch; and command -q fastfetch
    set -gx NATELI_FASTFETCH 1
    # Same layout rules as the bash version; start from a cleared window so the info never lands on the logo.
    # --logo-type file is needed: a --logo path alone makes fastfetch fall back to the Void logo.
    function _nateli_ff
        set -l c (tput cols 2>/dev/null; or echo 200)
        set -l r (tput lines 2>/dev/null; or echo 50)
        set -l l /usr/share/nateli/nateli-ascii-small.txt
        printf '\033[H\033[2J\033[3J'
        if test $c -ge 100; and test $r -ge 20
            fastfetch
        else if not test -r $l
            fastfetch --logo-position top
        else if test $c -ge 76; and test $r -ge 12
            fastfetch --logo-type file --logo $l
        else if test $r -ge 38
            fastfetch --logo-position top
        else
            fastfetch --logo-type file --logo $l --logo-position top
        end
    end
    # Tiling window managers resize a new window after it opens (and again when more windows open), which
    # scrambles the printed logo. Until the first command runs, draw it again for the new size.
    function _nateli_ff_resize --on-signal WINCH
        _nateli_ff
        commandline -f repaint
    end
    function _nateli_ff_off --on-event fish_preexec
        functions -e _nateli_ff_resize _nateli_ff_off _nateli_ff
    end
    _nateli_ff
end
