#!/usr/bin/env python3
"""The installer's environment page and `nateli-ctl extras` must install the same packages."""
import os
import re

here = os.path.dirname(os.path.abspath(__file__))
conf = open(os.path.join(here, "../netinstall-environment.yaml")).read()
ctl = open(os.path.join(here, "../../settings/bin/nateli-ctl")).read()
bad = []
ids = {"driftwm": "driftwm", "River": "river", "Sway": "sway", "i3": "i3", "Niri": "niri", "XFCE": "xfce", "LXQt": "lxqt",
       "Cinnamon": "cinnamon", "KDE Plasma": "kde"}
found = re.findall(r'\n    - name: "(.*?)"\n.*?packages: \[ (.*?) \]', conf, re.S)
assert sorted(n for n, _ in found) == sorted(ids), "environment list changed: update ids here"
for name, pkgs in found:
    want = sorted(pkgs.replace(",", "").split())
    m = re.search(r"\t%s\) echo \"(.*?)\" ;;" % ids[name], ctl)
    if not m or sorted(m.group(1).split()) != want:
        bad.append(name)
assert not bad, "installer and nateli-ctl extras differ for: " + ", ".join(bad)
print("environment packs: all checks passed")
