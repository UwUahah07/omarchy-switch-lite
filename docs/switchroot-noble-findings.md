# Switchroot Ubuntu Noble compatibility findings

These are read-only observations from one Switch Lite booted with the official
Switchroot Ubuntu Noble 5.1.2 image. They describe the current test console,
not every Switch model or Switchroot release.

## Observed system

- Ubuntu 24.04.4 LTS, AArch64
- Kernel `4.9.140-l4t`
- Kernel modules in `/lib/modules/4.9.140-l4t`
- Device-tree model `Nintendo Switch Lite`; compatible chain includes
  `nvidia,vali`, `nintendo,hoag`, `nintendo,nx`, and `nvidia,tegra210b01`
- Live display tree has Tegra210B01 display-controller and DSI nodes, each
  also advertising the generic `nvidia,tegra210-dc` /
  `nvidia,tegra210-dsi` compatible strings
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
- `nvidia-l4t-wayland` installs NVIDIA's EGL-Wayland external platform library
- KWin Wayland is installed as a preview package, but only a Plasma X11 login
  session is configured
- A Wayland EGL platform is advertised; `eglinfo -p wayland` from SSH cannot
  initialize because there is no active Wayland compositor socket. This is
  inconclusive about starting a compositor.
- A temporary, isolated KWin Wayland nested-X11 probe initialized the NVIDIA
  driver but exited before startup: KWin reported that
  `GL_OES_EGL_image` was missing and that compositing was unavailable. The
  probe used the nested X11 backend, not a direct DRM backend, and its
  temporary files were removed after the test.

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

The installed NVIDIA EGL-Wayland library leaves open a separate question:
whether a Wayland compositor such as KWin can use this release's EGLStream
path. That has not been tested. Even if it works, it does not establish that
Hyprland can drive the display: Omarchy's stock Hyprland session needs a
compatible output/KMS path, which this UDRM module does not provide.

The nested-X11 KWin failure is evidence of an additional userspace graphics
compatibility problem, but it does not by itself prove that KWin's direct
Wayland backend would fail. That backend needs a separate, recoverable test.

A true upstream Omarchy port therefore needs either a demonstrated
Hyprland-compatible display backend or a Switch Lite kernel/device-tree port
with a working DRM/KMS display driver. Do not replace the working X11 session
or boot files to attempt this without a recoverable test setup.

The generic Tegra210 controller/DSI compatible strings are a useful lead:
mainline Linux has Tegra DRM support for those hardware blocks. They do not
prove that a mainline driver can bring up the Switch Lite panel. The running
tree also contains Switchroot/NVIDIA-specific panel initialization and
display properties, which may need conversion to the mainline DRM panel and
device-tree bindings.

## Mainline kernel candidate

The public
[`linux-nx` `nx/v7.4` branch](https://gitlab.com/manu-romero-411/linux-nx/-/tree/nx/v7.4)
contains a more concrete candidate than starting a kernel port from scratch:

- `arch/arm64/configs/nintendo_switch_defconfig` enables `DRM_TEGRA`,
  `DRM_NOUVEAU`, and `DRM_PANEL_NX_DSI`.
- `arch/arm64/boot/dts/nvidia/tegra210b01-vali.dts` declares Nintendo Switch
  Lite / `nvidia,vali`; its build target is in the NVIDIA DT Makefile.
- The associated DTSI uses the `nintendo,nx-dsi` panel compatible, handled by
  `drivers/gpu/drm/panel/panel-nx-dsi.c`.
- The live console reports the same Lite/Vali compatible chain and Tegra210B01
  display-controller/DSI compatibles.

This is a third-party GitLab project, not an official Switchroot release. The
branch has not been built or booted on this console. Its config and device tree
are evidence that a mainline DRM route exists to investigate, not proof that
the image boots, the display works, or Nouveau provides usable acceleration.
The next engineering stage is to inspect the branch and build a kernel/DTB
offline. Replacing the Switchroot boot files or attempting to boot that
kernel is a separate, higher-risk step and must be discussed first.

## Safe next steps

1. Keep Switchroot Ubuntu and its kernel/driver packages intact.
2. Inspect the `linux-nx` kernel branch, its license, build requirements, and
   boot integration without applying it to the console.
3. If the branch is suitable, build the kernel and Vali DTB separately and
   verify artifacts before any boot test.
4. Only after a recoverable boot test demonstrates a working DRM/KMS display,
   build an isolated Arch ARM userspace and integrate Omarchy incrementally.

No packages, services, boot files, or partitions were changed during these
observations.
