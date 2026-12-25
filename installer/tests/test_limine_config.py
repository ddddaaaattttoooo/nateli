"""Pure check for Limine menu generation. Run with python3 installer/tests/test_limine_config.py."""
import importlib.machinery
import os

path = os.path.join(os.path.dirname(__file__), "../../srcpkgs/nateli-limine/files/nateli-limine")
module = importlib.machinery.SourceFileLoader("nateli_limine", path).load_module()

text = module.config(
    [("6.18.2", "/boot/vmlinuz-6.18.2", "/boot/initramfs-6.18.2.img"),
     ("7.3.1", "/boot/vmlinuz-7.3.1", "/boot/initramfs-7.3.1.img")],
    [("42", "@/.snapshots/42/snapshot")], [("Windows", "guid(1111):/EFI/Microsoft/Boot/bootmgfw.efi")], "preempt=full quiet",
    "abc-123", "rootflags=subvol=@", "dead-beef",
    {"vmlinuz-6.18.2": "a" * 128, "initramfs-6.18.2.img": "b" * 128,
     "vmlinuz-7.3.1": "c" * 128, "initramfs-7.3.1.img": "d" * 128}, wallpaper=True)
assert text.index("Nateli Linux (7.3.1)") < text.index("Nateli Linux (6.18.2)")
assert "root=UUID=abc-123" in text
assert "rootflags=subvol=@" in text
assert "rd.luks.uuid=dead-beef" in text
assert "rootflags=subvol=@/.snapshots/42/snapshot ro" in text
assert "/Snapshot 42 (7.3.1)" in text
assert "(7.3.1 )" not in text
assert "boot():/nateli/vmlinuz-7.3.1" in text
assert "boot():/nateli/vmlinuz-7.3.1#" + "c" * 128 in text
assert "boot():/nateli/initramfs-7.3.1.img#" + "d" * 128 in text
assert "EFI/Microsoft/Boot/bootmgfw.efi" in text
assert "wallpaper: boot():/EFI/limine/nateli-wallpaper.png" in text
assert text.count("term_background:") == 1 and "term_background: ff000000" in text   # see-through: the wallpaper shows
assert module.config([], wallpaper=True, wallpaper_hash="e" * 128).count("nateli-wallpaper.png#" + "e" * 128) == 1

# Other systems on EFI partitions: Windows by its known loader, other distros by grub/shim, ours skipped.
import tempfile
esp = tempfile.mkdtemp()
for rel in ("EFI/Microsoft/Boot/bootmgfw.efi", "EFI/ubuntu/shimx64.efi", "EFI/ubuntu/grubx64.efi",
            "EFI/nateli/grubx64.efi", "EFI/BOOT/BOOTX64.EFI", "EFI/limine/BOOTX64.EFI",
            "EFI/evil\nprotocol: linux/grubx64.efi"):
    os.makedirs(os.path.join(esp, os.path.dirname(rel)), exist_ok=True)
    open(os.path.join(esp, rel), "w").close()
found = module.other_systems([("aaaa-bbbb", esp), ("bad)\nx", esp)])
assert found == [("Windows", "guid(aaaa-bbbb):/EFI/Microsoft/Boot/bootmgfw.efi"),
                 ("Ubuntu", "guid(aaaa-bbbb):/EFI/ubuntu/shimx64.efi")], found
print("nateli-limine: all checks passed")

# Installer step: only GRUB's own "nateli" boot entries get removed (efibootmgr 17 and 18 formats).
import importlib.util, sys, types
sys.modules.setdefault("libcalamares", types.ModuleType("libcalamares"))
_spec = importlib.util.spec_from_file_location("inst_limine", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../modules/nateli-limine/main.py"))
_inst = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_inst)
_out = "BootOrder: 0003,0001\nBoot0001* nateli\tHD(1,GPT,x)/File(\\EFI\\nateli\\grubx64.efi)\nBoot0002* nateli-old\nBoot0003* Nateli Linux (Limine)\tHD(1)\nBoot000A  nateli\n"
assert _inst.grub_entries(_out) == ["0001", "000A"], _inst.grub_entries(_out)
print("installer limine step: grub entries ok")
