# Changelog

All notable changes to Nateli Linux. Newest first.

## Fortnite works on Nateli! (2027-01-02)

**Fortnite runs on Nateli Linux 0.3.1**, tested on a real laptop: MSI GS66 Stealth with an RTX 3060. Nothing is bypassed: Epic's own anti-cheat runs in a separate start with CachyOS's signed kernel, Secure Boot on.

How to set it up: [handbook, "Fortnite"](https://github.com/ddddaaaattttoooo/nateli/blob/main/docs/handbook.md). It needs Secure Boot, TPM 2.0 and IOMMU. It won't work on every PC: some have firmware that doesn't record the start properly (one ASUS Vivobook we tried).

Also new in 0.3.1. Run `nateli-update`, then log out and in:
- Anti-cheat start: NVIDIA cards work, with CachyOS's signed driver when it matches yours
- Laptop speakers no longer cut off the start of sounds. On by itself on the MSI laptops that had it; any other laptop: Settings > Toggles > Keep speakers awake
- Settings > Keyboard and mouse: pick the active window by moving the mouse over it or by clicking, on every window manager
- Super+Tab and Alt+Tab on every window manager: pictures of your open windows. Hold, tap Tab to move, let go to switch; type to search (River shows icons)
- Boot menu (GRUB and Limine): "Nateli (anti-cheat)", once the anti-cheat start is set up
- Secure Boot: GRUB can start other systems too (Windows, the anti-cheat start)
- Zen Browser shows its logo in the start menu when it is your default browser

## 0.3.1 "Tsa" (2026-12-31)

An update, no new ISO. Run `nateli-update`, then log out and in.

- Bar: OLED care (Settings > Bar and dock) protects OLED screens from burn-in: black and gray, everything on it keeps moving, and it goes fully black when you are away for a minute
- Bar: all text and icons are white now (some were gray); a dot on the bell means something is waiting
- Screen recording and sharing work right after login in OBS, Cap and Discord on the window managers
- driftwm: changing the theme, wallpaper or keys no longer resets your display settings
- driftwm: windows have an outline; its size, color and the gaps can be changed in Settings > Look
- Settings: long pages scroll. Themes, Toggles, Performance, Keyboard and Language were cut off in small windows
- Settings fits small windows: buttons wrap instead of running off the edge
- Georgian: texts that stayed English on the Boot, Keyboard, Snapshots and other pages
- Settings opens the right page when another part of the shell asks for Health or Snapshots
- The window managers create your Pictures, Music, Videos and other home folders too
- Pictures no longer open in Cap
- Laptops: some showed the charger plugged in while on battery and kept playing the plug sound. On battery always shows as on battery now
- Dock: auto-hide no longer closes it while the mouse is on it, and its icons load right after login
- Bar: OLED care keeps the icons centered and evenly spaced, and moves each piece together with its icons
- Settings changed at the same time are all kept
- Settings > Apps no longer lists the boot loader and other system parts, so they can't be removed by accident
- Boot menu says Nateli snapshots and its arrows are fixed, new logo in the installer, Settings shows the right Secure Boot status

## 0.3 "Tsa" (2026-12-26)

New ISO. Updating from 0.2.3: run `nateli-update`.

New stuff
- App store: Settings > Apps, Void + Flathub in one search
- Firewall on by default (printers, .local and KDE Connect still work), weekly SSD trim
- Clean up button in Settings > Health
- Hardware check on the live USB and in Settings > Health
- Self-repair on boot + `nateli-rescue` on the live USB
- Accessibility page: bigger text, high contrast, Orca. Settings works with the keyboard now
- Snapshots say what changed, one-click restore, daily copies of /home (Btrfs, off by default)
- Report a problem button (`nateli-report`), no names/IPs/serials in it
- Update notices on every desktop, Flatpak updates too
- Live USB has Files and Firefox
- Vesktop in the Nateli repo; installer has a Chat page (Vesktop, or Discord from Flathub). Vesktop also in Settings > Extras
- Cap screen recorder in the Nateli repo; in the installer (Recording) and Settings > Extras
- Wi-Fi: regulatory database added (all 5/6 GHz channels), power saving off for steadier ping
- Settings > Wallpaper: its own page (your pictures, slideshow, lock screen)
- Encrypted installs boot (GRUB) and unlock in seconds instead of over a minute
- Themes bring their matching wallpaper; a picture you chose yourself stays
- Bluetooth: pairing from the Super+Ctrl+B menu stopped before it finished; Super+Ctrl+W and Super+Ctrl+B now open
  the shell's own Wi-Fi and Bluetooth lists (the old rofi menus are gone)
- Wi-Fi: the password never shows in the process list, a wrong password says so and is not saved
- `nateli-rescue` unlocks encrypted installs
- Bluetooth headphones: the PipeWire Bluetooth plugin is now installed (Bluetooth audio had no sound)
- Laptop speakers: the sound card stays awake, so sounds start sooner. Known issue: on some MSI laptops sound from the built-in speakers is still a bit late
- Secure Boot from Settings > Boot: one button, the blue screen password is `nateli`
- Control center: arrows on Wi-Fi and Bluetooth slide down the network / device list, tap to connect. Airplane mode tile, themes behind their own tile. The bar's Wi-Fi icon opens the list
- Settings > Network: Advanced per network (DNS: Cloudflare, Quad9, Google, AdGuard or your own; fixed IP; private Wi-Fi address; metered; auto-connect; Wi-Fi power saving) and hidden networks
- Settings > Bluetooth: pick the codec of headphones and speakers (SBC, AAC, aptX, LDAC...), low latency mode for games
- Removing a desktop in Settings > Extras takes everything it brought, about 150 packages for KDE, and never system parts or something another app needs
- With automatic login, the elogind service no longer restarts every second in the background
- Health: damaged packages are found; the check always said they were fine. The boot time stays right after the login screen restarts
- Theme follows the sun: a light theme you pick is used by day, not saved as the night one
- Installer: the partition manager is no longer ticked by itself
- Live USB: Update says to install Nateli first instead of failing with an error
- Cinnamon: Super+L locks the screen instead of opening a debug window
- i3: floating windows no longer show a hole with the wallpaper when another window opens

Looks
- Panels: floating islands on Cinnamon and XFCE, a floating rounded bar on LXQt. New users get them, your own panel layout stays
- Cinnamon, XFCE and LXQt follow every theme, light and dark: panels, menus, title bars, icons and older apps like Thunar and Nemo, also while they are open
- Picking themes quickly one after another no longer mixes their colors
- KDE: the lock screen shows your wallpaper
- Terminal: the small logo is even on both sides
- 5 new themes: Tsa, Tsa Sky, Dracula, One Dark, Solarized
- Tsa wallpapers: sky, sun, sunset, light eclipse, eclipse per theme
- Cursors: Nateli + Nateli-Ring (small ring)
- Shared looks from GitHub in Settings > Look
- XFCE and Cinnamon follow the theme. Wallpaper/cursor/icons work on KDE, XFCE, LXQt, Cinnamon
- Settings only shows what your desktop supports
- XFCE and LXQt look nicer: rounded corners, styled panels, Papirus in your color
- Bar: left or right, pick and order items (CPU, memory, temp, disk, power), spacing, text size
- Advanced look options: edit/reset/reload WM config, outer gaps (Sway, i3)

Gaming
- Anti-cheat (EAC/BattlEye) Proton games work in Lutris, umu and Heroic too
- Fortnite: `nateli-eac` runs Epic's anti-cheat on runit and sets up CachyOS's signed anti-cheat start. Settings > Boot "Restart for anti-cheat games". Steps in the handbook. Not tested on real hardware yet
- FPS counter toggle (MangoHud)
- Hybrid laptops: games run on the fast GPU, switchable in Toggles

Fixes
- XFCE on Wayland: Super+L and Lock did nothing; it locks now
- GNOME and GTK apps stayed white in dark themes
- Only KDE, XFCE, LXQt or Cinnamon installed: Wallpaper and Look in Settings did nothing, and themes kept the old wallpaper
- XFCE without another desktop: its own wallpaper instead of Nateli's, and an almost invisible clock
- LXQt: black tray icons at the first login
- i3 started every desktop portal, so file dialogs opened slowly
- River: turning off mouse acceleration did nothing
- Hidden bar items left a hole, and a full bar drew over the clock
- Bigger text, the weather place and moving a bar item could lose half of the change
- Notifications with their own time stayed open far too long
- Displays: a rotation you do not keep is undone after 15 seconds, like the resolution
- Saved setup: Game mode choices and outer gaps were not kept
- Limine ignored boot timeout and default kernel; timeout 0 skipped the menu
- Newer Nvidia cards got nouveau
- Nvidia's own driver always starts instead of nouveau, also with Limine; one failed driver package no longer cancels the others
- Limine started old kernels and drivers after an update, because the new files were never copied to the boot partition
- Boot files are much smaller on Nvidia PCs (about 40 MB instead of 235 MB), so a small boot partition no longer fills up
- KDE: monitor settings were missing (resolution, main screen, layout)
- Cinnamon, XFCE, LXQt and i3: the terminal shortcut did nothing when only foot was picked
- foot, Alacritty, Ghostty and WezTerm follow the theme
- Sway, River and i3: file pickers, screen sharing and dark mode in apps work
- Ethernet shows as connected in the control center and in Settings > Network
- The health check called files changed by Nateli damaged
- Rescue USB missed installs that never booted, didn't mount /boot/efi
- Battery limit turned auto power saver off
- Notification popups show app buttons, update notice stays longer
- KDE: tray icons were missing (kded was not installed; Settings > Look offered cursor themes as icons)
- KDE: a new second screen got the stock Plasma wallpaper
- driftwm: no empty windows from the last session at login
- Intel/AMD + Nvidia laptops: the Nvidia card sleeps when no screen is plugged into it, less RAM
- i3: extra screens turn on at login
- MSI laptops: battery limit works (msi-ec driver)
- Volume keys stop at 100%
- Settings backend: stricter input checks, power profile and firmware check fixes

## 0.2.3 "Anarekli" (2026-12-17)

New ISO. Updating from 0.2.2: run `nateli-update`.

- KDE: Super+Enter and Ctrl+Alt+T open the terminal; theme changes apply at once; the start button logo
  turns black on light themes; logout and lock screen text stays readable on every theme.
- KDE uses less memory: Xwayland starts with the first X11 app instead of at every login (~100 MB).
- Settings: About shows the real version; Night light and desktop widgets are hidden on desktops where they
  don't work (KDE, XFCE, LXQt, Cinnamon).
- Settings > Performance: picking a scheduler or mode works and shows which one is set and which one runs;
  a scheduler that can't start on the PC says so.
- Settings > Extras: browsers are picked one by one (Helium, Zen, Firefox, Chromium).
- Settings > Kernel: install other kernels from the Void repo (6.6 and newer) and remove ones you don't use.
- Drivers left over from an old graphics card (e.g. AMD after moving to Nvidia) can be removed from
  Settings > Health > Find and fix problems (`nateli-hw clean`).
- Older Intel GPUs (Haswell and before) get the right video decoding driver.
- driftwm: Proton games draw straight to Wayland, skipping the slower X11 bridge.
- Limine boot menu: same size on every screen (was tiny in a corner on high-resolution laptops).
- Sway starts on Nvidia's driver (live ISO Nvidia entry and installs).
- Screenshots (Print, Shift+Print, Super+Shift+S) and Super+Enter on every desktop.
- Niri starts Xwayland only when an X11 app opens; Cinnamon starts two fewer helpers.
- Files (GNOME Files) is the file manager on every desktop and window manager: installed with KDE, XFCE,
  LXQt and Cinnamon too, opens folders everywhere, and Super+E opens it (existing installs get it with
  `nateli-update`). KDE had no file manager at all.
- Super+Enter and Ctrl+Alt+T open the terminal picked in the installer (kitty, foot, Ghostty, Alacritty or
  WezTerm) on every desktop: KDE ignored the shortcut, XFCE opened xfce4-terminal, XFCE on Wayland had no keys.
- LXQt installs from before 0.2.3 get the new keys too (Print used a screenshot tool that was never installed).
- Super+Shift+S takes a screenshot of an area on every desktop (Cinnamon's sound menu had the key);
  `nateli-update` adds the screenshot tool to desktops installed before 0.2.3.
- XFCE on Wayland: tearing for games now really applies.
- Broadcom Wi-Fi cards that only work with Broadcom's driver (BCM4360, BCM4352, BCM4321/4322, ...) get it
  at install (`broadcom-wl-dkms`).
- Settings > Kernel lists the kernels the repo has (the list was always empty).
- No Wi-Fi on an installed system (0.2.2 installs, or cards that need a driver): boot the live USB and run
  `sudo nateli-fix-wifi`. It uses the live system's internet to install the firmware and drivers.
- `iso/build.sh online` builds the ISO from the published packages (signatures checked).
- Nvidia installs no longer end at a bare tty: the installer keeps linking the login screen and
  services even if the driver install fails, retries the driver install, builds the DKMS module
  after installing kernel headers, and adds `nvidia-drm.modeset=1 nvidia-drm.fbdev=1` to the boot options.
- Nvidia on the installed system: a `modprobe.d` drop-in enables KMS and framebuffer for both the
  current and 580 driver branches (Sway, the Nateli bar, Settings and rofi on Nvidia cards, including
  older GTX 10-series cards on the 580 branch).
- Login screen: boot self-repair links `ly` and removes a competing tty2 getty after an interrupted install.
- Existing installs get the driver/KMS repair from `nateli-tweaks` on the next boot.
- Login screen now runs on older CPUs too: `ly` is built for the baseline x86-64 instruction set
  (fixes "Illegal instruction" crash loops and the blank tty2 on older machines).
- Wi-Fi and Bluetooth firmware: the installer and live ISO install `linux-base` (firmware), and
  `nateli-hw` depends on it so existing 0.2.2 installs get it with the next package update.

## 0.2.2 "Anarekli" (2026-12-15)

New ISO. Updating from 0.2 or 0.2.1: run `nateli-update`.

- i3 is a new desktop (installer and Settings > Extras): X11, with the same bar, panels, keys and Welcome as Sway.
  For older graphics cards and apps that need X11. Fullscreen games skip the compositor (no added lag).
- Mouse and touchpad speed are now separate, and scroll speed can be changed (Settings > Keyboard and mouse).
- Touchpad gestures: 3-finger swipe switches workspaces on Sway and i3 (can be turned off).
- The installer showed version 0.2 instead of the real one.
- The power menu locks and logs out on X11 too.

## 0.2.1 "Anarekli" (2026-12-14)

An update for 0.2 (no new ISO): run `nateli-update`.

- Bar items can sit on the left, in the center next to the clock, or on the right (Settings > Bar and dock).
- Workspaces can show the icon of the app on each one (Settings > Look; Sway and Niri).
- Steam: one button in Settings > Toggles sets up all installed games with `game-performance %command%`
  (power profile and GameMode while you play). Steam has to be closed; Undo takes it back.
- While a game runs, the wallpaper slideshow and the workspace animations pause.
- XFCE's Wayland session lets games that ask for it tear for lower input lag.
- Niri: variable refresh (Settings > Displays) turns on only while a game shows, not all the time.
- GameMode works without password prompts: every user joins the gamemode group (also on existing installs),
  and games run at a higher priority while it is on.
- XFCE and LXQt: Do not disturb turns on while a game runs (KDE and Cinnamon already hide notifications over fullscreen games).
- Games that need many memory maps no longer crash (Counter-Strike 2, Star Citizen, DayZ, Hogwarts Legacy),
  and Intel's split-lock slowdown is off (stutter in some games).

## 0.2 "Anarekli" (2026-12-14)

Updating from 0.1: run `nateli-update` (or Update in the welcome window). Your settings and theme are kept.

### New
- Nateli Doctor: finds and fixes common problems.
- Automatic profiles: Gaming while a game runs (Do not disturb, gaming CPU scheduler), Power save on battery.
- Follows the sun: light theme by day, dark at night (optional).
- Laptop battery and power tuning, and optional firmware updates.
- Save and load your whole setup as one file. Bring it along while installing and it loads at first login.
- Georgian translation of the whole shell; it follows the system language.
- Short Nateli handbook.

### Making it yours
- Ready-made looks, bar styles (including Islands), bar size, edge gap and opacity.
- Border color, other-windows opacity (Niri), icon and cursor themes, wallpaper slideshow, lock screen style.
- Reset any Settings page (Undo brings it back) and a Simple view that hides the advanced pages.

### Gaming
- Variable refresh rate switch, tearing for fullscreen games, fullscreen games skip the compositor.
- Flat mouse acceleration for shooters; Gamescope in the Gaming extra; Lutris can use Proton out of the box.

### Desktops
- Trimmed KDE Plasma, Cinnamon, XFCE and LXQt, with dark window title bars everywhere and a Nateli splash on KDE.
- Lighter live desktop, faster live ISO start, and a boot entry with the Nvidia driver.

### Fixes
- The screen did not always wake after idle on Sway.
- Never installs on an out-of-date system; the system stays responsive when RAM runs out.
- The installer fits small screens, opens in the Nateli look and keeps the screen on while installing.
- `nateli-update --help` no longer starts an update.
- Removing a desktop in Settings > Extras no longer takes the login screen and the Nateli shell with it; a newly installed desktop shows on the login screen right after logging out.
- Settings > Snapshots shows the list again (Refresh asks for the admin password).
- Settings and the welcome window open at their own size on Sway, River and Niri.
- Nord: dim text is readable.

## 0.1 "Entrance"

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
