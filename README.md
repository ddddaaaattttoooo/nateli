<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="art/nateli-wordmark-dark.png">
    <img src="art/nateli-wordmark-light.png" alt="Nateli Linux · იყოს ნათელი · Let there be light" width="560">
  </picture>
</p>

<p align="center">A small, fast Linux built on Void.<br>Nateli (ნათელი) means "light" in Georgian.</p>

<p align="center">
  <a href="https://sourceforge.net/projects/nateli/files/latest/download"><img alt="Download Nateli Linux on SourceForge" src="https://img.shields.io/badge/Download-on%20SourceForge-FF6600?style=for-the-badge&logo=sourceforge&logoColor=white" /></a>
  <a href="https://ko-fi.com/ddddaaaattttoooo"><img src="https://img.shields.io/badge/Support-on%20Ko--fi-FF5E5B?style=for-the-badge&logo=kofi&logoColor=white" alt="Support Nateli Linux on Ko-fi"></a>
  <a href="https://discord.gg/gr4uwUyYTG"><img alt="Join the Discord" src="https://img.shields.io/badge/Join-on%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white" /></a>
</p>

> **New:** Nateli has a new logo and a simpler page. The system is still 0.3 "Tsa".

I like [Void Linux](https://voidlinux.org), but setting it up takes a while. Nateli is Void with that part done: an installer, desktops that are ready to use, a settings app and some speed tweaks.

It doesn't preinstall stuff for you. You pick your desktop, browser, terminal and extras in the installer, or pick nothing and build your own thing.

## What's in it

- KDE Plasma, Cinnamon, XFCE, LXQt, Niri, Sway, River, i3 or driftwm. Install one or a few.
- Linux 7.3 with sched_ext, and 6.18 LTS as a backup if the new one acts up.
- Every update takes a snapshot first (on Btrfs). If something breaks, boot the old one.
- Finds your AMD, Intel or Nvidia card and installs the right driver, hybrid laptops too.
- One tick for gaming: Steam, Lutris, ProtonPlus, GameMode, MangoHud and Gamescope.
- Works next to Windows or another Linux. Secure Boot and disk encryption if you want them.
- No systemd. It uses runit, like Void.

The current release is 0.3 "Tsa". For the nerds: glibc, xbps, GRUB or Limine, Btrfs or ext4, ly, PipeWire, Calamares.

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

| If you want | Pick |
| --- | --- |
| Lots of options and a normal layout | **KDE Plasma** |
| A classic, simple desktop | **Cinnamon** or **XFCE** |
| The lightest full desktop for older PCs | **LXQt** |
| Windows that arrange themselves, controlled by keyboard | **Niri**, **Sway**, **River** or **i3** (older graphics cards) |
| An endless canvas you scroll and zoom around | **driftwm** |

Can't decide? Go with KDE Plasma. You can add more later in Settings > Extras.

The last five come with the Nateli shell: a black and white bar with a dashboard, a control center, and extras like a dock, weather and colors from your wallpaper.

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

A welcome window opens after you log in, with Update, Drivers and Settings. The keys worth knowing on the window managers:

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

The rest is in the [handbook](docs/handbook.md). It's short.

## Updating

Run `nateli-update`, or use Settings > Updates.

Other commands (Settings can do all of this too):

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

Under the hood it's still Void, so the [Void Handbook](https://docs.voidlinux.org/) works for everything else.

If an install fails with "unresolvable shlib", your system is out of date. Run `nateli-update` and try again.

## Questions

**Did you make all of this from scratch?**
No. Packages, kernels and security updates come from Void's own servers. I add a small signed repo on top with the installer, shell, themes, tweaks and tools.

**Will my Nvidia card work?**
Yes, laptops with two graphics chips too. Older cards like the GTX 10 series get the 580 driver. For those, pick the normal entry when you boot the USB, not "Nvidia driver".

**An update broke something, now what?**
Pick an older snapshot in the boot menu. That needs Btrfs, which is the default.

## Building from source

Packages are built with Void's [xbps-src](https://github.com/void-linux/void-packages); the templates are in [`srcpkgs/`](srcpkgs). The ISO is made with [void-mklive](https://github.com/void-linux/void-mklive):

```sh
sudo sh iso/build.sh online nateli.iso      # uses the published Nateli packages
sudo sh iso/build.sh <repo-dir> nateli.iso  # or your own built packages
```

It needs a Void Linux system (xbps, git, curl) and about 10 GB free.

## Help

Found a bug or have an idea? Tell me on [Discord](https://discord.gg/gr4uwUyYTG) or open an [issue](https://github.com/ddddaaaattttoooo/nateli/issues).

Made by Dato Datukishvili ([ddddaaaattttoooo](https://github.com/ddddaaaattttoooo)).

## License

Nateli's own code is under the [GNU GPL v3](LICENSE). The Nateli name and logo identify the project and are not covered by that license. Packages from Void Linux and other projects keep their own licenses; see [CREDITS.md](CREDITS.md).
