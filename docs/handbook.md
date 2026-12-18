# Nateli handbook

Short answers for new users. Installing and the most important shortcuts are in the [README](../README.md#installing).

- [First steps](#first-steps)
- [Desktops](#desktops)
- [Updates and snapshots](#updates-and-snapshots)
- [Installing apps](#installing-apps)
- [Gaming](#gaming)
- [Making it yours](#making-it-yours)
- [Getting help](#getting-help)

## First steps

On the live USB, a notification after a few seconds says whether this PC's graphics, Wi-Fi, sound, Bluetooth, touchpad and webcam work with Nateli. **Settings > Health** shows the same on an installed system.


1. Log in. The welcome window offers **Update**, **Drivers** and **Settings**. Click **Update** first.
2. Open **Settings** with `Super` + `,` (on KDE, Cinnamon, XFCE and LXQt, from the app menu).
3. Connect Wi-Fi and Bluetooth in the control center (click the icons on the right of the bar).
4. Press `Super` + `/` any time to see every keyboard shortcut.

`Super` is the Windows key.

**Accessibility** (Settings > Accessibility): bigger text, high contrast colors, and the Orca screen reader. Settings works with the keyboard: `Tab` moves between buttons, `Ctrl` + `Tab` between pages.

![Nateli Settings](screenshots/settings.png)

## Desktops

You picked one or more desktops while installing. To switch, log out (`Super` + `X`) and choose another one on the login screen with the left and right arrows.

![Settings > Extras](screenshots/settings-extras.png)

To add a desktop later: **Settings > Extras**, press **Install** next to it, then log out. It shows up on the login screen. **Remove** takes away only what that desktop needs on its own, and your last desktop can't be removed.

The window managers (Niri, Sway, River, driftwm) come with the Nateli bar, dock, themes and settings. KDE, Cinnamon, XFCE and LXQt use their own panels and settings.

## Updates and snapshots

**Update** with **Settings > Updates** or `nateli-update` in a terminal. Update about once a week. It takes a snapshot first, updates everything (Flatpak apps too) and checks your drivers. A notification says when updates are waiting; **Update now** starts it (off in Settings > Updates).

**Snapshots** (Btrfs installs only) are restore points. See and make them in **Settings > Snapshots**; press **Refresh** and type your password to see the list.

**Your files** (Settings > Snapshots, off by default): a copy of /home every day, the last 7 kept. Turn it on, then **Open copies** to get back a file you deleted or changed; each copy is a folder named by number. Deleted files keep using disk space until their last copy is gone.

**If an update breaks something:**

1. Restart. In the boot menu, pick a snapshot from before the update (on GRUB they are in the "snapshots" submenu).
2. The snapshot starts read-only, as it was before the update. Save anything you need.
3. Ask on [Discord](https://discord.gg/gr4uwUyYTG) or in [issues](https://github.com/ddddaaaattttoooo/nateli/issues). Often the next update already fixes it.

**Go back for good:** in Settings > Snapshots, **Restore** next to a snapshot makes it the system after a restart. Your files in /home are not touched, and the system from before is kept once.

**Firmware** (BIOS, SSD, dock): **Settings > Updates > Check firmware**, if your computer supports it.

## Installing apps

```sh
sudo xbps-install -Syu firefox   # update, then install
xbps-query -Rs video             # search
sudo xbps-remove -R firefox      # remove with what it pulled in
```

Bigger bundles (gaming, office, other desktops) are one click in **Settings > Extras**. **Extras > Flatpak** installs Flatpak and adds Flathub for apps Void does not package.

## Gaming

Install the **Gaming** bundle in **Settings > Extras**: Steam, Lutris, ProtonPlus, GameMode, MangoHud, Gamescope and the 32-bit drivers.

- **Steam:** Settings > Toggles > **Set up all Steam games** (with Steam closed) gives every installed game the launch option `game-performance %command%`; press it again after installing new games. Games that already have their own launch options are left alone, and **Undo** takes it back. By hand: a game's Properties > Launch options. Lutris does this by itself. While a game runs, the wallpaper slideshow and the bar animations pause.
- **Laptops with two graphics chips** (Intel or AMD plus Nvidia): games set up as above run on the faster chip. **Graphics for games > Battery saver** (Settings > Toggles) keeps them on the built-in one.
- **FPS counter** (Settings > Toggles): shows FPS, CPU and GPU load and temperatures in games set up as above.
- **While a game runs** (Settings > Toggles): notifications are hidden and a gaming CPU scheduler is switched on. It switches back when you quit.
- **Mouse:** turn off **Mouse acceleration** in Settings > Keyboard and mouse for shooters.
- **Screen:** turn on **Variable refresh** (FreeSync / G-Sync) in Settings > Displays if your monitor has it. On Sway, fullscreen games may tear for lower input lag (Settings > Look > Tearing).
- **Windows games:** Steam's Proton runs most of them. Check [ProtonDB](https://www.protondb.com/) for a game.
- **Anti-cheat:** games whose makers turned on Easy Anti-Cheat or BattlEye for Proton work; Steam adds what they need by itself. For the same games in Lutris or Heroic, install "Proton EasyAntiCheat Runtime" (and "Proton BattlEye Runtime") once from Steam > Library > Tools, log out and back in: Nateli points Proton at them. See which games work on [Are We Anti-Cheat Yet?](https://areweanticheatyet.com/). Games with kernel anti-cheat (Valorant, and Fortnite for now) refuse Linux on every distro.

## Making it yours

On the window managers:

![Settings > Look](screenshots/settings-look.png)

- **Colors:** Settings > Themes. Pick one, take colors from your wallpaper, or let it **Follow the sun** (light by day, dark at night).
- **Wallpaper, gaps and borders:** Settings > Look. Ready-made looks change everything at once; **Reset this page** (also on Bar and dock and on Keyboard and mouse) goes back to the defaults, and **Undo** goes back again.
- **Shared looks:** Settings > Look > **Show shared looks** lists looks other people made; one click installs one. Send yours (the Save file below) to the [nateli-looks](https://github.com/ddddaaaattttoooo/nateli-looks) repo.
- **Fewer pages:** **Simple** at the bottom of Settings hides keys, kernel, boot and performance; **All** shows them again.
- **Bar and dock:** Settings > Bar and dock. Each bar item can sit on the left, in the center next to the clock, or on the right. Workspaces can show numbers, dots or the icon of the app on them (Settings > Look). Weather, clock and music widgets are in Settings > Toggles.
- **Shortcuts:** Settings > Keybinds.
- **Language:** with Georgian as the system language (Settings > Language and input), the shell and Settings are in Georgian after logging in again. Other languages: copy `shell/i18n/ka.json` in the Nateli repo, translate it and send it in.
- **Take it with you:** Settings > Look > Your setup > **Save** makes `nateli-setup.tar.gz` in your home folder. On another Nateli, put it in the home folder and press **Load**. Installing again? Put the file on the USB stick (open it in the file manager once) or in the live system's Downloads before you start the installer, and your new system starts with your setup.

## Getting help

- **Settings > Health** checks disk space, kernels, services and snapshots.
- **Find and fix problems** (or `nateli-doctor` in a terminal) explains problems in plain words and fixes them when you say yes.
- Void Linux's [handbook](https://docs.voidlinux.org/) covers everything under the hood: Nateli is Void with extras.
- **Report a problem** (Settings > Health, or `nateli-report`) saves one file with what helps find the cause: versions, checks, devices, and the log of the last failed login. Your name, network addresses and serial numbers are left out.
- Ask on [Discord](https://discord.gg/gr4uwUyYTG) or open an [issue](https://github.com/ddddaaaattttoooo/nateli/issues), and attach that file.
