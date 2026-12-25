#!/usr/bin/env python3
"""Self-check for the void-config module against a fake target root. Run: python3 installer/tests/test_void_config.py"""
import importlib.util
import os
import sys
import tempfile
import types

calls = []
gs = {}
lc = types.ModuleType("libcalamares")
lc.globalstorage = types.SimpleNamespace(value=lambda k: gs.get(k))
lc.utils = types.ModuleType("libcalamares.utils")
lc.utils.target_env_call = lambda cmd: calls.append(cmd) or 0
lc.utils.debug = lambda msg: None
lc.utils.warning = lambda msg: None
sys.modules["libcalamares"] = lc
sys.modules["libcalamares.utils"] = lc.utils

here = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("vc", os.path.join(here, "../modules/void-config/main.py"))
vc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(vc)

root = tempfile.mkdtemp()
def mk(path, text=""):
    p = os.path.join(root, path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(text)
def read(path):
    return open(os.path.join(root, path)).read()

mk("etc/default/libc-locales", "#en_US.UTF-8 UTF-8\n#ka_GE.UTF-8 UTF-8\n#de_DE.UTF-8 UTF-8\n")
mk("etc/rc.conf", '#KEYMAP="es"\nHARDWARECLOCK="UTC"\n')
mk("usr/share/kbd/keymaps/i386/qwerty/us.map.gz")
mk("usr/share/zoneinfo/Asia/Tbilisi")
mk("etc/default/grub", 'GRUB_TIMEOUT=5\nGRUB_DISTRIBUTOR="Void"\nGRUB_CMDLINE_LINUX_DEFAULT="loglevel=4"\n')
for sv in ("dbus", "NetworkManager", "sddm", "bluetoothd"):
    os.makedirs(os.path.join(root, "etc/sv", sv))
os.makedirs(os.path.join(root, "etc/runit/runsvdir/default"))
os.symlink("/etc/sv/dhcpcd", os.path.join(root, "etc/runit/runsvdir/default/dhcpcd"))

gs.update(localeConf={"LANG": "ka_GE.UTF-8", "LC_TIME": "ka_GE.UTF-8"}, locationRegion="Asia",
          locationZone="Tbilisi", keyboardLayout="us")
vc.setup_locales(root)
vc.setup_timezone(root)
vc.setup_keymap(root)
vc.setup_services(root, {"services": ["dbus", "NetworkManager", "sddm", "lightdm"], "remove_services": ["dhcpcd"]})
vc.setup_grub(root, "preempt=full")
vc.setup_grub(root, "preempt=full")  # second run must not duplicate

loc = read("etc/default/libc-locales")
assert "\nka_GE.UTF-8 UTF-8\n" in loc and loc.startswith("en_US.UTF-8 UTF-8") and "#de_DE" in loc, loc
assert "LANG=ka_GE.UTF-8" in read("etc/locale.conf")
assert ["xbps-reconfigure", "-f", "glibc-locales"] in calls
assert os.readlink(os.path.join(root, "etc/localtime")) == "/usr/share/zoneinfo/Asia/Tbilisi"
rc = read("etc/rc.conf")
assert 'KEYMAP="us"' in rc and "es" not in rc and 'HARDWARECLOCK="UTC"' in rc, rc
sv = sorted(os.listdir(os.path.join(root, "etc/runit/runsvdir/default")))
assert sv == ["NetworkManager", "bluetoothd", "dbus", "sddm"], sv
grub = read("etc/default/grub")
assert 'GRUB_DISTRIBUTOR="Nateli"' in grub and "Void" not in grub, grub
assert 'GRUB_CMDLINE_LINUX_DEFAULT="loglevel=4 preempt=full"' in grub and grub.count("GRUB_DISABLE_OS_PROBER") == 1, grub
# Nvidia users get KMS parameters on the installed system (580 defaults modeset to off).
assert vc.kernel_params("preempt=full", ["sway"]) == "preempt=full"
assert vc.kernel_params("preempt=full", ["nvidia", "intel-ucode"]) == "preempt=full nvidia-drm.modeset=1 nvidia-drm.fbdev=1 modprobe.blacklist=nouveau rd.driver.blacklist=nouveau"
assert vc.kernel_params("preempt=full", ["nvidia580"]) == "preempt=full nvidia-drm.modeset=1 nvidia-drm.fbdev=1 modprobe.blacklist=nouveau rd.driver.blacklist=nouveau"
# Hybrid laptops keep the console off the Nvidia GPU so it can sleep.
assert vc.kernel_params("preempt=full", ["mesa-dri", "mesa-vulkan-intel", "nvidia"], True) == "preempt=full nvidia-drm.modeset=1 nvidia-drm.fbdev=0 modprobe.blacklist=nouveau rd.driver.blacklist=nouveau"
assert vc.kernel_params("preempt=full", ["mesa-vulkan-radeon", "nvidia580"], True) == "preempt=full nvidia-drm.modeset=1 nvidia-drm.fbdev=0 modprobe.blacklist=nouveau rd.driver.blacklist=nouveau"
# Desktop PC with built-in graphics too: the console must stay on the Nvidia card.
assert vc.kernel_params("preempt=full", ["mesa-vulkan-intel", "nvidia"], False) == "preempt=full nvidia-drm.modeset=1 nvidia-drm.fbdev=1 modprobe.blacklist=nouveau rd.driver.blacklist=nouveau"
# nouveau is only blocked when Nvidia's module exists for every kernel.
import pathlib as _p, tempfile as _t
with _t.TemporaryDirectory() as _r:
    assert not vc.nvidia_built(_r)
    for _k in ("7.3.11_1", "6.18.71_1"):
        (_p.Path(_r) / "usr/lib/modules" / _k / "kernel/drivers").mkdir(parents=True)
    (_p.Path(_r) / "usr/lib/modules/7.3.11_1/kernel/drivers/nvidia.ko.zst").touch()
    assert not vc.nvidia_built(_r)
    (_p.Path(_r) / "usr/lib/modules/6.18.71_1/kernel/drivers/nvidia.ko.zst").touch()
    assert vc.nvidia_built(_r)
# Driver install: retries, then reports failure without aborting the installer (ly still gets linked).
orig_run = vc.subprocess.run
try:
    vc.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=1, stdout="", stderr="no network")
    calls.clear()
    assert vc.setup_drivers(root, attempts=2) is False
    assert ["dkms", "autoinstall"] not in calls
    vc.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=0, stdout="", stderr="")
    calls.clear()
    assert vc.setup_drivers(root, attempts=1) is True
    assert ["dkms", "autoinstall"] in calls
finally:
    vc.subprocess.run = orig_run
mk("etc/default/grub", 'GRUB_DISTRIBUTOR="Void"\nGRUB_DISABLE_OS_PROBER=true\nGRUB_BACKGROUND=/usr/share/void-artwork/splash.png\n')
vc.setup_grub(root, "")
grub = read("etc/default/grub")
assert 'GRUB_DISABLE_OS_PROBER=false' in grub and 'GRUB_DISTRIBUTOR="Nateli"' in grub, grub
assert "GRUB_THEME" not in grub and "\nGRUB_BACKGROUND" not in grub, grub   # no theme installed: text mode only
mk("usr/share/grub/themes/nateli/theme.txt", "title-text: \"\"\n")
vc.setup_grub(root, ""); vc.setup_grub(root, "")
grub = read("etc/default/grub")
assert grub.count("GRUB_THEME=\"/usr/share/grub/themes/nateli/theme.txt\"") == 1 and "GRUB_GFXMODE=auto" in grub, grub
assert "CRYPTODISK" not in grub, grub   # not encrypted: left alone
gs["partitions"] = [{"mountPoint": "/", "fs": "btrfs", "luksMapperName": "luks-1234"}]
vc.setup_grub(root, ""); vc.setup_grub(root, "")
assert read("etc/default/grub").count("GRUB_ENABLE_CRYPTODISK=y") == 1
assert "rd.luks.uuid" not in read("etc/default/grub")
mk("etc/default/grub", 'GRUB_CMDLINE_LINUX_DEFAULT="loglevel=4"\nGRUB_CMDLINE_LINUX="a=b"\n')
gs["partitions"] = [{"mountPoint": "/", "fs": "btrfs", "luksMapperName": "luks-1234", "luksUuid": "1234",
                     "luksPassphrase": "pw", "device": "/dev/null"}]
vc.setup_grub(root, "x=y"); vc.setup_grub(root, "x=y")
grub = read("etc/default/grub")
assert 'GRUB_CMDLINE_LINUX="a=b rd.luks.uuid=1234"\n' in grub and 'DEFAULT="loglevel=4 x=y"' in grub, grub
mk("etc/default/grub", 'GRUB_DISTRIBUTOR="Void"\n')
vc.setup_grub(root, "")
assert '\nGRUB_CMDLINE_LINUX="rd.luks.uuid=1234"\n' in read("etc/default/grub")
gs["partitions"][0]["mountPoint"] = "/data"   # only the root disk is unlocked by the kernel options
assert vc.encrypted_root() is None
gs.pop("partitions")
mk("etc/snapper/configs/root", 'SUBVOLUME="/"\nTIMELINE_CREATE="yes"\nNUMBER_LIMIT="50"\n')
assert vc.tune_snapper_config(root)
snap = read("etc/snapper/configs/root")
assert 'TIMELINE_CREATE="no"' in snap and 'NUMBER_LIMIT="10"' in snap and 'NUMBER_LIMIT_IMPORTANT="5"' in snap and 'SUBVOLUME="/"' in snap, snap
gs["partitions"] = [{"mountPoint": "/", "fs": "btrfs"}, {"mountPoint": "/boot/efi", "fs": "fat32"}]
assert vc.root_is_btrfs()
gs["partitions"][0]["fs"] = "Btrfs"  # kpmcore 26.12's name
assert vc.root_is_btrfs()
import os, tempfile
gs["btrfsSubvolumes"] = [{"mountPoint": "/", "subvolume": "/@"}, {"mountPoint": "/home", "subvolume": "/@home"}]
with tempfile.TemporaryDirectory() as r:
    os.mkdir(r + "/etc")
    fstab = lambda text: open(r + "/etc/fstab", "w").write(text)
    fstab("# x\nUUID=1 / btrfs subvol=/@,defaults 0 0\nUUID=1 /home btrfs subvol=/@home,defaults 0 0\n")
    vc.check_fstab(r)
    fstab("UUID=1 / btrfs defaults 0 0\n")
    try:
        vc.check_fstab(r)
    except RuntimeError:
        pass
    else:
        raise AssertionError("a system without /home was accepted")
gs["partitions"][0]["fs"] = "btrfs"
gs["partitions"] = [{"mountPoint": "/", "fs": "ext4"}]
assert not vc.root_is_btrfs()
mk("etc/ly/config.ini", "animation = doom\nbox_title = null\nfg = 0x00FFFFFF\n")
vc.setup_ly(root)
ly = read("etc/ly/config.ini")
assert "box_title = ნათელი" in ly and "animation = none" in ly and "lua_animation_file = /usr/share/nateli/ly/nateli-night.lua" in ly and "fg = 0x00FFFFFF" in ly and "bigclock = none" in ly and "border_fg = 0x00333333" in ly and "bg = 0x00000000" in ly, ly
mk("usr/share/examples/wireplumber/10-wireplumber.conf"); mk("usr/share/examples/pipewire/20-pipewire-pulse.conf"); mk("usr/share/applications/pipewire.desktop")
vc.setup_pipewire(root); vc.setup_pipewire(root)  # twice: must not fail on existing links
assert os.readlink(os.path.join(root, "etc/pipewire/pipewire.conf.d/20-pipewire-pulse.conf")) == "/usr/share/examples/pipewire/20-pipewire-pulse.conf"
assert os.readlink(os.path.join(root, "etc/xdg/autostart/pipewire.desktop")) == "/usr/share/applications/pipewire.desktop"
gs["localeConf"] = {"LANG": "en_US.UTF-8"}
mk("usr/share/nateli/ly/nateli-night.lua", "-- test")
vc.setup_ly(root)
assert "animation = lua" in read("etc/ly/config.ini")
assert "auto_login_user" not in read("etc/ly/config.ini")   # autologin not ticked
gs["autoLoginUser"] = "dato"
vc.setup_ly(root)
assert "auto_login" not in read("etc/ly/config.ini")   # no session installed: nothing set
mk("usr/share/xsessions/xfce.desktop", ""); mk("usr/share/wayland-sessions/sway.desktop", "")
vc.setup_ly(root); vc.setup_ly(root)
ly = read("etc/ly/config.ini")
assert ly.count("auto_login_user = dato") == 1 and ly.count("auto_login_session = sway") == 1, ly
# Nateli's Sway entry is linked in at boot, so the installer finds it only when sway is installed.
os.remove(os.path.join(root, "usr/share/wayland-sessions/sway.desktop"))
mk("usr/share/nateli/wm/sessions/nateli-sway.desktop")
vc.setup_ly(root)
assert "auto_login_session = xfce" in read("etc/ly/config.ini"), read("etc/ly/config.ini")
mk("usr/bin/sway"); os.chmod(os.path.join(root, "usr/bin/sway"), 0o755)
vc.setup_ly(root)
assert "auto_login_session = sway" in read("etc/ly/config.ini"), read("etc/ly/config.ini")
gs.pop("autoLoginUser")
vc.setup_admin_password(root)
assert not os.path.exists(os.path.join(root, "etc/sudoers.d/10-nateli-rootpw"))   # same password
gs["reuseRootPassword"] = False
vc.setup_admin_password(root)
assert "Defaults rootpw" in read("etc/sudoers.d/10-nateli-rootpw") and "unix-user:0" in read("etc/polkit-1/rules.d/49-nateli-rootpw.rules")
assert oct(os.stat(os.path.join(root, "etc/sudoers.d/10-nateli-rootpw")).st_mode & 0o777) == "0o440"
gs.pop("reuseRootPassword")
assert "box_title = Nateli Linux" in read("etc/ly/config.ini")
mk("usr/share/nateli/ly/ly-setup.sh", "#!/bin/sh\n")
mk("usr/share/nateli/ly/ly-logout.sh", "#!/bin/sh\n")
vc.setup_ly(root)
assert "setup_cmd = /usr/share/nateli/ly/ly-setup.sh" in read("etc/ly/config.ini")
assert "logout_cmd = /usr/share/nateli/ly/ly-logout.sh" in read("etc/ly/config.ini")
assert "shell = false" in read("etc/ly/config.ini") and "xinitrc = null" in read("etc/ly/config.ini")
mk("etc/skel/.config/fastfetch/config.jsonc", '{"logo":{"type":"file"}}\n')
mk("home/dato/.profile")
vc.setup_skel(root)
assert open(os.path.join(root, "home/dato/.config/fastfetch/config.jsonc")).read() == '{"logo":{"type":"file"}}\n'
mk("etc/skel/.config/kitty/kitty.conf", "font_size 11\n")
vc.setup_skel(root)
assert read("home/dato/.config/kitty/kitty.conf") == "font_size 11\n"
assert os.stat(os.path.join(root, "home/dato/.config")).st_uid == os.stat(os.path.join(root, "home/dato")).st_uid
mk("home/dato/.config/fastfetch/config.jsonc", '{"custom":true}\n')
vc.setup_skel(root)
assert open(os.path.join(root, "home/dato/.config/fastfetch/config.jsonc")).read() == '{"custom":true}\n'

# ly: session log directly in home (ly 1.5 can't create ~/.local/state itself).
assert "session_log = .ly-session.log" in ly, ly
# Terminal: first installed one from the apps page wins; written for nateli-terminal.
assert vc.pick_terminal(root) is None
mk("usr/bin/ghostty"); mk("usr/bin/foot")
assert vc.pick_terminal(root) == "foot"
vc.setup_terminal(root)
assert read("etc/nateli/terminal") == "foot\n"
_calls, _real = [], vc.xbps_install
vc.xbps_install = lambda r, p: _calls.append(p) or True
vc.setup_terminal(root)
assert _calls == []   # Wayland desktops only: foot is enough
os.makedirs(os.path.join(root, "usr/share/xsessions"), exist_ok=True)
open(os.path.join(root, "usr/share/xsessions/cinnamon.desktop"), "w").close()
vc.setup_terminal(root)
assert _calls == []   # ghostty is there and works on X11
os.unlink(os.path.join(root, "usr/bin/ghostty"))
vc.setup_terminal(root)
assert _calls == [["kitty"]] and read("etc/nateli/terminal") == "foot\n"
os.unlink(os.path.join(root, "usr/share/xsessions/cinnamon.desktop"))
mk("usr/bin/ghostty")
vc.xbps_install = _real
grub = read("etc/default/grub")
assert 'GRUB_COLOR_NORMAL="white/black"' in grub and grub.count("GRUB_COLOR_HIGHLIGHT") == 1, grub
# Setup file (#24): found on the live system (home, Downloads or a USB stick), copied into each new home once.
live = tempfile.mkdtemp()
assert vc.find_setup(os.path.join(live, "home"), (os.path.join(live, "media"),)) is None
os.makedirs(os.path.join(live, "media/anon/STICK"))
open(os.path.join(live, "media/anon/STICK/nateli-setup.tar.gz"), "w").write("setup")
found = vc.find_setup(os.path.join(live, "home"), (os.path.join(live, "media"),))
assert found and found.endswith("STICK/nateli-setup.tar.gz"), found
vc.setup_restore(root, found)
assert read("home/dato/nateli-setup.tar.gz") == "setup"
assert os.stat(os.path.join(root, "home/dato/nateli-setup.tar.gz")).st_mode & 0o777 == 0o600
open(os.path.join(live, "media/anon/STICK/nateli-setup.tar.gz"), "w").write("other")
vc.setup_restore(root, found)
assert read("home/dato/nateli-setup.tar.gz") == "setup"   # never overwritten
vc.setup_restore(root, None)
print("void-config: all checks passed")


def test_gaming_32bit_libs_match_driver():
    orig_run = vc.subprocess.run
    cmds = []
    vc.subprocess.run = lambda cmd, **k: cmds.append(cmd) or types.SimpleNamespace(returncode=0, stdout="", stderr="")
    try:
        gs["packageOperations"] = [{"install": ["steam", "lutris"]}]
        vc.setup_gaming_32bit(root, ["nvidia", "mesa-dri", "mesa-vulkan-radeon", "mesa-vulkan-intel"])
        assert cmds == [["xbps-install", "-y", "-r", root, "nvidia-libs-32bit", "mesa-dri-32bit",
                         "vulkan-loader-32bit", "mesa-vulkan-radeon-32bit", "mesa-vulkan-intel-32bit"]], cmds
        cmds.clear()
        vc.setup_gaming_32bit(root, ["nvidia580"])
        assert cmds == [["xbps-install", "-y", "-r", root, "nvidia580-libs-32bit"]], cmds
        cmds.clear()
        gs.pop("packageOperations")
        vc.setup_gaming_32bit(root, ["nvidia"])
        assert cmds == []
    finally:
        vc.subprocess.run = orig_run
        gs.pop("packageOperations", None)


def test_gaming_32bit_runs_after_drivers():
    order = []
    gs["rootMountPoint"] = root
    lc.job = types.SimpleNamespace(configuration={})
    names = ("setup_locales", "setup_timezone", "setup_keymap", "setup_drivers", "setup_gaming_32bit",
             "setup_ly", "setup_admin_password", "setup_pipewire", "setup_snapshots", "rebuild_initramfs",
             "setup_services", "setup_grub", "setup_skel", "setup_restore", "setup_terminal",
             "remove_install_repo")
    orig = {name: getattr(vc, name) for name in names}
    orig_detected = vc.detected_drivers
    orig_find = vc.find_setup
    orig_kernel_params = vc.kernel_params
    try:
        for name in names:
            setattr(vc, name, lambda r=None, d=None, n=name: order.append(n))
        vc.detected_drivers = lambda: ["nvidia"]
        vc.find_setup = lambda: None
        vc.kernel_params = lambda base, drivers: base
        assert vc.run() is None
        assert order.index("setup_gaming_32bit") == order.index("setup_drivers") + 1, order
    finally:
        for name, fn in orig.items():
            setattr(vc, name, fn)
        vc.detected_drivers = orig_detected
        vc.find_setup = orig_find
        vc.kernel_params = orig_kernel_params
        gs.pop("rootMountPoint", None)
