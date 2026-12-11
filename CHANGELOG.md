# Changelog

All notable changes to Nateli Linux. Newest first.

## 0.1 "Entrance" (unreleased)

The first release.

### System
- Void Linux base (rolling, glibc, runit), packages and kernels straight from Void's repositories.
- Kernel 7.3 by default, with 6.18 long-term kept as a fallback in the boot menu.
- Speed tweaks: zram swap, earlyoom, irqbalance, ananicy-cpp, ntsync for Wine and Proton, tuned sysctl and I/O schedulers.
- CPU schedulers (sched_ext): lavd, bpfland, cosmos, flash, p2dq or rusty, with modes like Gaming and Power save. Off by default; the first pick installs them.
- Btrfs snapshots before every update, bootable from the boot menu.
- GPU detection for AMD, Intel and Nvidia, including hybrid laptops.
- Secure Boot (optional): Microsoft-signed shim plus your own key; GRUB and kernels are signed, new kernels too.

### Installer
- GRUB or Limine, erase / alongside / manual partitioning, Btrfs or ext4, optional disk encryption.
- Environment page: tick one or more of driftwm, River, Sway, Niri, XFCE, LXQt, Cinnamon and KDE Plasma, or none for a text-only install.
- Apps page: browsers, terminals, gaming, flatpak and more, nothing preinstalled.
- ly login screen with the Nateli theme.

### Nateli shell (window managers)
- Bar, dashboard (calendar, media, stats, notifications) and control center (Wi-Fi, Bluetooth, volume, brightness, night light, power profiles).
- First login: welcome window, then a keyboard cheat sheet (Super+/ shows it again).
- Lock, idle screen-off, screenshots, clipboard history and night light.
- Clock options: 12 or 24 hour, seconds, date style.
- Optional extras, all off until picked: colors from your wallpaper, bar items on/off and reordered, bar auto-hide, bar per screen, a dock, bar weather, shell font, size and corner roundness.

### Settings app
- Pages for themes, look, displays, keybinds, keyboard and mouse, screen and sleep, network, Bluetooth, sound, notifications, default apps, language, updates, extras, performance, kernel, boot, snapshots, health and toggles.

### Tools
- `nateli-update`, `nateli-mirrors`, `nateli-theme`, `nateli-boot-scan`, `nateli-health`, `nateli-secureboot`.
- fastfetch shows the Nateli logo in new terminals (a smaller one in 80-column windows).
