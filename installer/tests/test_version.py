#!/usr/bin/env python3
"""The installer shows the same version as the installed system's os-release."""
import os
import re

here = os.path.dirname(os.path.abspath(__file__))
brand = open(os.path.join(here, "../branding/nateli/branding.desc")).read()
osrel = open(os.path.join(here, "../../srcpkgs/nateli-tweaks/files/os-release")).read()
ver = re.search(r"^VERSION_ID=(.*)$", osrel, re.M).group(1).strip("'\"")
short = re.search(r'shortVersion:\s*"(.*?)"', brand).group(1)
assert short == ver, "installer says %s, os-release says %s: update branding.desc" % (short, ver)
assert "Nateli Linux %s " % ver in brand, "versionedName does not match %s" % ver
print("installer version: all checks passed")
