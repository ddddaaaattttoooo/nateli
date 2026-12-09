<p align="center"><img src="art/nateli-logo-256.png" alt="Nateli Linux logo" width="160"></p>

<h1 align="center">Nateli Linux</h1>

<p align="center"><b>იყოს ნათელი</b> · <i>Let there be light</i></p>

<p align="center">A fast, minimal Void Linux. Nateli (ნათელი) is Georgian for "light".</p>

<p align="center">
  <a href="https://github.com/ddddaaaattttoooo/nateli/releases/latest"><img alt="Download Nateli Linux on GitHub" src="https://img.shields.io/badge/Download-on%20GitHub-2f6f78?style=for-the-badge&logo=github&logoColor=white" /></a>
  <a href="https://ko-fi.com/ddddaaaattttoooo"><img src="https://img.shields.io/badge/Support-on%20Ko--fi-FF5E5B?style=for-the-badge&logo=kofi&logoColor=white" alt="Support Nateli Linux on Ko-fi"></a>
  <a href="https://discord.gg/gr4uwUyYTG"><img alt="Join the Discord" src="https://img.shields.io/badge/Join-on%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white" /></a>
</p>

> **Not ready yet.** Nateli is in early development. There is no ISO to download yet.

## What it is

Void Linux (glibc, runit) with the speed and tools of CachyOS and Garuda, and nothing you didn't ask for.

- **Fast:** Void's newest kernel with sched_ext CPU schedulers, zram, CachyOS-based system tuning, ananicy-cpp, ntsync for Wine/Proton.
- **Minimal:** no preinstalled apps. You pick one environment and the apps you want in the installer; everything else is opt-in later.
- **Easy install:** graphical installer (Calamares) with dual boot, Btrfs with snapshots you can boot into, optional disk encryption.
- **Any GPU:** detects AMD, Intel and Nvidia (RTX 20 and newer, GTX 750 to 10 series) and installs the right drivers, including hybrid laptops.
- **Your environment:** driftwm, River, Sway, Niri, XFCE, LXQt, Cinnamon or KDE Plasma. Every environment logs in through the ly login screen. The window managers get the Nateli shell, rofi menus and themes.
- **Tools:** `nateli-update` (snapshot, update, driver check), `nateli-mirrors` (fastest mirror), `nateli-theme`, a settings app, and opt-in extras like a gaming pack.

## Status

All packages build. Installer, live ISO, shell and settings app are written; the first ISO is being built. Next: testing in a VM and on real hardware.

## Credits

Nateli is built on Void Linux and many other projects. See [CREDITS.md](CREDITS.md).
