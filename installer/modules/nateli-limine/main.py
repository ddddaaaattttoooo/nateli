#!/usr/bin/env python3
"""Limine picked on the bootloader page: install it to the ESP and make it the first boot entry.
GRUB (installed by Calamares' bootloader step before this) stays as a backup entry."""
import os
import subprocess

import libcalamares


def pretty_name():
    return "Setting up the Limine boot menu"


def esp_device():
    for p in libcalamares.globalstorage.value("partitions") or []:
        if p.get("mountPoint") in ("/boot/efi", "/efi"):
            return p.get("device")
    return None


def disk_and_number(part):
    """/dev/nvme0n1p1 -> ("/dev/nvme0n1", "1") via sysfs, works for sdX, vdX, nvme, mmcblk."""
    name = os.path.basename(os.path.realpath(part))
    number = open("/sys/class/block/{}/partition".format(name)).read().strip()
    parent = os.path.basename(os.path.dirname(os.path.realpath("/sys/class/block/" + name)))
    return "/dev/" + parent, number


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root or not os.path.exists(os.path.join(root, "usr/bin/nateli-limine")):
        return None   # GRUB picked
    if libcalamares.globalstorage.value("firmware") != "efi":
        libcalamares.utils.warning("nateli-limine: BIOS machine, keeping GRUB")
        return None
    part = esp_device()
    if not part:
        return ("Limine needs an EFI system partition", "No partition is mounted at /boot/efi.")
    r = subprocess.run(["chroot", root, "/usr/bin/nateli-limine"], capture_output=True, text=True)
    if r.returncode != 0:
        return ("Limine setup failed", (r.stderr or r.stdout)[-800:])
    disk, number = disk_and_number(part)
    # A new entry goes to the front of BootOrder: Limine boots first, GRUB ("nateli") stays as backup.
    r = subprocess.run(["efibootmgr", "-c", "-d", disk, "-p", number, "-L", "Nateli Linux (Limine)",
                        "-l", "\\EFI\\limine\\BOOTX64.EFI"], capture_output=True, text=True)
    if r.returncode != 0:
        libcalamares.utils.warning("nateli-limine: efibootmgr failed, GRUB stays first: " + r.stderr[-400:])
    with open(os.path.join(root, "etc/nateli/bootloader"), "w") as f:
        f.write("limine\n")
    return None
