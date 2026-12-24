#!/usr/bin/env python3
"""Short network drops during the install: nothing chosen is left out. Run: python3 installer/tests/test_retries.py"""
import importlib.util
import io
import os
import subprocess
import sys
import tempfile
import types

gs, warnings, fails = {}, [], {}
lc = types.ModuleType("libcalamares")
lc.globalstorage = types.SimpleNamespace(value=gs.get, contains=gs.__contains__)
lc.job = types.SimpleNamespace(configuration={"retries": 3}, setprogress=lambda p: None)
ran = []


def target(cmd, cb):
    ran.append(cmd[-1])
    if fails.get(cmd[-1], 0) > 0:
        fails[cmd[-1]] -= 1
        raise subprocess.CalledProcessError(1, cmd)


lc.utils = types.SimpleNamespace(debug=lambda m: None, warning=warnings.append,
                                 target_env_process_output=target, target_env_call=lambda c: 0)
sys.modules["libcalamares"] = lc
here = os.path.dirname(os.path.abspath(__file__))


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), os.path.join(here, "../modules", name, "main.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    m.time = types.SimpleNamespace(sleep=lambda s: None)
    return m


# Desktop packages: still failing after three tries, fine at the end; one that never works is only a warning.
vp = load("void-packages")
gs["packageOperations"] = [{"try_install": ["sway", "nope", "ly"], "source": "x"}]
fails.update(sway=3, nope=99)
assert vp.run() is None
assert ran.count("sway") == 4 and ran.count("ly") == 1, ran
assert [w for w in warnings if "could not install" in w] == ["void-packages: could not install optional package nope"], warnings

# Base system: a failed download is tried again, three times in all.
vb = load("void-bootstrap")
lc.job.configuration = {"packages": ["base"]}
vb.live_repos = lambda: []
for codes, ok in (([1, 0], True), ([1, 1, 1], False)):
    gs["rootMountPoint"] = tempfile.mkdtemp()
    left = list(codes)
    vb.subprocess = types.SimpleNamespace(PIPE=-1, STDOUT=-2, Popen=lambda *a, **k: types.SimpleNamespace(
        stdout=io.StringIO("Downloading x\n"), wait=lambda: left.pop(0)))
    assert (vb.run() is None) == ok, codes
    assert not left
print("retries: all checks passed")
