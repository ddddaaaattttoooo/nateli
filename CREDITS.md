# Credits

Nateli Linux is made by **Dato Datukishvili** ([ddddaaaattttoooo](https://github.com/ddddaaaattttoooo)).

Nateli Linux is built on the work of many projects. Thank you to everyone behind them.

Packages marked **Void** come straight from Void Linux's repositories; Nateli does not modify or redistribute them itself. Packages marked **Nateli** are built or repackaged by Nateli from the upstream source or official releases, unchanged unless noted.

## Base system

| Project | What it does in Nateli | License | From |
|---|---|---|---|
| [Void Linux](https://voidlinux.org) / [void-packages](https://github.com/void-linux/void-packages) | The whole base system and package builds | BSD-2-Clause | Void |
| [xbps](https://github.com/void-linux/xbps) | Package manager | BSD-2-Clause, BSD-3-Clause, ISC | Void |
| [void-mklive](https://github.com/void-linux/void-mklive) | Builds the live ISO | BSD-2-Clause | Void |
| [runit](http://smarden.org/runit/) | Init and services | BSD-3-Clause | Void |
| [Linux kernel](https://kernel.org) | Kernel (`linux7.3`, `linux6.18`) | GPL-2.0-only | Void |
| [dracut](https://github.com/dracut-ng/dracut) | Initramfs | GPL-2.0-or-later, LGPL-2.0-or-later | Void |
| [elogind](https://github.com/elogind/elogind) | Sessions and power actions | GPL-2.0-or-later, LGPL-2.0-or-later | Void |
| [NetworkManager](https://networkmanager.dev) | Networking | GPL-2.0-or-later | Void |
| [PipeWire](https://pipewire.org) | Audio and video | MIT | Void |
| [GRUB](https://www.gnu.org/software/grub/) | Bootloader | GPL-3.0-or-later | Void |
| [Limine](https://github.com/limine-bootloader/limine) | Optional bootloader | BSD-2-Clause | Void |
| [shim](https://github.com/rhboot/shim) | Secure Boot first stage | BSD-2-Clause | Nateli (signed binary repackaged) |
| [mokutil](https://github.com/lcp/mokutil), [sbsigntool](https://git.kernel.org/pub/scm/linux/kernel/git/jejb/sbsigntools.git) | Secure Boot key enrollment and signing | GPL-3.0-or-later | Void |

## Drivers and firmware

| Project | What it does in Nateli | License | From |
|---|---|---|---|
| [Mesa](https://mesa3d.org) | Open graphics drivers for AMD, Intel and older Nvidia (nouveau, NVK) | MIT, LGPL-2.1-or-later | Void |
| [NVIDIA drivers](https://www.nvidia.com/en-us/drivers/unix/) (`nvidia`, `nvidia580`) | Proprietary Nvidia drivers; Nateli's GPU detection uses NVIDIA's published supported-GPU lists | NVIDIA proprietary | Void (nonfree) |
| [linux-firmware](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git) | Firmware for GPUs, Wi-Fi, Bluetooth and AMD CPU microcode | Various redistributable licenses | Void |
| [Intel microcode](https://github.com/intel/Intel-Linux-Processor-Microcode-Data-Files) | Intel CPU microcode | Intel proprietary (redistributable) | Void (nonfree) |

## Performance

| Project | What it does in Nateli | License | From |
|---|---|---|---|
| [CachyOS-Settings](https://github.com/CachyOS/CachyOS-Settings) | Basis of `nateli-tweaks` (sysctl, udev rules, modprobe options, game-performance) | GPL-3.0 | Adapted by Nateli |
| [CachyOS ananicy-rules](https://github.com/CachyOS/ananicy-rules) | Process priority rules | GPL-3.0 | Nateli |
| [ananicy-cpp](https://gitlab.com/ananicy-cpp/ananicy-cpp) | Process priority daemon | GPL-3.0-only | Nateli |
| [scx](https://github.com/sched-ext/scx) | sched_ext CPU schedulers | GPL-2.0-only | Void |
| [zramen](https://github.com/atweiden/zramen) | zram swap setup | Unlicense | Void |
| [earlyoom](https://github.com/rfjakob/earlyoom) | Prevents freezes when RAM runs out | MIT | Void |
| [irqbalance](https://github.com/Irqbalance/irqbalance) | Spreads hardware interrupts across CPUs | GPL-2.0-only | Void |
| [UPower](https://gitlab.freedesktop.org/upower/upower) | Battery and charger status | GPL-2.0-or-later | Nateli (Void package plus a fix) |
| [power-profiles-daemon](https://gitlab.freedesktop.org/upower/power-profiles-daemon) | Power profiles | GPL-3.0-or-later | Nateli (Void package plus an upstream fix) |
| [xmirror](https://github.com/void-linux/xmirror) | Mirror switching used by `nateli-mirrors` | BSD-2-Clause | Void |
| [snapper](https://github.com/openSUSE/snapper), [grub-btrfs](https://github.com/Antynea/grub-btrfs) | Snapshots and boot-menu rollback | GPL-2.0-only, GPL-3.0-or-later | Void |

## Desktop

| Project | What it does in Nateli | License | From |
|---|---|---|---|
| [driftwm](https://github.com/malbiruk/driftwm) | Live ISO session and optional window manager | GPL-3.0-or-later | Nateli |
| [Smithay](https://github.com/Smithay/smithay) | Compositor library used by driftwm | MIT | Built into driftwm |
| [xwayland-satellite](https://github.com/Supreeeme/xwayland-satellite) | X11 apps on driftwm | MPL-2.0 | Void |
| [Quickshell](https://quickshell.org) | Base of the Nateli shell | LGPL-3.0-only | Void |
| [rofi](https://github.com/davatorium/rofi) | Launcher and menus | MIT | Void |
| [kitty](https://github.com/kovidgoyal/kitty) | Default terminal on the window managers | GPL-3.0-only | Void |
| [ly](https://codeberg.org/fairyglade/ly) | Login screen | WTFPL | Nateli |
| [Zig](https://ziglang.org) | Compiler used to build ly (not installed) | MIT | Build tool |
| [Cinnamon](https://github.com/linuxmint/cinnamon) | Optional desktop | GPL-2.0-or-later, LGPL-2.0-or-later | Void |
| [Calamares](https://calamares.io) | Installer | GPL-3.0-or-later | Nateli |
| [fcitx5](https://github.com/fcitx/fcitx5) | Input methods | LGPL-2.1-or-later | Void |
| [Hack](https://github.com/source-foundry/Hack) | Interface font | MIT | Void |
| [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) | Icon glyphs | MIT | Void |

## Browsers (optional, picked in the installer)

| Project | License | From |
|---|---|---|
| [Helium](https://helium.computer) | GPL-3.0 | Nateli (official release repackaged) |
| [Zen Browser](https://zen-browser.app) | MPL-2.0 | Nateli (official release repackaged) |

## Inspiration

[CachyOS](https://cachyos.org) and [Garuda Linux](https://garudalinux.org) for the performance and tooling ideas (Garuda's Secure Boot method, assistant and update tool); [Omarchy](https://omarchy.org) for theme switching and toggles; [DankMaterialShell](https://github.com/duxlabs-dev/dux-shell) and [Caelestia](https://github.com/caelestia-dots/shell) for the shell's settings and widgets.

All trademarks belong to their owners. If something is missing or wrong here, please open an issue.
