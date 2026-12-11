#!/usr/bin/env python3
"""The installer's environment page and `nateli-ctl extras` must install the same packages."""
import os
import re

here = os.path.dirname(os.path.abspath(__file__))
conf = open(os.path.join(here, "../modules/conf/packagechooser-environment.conf")).read()
ctl = open(os.path.join(here, "../../settings/bin/nateli-ctl")).read()
bad = []
for item in re.finditer(r"- id: (\w+).*?packages: \[ ?(.*?) ?\]", conf, re.S):
    if item.group(1) == "none":  # base system only, nothing to add later
        continue
    want = sorted(item.group(2).replace(",", "").split())
    m = re.search(r"\t%s\) echo \"(.*?)\" ;;" % item.group(1), ctl)
    if not m or sorted(m.group(1).split()) != want:
        bad.append(item.group(1))
assert not bad, "installer and nateli-ctl extras differ for: " + ", ".join(bad)
print("environment packs: all checks passed")
