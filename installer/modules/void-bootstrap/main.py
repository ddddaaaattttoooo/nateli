#!/usr/bin/env python3
# Install Void's base system into the target root with xbps (net install).
import glob
import os
import shutil
import subprocess

import libcalamares

def pretty_name():
    return "Installing the base system"


def live_repos():
    """Repository URLs the live system uses (mirror picked by nateli-mirrors, nonfree, multilib, nateli)."""
    out = subprocess.run(["xbps-query", "-L"], capture_output=True, text=True, check=True).stdout
    return [line.split()[1] for line in out.splitlines() if len(line.split()) > 1]


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root or not os.path.isdir(root):
        return ("No target root", "rootMountPoint is not set.")
    cfg = libcalamares.job.configuration or {}
    pkgs = list(cfg.get("packages", []))

    # Trust the same repo keys as the live system, so xbps never asks.
    keys = os.path.join(root, "var/db/xbps/keys")
    os.makedirs(keys, exist_ok=True)
    for k in glob.glob("/var/db/xbps/keys/*.plist"):
        shutil.copy2(k, keys)
    # Keep the live system's mirror choice.
    os.makedirs(os.path.join(root, "etc/xbps.d"), exist_ok=True)
    for c in glob.glob("/etc/xbps.d/*.conf"):
        shutil.copy2(c, os.path.join(root, "etc/xbps.d"))

    cmd = ["xbps-install", "-Sy", "-r", root]
    for r in live_repos():
        cmd += ["-R", r]
    cmd += pkgs
    libcalamares.utils.debug("void-bootstrap: " + " ".join(cmd))
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    done = 0
    for line in proc.stdout:
        libcalamares.utils.debug(line.rstrip())
        if line.startswith(("Downloading", "Unpacking", "Configuring")):
            done += 1
            libcalamares.job.setprogress(min(0.99, done / (3.0 * max(len(pkgs) * 8, 1))))
    if proc.wait() != 0:
        return ("Base system install failed",
                "xbps-install exited with code {}. Check the internet connection and the log.".format(proc.returncode))
    return None
