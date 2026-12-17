#!/usr/bin/env python3
"""Every install path must pull linux-base so Wi-Fi/Bluetooth/GPU firmware is present."""
import os

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, "../..")

boot = open(os.path.join(root, "installer/modules/void-bootstrap/void-bootstrap.conf")).read()
assert "\n  - linux-base" in boot, "void-bootstrap must install linux-base"
live = open(os.path.join(root, "iso/build.sh")).read()
assert " linux-base " in live, "live ISO must install linux-base"
hw = open(os.path.join(root, "srcpkgs/nateli-hw/template")).read()
assert 'depends="linux-base"' in hw, "nateli-hw must depend on linux-base for existing installs"
print("firmware pack: all checks passed")
