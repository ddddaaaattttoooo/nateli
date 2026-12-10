#!/usr/bin/env python3
"""Limine picked on the bootloader page: install it to the ESP, make it the boot entry and the
fallback loader, then remove GRUB (installed by Calamares' bootloader step before this).
If Limine fails, GRUB stays so the system still boots."""
import os
import re
import shutil
import subprocess

import libcalamares


def pretty_name():
    return "Setting up the Limine boot menu"


def esp_partition():
    for p in libcalamares.globalstorage.value("partitions") or []:
        if p.get("mountPoint") in ("/boot/efi", "/efi"):
            return p
    return None


def grub_entries(efibootmgr_out):
    """Boot numbers of GRUB's own entries ("nateli", from bootloader.conf efiBootloaderId)."""
    return re.findall(r"^Boot([0-9A-Fa-f]{4})\*?\s+nateli(?:[\t ]|$)", efibootmgr_out, re.M)


def remove_grub(root, esp):
    """Limine works: GRUB's boot entry, files on the ESP and packages go."""
    for num in grub_entries(subprocess.run(["efibootmgr"], capture_output=True, text=True).stdout):
        subprocess.run(["efibootmgr", "-q", "-b", num, "-B"], capture_output=True)
    shutil.rmtree(os.path.join(esp, "EFI/nateli"), ignore_errors=True)
    link = os.path.join(root, "etc/runit/runsvdir/default/grub-btrfs")
    if os.path.islink(link):
        os.remove(link)
    r = subprocess.run(["chroot", root, "xbps-remove", "-Ry", "grub-btrfs", "grub-x86_64-efi", "grub"],
                       capture_output=True, text=True)
    if r.returncode != 0:
        libcalamares.utils.warning("nateli-limine: GRUB packages kept: " + (r.stderr or r.stdout)[-400:])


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
    if not os.path.isdir("/sys/firmware/efi"):   # UEFI boot (the live system runs the same way the PC will)
        libcalamares.utils.warning("nateli-limine: BIOS machine, keeping GRUB")
        return None
    esp_part = esp_partition()
    if not esp_part:
        return ("Limine needs an EFI system partition", "No partition is mounted at /boot/efi.")
    r = subprocess.run(["chroot", root, "/usr/bin/nateli-limine"], capture_output=True, text=True)
    if r.returncode != 0:
        return ("Limine setup failed", (r.stderr or r.stdout)[-800:])
    esp = os.path.join(root, esp_part["mountPoint"].lstrip("/"))
    limine_efi = os.path.join(esp, "EFI/limine/BOOTX64.EFI")
    if not os.path.exists(limine_efi):
        libcalamares.utils.warning("nateli-limine: EFI/limine/BOOTX64.EFI missing, keeping GRUB")
        return None
    disk, number = disk_and_number(esp_part["device"])
    # A new entry goes to the front of BootOrder.
    r = subprocess.run(["efibootmgr", "-c", "-d", disk, "-p", number, "-L", "Nateli Linux (Limine)",
                        "-l", "\\EFI\\limine\\BOOTX64.EFI"], capture_output=True, text=True)
    if r.returncode != 0:
        libcalamares.utils.warning("nateli-limine: efibootmgr failed, keeping GRUB: " + r.stderr[-400:])
        return None
    # Firmware that ignores boot entries (many laptops, QEMU) starts EFI/BOOT/BOOTX64.EFI: make that Limine too.
    os.makedirs(os.path.join(esp, "EFI/BOOT"), exist_ok=True)
    shutil.copy2(limine_efi, os.path.join(esp, "EFI/BOOT/BOOTX64.EFI"))
    shutil.copy2(os.path.join(esp, "EFI/limine/limine.conf"), os.path.join(esp, "EFI/BOOT/limine.conf"))
    remove_grub(root, esp)
    with open(os.path.join(root, "etc/nateli/bootloader"), "w") as f:
        f.write("limine\n")
    return None
