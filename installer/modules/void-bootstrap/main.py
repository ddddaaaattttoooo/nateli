#!/usr/bin/env python3
# Install Void's base system into the target root with xbps (net install).
import glob
import os
import shutil
import subprocess
import time

import libcalamares

def pretty_name():
    return "Installing the base system"


LOCAL_REPO = "/usr/share/nateli/repo"   # Nateli packages carried on the ISO


def live_repos():
    """Repositories for the install: the ISO's own Nateli packages first, then the live system's
    repos, plus nonfree and multilib next to every Void main repo (drivers, microcode, 32-bit)."""
    out = subprocess.run(["xbps-query", "-L"], capture_output=True, text=True, check=True).stdout
    repos = [line.split()[1] for line in out.splitlines() if len(line.split()) > 1]
    extra = []
    for r in repos:
        if r.rstrip("/").endswith("/current"):
            base = r.rstrip("/")
            extra += [base + "/nonfree", base + "/multilib", base + "/multilib/nonfree"]
    local = [LOCAL_REPO] if os.path.exists(os.path.join(LOCAL_REPO, "x86_64-repodata")) else []
    seen, ordered = set(), []
    for r in local + repos + extra:
        if r not in seen:
            seen.add(r); ordered.append(r)
    return ordered


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root or not os.path.isdir(root):
        return ("No target root", "rootMountPoint is not set.")
    cfg = libcalamares.job.configuration or {}
    pkgs = list(cfg.get("packages", []))
    if not pkgs:
        return ("No packages to install", "void-bootstrap.conf was not found or lists no packages.")

    # Trust the same repo keys as the live system, so xbps never asks.
    keys = os.path.join(root, "var/db/xbps/keys")
    os.makedirs(keys, exist_ok=True)
    for k in glob.glob("/var/db/xbps/keys/*.plist"):
        shutil.copy2(k, keys)
    # Keep the live system's mirror choice.
    os.makedirs(os.path.join(root, "etc/xbps.d"), exist_ok=True)
    for c in glob.glob("/etc/xbps.d/*.conf"):
        shutil.copy2(c, os.path.join(root, "etc/xbps.d"))

    # Later steps install the environment and apps inside the target (chroot), where the ISO's
    # local repo isn't visible: copy it in for the install; void-config removes it at the end.
    if os.path.exists(os.path.join(LOCAL_REPO, "x86_64-repodata")):
        tgt = os.path.join(root, "var/cache/nateli-install-repo")
        shutil.copytree(LOCAL_REPO, tgt, dirs_exist_ok=True)
        with open(os.path.join(root, "etc/xbps.d/00-nateli-install-repo.conf"), "w") as f:
            f.write("repository=/var/cache/nateli-install-repo\n")

    cmd = ["xbps-install", "-Sy", "-r", root]
    for r in live_repos():
        cmd += ["-R", r]
    cmd += pkgs
    libcalamares.utils.debug("void-bootstrap: " + " ".join(cmd))
    done = 0
    # One failed download ends xbps-install: try again, it keeps what it already has.
    for attempt in range(1, 4):
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for line in proc.stdout:
            libcalamares.utils.debug(line.rstrip())
            if line.startswith(("Downloading", "Unpacking", "Configuring")):
                done += 1
                libcalamares.job.setprogress(min(0.99, done / (3.0 * max(len(pkgs) * 8, 1))))
        rc = proc.wait()
        if rc == 0 or attempt == 3:
            break
        libcalamares.utils.warning("void-bootstrap: xbps-install failed ({}), attempt {}/3".format(rc, attempt))
        time.sleep(5 * attempt)
    # Environment/app installs run inside the target and need DNS there.
    try:
        shutil.copy2("/etc/resolv.conf", os.path.join(root, "etc/resolv.conf"), follow_symlinks=True)
    except OSError as e:
        libcalamares.utils.debug("void-bootstrap: resolv.conf not copied: {}".format(e))
    if rc != 0:
        return ("Base system install failed",
                "xbps-install exited with code {}. Check the internet connection and the log.".format(rc))
    return None
