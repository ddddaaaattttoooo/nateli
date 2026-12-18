# Changelog

All notable changes to Nateli Linux. Newest first.

## Unreleased (0.3)

- Hardware check: the live USB says right away whether Wi-Fi, graphics, sound, Bluetooth, touchpad and webcam
  work on this PC, in plain words (for example a Broadcom card that needs its driver). The same list is in
  Settings > Health (`nateli-hwcheck`).
- Self-repair: every start puts back what a broken or interrupted install left out (the login screen,
  network, logins, Nvidia KMS), so a PC stuck at a text login fixes itself after one reboot. `nateli-update`
  rebuilds the Nvidia driver when it is missing for a kernel instead of only warning.
- Settings > Accessibility: bigger text (bar, menus, Settings and apps in one switch), a high-contrast theme,
  and the Orca screen reader (also in the installer's app list), which starts at every login once added.
- Settings works from the keyboard: Tab moves between buttons (the focused one has a ring), Enter or Space
  presses it, Ctrl+Tab / Ctrl+Shift+Tab change the page, Ctrl+Home goes back to the page list. Buttons and
  pages have names for the screen reader.
- Snapshots say what changed: "Before: Updated 178 packages, installed lutris" after an update, and
  "Before: adding gaming" when an Extras pack is added or removed (a restore point is now taken then too).
- Restore in Settings > Snapshots: one click (and a Yes) makes a snapshot the system from the next restart.
  Your files in /home are not touched, and the system from before is kept once as a way back.
- Anti-cheat: Proton games with Easy Anti-Cheat or BattlEye also work in Lutris, umu and Heroic once Steam
  has the runtimes (Steam > Library > Tools); Nateli points Proton at them. The handbook says which games work.
- Shared looks: Settings > Look > Shared looks lists full setups people shared on GitHub and uses one in a
  click (`nateli-look gallery`, `nateli-look install NAME`; Undo goes back).
- Update notifications on every desktop: "12 updates are available" with an Update now button, 5 minutes
  after login and then every 3 hours (only again when the number changes). Off in Settings > Updates.
- Notification popups on the window managers show the buttons apps offer (like Update now).
- Bigger text (Settings > Accessibility) also makes Qt apps bigger on the window managers.
- Laptops with two graphics chips (Intel/AMD + Nvidia or AMD): games set up with game-performance run on the faster chip. Settings > Toggles can switch them to the built-in one to save battery.
- FPS counter for games (Settings > Toggles): MangoHud shows FPS, CPU/GPU load and temperatures; installed when first switched on.
- nateli-update also updates Flatpak apps (system and your own); the update notice and Settings > Updates count them.
- The live USB has Files (Nautilus, opens USB drives and other disks) and Firefox, to save files or look something up before installing.
- Settings > Snapshots > Your files: a copy of /home every day, the last 7 kept, to get back deleted or changed files (Btrfs installs; off by default).
- Settings > Health > Report a problem: saves one file with what helps find a problem (versions, checks, devices, login log), without your name, network addresses or serial numbers. Also `nateli-report` in a terminal.
- The update notice stays 15 seconds and comes back at the next check if nobody answered it.
- `nateli-rescue` on the live USB (`nateli-fix-wifi` still works): fixes an installed Nateli that has no
  login screen, a black screen on Nvidia, or no Wi-Fi/Bluetooth, using the live system's internet.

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
