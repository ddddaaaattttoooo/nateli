# Nateli: fastfetch once in each new terminal window, same rules as the bash version
# (not on a text console, not over SSH, not in nested shells). Turn off: touch ~/.config/nateli/no-fastfetch
if status is-interactive; and not set -q NATELI_FASTFETCH; and test -n "$WAYLAND_DISPLAY$DISPLAY"; and not set -q SSH_CONNECTION; and not test -e ~/.config/nateli/no-fastfetch; and command -q fastfetch
    set -gx NATELI_FASTFETCH 1
    # Wait until the new window has its real size (at most about 0.3 s).
    set -l s (stty size 2>/dev/null)
    for i in 1 2 3 4 5 6
        sleep 0.05
        set -l n (stty size 2>/dev/null)
        test "$n" = "$s"; and break
        set s $n
    end
    set c (tput cols 2>/dev/null; or echo 200)
    set -l l /usr/share/nateli/nateli-ascii-small.txt
    # --logo-type file is needed: a --logo path alone makes fastfetch fall back to the Void logo.
    if test $c -ge 100
        fastfetch
    else if not test -r $l
        fastfetch --logo-position top
    else if test $c -ge 76
        fastfetch --logo-type file --logo $l
    else if test (tput lines 2>/dev/null; or echo 50) -ge 38
        fastfetch --logo-position top
    else
        fastfetch --logo-type file --logo $l --logo-position top
    end
end
