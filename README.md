<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="art/nateli-wordmark-dark.png">
    <img src="art/nateli-wordmark-light.png" alt="Nateli Linux · იყოს ნათელი · Let there be light" width="560">
  </picture>
</p>

<p align="center">A fast, minimal desktop built on Void Linux.<br>Nateli (ნათელი) is Georgian for "light".</p>

<p align="center">
  <a href="https://github.com/ddddaaaattttoooo/nateli/releases/latest"><img alt="Download Nateli Linux on GitHub" src="https://img.shields.io/badge/Download-on%20GitHub-2f6f78?style=for-the-badge&logo=github&logoColor=white" /></a>
  <a href="https://ko-fi.com/ddddaaaattttoooo"><img src="https://img.shields.io/badge/Support-on%20Ko--fi-FF5E5B?style=for-the-badge&logo=kofi&logoColor=white" alt="Support Nateli Linux on Ko-fi"></a>
  <a href="https://discord.gg/gr4uwUyYTG"><img alt="Join the Discord" src="https://img.shields.io/badge/Join-on%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white" /></a>
</p>

<p align="center"><img src="docs/screenshots/niri.png" alt="Nateli Linux with Niri and the Nateli shell" width="820"></p>

> **Pre-release.** Nateli 0.1 "Entrance" is being tested. Expect rough edges until the first release is published. What is new: [CHANGELOG.md](CHANGELOG.md).

## About

Nateli Linux is a general-purpose distribution for laptops and desktops. It takes Void Linux (rolling, glibc, runit, no systemd) and adds the speed tuning and friendly tools people know from CachyOS and Garuda, while keeping Void's simplicity: nothing is installed that you didn't ask for.

Nateli is not a fork. Packages, kernels and security updates come straight from Void's official repositories. Nateli adds a small signed repository of its own on top: the installer, the shell, themes, system tweaks and tools.

## Features

- **Fast by default:** Void's newest kernel with sched_ext CPU schedulers, zram swap, ananicy-cpp, earlyoom, ntsync for Wine and Proton, and tuned sysctl settings. A long-term kernel stays installed as a fallback.
- **Minimal:** no preinstalled apps. Pick your environment, terminal, browser and extras in the installer, or pick nothing at all and build your own system.
- **Your choice of environment:** driftwm, River, Sway, Niri, XFCE, LXQt, Cinnamon or KDE Plasma, all through the ly login screen. Install several side by side if you like.
- **The Nateli shell:** a monochrome Quickshell bar for the window managers, with a dashboard (calendar, media, system stats, notifications) and a control center (Wi-Fi, Bluetooth, volume, brightness, night light, power profiles, themes).
- **Snapshots:** on Btrfs, every update takes a snapshot first, and you can boot straight into an older one from the boot menu.
- **Any GPU:** AMD, Intel and Nvidia (including hybrid laptops) are detected and the right drivers installed.
- **Gaming ready:** one tick installs Steam, Lutris, ProtonPlus, GameMode, MangoHud, Gamescope and the 32-bit libraries games need.
- **GRUB or Limine:** choose your bootloader in the installer. Both are themed and find Windows and other systems on your disks.
- **Simple tools:** `nateli-update`, `nateli-mirrors`, `nateli-theme`, `nateli-boot-scan`, a health check and a settings app.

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
</table>

## Getting Nateli

**Requirements:** a 64-bit (x86_64) PC with UEFI or BIOS, 4 GB of RAM (8 GB recommended), 30 GB of disk space and an internet connection during installation.

1. Download the ISO from the [releases page](https://github.com/ddddaaaattttoooo/nateli/releases/latest).
2. Write it to a USB stick (4 GB or larger) with [Ventoy](https://www.ventoy.net/), [Fedora Media Writer](https://github.com/FedoraQt/MediaWriter) or `dd`:
   ```sh
   sudo dd if=nateli.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```
   Replace `/dev/sdX` with your USB stick. Everything on it is erased.
3. Boot from the USB stick. The live system starts KDE Plasma and opens the installer.

## After installing

| Command | What it does |
| --- | --- |
| `nateli-update` | Takes a snapshot, updates the system and checks your drivers |
| `nateli-mirrors` | Picks the fastest Void mirror for you |
| `nateli-theme set <name>` | Switches the theme (the shell's control center does this too) |
| `nateli-boot-scan` | Adds newly installed systems (Windows, other Linux) to the boot menu |
| `nateli-health` | Checks disk space, kernels, services, snapshots and more |

Everything else is plain Void: `xbps-install`, `xbps-remove`, `sv` and the [Void Handbook](https://docs.voidlinux.org/) all apply.

## Building from source

Nateli's packages are built with Void's [xbps-src](https://github.com/void-linux/void-packages); the templates live in [`srcpkgs/`](srcpkgs). The live ISO is made with [void-mklive](https://github.com/void-linux/void-mklive) by [`iso/build.sh`](iso/build.sh):

```sh
sudo sh iso/build.sh <repo-dir> nateli.iso
```

## Community

Questions, ideas and bug reports are welcome on [Discord](https://discord.gg/gr4uwUyYTG) and in [issues](https://github.com/ddddaaaattttoooo/nateli/issues). If Nateli is useful to you, you can support it on [Ko-fi](https://ko-fi.com/ddddaaaattttoooo).

## License

Nateli's own code is licensed under the [GNU GPL v3](LICENSE). The Nateli name and logo identify the project and are not covered by the license. Packages from Void Linux and other projects keep their own licenses; see [CREDITS.md](CREDITS.md).
