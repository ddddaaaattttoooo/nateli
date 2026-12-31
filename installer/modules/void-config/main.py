#!/usr/bin/env python3
# Void-specific setup of the installed system: locales, timezone, console keymap,
# runit services, GPU drivers, kernel parameters, initramfs.
import glob
import os
import re
import shutil
import subprocess
import tempfile
import time

import libcalamares
from libcalamares.utils import target_env_call, debug


def pretty_name():
    # Shown in the installer while this step runs: name the drivers nateli-hw picked for this machine.
    try:
        pkgs = subprocess.run(["nateli-hw"], capture_output=True, text=True, timeout=10).stdout.split()
    except (OSError, subprocess.SubprocessError):
        pkgs = []
    drivers = [p for p in pkgs if p in ("nvidia", "nvidia580", "mesa-dri", "intel-ucode", "linux-firmware-amd")]
    names = {"nvidia": "Nvidia", "nvidia580": "Nvidia (580)", "mesa-dri": "Mesa (AMD/Intel)",
             "intel-ucode": "Intel microcode", "linux-firmware-amd": "AMD microcode"}
    if drivers:
        return "Configuring Nateli Linux (drivers: {})".format(", ".join(names[d] for d in drivers))
    return "Configuring Nateli Linux"


def write(root, path, text):
    full = os.path.join(root, path.lstrip("/"))
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(text)


def setup_locales(root):
    conf = libcalamares.globalstorage.value("localeConf") or {}
    lang = conf.get("LANG", "en_US.UTF-8")
    wanted = {v for v in conf.values() if v} | {lang, "en_US.UTF-8"}
    path = os.path.join(root, "etc/default/libc-locales")
    if os.path.exists(path):
        lines = open(path).read().splitlines()
        out = []
        for line in lines:
            m = re.match(r"#\s*(\S+)\s+(\S+)\s*$", line)
            out.append("{} {}".format(m.group(1), m.group(2)) if m and m.group(1) in wanted else line)
        write(root, "/etc/default/libc-locales", "\n".join(out) + "\n")
        rc = target_env_call(["xbps-reconfigure", "-f", "glibc-locales"])
        if rc:
            raise RuntimeError("xbps-reconfigure -f glibc-locales failed ({})".format(rc))
    write(root, "/etc/locale.conf", "".join("{}={}\n".format(k, v) for k, v in sorted(conf.items()) if v) or "LANG={}\n".format(lang))


def setup_timezone(root):
    region = libcalamares.globalstorage.value("locationRegion")
    zone = libcalamares.globalstorage.value("locationZone")
    if not region or not zone:
        return
    tz = "/usr/share/zoneinfo/{}/{}".format(region, zone)
    link = os.path.join(root, "etc/localtime")
    if os.path.exists(os.path.join(root, tz.lstrip("/"))):
        if os.path.lexists(link):
            os.remove(link)
        os.symlink(tz, link)


def setup_keymap(root):
    gs = libcalamares.globalstorage
    keymap = gs.value("keyboardVConsoleKeymap") or gs.value("keyboardLayout") or "us"
    found = glob.glob(os.path.join(root, "usr/share/kbd/keymaps/**/{}.map.gz".format(keymap)), recursive=True)
    if not found:
        debug("void-config: no console keymap {}, keeping us".format(keymap))
        return
    rc = os.path.join(root, "etc/rc.conf")
    text = open(rc).read() if os.path.exists(rc) else ""
    text = re.sub(r"^#?KEYMAP=.*$", "", text, flags=re.M).rstrip("\n")
    write(root, "/etc/rc.conf", text + '\nKEYMAP="{}"\n'.format(keymap))


def setup_pipewire(root):
    # Void's PipeWire setup: pipewire starts wireplumber + the PulseAudio bridge itself,
    # and desktop environments autostart pipewire. Window managers start it from their config.
    links = [
        ("/usr/share/examples/wireplumber/10-wireplumber.conf", "etc/pipewire/pipewire.conf.d/10-wireplumber.conf"),
        ("/usr/share/examples/pipewire/20-pipewire-pulse.conf", "etc/pipewire/pipewire.conf.d/20-pipewire-pulse.conf"),
        ("/usr/share/applications/pipewire.desktop", "etc/xdg/autostart/pipewire.desktop"),
    ]
    for src, dst in links:
        full = os.path.join(root, dst)
        if not os.path.exists(os.path.join(root, src.lstrip("/"))) or os.path.lexists(full):
            continue
        os.makedirs(os.path.dirname(full), exist_ok=True)
        os.symlink(src, full)


def setup_services(root, cfg):
    svdir = os.path.join(root, "etc/runit/runsvdir/default")
    os.makedirs(svdir, exist_ok=True)
    for sv in cfg.get("remove_services", []):
        link = os.path.join(svdir, sv)
        if os.path.islink(link):
            os.remove(link)
    services = list(cfg.get("services", []))
    # i3 gestures: Touchegg's own service runs the daemon as _touchegg, so the user stays out of the input group.
    if os.path.exists(os.path.join(root, "usr/bin/i3")):
        services.append("touchegg")
    # BlueZ disables D-Bus activation, so the shell cannot start bluetoothd unless it is linked in
    # runsvdir. Hardware may only appear after installation (firmware, USB dongles).
    if os.path.isdir(os.path.join(root, "etc/sv/bluetoothd")) and "bluetoothd" not in services:
        services.append("bluetoothd")
    for sv in services:
        link = os.path.join(svdir, sv)
        if os.path.isdir(os.path.join(root, "etc/sv", sv)) and not os.path.lexists(link):
            os.symlink("/etc/sv/" + sv, link)


def detected_drivers():
    """Packages nateli-hw picks for this machine (also works when the install itself failed)."""
    try:
        r = subprocess.run(["nateli-hw"], capture_output=True, text=True, timeout=10)
        return r.stdout.split()
    except (OSError, subprocess.SubprocessError):
        return []


def warn(message):
    # Calamares has utils.warning; the test mock only needs debug.
    getattr(libcalamares.utils, "warning", debug)(message)


def setup_drivers(root, attempts=3):
    # Runs on the live system: it reads the real hardware, installs into the target.
    # Transient mirror failures happen; retry before giving up.
    r = None
    for attempt in range(1, attempts + 1):
        r = subprocess.run(["nateli-hw", "-r", root, "install"], capture_output=True, text=True)
        debug(r.stdout + r.stderr)
        if r.returncode == 0:
            break
        if attempt < attempts:
            warn("void-config: GPU driver install failed (attempt {}/{}), retrying".format(attempt, attempts))
            time.sleep(2)
    if r is None or r.returncode != 0:
        # Leaving without a driver is bad, but aborting here used to skip the runit service
        # links (ly, NetworkManager, dbus): a fresh Nvidia install then booted to a bare tty.
        warn("void-config: GPU driver install failed: " + (r.stderr or r.stdout)[-400:] if r else "void-config: GPU driver install failed")
        return False
    # The xbps trigger can skip kernels whose headers arrived in the same transaction.
    rc = target_env_call(["dkms", "autoinstall"])
    if rc:
        warn("void-config: dkms autoinstall failed ({})".format(rc))
    return True


def is_laptop(sys="/sys"):
    return bool(glob.glob(os.path.join(sys, "class/power_supply/BAT*")))


def kernel_params(base, drivers, laptop=False):
    """Boot options for the target, including Nvidia KMS for the 580 branch (modeset off by default)."""
    params = base.split()
    if any(d in ("nvidia", "nvidia580") for d in drivers):
        # Hybrid laptops: the console stays on the built-in GPU. An Nvidia framebuffer would keep
        # the Nvidia GPU awake all the time (battery, RAM). Desktops keep it: their screen is usually
        # on the Nvidia card, and the login screen would be black without it.
        hybrid = laptop and any(d in ("mesa-vulkan-intel", "mesa-vulkan-radeon") for d in drivers)
        for p in ("nvidia-drm.modeset=1", "nvidia-drm.fbdev=0" if hybrid else "nvidia-drm.fbdev=1",
                  # The kernel's basic driver (nouveau) must not take the card before Nvidia's own.
                  "modprobe.blacklist=nouveau", "rd.driver.blacklist=nouveau"):
            if p not in params:
                params.append(p)
    return " ".join(params)


def nvidia_built(root):
    """Nvidia's module is really there for every kernel; without it nouveau must stay allowed (black screen otherwise)."""
    kernels = [d for d in glob.glob(os.path.join(root, "usr/lib/modules/*")) if os.path.isdir(os.path.join(d, "kernel"))]
    return bool(kernels) and all(
        any(f.startswith("nvidia.ko") for _d, _s, files in os.walk(k) for f in files) for k in kernels)


def encrypted_root():
    for p in libcalamares.globalstorage.value("partitions") or []:
        if p.get("mountPoint") == "/" and p.get("luksMapperName"):
            return p
    return None


def speed_up_grub_unlock(root):
    # cryptsetup picks an iteration count that takes 2 s here; GRUB computes it far slower (over a minute).
    # Limine leaves unlocking to the kernel, which is fast.
    part = encrypted_root()
    if not part or not part.get("luksPassphrase") or os.path.exists(os.path.join(root, "usr/bin/nateli-limine")):
        return
    fd, key = tempfile.mkstemp(dir="/run")   # RAM, mode 600
    try:
        with os.fdopen(fd, "w") as f:
            f.write(part["luksPassphrase"])
        r = subprocess.run(["cryptsetup", "-q", "luksChangeKey", "--pbkdf-force-iterations", "1000000",
                            "--key-file", key, part["device"], key], capture_output=True, text=True)
        if r.returncode != 0:
            warn("void-config: disk unlock stays slow: " + r.stderr[-400:])
    finally:
        os.remove(key)


def setup_grub(root, params):
    path = os.path.join(root, "etc/default/grub")
    if not os.path.exists(path):
        return
    text = open(path).read()
    m = re.search(r'^GRUB_CMDLINE_LINUX_DEFAULT="(.*)"', text, re.M)
    cur = m.group(1).split() if m else []
    for p in params.split():
        if p not in cur:
            cur.append(p)
    line = 'GRUB_CMDLINE_LINUX_DEFAULT="{}"'.format(" ".join(cur))
    text = re.sub(r"^GRUB_CMDLINE_LINUX_DEFAULT=.*$", line, text, flags=re.M) if m else text.rstrip("\n") + "\n" + line + "\n"
    # Encrypted disk: GRUB must unlock it to read the kernels (refuses to install otherwise).
    if any(p.get("luksMapperName") for p in libcalamares.globalstorage.value("partitions") or []):
        text = re.sub(r"^#?GRUB_ENABLE_CRYPTODISK=.*$", "GRUB_ENABLE_CRYPTODISK=y", text, flags=re.M) if re.search(r"^#?GRUB_ENABLE_CRYPTODISK=", text, re.M) else text.rstrip("\n") + "\nGRUB_ENABLE_CRYPTODISK=y\n"
    # The kernel boots with an encrypted root only if it is told which disk to unlock.
    luks = (encrypted_root() or {}).get("luksUuid")
    if luks and "rd.luks.uuid=" not in text:
        m = re.search(r'^GRUB_CMDLINE_LINUX="(.*)"', text, re.M)
        line = 'GRUB_CMDLINE_LINUX="{}"'.format(" ".join((m.group(1).split() if m else []) + ["rd.luks.uuid=" + luks]))
        text = re.sub(r"^GRUB_CMDLINE_LINUX=.*$", line, text, flags=re.M) if m else text.rstrip("\n") + "\n" + line + "\n"
    # Boot menu entries say "Nateli", not "Void".
    text = re.sub(r'^GRUB_DISTRIBUTOR=.*$', 'GRUB_DISTRIBUTOR="Nateli"', text, flags=re.M) if re.search(r"^GRUB_DISTRIBUTOR=", text, re.M) else text.rstrip("\n") + '\nGRUB_DISTRIBUTOR="Nateli"\n'
    # Dual boot: let os-prober find Windows and other systems.
    text = re.sub(r"^GRUB_DISABLE_OS_PROBER=.*$", "GRUB_DISABLE_OS_PROBER=false", text, flags=re.M) if re.search(r"^GRUB_DISABLE_OS_PROBER=", text, re.M) else text.rstrip("\n") + "\nGRUB_DISABLE_OS_PROBER=false\n"
    # Nateli look: white on black, selected entry inverted.
    for key, val in (("GRUB_COLOR_NORMAL", '"white/black"'), ("GRUB_COLOR_HIGHLIGHT", '"black/white"')):
        line = "{}={}".format(key, val)
        text = re.sub(r"^#?{}=.*$".format(key), line, text, flags=re.M) if re.search(r"^#?{}=".format(key), text, re.M) else text.rstrip("\n") + "\n" + line + "\n"
    # No Void splash behind the menu.
    text = re.sub(r"^GRUB_BACKGROUND=", "#GRUB_BACKGROUND=", text, flags=re.M)
    # Graphical Nateli theme (from nateli-theme); the colors above stay as the text-mode fallback.
    if os.path.exists(os.path.join(root, "usr/share/grub/themes/nateli/theme.txt")):
        for key, val in (("GRUB_THEME", '"/usr/share/grub/themes/nateli/theme.txt"'), ("GRUB_GFXMODE", "auto")):
            line = "{}={}".format(key, val)
            text = re.sub(r"^#?{}=.*$".format(key), line, text, flags=re.M) if re.search(r"^#?{}=".format(key), text, re.M) else text.rstrip("\n") + "\n" + line + "\n"
    write(root, "/etc/default/grub", text)


def setup_ly(root):
    # Nateli look for the login screen; colors stay ly's defaults until nateli-theme drives them.
    path = os.path.join(root, "etc/ly/config.ini")
    if not os.path.exists(path):
        return
    text = open(path).read()
    # Nateli Mono colors (0xSSRRGGBB): black background, white text, grey border.
    lang = (libcalamares.globalstorage.value("localeConf") or {}).get("LANG", "")
    title = "ნათელი" if lang.startswith("ka") else "Nateli Linux"
    # Night landscape animation (theme/ly/nateli-night.lua, from nateli-theme).
    anim = "/usr/share/nateli/ly/nateli-night.lua"
    lua = ("animation", "lua") if os.path.exists(os.path.join(root, anim.lstrip("/"))) else ("animation", "none")
    for key, val in (("box_title", title), lua, ("lua_animation_file", anim), ("bigclock", "none"),
                     ("bg", "0x00000000"), ("fg", "0x00FFFFFF"), ("border_fg", "0x00333333"),
                     # ly 1.5 resolves the log's folder before creating it: ~/.local/state missing on a
                     # new user = "FileNotFound" at login. A file directly in home always works.
                     ("session_log", ".ly-session.log"),
                     # Hide the "shell" and "xinitrc" entries: no ~/.xinitrc exists, and a text
                     # console is still on Ctrl+Alt+F1.
                     ("shell", "false"), ("xinitrc", "null")) + (
                     # Session bus for every session (wrapper from nateli-tweaks).
                     (("setup_cmd", "/usr/share/nateli/ly/ly-setup.sh"),)
                     if os.path.exists(os.path.join(root, "usr/share/nateli/ly/ly-setup.sh")) else ()) + (
                     # A desktop installed later shows up on the login screen after logout.
                     (("logout_cmd", "/usr/share/nateli/ly/ly-logout.sh"),)
                     if os.path.exists(os.path.join(root, "usr/share/nateli/ly/ly-logout.sh")) else ()):
        if re.search(r"^{} *=".format(key), text, re.M):
            text = re.sub(r"^{} *=.*$".format(key), "{} = {}".format(key, val), text, flags=re.M)
        else:
            text += "{} = {}\n".format(key, val)
    write(root, "/etc/ly/config.ini", text)
    setup_autologin(root)


# Session ly logs into automatically: the first installed one, in the installer's environment order.
AUTOLOGIN_SESSIONS = ("plasma", "sway", "river", "niri", "driftwm", "i3", "xfce", "lxqt", "cinnamon")


def setup_autologin(root):
    user = libcalamares.globalstorage.value("autoLoginUser")
    path = os.path.join(root, "etc/ly/config.ini")
    if not user or not os.path.exists(path):
        return
    dirs = [os.path.join(root, "usr/share", d) for d in ("wayland-sessions", "xsessions")]
    # Nateli's Sway entry is linked into wayland-sessions at boot, only while sway is installed.
    nateli_sway = os.path.exists(os.path.join(root, "usr/bin/sway")) and os.path.exists(
        os.path.join(root, "usr/share/nateli/wm/sessions/nateli-sway.desktop"))
    session = next((s for s in AUTOLOGIN_SESSIONS
                    if any(os.path.exists(os.path.join(d, s + ".desktop")) for d in dirs)
                    or (s == "sway" and nateli_sway)), None)
    if not session:
        return
    text = open(path).read()
    for key, val in (("auto_login_user", user), ("auto_login_session", session)):
        if re.search(r"^{} *=".format(key), text, re.M):
            text = re.sub(r"^{} *=.*$".format(key), "{} = {}".format(key, val), text, flags=re.M)
        else:
            text += "{} = {}\n".format(key, val)
    write(root, "/etc/ly/config.ini", text)


def setup_admin_password(root):
    # A separate admin password was chosen: sudo asks for it instead of the user's own.
    if libcalamares.globalstorage.value("reuseRootPassword") is False:
        write(root, "/etc/sudoers.d/10-nateli-rootpw", "# Set by the installer: sudo asks for the admin (root) password.\nDefaults rootpw\n")
        os.chmod(os.path.join(root, "etc/sudoers.d/10-nateli-rootpw"), 0o440)
        # Settings and other password prompts (polkit) ask for it too.
        write(root, "/etc/polkit-1/rules.d/49-nateli-rootpw.rules",
              "// Set by the installer: admin prompts ask for the admin (root) password.\n"
              "polkit.addAdminRule(function(action, subject) { return [\"unix-user:0\"]; });\n")


def root_is_btrfs():
    parts = libcalamares.globalstorage.value("partitions") or []
    return any(p.get("mountPoint") == "/" and (p.get("fs") or "").lower() == "btrfs" for p in parts)


def tune_snapper_config(root):
    # Only snapshots taken before updates (nateli-update), no hourly timeline; keep the last 10.
    path = os.path.join(root, "etc/snapper/configs/root")
    if not os.path.exists(path):
        return False
    text = open(path).read()
    for key, val in (("TIMELINE_CREATE", "no"), ("NUMBER_CLEANUP", "yes"), ("NUMBER_LIMIT", "10"),
                     ("NUMBER_LIMIT_IMPORTANT", "5")):
        if re.search(r"^{}=".format(key), text, re.M):
            text = re.sub(r"^{}=.*$".format(key), '{}="{}"'.format(key, val), text, flags=re.M)
        else:
            text += '{}="{}"\n'.format(key, val)
    write(root, "/etc/snapper/configs/root", text)
    return True


def setup_snapshots(root, cfg):
    if not root_is_btrfs():
        return
    r = subprocess.run(["xbps-install", "-r", root, "-Sy", "snapper", "grub-btrfs", "inotify-tools"],
                       capture_output=True, text=True)
    debug(r.stdout + r.stderr)
    if r.returncode != 0:
        raise RuntimeError("snapper package installation failed ({})".format(r.returncode))
    # grub-btrfs takes the name from os-release, which is still Void's until the first start.
    conf = os.path.join(root, "etc/default/grub-btrfs/config")
    if os.path.exists(conf):
        with open(conf, "a") as f:
            f.write('\nGRUB_BTRFS_SUBMENUNAME="Nateli snapshots"\n')
    rc = target_env_call(["snapper", "--no-dbus", "-c", "root", "create-config", "/"])
    if rc:
        raise RuntimeError("snapper create-config failed ({})".format(rc))
    if tune_snapper_config(root):
        cfg.setdefault("services", []).append("grub-btrfs")


def check_fstab(root):
    """Btrfs without its subvolumes in fstab boots, but nobody can log in (/home is missing): stop the install instead."""
    if not root_is_btrfs():
        return
    with open(os.path.join(root, "etc/fstab")) as f:
        mounts = {l.split()[1]: l.split()[3] for l in f if l.strip() and not l.startswith("#")}
    for s in libcalamares.globalstorage.value("btrfsSubvolumes") or []:
        if "subvol=" not in mounts.get(s["mountPoint"], ""):
            raise RuntimeError("fstab has no entry for the {} subvolume".format(s["mountPoint"]))


def rebuild_initramfs(root):
    # Kernels were configured during bootstrap, before fstab/crypttab existed.
    result = subprocess.run(["xbps-query", "-r", root, "-l"], capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError("could not query installed target packages ({})".format(result.returncode))
    out = result.stdout
    kernels = sorted({m.group(1) for m in re.finditer(r"^ii (linux[0-9][0-9.]*)-[0-9]", out, re.M)})
    if not kernels:
        raise RuntimeError("no versioned Linux kernel packages are installed in the target")
    rc = target_env_call(["xbps-reconfigure", "-f"] + kernels)
    if rc:
        raise RuntimeError("kernel reconfiguration failed ({})".format(rc))


def remove_install_repo(root):
    # The ISO's packages were only needed during the install (copied in by void-bootstrap).
    shutil.rmtree(os.path.join(root, "var/cache/nateli-install-repo"), ignore_errors=True)
    conf = os.path.join(root, "etc/xbps.d/00-nateli-install-repo.conf")
    if os.path.exists(conf):
        os.remove(conf)


def setup_skel(root):
    """Copy /etc/skel files that arrived after the user was created (environment packages), owned by the user."""
    skel = os.path.join(root, "etc/skel")
    homes = os.path.join(root, "home")
    if not os.path.isdir(skel) or not os.path.isdir(homes):
        return
    for name in os.listdir(homes):
        home = os.path.join(homes, name)
        if os.path.islink(home) or not os.path.isdir(home):
            continue
        owner = os.stat(home)
        real_home = os.path.realpath(home)
        for dirpath, dirnames, filenames in os.walk(skel):
            rel = os.path.relpath(dirpath, skel)
            target_dir = os.path.normpath(os.path.join(home, rel))
            if not os.path.isdir(target_dir):
                os.makedirs(target_dir)
                os.chown(target_dir, owner.st_uid, owner.st_gid)
            # never write through a symlink that leads out of the home
            if os.path.realpath(target_dir) != os.path.normpath(os.path.join(real_home, rel)):
                continue
            for f in filenames:
                destination = os.path.join(target_dir, f)
                if os.path.lexists(destination):
                    continue   # never overwrite what the user already has
                shutil.copy2(os.path.join(dirpath, f), destination, follow_symlinks=False)
                os.chown(destination, owner.st_uid, owner.st_gid, follow_symlinks=False)


SETUP_NAME = "nateli-setup.tar.gz"


def find_setup(homes="/home", media=("/run/media", "/media")):
    """A setup file saved with Settings > Look > Your setup, brought along on the live system:
    in the live user's home or Downloads, or at the top of a USB stick opened in the file manager."""
    places = glob.glob(os.path.join(homes, "*", SETUP_NAME)) + glob.glob(os.path.join(homes, "*", "Downloads", SETUP_NAME))
    for m in media:
        places += glob.glob(os.path.join(m, "*", SETUP_NAME)) + glob.glob(os.path.join(m, "*", "*", SETUP_NAME))
    for p in places:
        if os.path.isfile(p) and not os.path.islink(p) and os.path.getsize(p) <= 64 * 1024 * 1024:
            return p
    return None


def setup_restore(root, source):
    """Copy the setup file into each new home; nateli-first-login checks and loads it at the first login."""
    homes = os.path.join(root, "home")
    if not source or not os.path.isdir(homes):
        return
    for name in os.listdir(homes):
        home = os.path.join(homes, name)
        if os.path.islink(home) or not os.path.isdir(home):
            continue
        destination = os.path.join(home, SETUP_NAME)
        if os.path.lexists(destination):
            continue
        shutil.copyfile(source, destination)
        owner = os.stat(home)
        os.chown(destination, owner.st_uid, owner.st_gid)
        os.chmod(destination, 0o600)


TERMINALS = ("kitty", "foot", "ghostty", "alacritty", "wezterm")   # order = apps page order


def pick_terminal(root):
    """First terminal from the apps page that got installed, else None."""
    for t in TERMINALS:
        if os.path.exists(os.path.join(root, "usr/bin", t)):
            return t
    return None


def xbps_install(root, packages):
    r = subprocess.run(["xbps-install", "-y", "-r", root] + packages, capture_output=True, text=True)
    if r.returncode != 0:
        warn("void-config: install failed ({}): {}".format(" ".join(packages), r.stderr[-400:]))
        return False
    return True


def setup_terminal(root):
    # The terminal picked on the apps page is the default (nateli-terminal reads this file).
    # None ticked: install kitty so there is always a terminal.
    t = pick_terminal(root)
    if t is None:
        if not xbps_install(root, ["kitty"]):
            return
        t = "kitty"
    # foot is Wayland only: X11 desktops (Cinnamon, i3...) need another one next to it.
    if t == "foot" and glob.glob(os.path.join(root, "usr/share/xsessions/*.desktop")) \
            and not any(os.path.exists(os.path.join(root, "usr/bin", o)) for o in TERMINALS if o != "foot"):
        xbps_install(root, ["kitty"])
    write(root, "/etc/nateli/terminal", t + "\n")


def gaming_selected():
    operations = libcalamares.globalstorage.value("packageOperations") or []
    for operation in operations:
        for action, packages in operation.items():
            if action in ("install", "try_install") and isinstance(packages, list):
                if any(p in ("steam", "lutris") for p in packages):
                    return True
    return False


def gaming_32bit_packages(drivers):
    packages = []
    if "nvidia" in drivers:
        packages.append("nvidia-libs-32bit")
    if "nvidia580" in drivers:
        packages.append("nvidia580-libs-32bit")
    if "mesa-dri" in drivers:
        packages += ["mesa-dri-32bit", "vulkan-loader-32bit"]
    if "mesa-vulkan-radeon" in drivers:
        packages.append("mesa-vulkan-radeon-32bit")
    if "mesa-vulkan-intel" in drivers:
        packages.append("mesa-vulkan-intel-32bit")
    return packages


def setup_gaming_32bit(root, drivers):
    # The Gaming pack installs the 32-bit libs before the GPU driver is known; add the
    # driver-matched ones here, after setup_drivers has picked and installed the driver.
    if not gaming_selected():
        return
    packages = gaming_32bit_packages(drivers)
    if packages:
        xbps_install(root, packages)


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root or not os.path.isdir(root):
        return ("No target root", "rootMountPoint is not set.")
    cfg = libcalamares.job.configuration or {}
    try:
        setup_locales(root)
    except (OSError, RuntimeError) as e:
        return ("Locale setup failed", str(e))
    setup_timezone(root)
    setup_keymap(root)
    drivers = detected_drivers()
    setup_drivers(root)
    setup_gaming_32bit(root, drivers)
    setup_ly(root)
    setup_admin_password(root)
    setup_pipewire(root)
    try:
        check_fstab(root)
        setup_snapshots(root, cfg)
        rebuild_initramfs(root)
    except (OSError, RuntimeError) as e:
        return ("Target configuration failed", str(e))
    setup_services(root, cfg)
    if any(d in ("nvidia", "nvidia580") for d in drivers) and not nvidia_built(root):
        warn("void-config: the Nvidia driver is not installed, starting with the basic one")
        drivers = [d for d in drivers if d not in ("nvidia", "nvidia580")]
    setup_grub(root, kernel_params(cfg.get("kernel_params", ""), drivers, is_laptop()))
    speed_up_grub_unlock(root)
    setup_skel(root)
    setup_restore(root, find_setup())
    setup_terminal(root)
    remove_install_repo(root)
    return None
