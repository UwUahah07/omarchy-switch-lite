# Switchroot Ubuntu Noble compatibility findings

These are read-only observations from one Switch Lite booted with the official
Switchroot Ubuntu Noble 5.1.2 image. They describe the current test console,
not every Switch model or Switchroot release.

## Observed system

- Ubuntu 24.04.4 LTS, AArch64
- Kernel `4.9.140-l4t`
- Kernel modules in `/lib/modules/4.9.140-l4t`
- KDE Plasma 5.27 on X11, started by SDDM
- NVIDIA L4T BSP / proprietary Tegra userspace version `32.3.1`
- Tegra device nodes are present, including `/dev/nvhost-gpu`,
  `/dev/nvmap`, and `/dev/tegra_dc_0`
- Xorg reports direct rendering enabled, NVIDIA Tegra X1, and OpenGL 4.6
- EGL reports NVIDIA EGL 1.5
- `/dev/dri` and `/sys/class/drm` are absent
- The kernel config includes `CONFIG_DRM_TEGRA_UDRM=m`, but not
  `CONFIG_DRM_TEGRA`; the `tegra-udrm` module is installed and its device-tree
  node exists, but the module is not loaded
- The installed Wayland compositor is KWin's preview package, but only a
  Plasma X11 login session is configured

## Consequences for Omarchy

The Switch has a working accelerated desktop, but it is provided by
Switchroot's older vendor-specific X11 driver stack, not by a standard Linux
DRM/KMS stack. Missing DRM devices are a material obstacle for Omarchy's
stock Hyprland/wlroots desktop. Merely extracting an Arch Linux ARM rootfs
will not make the upstream Omarchy session boot.

The available `tegra-udrm` module is not the missing display driver. Its
kernel implementation registers a render-only DRM driver (`DRIVER_RENDER`);
it does not implement KMS display modesetting. Loading it may expose a render
node for NVIDIA userspace, but does not provide the DRM card/KMS path needed
to drive a Wayland compositor directly. See the
[Switchroot-era Tegra kernel implementation](https://github.com/OE4T/linux-tegra-4.9/blob/master/nvidia/drivers/gpu/drm/tegra_udrm/tegra_udrm_drv.c).

This does not prove that no Wayland compositor can ever be made to run on
Switchroot. It means a Wayland/Hyprland port must first demonstrate a
compatible compositor, EGL integration, input, and display path on this exact
kernel and driver release. Do not replace the working X11 session to attempt
this without a recoverable test setup.

## Safe next steps

1. Keep Switchroot Ubuntu and its kernel/driver packages intact.
2. Test graphics/compositor feasibility without changing the boot
   configuration or installing an Omarchy session.
3. If the stock compositor cannot run, decide whether to pursue a separate
   experimental kernel/DRM effort or a clearly labeled Omarchy-inspired X11
   desktop. The latter is not the upstream Omarchy desktop.
4. Only after a viable display path is demonstrated, build an isolated Arch
   ARM userspace and integrate Omarchy components incrementally.

No packages, services, boot files, or partitions were changed during these
observations.
