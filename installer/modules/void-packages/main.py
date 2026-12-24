"""Install the environment and optional apps, retrying transient mirror failures."""
import subprocess
import time

import libcalamares


def pretty_name():
    return "Installing the selected environment and apps"


def line_cb(line):
    libcalamares.utils.debug(line.rstrip())


def run_xbps(command, retries):
    for attempt in range(1, retries + 1):
        try:
            libcalamares.utils.target_env_process_output(command, line_cb)
            return
        except subprocess.CalledProcessError as error:
            libcalamares.utils.warning(
                "void-packages: command failed (attempt {}/{}): {}".format(
                    attempt, retries, error
                )
            )
            if attempt == retries:
                raise
            time.sleep(5 * attempt)   # a short network drop: trying again at once fails again


def run():
    cfg = libcalamares.job.configuration or {}
    retries = max(1, int(cfg.get("retries", 3)))
    operations = list(cfg.get("operations", []))
    if libcalamares.globalstorage.contains("packageOperations"):
        operations.extend(libcalamares.globalstorage.value("packageOperations"))

    # "nateli-ai:<tool>" and "flathub:<app id>" entries (apps page) are not xbps packages:
    # nateli-ai and Flathub install them afterwards.
    ai_tools = []
    flathub = []
    special = ("nateli-ai:", "flathub:")
    for operation in operations:
        for action, packages in operation.items():
            if isinstance(packages, list):
                ai_tools += [p.split(":", 1)[1] for p in packages if isinstance(p, str) and p.startswith("nateli-ai:")]
                flathub += [p.split(":", 1)[1] for p in packages if isinstance(p, str) and p.startswith("flathub:")]
                operation[action] = [p for p in packages if not (isinstance(p, str) and p.startswith(special))]
    if flathub:
        operations.append({"try_install": ["flatpak"]})

    try:
        if cfg.get("update_db", True):
            run_xbps(["xbps-install", "-S"], retries)

        total = sum(
            len(packages)
            for operation in operations
            for packages in operation.values()
            if isinstance(packages, list)
        )
        completed = 0
        skipped = []
        for operation in operations:
            for action, packages in operation.items():
                if action == "source":
                    continue
                if not isinstance(packages, list):
                    raise ValueError("invalid package operation: {}".format(action))
                if action in ("install", "try_install"):
                    if action == "install":
                        run_xbps(["xbps-install", "-Sy"] + packages, retries)
                        completed += len(packages)
                    else:
                        for package in packages:
                            try:
                                run_xbps(["xbps-install", "-Sy", package], retries)
                            except subprocess.CalledProcessError:
                                skipped.append(package)
                            completed += 1
                elif action in ("remove", "try_remove"):
                    for package in packages:
                        try:
                            run_xbps(["xbps-remove", "-Ry", package], retries)
                        except subprocess.CalledProcessError:
                            if action == "remove":
                                raise
                            libcalamares.utils.warning(
                                "void-packages: could not remove optional package {}".format(package)
                            )
                        completed += 1
                else:
                    raise ValueError("unsupported package operation: {}".format(action))
                if total:
                    libcalamares.job.setprogress(min(0.99, completed / total))
        # Once more at the end: a longer network drop must not leave a chosen desktop out.
        for package in skipped:
            try:
                run_xbps(["xbps-install", "-Sy", package], 1)
            except subprocess.CalledProcessError:
                libcalamares.utils.warning(
                    "void-packages: could not install optional package {}".format(package)
                )
    except (ValueError, subprocess.CalledProcessError) as error:
        return (
            "Environment installation failed",
            "Package installation failed after {} attempts. Check the network connection and the log.\n{}".format(
                retries, error
            ),
        )
    user = libcalamares.globalstorage.value("username") or ""
    for tool in ai_tools:
        if libcalamares.utils.target_env_call(["nateli-ai", "install", tool, user]) != 0:
            libcalamares.utils.warning("void-packages: could not install {} (it can be installed later with nateli-ai)".format(tool))
    for app in flathub:
        if libcalamares.utils.target_env_call(["nateli-ctl", "apps", "install", "flatpak", app]) != 0:
            libcalamares.utils.warning("void-packages: could not install {} (it can be installed later in Settings > Apps)".format(app))
    return None
