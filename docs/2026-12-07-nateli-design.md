# Nateli Linux: design

Name: Nateli Linux (Georgian ნათელი, "light").
Date: 2026-12-07

## Intent

A Void Linux (glibc) distro with the speed and tweaks of CachyOS / Garuda, but minimal: as little RAM at idle and as few packages as possible. Built for Dato first, made so other people can install it later.

## Goals

- CachyOS-like responsiveness: tuned kernel plus system tweaks.
- Easy graphical installer like CachyOS/Garuda (Calamares), including dual boot.
- Works on AMD, Intel and Nvidia hardware.
- The user picks one environment at install; only that gets installed.
- Very low idle RAM, very few packages.

## Non-goals

- Rebuilding Void's whole repo for x86-64-v3 / LTO (too much upkeep for a few %).
- Offline installs (installer requires internet).
- Maintaining the full zen patchset.

## Anti-goals (failure even if it works)

- Forced apps or bloat. Everything beyond the base is either a ticked box the user can untick in the installer, or opt-in from the extras menu.
- A kernel update that leaves Nvidia users without a desktop (stock kernel must stay as fallback).

## Constraints

- glibc only (Steam needs it).
- Repos enabled on installed systems: Void main, `nonfree` (Nvidia), `multilib` (32-bit for Steam), and the distro's own repo.
- Void uses runit, not systemd: every installer step must be done the Void way.
- Dato's laptop does no building or testing. Only GitHub, SourceForge and the homelab (i3 4th gen, 2 cores, 16 GB RAM, 250 GB disk) do work.

## Approaches considered

Kernel:
- **Void's `linux7.3` package as is (picked, 2026-12-08).** Void already enables `CONFIG_SCHED_CLASS_EXT` in 7.3 (not in the default 6.18), and ships `scx` + `scx-loader`. No kernel to build or maintain; the scx schedulers give the CachyOS feel without BORE.
- Void's kernel + sched_ext + BORE patch: was the first pick; dropped because Void now ships sched_ext and BORE alone is not worth a kernel rebuild per Void bump.
- linux-zen: not in Void; tracks newest mainline, breaks Nvidia DKMS more often; big patchset to maintain.
- Stock kernel + `preempt=full` only: zero upkeep, but no sched_ext (scx schedulers can't run).

Install media:
- **Net install, ~1 GB ISO (picked).** Downloads only what the user chooses.
- Offline ISO with every environment: ~3-4 GB.

Build and hosting:
- **Build with GitHub Actions, host packages + ISOs on GitHub Releases (picked, if Actions works on the account).**
- Fallback: build on the homelab overnight (kernel ~3-5 h), still upload to GitHub Releases or SourceForge.
- Hosting from the homelab: rejected (home upload speed, exposes homelab to the internet).

## The parts

1. **Kernel**: Void's newest series with sched_ext (`linux7.3` + `linux7.3-headers` for DKMS) as default. Void's LTS series (`linux6.18`) stays installed as the backup boot entry. A kernel manager page (like CachyOS's) switches the default between the installed series.
2. **GPU detection** (`nateli-hw`, like CachyOS's chwd): runs in the installer and any time later (GPU swap). Reads PCI IDs and picks:
   - Nvidia, from the `supported-gpus.json` list each driver ships: Turing and newer → `nvidia`; Maxwell/Pascal/Volta → `nvidia580`; Kepler, Fermi and older → `nouveau` only (`nvidia470`/`nvidia390` do not build on 6.18+, tested 2026-12-08; not supported).
   - AMD: always Mesa (`mesa-dri`, `mesa-vulkan-radeon`, `mesa-vaapi`, `linux-firmware-amd`, + `-32bit`). GCN 1-2 cards (HD 7000, R9 200) use `amdgpu` (Vulkan) via a modprobe.d file in the tweaks package (`amdgpu si_support=1 cik_support=1`, `radeon si_support=0 cik_support=0`); safe on all other GPUs, so no detection needed. Pre-GCN: `radeon`, no Vulkan.
   - Intel: Mesa (`mesa-vulkan-intel`, `intel-media-driver`).
   - Hybrid laptops (iGPU + Nvidia): both drivers, desktop on the iGPU, `prime-run` for games (small script we ship; not in Void).
   - CI builds every Nvidia DKMS branch against every shipped kernel (no GPU needed) to catch breakage before users get it.
3. **Tweaks package** (`srcpkgs/nateli-tweaks`, based on CachyOS-Settings, GPL-3.0): zram (Void's `zramen` via our `nateli-zram` service: zstd, up to RAM size), sysctl tuning, `preempt=full` boot option (Void's 7.3 already defaults to full preemption; the installer adds `preempt=full` so the 6.18 fallback matches), watchdog modules blacklisted, dirty-cache caps for USB/HDD/SD, audio realtime limits, I/O scheduler udev rules, `ananicy-cpp` + rules (packaged by us, not in Void), `ntsync` module loaded (faster Wine/Proton; already in Void's kernel), `game-performance` wrapper (performance power profile while a game runs). Void's `scx` package provides the sched_ext schedulers; user can enable one. Garuda-style additions (all in Void repos): earlyoom (no freeze when RAM runs out), irqbalance, preload, power-profiles-daemon (performance / balanced / battery). Btrfs installs get automatic snapshots (snapper + grub-btrfs) with rollback from the boot menu, like Garuda. A snapshot is taken automatically before every update (xbps wrapper/hook), and the shell shows an update notice. A small Garuda Assistant-style settings app toggles each tweak on/off and holds the extras menu.
4. **Nateli tools** (CachyOS + Garuda style, all pages of the one Nateli settings app unless noted): welcome app on first boot (update, drivers, extras, snapshots, help; like CachyOS Hello / Garuda Welcome); kernel manager; scheduler manager (pick scx scheduler + mode via `scx-loader`, like scx-manager); boot options (kernel parameters, timeout, default kernel, for GRUB and Limine); health check (failed services, disk space, fallback kernel present, broken packages); mirror ranking (fastest Void mirror at install and on request). `nateli-update` command + shell button, like `garuda-update`: snapshot, update, check the GPU driver built for the new kernel (if not, keep the old kernel as default), rebuild initramfs.
5. **Own repo**: only what Void lacks (tweaks, Nateli tools, ananicy-cpp, signed shim, Calamares, driftwm, shell + theme, Helium, Zen; the two browsers repackaged from their official releases and kept updated by the automatic builds). Everything else from Void mirrors. Signed with our key.
6. **Live ISO** (`void-mklive`): one ISO for every GPU (~1.3 GB). Boots into driftwm (Dato's pick, 2026-12-08; packaged by us) with only Calamares, a terminal and the rofi menus, on the open kernel drivers (`amdgpu`, `i915`/`xe`, `nouveau`). Boot menu has an extra Nvidia entry with the proprietary driver for cards where `nouveau` fails. Includes our repo, `nonfree` and `multilib` configs, and the theme.
7. **Installer** (Calamares, packaged by us; `kpmcore` and `os-prober` are in Void): erase disk / install alongside (dual boot, partition shrink) / manual. Filesystem dropdown: Btrfs (default; `@` + `@home` subvolumes, zstd compression) or ext4. Disk encryption checkbox (LUKS, off by default, opt-in). Bootloader dropdown: GRUB (default) or Limine (in Void). Limine needs our own kernel hook (`/etc/kernel.d/post-install`) to write boot entries and detect Windows, plus snapshot entries (like CachyOS's limine-snapper-sync, which we package or rewrite) so rollback works on both. Secure Boot, same method as Garuda's `garuda-secureboot` (https://wiki.garudalinux.org/en/boot/secureboot/): shim + MOK, not replacing firmware keys. One command/button creates a signing key, signs bootloader + kernels (`sbsigntool`), installs shim, adds the UEFI entry (`efibootmgr`), queues the key with `mokutil`. User reboots, picks "Enroll MOK" in shim's blue screen, types a one-time password, then enables Secure Boot in the BIOS. Kernel hook re-signs after every update. Firmware keys are never touched, so Windows and GPU firmware keep working. Uninstall command reverses it. UEFI only. Microsoft-signed shim is not in Void: we repackage the signed shim binary from Fedora or Debian (like Arch's shim-signed). `mokutil`, `sbsigntool`, `efibootmgr` are in Void. Limine support to verify. Language, keyboard, timezone, user. Void-specific steps: runit service links, glibc locales, dracut initramfs, GRUB with os-prober. Environment page: pick exactly one. Apps page (checkboxes, untick all = no apps): browsers Helium (ticked by default), Zen, Firefox, Chromium; Partition manager (KDE Partition Manager, ticked).
8. **Environments offered**: River, Sway, Niri, driftwm (packaged by us), XFCE, LXQt (replaces LXDE: same weight, maintained), KDE Plasma. Base install = Void base + chosen environment + NetworkManager + PipeWire + the right GPU driver + CPU microcode (installer detects Intel → `intel-ucode` from nonfree, AMD → `linux-firmware-amd`) + whatever the apps page has ticked.
9. **Shell and theme**: our own Quickshell shell (Quickshell is in Void), styled after Dato's current monochrome Waybar setup on driftwm/River but better, with widgets like DankMaterialShell / Caelestia (media, calendar, quick settings, notifications, launcher). Same shell on River, Sway, Niri and driftwm. Widgets load only when opened; target ~150 MB RAM (Waybar is ~30-50 MB). KDE, XFCE and LXQt keep their own panels, themed to match (colors, fonts, icons). On the WMs, all settings live inside the shell, in one DankMaterialShell-style settings window opened from the bar or a key. Pages: Appearance (theme picker with previews, wallpaper, fonts, bar position and widgets), Displays (resolution, refresh rate, scale, arrangement), Language and input (see below), Keyboard and mouse (touchpad, mouse speed, repeat rate), Keybinds, Network (Wi-Fi), Bluetooth, Sound, Power (power profile, idle and screen-off timers, lock), Notifications, Default apps, Performance (tweak toggles, scx scheduler manager, kernel manager), Boot (boot options, Secure Boot), Snapshots, Updates (`nateli-update`), Extras (opt-in packs), Toggles (passwordless sudo and similar), Health check, About. Each WM stores config differently (River init script, Sway config, Niri KDL, driftwm TOML, labwc XML), so every page writes Nateli's own config file and a small per-WM backend turns it into a file the WM's config includes; the user's own WM config is never overwritten. On KDE/XFCE/LXQt the same pages run as a standalone Nateli settings app showing only the Nateli parts (Performance, Boot, Snapshots, Updates, Extras, Toggles, Health, and Language and input without keyboard layouts); everything else stays in the DE's own settings.
   - **Language and input page**: system language (adds the glibc locale to `/etc/default/libc-locales`, runs `xbps-reconfigure -f glibc-locales`, sets `LANG`), regional formats (date, time, numbers, currency) separately from the language, keyboard layouts (add, order, switch key; e.g. US + Georgian) applied per WM by the backends, and input methods via fcitx5 (all in Void): picking Chinese, Japanese, Korean, Vietnamese or others installs only that addon (`fcitx5-chinese-addons`, `fcitx5-mozc` / `fcitx5-anthy`, `fcitx5-hangul`, `fcitx5-unikey`, `fcitx5-m17n`) plus `fcitx5`, `fcitx5-gtk`, `fcitx5-qt`, sets the environment variables, autostarts fcitx5, and shows the active input method in the bar. Nothing installed until the user adds an input method. On KDE/XFCE/LXQt the standalone app shows system language, regional formats and input methods (system-wide, and XFCE/LXQt have no input method page; hidden on KDE, which has its own); keyboard layouts stay in the DE's own settings.
   - **Keybinds page**: lists every bind (shell, rofi menus, WM actions like close, fullscreen, move to workspace), click a bind and press the new keys to change it, warns about conflicts, reset to defaults. Stored once in Nateli's keybind file and generated per WM by the backends above. Defaults include the rofi keys (Super+Space apps, Super+X power, Super+Ctrl+W Wi-Fi, Super+Ctrl+B Bluetooth).
   - **Themes** (like Omarchy, but one file per theme): a theme is one small file (about 16 colors, font, wallpaper). `nateli-theme set <name>` fills it into templates for rofi, kitty, the shell, WM borders, GTK/Qt, notifications and the lock screen, then reloads them. On the WMs the theme is picked from the shell's Appearance page (like DMS and Omarchy); on KDE/XFCE/LXQt it maps onto their own color settings. Shipped: Nateli Mono (default, Dato's black/white look), a light variant, Catppuccin, Gruvbox, Nord, Tokyo Night. User themes install from a git URL. Later: colors from the wallpaper (matugen-style). Base fonts include Georgian glyphs. Optional usage widget for coding assistant CLIs (opt-in): one entry per installed tool showing usage today and the current limit window, read from the tool's local logs; exact remaining limit only where the tool exposes it, otherwise an estimate. Detects running tools the same way as the existing llm-presence script. Launcher and menus on the WMs and the live ISO: rofi (`theme/rofi`), same as Dato's laptop: monochrome theme (Hack font + Nerd Font symbols), app launcher, power menu (lock, sleep, logout, reboot, shutdown; logout works on River, Sway, Niri, driftwm, labwc), Wi-Fi menu (NetworkManager) and Bluetooth menu. Theme goes to `/etc/skel/.config/rofi/config.rasi` so every new user gets it and can override it; menus go to `/usr/bin`. Keys: Super+Space apps, Super+X power, Super+Ctrl+W Wi-Fi, Super+Ctrl+B Bluetooth. Needs `rofi font-hack-ttf nerd-fonts-symbols-ttf libnotify swaylock`. Default terminal on the WMs: kitty (Dato's pick), themed; DEs keep their own terminal, themed. Settings app has a Toggles section (like Omarchy's Trigger > Toggle menu), including Passwordless sudo for AI agents: off by default, shows a clear risk warning, writes a sudoers.d drop-in (validated with `visudo -c`), auto-off after 30 minutes (like Omarchy).
10. **Minimal by default** (applies to every environment): lowest idle RAM, CPU and GPU use possible; anything heavier is opt-in in settings.
   - System: only needed runit services enabled (no cups, avahi, bluetoothd until the user turns on printing/Bluetooth), no file indexers, no background updaters (update notice is a cheap timer), zram instead of disk swap, hardware video decode (VA-API) on so browsers and players use the GPU instead of the CPU.
   - WMs (River, Sway, Niri, driftwm, labwc): no blur, shadows or animations by default (toggle in Appearance), Quickshell widgets load only when opened and unload when closed, no polling widgets (event-driven where possible), damage-tracked redraws only.
   - KDE Plasma: smallest Plasma set (no Discover, no Akonadi/PIM, no KDE Connect), Baloo file indexing off, blur/animations off, unused KWin effects and background services disabled.
   - XFCE: tumbler thumbnails limited, compositor vsync on, effects off, unused panel plugins and xfce4-power-manager extras removed.
   - LXQt: Openbox or labwc, no compositor effects, unused autostart entries off.
   - Targets, measured in a homelab VM after login with nothing open (to confirm and tune): WMs under ~400 MB, XFCE/LXQt under ~500 MB, KDE under ~850 MB; near 0% CPU and no GPU redraws at idle. Each environment is re-measured before a release; a regression blocks it.
11. **Opt-in extras**: simple menu/command after install: gaming pack as a checkbox page like Garuda Gamer (Steam, Lutris, ProtonPlus, gamemode, MangoHud, all from Void repos; no Bottles, no Flatpak needed; proton-cachyos-style Proton build later), terminal setup (fish + starship + fastfetch, themed), more browsers, other environments, common apps, Flatpak + Flathub (off by default; for apps Void lacks).

## Build order

1. Tweaks + GPU detection, tested in a VM on the homelab (QEMU/KVM). Real hardware only when Dato chooses to try it.
2. Repo + automatic builds (check GitHub Actions works first; else homelab).
3. Live ISO with Calamares; dual boot tested in a homelab VM, never on real Fedora/Void disks.
4. Quickshell shell + theme for the WMs, matching themes for the DEs.
5. Opt-in extras menu.
6. For others: AMD/Intel/Nvidia testing, website, ISO downloads.

## Left to decide

- Name and visual identity (Dato).
- Exact sysctl / ananicy rule set (builder's call, based on CachyOS defaults).
- GPU detection method in the installer (builder's call).
