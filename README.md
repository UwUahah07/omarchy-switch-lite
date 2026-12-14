# Omarchy on Nintendo Switch Lite

An experimental effort to adapt Omarchy's ARM64 userspace to the Switch Lite
using the Switchroot Linux boot stack. This is **not** an official Omarchy or
Switchroot project.

## Status

This repository does not yet produce a bootable Switch image. Omarchy has
ARM64 builds for selected devices, but Switch Lite is not one of them. The
console-specific kernel, device tree, firmware, GPU/display stack, audio, and
controller integration must come from a compatible Switchroot release and be
validated on the device.

The currently tested Switch Lite boots Switchroot Ubuntu Noble with its
vendor-provided 4.9 L4T kernel and NVIDIA Xorg graphics stack. OpenGL
acceleration works, but the kernel exposes no DRM devices. Omarchy's stock
desktop is based on Hyprland and wlroots, so the current Switchroot setup is
not a drop-in target for the upstream Omarchy desktop. See
[`docs/switchroot-noble-findings.md`](docs/switchroot-noble-findings.md).

A promising, unvalidated mainline-kernel candidate has a Switch Lite device
tree and a defconfig enabling Tegra DRM, Nouveau, and the Switch DSI panel
driver. It is not an official Switchroot release and has not been built or
tested on this console; details and verification gates are documented below.

The current scripts are deliberately non-destructive:

- `scripts/build-arch-arm-rootfs.sh` verifies and extracts the generic
  Arch Linux ARM AArch64 root filesystem into a new directory. It does not
  format, partition, mount, or write to an SD card.
- `scripts/audit-omarchy-packages.sh` compares Omarchy's generic AArch64
  package manifests with the configured Arch Linux ARM repositories. It does
  not install packages. Packages absent from those repositories may still be
  available from Omarchy's package repositories or the AUR; the report is an
  inventory, not a compatibility verdict.

The generic Arch Linux ARM tarball includes a mainline kernel intended for
other systems. **Do not use that kernel to boot the Switch.** A future image
builder must preserve a compatible Switchroot boot stack and use the matching
Switchroot kernel and device tree.

## Requirements

- Linux host with Bash, `curl`, `gpg`, `bsdtar`, `git`, `pacman`, `awk`, and
  `sort`
- AArch64 userspace for building/installing native AArch64 packages
- Sufficient free space for the root filesystem and package cache

The current Android/Arch proot environment may not support all filesystem
metadata or package-build operations. A normal Linux host is recommended for
later build stages.

## Usage

Build an Arch Linux ARM rootfs in a path that does not already exist:

```sh
scripts/build-arch-arm-rootfs.sh ./out/arch-aarch64-rootfs
```

Audit Omarchy's generic AArch64 package set against the host's configured
pacman repositories:

```sh
scripts/audit-omarchy-packages.sh
```

To select another upstream Omarchy branch or tag:

```sh
OMARCHY_REF=quattro scripts/audit-omarchy-packages.sh
```

Neither command creates a bootable image or modifies the console.

## Planned work

1. Establish a reproducible, compatible Switchroot base and document exact
   supported release/device requirements.
2. Identify which Omarchy AArch64 packages and services can run on Tegra X1;
   replace or disable unsupported hardware-specific components.
3. Build and validate an Arch ARM rootfs while preserving Switchroot's boot
   files and kernel modules.
4. Add a separate-SD deployment flow only after the rootfs boots reliably.

Do not install the generic Arch ARM kernel or Omarchy's installer onto the
Switchroot system partition. The generic kernel is not built for this console,
and Omarchy's installer is designed for supported machines, not for modifying
the Switch's partition layout.

## Upstream references

- [Omarchy](https://github.com/omacom/omarchy)
- [Omarchy supported hardware](https://github.com/omacom/omarchy/blob/quattro/manual/03-omarchy-on.md)
- [Arch Linux ARM generic AArch64](https://archlinuxarm.org/platforms/armv8/generic)
- [Switchroot Linux documentation](https://wiki.switchroot.org/wiki/linux/)
- [Switchroot Ubuntu Noble installation guide](https://wiki.switchroot.org/wiki/linux/l4t-ubuntu-noble-installation-guide.md)

## License

This repository's scripts and documentation are licensed under the MIT
License. Omarchy, Arch Linux ARM, and Switchroot remain the property of their
respective maintainers and are governed by their own licenses.
