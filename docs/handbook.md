# Nateli handbook

Short answers for new users. Installing and the most important shortcuts are in the [README](../README.md#installing).

- [First steps](#first-steps)
- [Desktops](#desktops)
- [Updates and snapshots](#updates-and-snapshots)
- [Installing apps](#installing-apps)
- [Gaming](#gaming)
- [Making it yours](#making-it-yours)
- [Commands](#commands)
- [Getting help](#getting-help)

## First steps

On the live USB, a notification after a few seconds says whether this PC's graphics, Wi-Fi, sound, Bluetooth, touchpad and webcam work with Nateli. **Settings > Health** shows the same on an installed system.


1. Log in. The welcome window offers **Update**, **Drivers** and **Settings**. Click **Update** first.
2. Open **Settings** with `Super` + `,` (on KDE, Cinnamon, XFCE and LXQt, from the app menu).
3. Connect Wi-Fi and Bluetooth in the control center (click the icons on the right of the bar). The arrow on the Wi-Fi or Bluetooth tile slides down the list of networks or devices: tap one to connect. Clicking the Wi-Fi icon on the bar opens that list too.

**Network extras** (Settings > Network > Advanced, per network): DNS (Cloudflare, Quad9, Google, AdGuard which blocks ads, or your own), a fixed IP address, a private Wi-Fi address, limited data, auto-connect, and Wi-Fi power saving (turn it off for steadier ping in games). Hidden networks: Settings > Network > Hidden network.

**Bluetooth headphones and speakers** (Settings > Bluetooth): pick the codec for each device (LDAC and aptX HD sound best, SBC and aptX LL react fastest). **Low latency** lowers the sound delay in games; the headphones reconnect when you switch it.
4. Press `Super` + `/` any time to see every keyboard shortcut.

`Super` is the key between Ctrl and Alt.

**Accessibility** (Settings > Accessibility): bigger text, high contrast colors, and the Orca screen reader. Settings works with the keyboard: `Tab` moves between buttons, `Ctrl` + `Tab` between pages.

![Nateli Settings](screenshots/settings.png)

## Desktops

You picked one or more desktops while installing. To switch, log out (`Super` + `X`) and choose another one on the login screen with the left and right arrows.

![Settings > Extras](screenshots/settings-extras.png)

To add a desktop later: **Settings > Extras**, press **Install** next to it, then log out. It shows up on the login screen. **Remove** takes away only what that desktop needs on its own, and your last desktop can't be removed.

The window managers (Niri, Sway, River, i3, driftwm) come with the Nateli bar, dock, themes and settings. KDE, Cinnamon, XFCE and LXQt use their own panels and settings.

## Updates and snapshots

**Update** with **Settings > Updates** or `nateli-update` in a terminal. Update about once a week. It takes a snapshot first, updates everything (Flatpak apps too) and checks your drivers. A notification says when updates are waiting; **Update now** starts it (off in Settings > Updates).

**Secure Boot:** Settings > Boot > Set up Secure Boot, then restart. On the blue screen choose Enroll MOK > Continue > Yes, type `nateli` (the same for everyone), Reboot. Then turn Secure Boot on in the firmware settings. If that blue screen ever shows up when you did not press Set up, choose Continue boot.

**Snapshots** (Btrfs installs only) are restore points. See and make them in **Settings > Snapshots**; press **Refresh** and type your password to see the list.

**Your files** (Settings > Snapshots, off by default): a copy of /home every day, the last 7 kept. Turn it on, then **Open copies** to get back a file you deleted or changed; each copy is a folder named by number. Deleted files keep using disk space until their last copy is gone.

**If an update breaks something:**

1. Restart. In the boot menu, pick a snapshot from before the update (on GRUB they are in the "snapshots" submenu).
2. The snapshot starts read-only, as it was before the update. Save anything you need.
3. Ask on [Discord](https://discord.gg/gr4uwUyYTG) or in [issues](https://github.com/ddddaaaattttoooo/nateli/issues). Often the next update already fixes it.

**Go back for good:** in Settings > Snapshots, **Restore** next to a snapshot makes it the system after a restart. Your files in /home are not touched, and the system from before is kept once.

**Firmware** (BIOS, SSD, dock): **Settings > Updates > Check firmware**, if your computer supports it.

**Wi-Fi, Bluetooth and graphics firmware** comes from the `linux-base` package, not from the kernel packages (`linux7.3`, `linux6.18`). If Wi-Fi or Bluetooth is missing, **Settings > Health** says so; to fix it, run `sudo xbps-install -Sy linux-base` and restart.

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
- **Anti-cheat:** games whose makers turned on Easy Anti-Cheat or BattlEye for Proton work; Steam adds what they need by itself. For the same games in Lutris or Heroic, install "Proton EasyAntiCheat Runtime" (and "Proton BattlEye Runtime") once from Steam > Library > Tools, log out and back in: Nateli points Proton at them. See which games work on [Are We Anti-Cheat Yet?](https://areweanticheatyet.com/). Valorant refuses Linux on every distro.
- **Fortnite (Easy Anti-Cheat v2):** needs Secure Boot, TPM 2.0 and IOMMU (VT-d / AMD-Vi) on in the firmware, and a separate anti-cheat start: CachyOS's signed anti-cheat kernel, booted once when you want to play. Nateli itself stays on runit. Once, in a terminal:
  1. `sudo xbps-install nateli-eac sbctl`, then `sudo nateli-eac setup` (Epic's anti-cheat service) and `sudo nateli-eac kernel` (CachyOS's signed kernel and boot loader).
  2. Settings > Boot > Set up Secure Boot, restart. A blue screen asks once: Enroll MOK > Continue > Yes, type the password `nateli`, Reboot.
  3. Firmware settings: clear the Secure Boot keys (Setup Mode), start Nateli, run `sudo nateli-eac secureboot`. It adds your own key, Microsoft's (Windows and graphics cards keep working) and CachyOS's anti-cheat certificate. Turn Secure Boot on.
  4. `nateli-eac status` lists what is still missing. To play: Settings > Boot > Restart for anti-cheat games, or pick "Nateli (anti-cheat)" in the boot menu (the PC restarts once more by itself). The next restart is normal Nateli again.
  NVIDIA cards use CachyOS's signed driver in the anti-cheat start. It has to be the same version as the installed one; if CachyOS doesn't have it, `sudo nateli-eac kernel` says so. Tested on an MSI GS66 Stealth (RTX 3060).

## Making it yours

On the window managers:

![Settings > Look](screenshots/settings-look.png)

- **Colors:** Settings > Themes. Pick one, take colors from your wallpaper, or let it **Follow the sun** (light by day, dark at night).
- **Wallpaper:** Settings > Wallpaper.
- **Gaps and borders:** Settings > Look. Ready-made looks change everything at once; **Reset this page** (also on Bar and dock and on Keyboard and mouse) goes back to the defaults, and **Undo** goes back again.
- **Shared looks:** Settings > Look > **Show shared looks** lists looks other people made; one click installs one. Send yours (the Save file below) to the [nateli-looks](https://github.com/ddddaaaattttoooo/nateli-looks) repo.
- **Fewer pages:** **Simple** at the bottom of Settings hides keys, kernel, boot and performance; **All** shows them again.
- **Bar and dock:** Settings > Bar and dock. Each bar item can sit on the left, in the center next to the clock, or on the right. Workspaces can show numbers, dots or the icon of the app on them (Settings > Look). Weather, clock and music widgets are in Settings > Toggles.
- **Shortcuts:** Settings > Keybinds.
- **Language:** with Georgian as the system language (Settings > Language and input), the shell and Settings are in Georgian after logging in again. Other languages: copy `shell/i18n/ka.json` in the Nateli repo, translate it and send it in.
- **Take it with you:** Settings > Look > Your setup > **Save** makes `nateli-setup.tar.gz` in your home folder. On another Nateli, put it in the home folder and press **Load**. Installing again? Put the file on the USB stick (open it in the file manager once) or in the live system's Downloads before you start the installer, and your new system starts with your setup.

## Commands

You never need these: Settings does the same things. For people who like the terminal. `sudo` asks for your password.

**Everyday**

| Command | What it does |
| --- | --- |
| `nateli-update` | Takes a snapshot, updates everything (Flatpak apps too), checks the graphics driver. `-y`: no questions |
| `nateli-doctor` | Lists problems in plain words. `nateli-doctor fix` fixes them |
| `nateli-health` | Quick check: disk space, kernels, services, snapshots |
| `nateli-hwcheck` | Says if graphics, Wi-Fi, sound, Bluetooth, touchpad and webcam work |
| `nateli-report` | Saves one file for asking for help, without your name, addresses or serial numbers |
| `sudo nateli-mirrors` | Finds and picks the fastest download server. `nateli-mirrors -n` only shows the results |

**Apps** (Void's own commands)

| Command | What it does |
| --- | --- |
| `xbps-query -Rs <word>` | Search for an app |
| `sudo xbps-install -Syu <app>` | Update, then install an app |
| `sudo xbps-remove -R <app>` | Remove an app and what only it needed |
| `sudo xbps-remove -Oo` | Free disk space: old downloads and packages nothing needs |
| `sudo sv status <name>` | Is a service running? Also `sudo sv restart <name>` |

**Looks**

| Command | What it does |
| --- | --- |
| `nateli-theme list` | Shows the themes. `nateli-theme set <name>` switches, `nateli-theme current` says which one is on |
| `nateli-theme sun on` | Light theme by day, dark at night |
| `nateli-look set wallpaper <picture>` | Changes the wallpaper |
| `nateli-look set gaps 8` | Space between windows, 0 to 40 (window managers) |
| `nateli-setup export` | Saves your whole look to `~/nateli-setup.tar.gz`. `import` loads it, `undo` goes back |

**Drivers and starting up**

| Command | What it does |
| --- | --- |
| `nateli-hw` | Shows which drivers this PC needs. `sudo nateli-hw install` installs them |
| `nateli-boot-scan` | Adds Windows or another Linux to the boot menu |
| `nateli-secureboot status` | Is Secure Boot on and set up? |
| `sudo nateli-restore <number>` | Goes back to that snapshot after a restart (Btrfs). `sudo snapper list` shows the numbers |
| `nateli-rescue` | **On the live USB:** repairs an installed Nateli that shows a black screen or only text, or has no Wi-Fi |

**Games:** in Steam, set a game's launch options to `game-performance %command%` for full speed while it runs.

## Getting help

- **Settings > Health** checks disk space, kernels, services and snapshots.
- **Find and fix problems** (or `nateli-doctor` in a terminal) explains problems in plain words and fixes them when you say yes.
- Void Linux's [handbook](https://docs.voidlinux.org/) covers everything under the hood: Nateli is Void with extras.
- **Report a problem** (Settings > Health, or `nateli-report`) saves one file with what helps find the cause: versions, checks, devices, and the log of the last failed login. Your name, network addresses and serial numbers are left out.
- Ask on [Discord](https://discord.gg/gr4uwUyYTG) or open an [issue](https://github.com/ddddaaaattttoooo/nateli/issues), and attach that file.
