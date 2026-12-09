# Nateli install path audit

Reviewed against Calamares 3.4.3 module source/configuration and Void Linux handbook behavior. Sequence is the order in `installer/settings.conf`.

## 1. Partition, mount, and fstab

- **Partition / EFI:** `efiSystemPartition`, `efiSystemPartitionSize`, `defaultFileSystemType`, `availableFileSystemTypes`, `initialPartitioningChoice`, `luksGeneration`, and `enableLuksAutomatedPartitioning` are supported partition-module settings. `/boot/efi` is the correct Void/GRUB mount point. Automatic EFI partitioning is GPT/UEFI behavior; manual layouts still require an EFI system partition mounted there. **Fix:** retained the Calamares keys and documented the required manual-layout condition here.
- **Btrfs:** `mount` consumes `btrfsSubvolumes` entries with `mountPoint` and `subvolume`; `fstab` reads the mount module's `btrfsSubvolumes` global-storage value and emits one entry per subvolume. The current `@`, `@home`, `@cache`, and `@log` mapping works, including `/var/cache/xbps` as the cache mount point. **Fix:** retained the mappings.
- **Mount options:** Calamares special-cases the EFI filesystem using the `filesystem: efi` key; without it the generic defaults entry applies and the ESP is not private. **Fix:** added `umask=0077` for EFI mounts.
- **LUKS:** Calamares' partition module can create LUKS2 when enabled, but the installed system also needs target-side cryptsetup support for dracut to unlock the root volume. **Fix:** added `cryptsetup` to the bootstrap package set. A real encrypted-boot check still requires a VM because no disk or bootloader test is allowed here.
- **Live mounts:** the `mount` module runs before bootstrap. `/proc`, `/sys`, bind-mounted `/dev`, `/run`, `/run/udev`, and EFI variables make the target usable to installer jobs and GRUB. `efi: true` limits efivarfs mounting to UEFI.

## 2. `void-bootstrap`

- **Repository discovery:** `xbps-query -L` returns indexed repository entries; taking the second whitespace field handles the enabled repo listing. For a `current` repo, the code adds matching `nonfree`, `multilib`, and `multilib/nonfree` URLs, while preserving the ISO's local repo first. Repo order is deduplicated.
- **Keys and mirror config:** copying XBPS `.plist` trust keys and `/etc/xbps.d` mirror settings into the target allows XBPS to trust the signed local and remote repositories and retain the live mirror selection.
- **Target invocation / failure:** `xbps-install -Sy -r ROOT -R REPO... PACKAGES...` is a valid cross-root XBPS invocation. An empty package list is rejected, and a non-zero `xbps-install` exit becomes a Calamares job error. The target's resolver is copied for later in-target netinstall jobs.
- **Progress:** the install is a streamed subprocess with debug output and bounded incremental progress. The count is heuristic because XBPS does not provide a stable machine-readable progress protocol in this call mode.
- **Install-only repo:** local package files are copied to the target and added as an XBPS repository so Calamares' later target-side package jobs can see packages only shipped on the ISO. `void-config` removes this temporary repo after all package work.

## 3. Machine ID, fstab, users, and packages

- **Machine ID / fstab:** these are standard Calamares jobs and are placed after base bootstrap and before user/package configuration. The fstab job consumes the partition, root, and Btrfs subvolume global-storage data produced by partition/mount.
- **Users:** `defaultGroups`, `sudoersGroup`, `sudoersConfigureWithGroup`, `setRootPassword`, `doAutologin`, `passwordRequirements`, `user.shell`, and `hostname.location: EtcFile` are supported Calamares 3.4.3 settings. `setRootPassword: false` disables the root password UI; the account remains disabled. Calamares writes the wheel group sudoers rule but does not itself provide sudo. **Fix:** added target package `sudo`.
- **Packages backend:** the `packages` job uses the XBPS backend in the target environment. `packagechooser` and `netinstall` populate the package operation data consumed by this job, so environment and app selections are installed after users and before Void finalization. The target resolver and copied local repo are available at this point. `update_system: false` avoids an unplanned full upgrade; `update_db: true` refreshes repo metadata.
- **Selection config:** the required environment chooser selects one environment; apps remain optional. The existing `test_env_packs.py` guards package parity with `nateli-ctl extras`.

## 4. `void-config`

- **Global-storage inputs:** `rootMountPoint` is checked before use; `localeConf` supplies LANG/LC values; `locationRegion` + `locationZone` form the timezone; `keyboardVConsoleKeymap` is the console map (with `keyboardLayout` fallback); `partitions` determines Btrfs; job config supplies services, removals, and kernel params. These are the values used by the corresponding Calamares modules/configuration.
- **Locales:** Void enables glibc locales in `/etc/default/libc-locales`, then requires `xbps-reconfigure -f glibc-locales` in the target. Failure is now surfaced as a job error. `/etc/locale.conf` records the selected environment.
- **Timezone and keymap:** the selected zoneinfo file is linked as `/etc/localtime`; console keymap is written to Void `/etc/rc.conf` only when the target has that keymap installed. A missing console map falls back to the existing/default map with a debug message.
- **Services:** runit services are enabled by symlinks under `/etc/runit/runsvdir/default`, the correct Void runsvdir. Only services that exist in `/etc/sv` are linked. Bluetooth is added only when hardware is detected. Existing NetworkManager-conflicting services and unused agettys are removed.
- **Drivers and audio:** nateli-hw runs in the live environment to detect the attached hardware and install into the mounted target. PipeWire example configs and XDG autostart are linked only if shipped by the selected packages. `ly` config is customized only when present.
- **Snapshots:** Btrfs targets install snapper/grub-btrfs/inotify-tools, create snapper's root config, tune cleanup and enable snapshot menu monitoring. Package installation or config creation failure now fails the job rather than silently dropping the design's promised snapshot support.
- **GRUB settings:** GRUB distributor is set to Nateli, configured kernel params are merged without duplication, and `GRUB_DISABLE_OS_PROBER=false` is enforced so Windows/other installations remain discoverable. The bootloader job later regenerates GRUB configuration. Fixed the existing `true` setting case.
- **Initramfs:** installed kernel package names are read using `xbps-query -r ROOT -l`; Void's documented `xbps-reconfigure -f linuxX.Y` path invokes dracut and kernel hooks. Non-zero reconfiguration now fails the install rather than leaving an unbootable target.
- **Temp repository cleanup:** cleanup occurs only after successful configuration and initramfs generation, so errors leave useful diagnostics/repo state for repair.

## 5. GRUB EFI

- **Packages:** target receives `grub-x86_64-efi`, `efibootmgr`, and `os-prober`. Void's handbook uses `grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=...`; Calamares runs these configured commands in the target environment.
- **Calamares keys:** `efiBootLoader: grub`, `grubInstall`, `grubMkconfig`, `grubCfg`, `efiBootMgr`, `efiBootloaderId`, and `installEFIFallback` are recognized bootloader configuration keys. Calamares copies the installed EFI loader into `EFI/BOOT/BOOTX64.EFI` when fallback is enabled. Nateli's ID selects the firmware directory/name.
- **Stock fallback kernel:** `base-system` remains in the initial package list to retain Void's stock kernel alongside `linux7.3` and its headers.

## 6. Live system versus target

- `nateli-hw` hardware discovery and repository/key copying run on the live system; package installation, locale reconfiguration, snapper creation, and kernel reconfiguration act on the target. Calamares' `target_env_call` enters the configured target root.
- The target `/run` and `/run/udev` mounts are necessary for target-side tooling; `/proc`, `/sys`, `/dev`, and UEFI variable mounts support chroot operations and EFI installation. The bootstrap explicitly supplies DNS in the target for later target-environment network work.
- The live machine ID must not be copied to the target; the Calamares `machineid` job is kept in the target setup sequence.

## Source references

- Calamares 3.4.3 source tag: https://codeberg.org/Calamares/calamares/src/tag/v3.4.3
- Calamares partition config: https://github.com/calamares/calamares/blob/calamares/src/modules/partition/partition.conf
- Calamares mount config and fstab implementation: https://github.com/calamares/calamares/blob/calamares/src/modules/mount/mount.conf and https://github.com/calamares/calamares/blob/calamares/src/modules/fstab/main.py
- Calamares package backend/config: https://github.com/calamares/calamares/blob/calamares/src/modules/packages/main.py and https://github.com/calamares/calamares/blob/calamares/src/modules/packages/packages.conf
- Calamares users and bootloader config/source: https://github.com/calamares/calamares/blob/calamares/src/modules/users/Config.cpp and https://github.com/calamares/calamares/blob/calamares/src/modules/bootloader/main.py
- Void kernel/initramfs: https://docs.voidlinux.org/config/kernel.html
- Void chroot and EFI GRUB install: https://docs.voidlinux.org/installation/guides/chroot.html
- Void encrypted installation: https://docs.voidlinux.org/installation/guides/fde.html
