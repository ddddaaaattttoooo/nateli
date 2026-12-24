<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="art/nateli-wordmark-dark.png">
    <img src="art/nateli-wordmark-light.png" alt="Nateli Linux · იყოს ნათელი · Let there be light" width="560">
  </picture>
</p>

<p align="center"><b>A fast, minimal Linux for laptops and desktops, built on Void Linux.</b><br>Nateli (ნათელი) is Georgian for "light".</p>

<p align="center">
  <a href="https://sourceforge.net/projects/nateli/files/latest/download"><img alt="Download Nateli Linux on SourceForge" src="https://img.shields.io/badge/Download-on%20SourceForge-FF6600?style=for-the-badge&logo=sourceforge&logoColor=white" /></a>
  <a href="https://ko-fi.com/ddddaaaattttoooo"><img src="https://img.shields.io/badge/Support-on%20Ko--fi-FF5E5B?style=for-the-badge&logo=kofi&logoColor=white" alt="Support Nateli Linux on Ko-fi"></a>
  <a href="https://discord.gg/gr4uwUyYTG"><img alt="Join the Discord" src="https://img.shields.io/badge/Join-on%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white" /></a>
</p>

> [!NOTE]
> **Pre-release.** Nateli 0.3 "Tsa" is still being tested, so expect a few rough edges. See what is new in the [changelog](CHANGELOG.md).

## What is Nateli?

Nateli is a Linux system you install on your computer instead of (or next to) Windows. It is quick, light on memory and stays out of your way.

It is built on [Void Linux](https://voidlinux.org), a fast and simple Linux that updates continuously, so you always have recent software without reinstalling. Nateli adds what Void leaves to you: an easy installer, ready-made desktops, a settings app, speed tweaks and a few handy tools.

**Nothing is installed that you didn't ask for.** You pick your desktop, browser, terminal and extras while installing, or pick nothing and build your own system.

## At a glance

| | |
| --- | --- |
| **Based on** | Void Linux (glibc), rolling release |
| **Init** | runit |
| **Kernel** | Linux 7.3 with sched_ext, Linux 6.18 LTS as backup |
| **Packages** | xbps from Void's servers, plus the signed Nateli repository |
| **Installer** | Calamares, installs the newest packages from the internet |
| **Boot** | GRUB or Limine, optional Secure Boot |
| **File system** | Btrfs with snapshots (or ext4), optional disk encryption |
| **Login** | ly |
| **Sound** | PipeWire |
| **Release** | 0.3 "Tsa" |

## Highlights

| | |
| --- | --- |
| ⚡ **Fast** | The newest Linux kernel, optional gaming-tuned CPU schedulers, compressed memory (zram) and tuned settings. An older long-term kernel stays as a backup. |
| 🖥️ **Your desktop, your choice** | KDE Plasma, Cinnamon, XFCE, LXQt, or the window managers Niri, Sway, River, i3 and driftwm. Install one or several side by side. |
| 🎮 **Gaming ready** | One tick installs Steam, Lutris, ProtonPlus, GameMode, MangoHud and Gamescope, with everything games need. |
| 🧩 **Any graphics card** | AMD, Intel and Nvidia (also hybrid laptops) are detected and the right drivers are installed. |
| 🛟 **Undo button for updates** | On Btrfs, every update takes a snapshot first. If something breaks, start the old snapshot from the boot menu. |
| 🔒 **Secure Boot** | Optional, with your own key. Windows keeps working. |
| 🪟 **Dual boot** | GRUB or Limine, both find Windows and other systems on your disks. |
| ⚙️ **Settings app** | Wi-Fi, Bluetooth, sound, displays, keyboard, themes, updates, kernels and more in one place. |

## Screenshots

<table>
  <tr>
    <td><img src="docs/screenshots/driftwm.png" alt="driftwm"><p align="center">driftwm</p></td>
    <td><img src="docs/screenshots/sway.png" alt="Sway"><p align="center">Sway</p></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/river.png" alt="River"><p align="center">River</p></td>
    <td><img src="docs/screenshots/niri.png" alt="Niri"><p align="center">Niri</p></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/kde.png" alt="KDE Plasma"><p align="center">KDE Plasma</p></td>
    <td><img src="docs/screenshots/cinnamon.png" alt="Cinnamon"><p align="center">Cinnamon</p></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/xfce.png" alt="XFCE"><p align="center">XFCE</p></td>
    <td><img src="docs/screenshots/lxqt.png" alt="LXQt"><p align="center">LXQt</p></td>
  </tr>
</table>

## Which desktop should I pick?

| If you want… | Pick |
| --- | --- |
| Something that feels like Windows, with lots of options | **KDE Plasma** |
| A classic, simple desktop | **Cinnamon** or **XFCE** |
| The lightest full desktop for older PCs | **LXQt** |
| Windows that arrange themselves, controlled by keyboard | **Niri**, **Sway**, **River** or **i3** (older graphics cards) |
| An endless canvas you scroll and zoom around | **driftwm** |

Not sure? Pick **KDE Plasma**. You can add others later in Settings > Extras.

The five window managers come with the **Nateli shell**: a black-and-white bar with a dashboard (calendar, music, notifications), a control center (Wi-Fi, Bluetooth, volume, brightness, night light) and extras you can switch on, like a dock, weather and colors from your wallpaper.

## Installing

**You need:** a 64-bit PC, 4 GB of RAM (8 GB is better), 30 GB of free disk space, a USB stick of 4 GB or more, and internet while installing.

1. **Download** the ISO from [SourceForge](https://sourceforge.net/projects/nateli/files/) (about 3 GB). To check the download, compare its SHA-256 with the one in the
   [release notes](https://github.com/ddddaaaattttoooo/nateli/releases).
2. **Write it to the USB stick** with [Ventoy](https://www.ventoy.net/) (copy the ISO onto the stick), [Rufus](https://rufus.ie/) on Windows (pick "DD Image mode" when it asks) or [balenaEtcher](https://etcher.balena.io/) on any system. On Linux you can also use `dd`:
   ```sh
   sudo dd if=nateli.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```
   Replace `/dev/sdX` with your USB stick. Everything on it is erased.
3. **Start your PC from the USB stick.** Usually a key like F12, F11 or Esc at power-on opens the boot menu.
4. **Follow the installer.** It opens by itself and asks for your language, disk, desktop, apps and user name.

> [!TIP]
> Installing next to Windows? Choose "Install alongside" on the disk page. Back up your files first.

## First steps

After the first login, a welcome window offers **Update**, **Drivers** and **Settings**. On the window managers a cheat sheet of keyboard shortcuts follows. These are the ones to know:

| Keys | What it does |
| --- | --- |
| `Super` + `Space` | Open apps |
| `Super` + `Enter` | Open a terminal |
| `Super` + `,` | Settings |
| `Super` + `/` | Show all shortcuts |
| `Super` + `W` | Close a window |
| `Super` + `1`…`9` | Switch workspace |
| `Super` + `X` | Lock, log out, restart or shut down |
| `Print` | Screenshot (copied to the clipboard) |

`Super` is the key between Ctrl and Alt.

New to Nateli? The short [handbook](docs/handbook.md) covers desktops, updates, snapshots, gaming and getting help.

## Keeping it up to date

Run `nateli-update` in a terminal, or use Settings > Updates. It takes a snapshot, updates everything and checks your drivers.

Commands worth knowing (Settings can do all of this too):

| Command | What it does |
| --- | --- |
| `nateli-update` | Updates everything, with a snapshot first |
| `nateli-doctor` | Explains problems in plain words. `nateli-doctor fix` fixes them |
| `nateli-health` | Checks disk space, kernels, services, snapshots and more |
| `sudo nateli-mirrors` | Picks the fastest download server for you |
| `nateli-theme set <name>` | Changes the colors everywhere |
| `nateli-boot-scan` | Adds newly installed systems (Windows, other Linux) to the boot menu |
| `nateli-rescue` | On the live USB: repairs an installed Nateli that no longer starts right |
| `xbps-query -Rs <word>` | Searches for an app |
| `sudo xbps-install -Syu <app>` | Installs an app |
| `sudo xbps-remove -R <app>` | Removes an app |

[All commands](docs/handbook.md#commands) are in the handbook.

Everything else is plain Void Linux: `xbps-install`, `xbps-remove`, `sv` and the [Void Handbook](https://docs.voidlinux.org/) all apply.

Installing something on a system that hasn't been updated in a while can fail with "unresolvable shlib". Update first, or install with `sudo xbps-install -Syu <app>` (updates and installs in one go). Settings and the welcome app already do this for you.

## Questions

**Is this a new distro from scratch?**
No. Packages, kernels and security updates come straight from Void Linux's official servers. Nateli adds a small signed repository on top with the installer, shell, themes, tweaks and tools.

**Does it use systemd?**
No. Like Void, Nateli uses runit, which starts fast and is easy to understand.

**Will my Nvidia card work?**
Yes. The installer detects it and installs the right Nvidia driver (the 580 branch on older cards such as GTX 10-series), including on laptops with two graphics chips. On the live USB, pick the normal boot entry for those older cards, not "Nvidia driver".

**Can I go back if an update breaks something?**
Yes, on Btrfs (the default): pick an older snapshot in the boot menu.

## Building from source

Packages are built with Void's [xbps-src](https://github.com/void-linux/void-packages); the templates are in [`srcpkgs/`](srcpkgs). The ISO is made with [void-mklive](https://github.com/void-linux/void-mklive):

```sh
sudo sh iso/build.sh online nateli.iso      # uses the published Nateli packages
sudo sh iso/build.sh <repo-dir> nateli.iso  # or your own built packages
```

It needs a Void Linux system (xbps, git, curl) and about 10 GB free.

## Community

Questions, ideas and bug reports are welcome on [Discord](https://discord.gg/gr4uwUyYTG) and in [issues](https://github.com/ddddaaaattttoooo/nateli/issues). If Nateli is useful to you, you can support it on [Ko-fi](https://ko-fi.com/ddddaaaattttoooo).

## Author

Nateli Linux is made by **Dato Datukishvili** ([ddddaaaattttoooo](https://github.com/ddddaaaattttoooo)).

## License

Nateli's own code is under the [GNU GPL v3](LICENSE). The Nateli name and logo identify the project and are not covered by that license. Packages from Void Linux and other projects keep their own licenses; see [CREDITS.md](CREDITS.md).
