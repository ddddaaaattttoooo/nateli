#!/usr/bin/env python3
# Void-specific setup of the installed system: locales, timezone, console keymap,
# runit services, GPU drivers, kernel parameters, initramfs.
import glob
import os
import re
import subprocess

import libcalamares
from libcalamares.utils import target_env_call, debug


def pretty_name():
    return "Configuring Void Linux"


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
        target_env_call(["xbps-reconfigure", "-f", "glibc-locales"])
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


def setup_services(root, cfg):
    svdir = os.path.join(root, "etc/runit/runsvdir/default")
    os.makedirs(svdir, exist_ok=True)
    for sv in cfg.get("remove_services", []):
        link = os.path.join(svdir, sv)
        if os.path.islink(link):
            os.remove(link)
    for sv in cfg.get("services", []):
        link = os.path.join(svdir, sv)
        if os.path.isdir(os.path.join(root, "etc/sv", sv)) and not os.path.lexists(link):
            os.symlink("/etc/sv/" + sv, link)


def setup_drivers(root):
    # Runs on the live system: it reads the real hardware, installs into the target.
    r = subprocess.run(["nateli-hw", "-r", root, "install"], capture_output=True, text=True)
    debug(r.stdout + r.stderr)
    return r.returncode == 0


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
    # Dual boot: let os-prober find Windows and other systems.
    if not re.search(r"^GRUB_DISABLE_OS_PROBER=", text, re.M):
        text += "GRUB_DISABLE_OS_PROBER=false\n"
    write(root, "/etc/default/grub", text)


def setup_greetd(root):
    # Window manager installs log in through greetd + tuigreet (lists every installed session).
    if not os.path.isdir(os.path.join(root, "etc/sv/greetd")):
        return
    write(root, "/etc/greetd/config.toml",
          '[terminal]\nvt = 7\n\n[default_session]\n'
          'command = "tuigreet --time --remember --remember-session --asterisks"\n'
          'user = "_greeter"\n')


def rebuild_initramfs(root):
    # Kernels were configured during bootstrap, before fstab/crypttab existed.
    out = subprocess.run(["xbps-query", "-r", root, "-l"], capture_output=True, text=True).stdout
    kernels = sorted({m.group(1) for m in re.finditer(r"^ii (linux[0-9][0-9.]*)-[0-9]", out, re.M)})
    if kernels:
        target_env_call(["xbps-reconfigure", "-f"] + kernels)


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    cfg = libcalamares.job.configuration or {}
    setup_locales(root)
    setup_timezone(root)
    setup_keymap(root)
    if not setup_drivers(root):
        return ("GPU driver install failed", "nateli-hw could not install the drivers; see the install log.")
    setup_greetd(root)
    setup_services(root, cfg)
    setup_grub(root, cfg.get("kernel_params", ""))
    rebuild_initramfs(root)
    return None
