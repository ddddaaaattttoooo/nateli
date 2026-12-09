"""Pure check for Limine menu generation. Run with python3 installer/tests/test_limine_config.py."""
import importlib.machinery
import os

path = os.path.join(os.path.dirname(__file__), "../../srcpkgs/nateli-limine/files/nateli-limine")
module = importlib.machinery.SourceFileLoader("nateli_limine", path).load_module()

text = module.config(
    [("6.18.2", "/boot/vmlinuz-6.18.2", "/boot/initramfs-6.18.2.img"),
     ("7.3.1", "/boot/vmlinuz-7.3.1", "/boot/initramfs-7.3.1.img")],
    [("42", "@/.snapshots/42/snapshot")], True, "preempt=full quiet",
    "abc-123", "rootflags=subvol=@", "dead-beef",
    {"vmlinuz-6.18.2": "a" * 128, "initramfs-6.18.2.img": "b" * 128,
     "vmlinuz-7.3.1": "c" * 128, "initramfs-7.3.1.img": "d" * 128})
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
print("nateli-limine: all checks passed")
