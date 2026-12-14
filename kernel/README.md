# kernel-image-qualcomm-sm7475

ALT Sisyphus kernel package for the Xiaomi POCO F5 and Redmi Note 12 Turbo
(marble, SM7475). The layout follows `kernel-image-qualcomm-sdm845`: the gear
holds the spec, `.gear/rules` (`copy: *.patch`) and one patch that turns
`kernel-source-7.3` into the marble tree.

## Sources

- Kernel tree: [linux-marble](https://github.com/iLtanaka/linux-marble),
  branch `marble-7.3`. It is Linux 7.3.7 with the
  [linux-perpetua](https://github.com/denialwm/linux-perpetua) `perpetua/v7.3`
  changes and the marble commits on top.
- `kernel-source-7.3` packs plain v7.3. The patch is the diff from v7.3 to
  `marble-7.3`; it contains no binary changes.
- Config: `make defconfig sm7475.config altlinux.config`. Both fragments are
  in the tree under `arch/arm64/configs/`. `altlinux.config` is the fragment
  of the sdm845 package (no LOCALVERSION, the options make-initrd needs).

Differences from the sdm845 spec: version macros, config fragments and
description. The sdm845-only media-core module move, the ipset/kvdo Provides
and the u-boot-tools dependency are dropped.

## Building

Write the patch from a linux-marble clone that also has the v7.3 tag:

    kernel/mk-patch.sh ~/src/linux-marble marble-7.3

This writes `kernel/out/kernel-image-qualcomm-sm7475-<version>-<release>.patch`.

The spec is the native one, for hasher and girar on aarch64. On an x86_64
host, `cross-build.sh` builds the packages in an ALT Sisyphus distrobox with
ALT's aarch64 cross compiler:

    distrobox create --name alt-kbuild --image registry.altlinux.org/sisyphus/base:latest
    distrobox enter alt-kbuild -- sudo apt-get install -y \
        gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu rpm-build \
        rpm-build-kernel kernel-source-7.3 banner bc bison ccache dwarves \
        flex kmod libdb4-devel libelf-devel libgmp-devel libmpc-devel \
        libzstd-devel lzma-utils openssl openssl-devel rsync zlib-devel
    kernel/cross-build.sh

The script adds the aarch64 rpm platform macros to the container, derives a
cross variant of the spec (CROSS_COMPILE, no strip, debuginfo or verify-elf)
and copies the RPMs to `kernel/out/`. It uses ccache through the spec's
`GCC_USE_CCACHE` hook, because rpmbuild unpacks a fresh tree for every build.

A cross build is for testing only. Its kernel-headers-modules package
carries x86_64 host tools (modpost, fixdep), so use only kernel-image from
it. Release packages have to be built natively in hasher.

distrobox shares the host PID namespace: do not kill processes by name inside
the container.

## Installing and booting

The package has no scriptlets. bootloader-utils' `boot_kernel.filetrigger`
runs installkernel, which builds the initrd with make-initrd, updates the
`/boot` symlinks and writes `/boot/extlinux/extlinux.conf`.

The release string is `7.3.7-qualcomm-sm7475-alt3`. The DTB is installed to
`/boot/devicetree/<release>/qcom/sm8475-xiaomi-marble.dtb`.

The boot entry must name the DTB with an `fdt` line. Without it U-Boot
passes its own control device tree, whose pin controller is only compatible
with `qcom,sm8475-tlmm`; no pinctrl driver binds and the display, Wi-Fi and
PCIe stay off. `../boot/alt-pkg.conf` is an example entry.

The make-initrd initrd does not clear a U-Boot one-shot boot request. After
a one-shot test boot, remove `next_title` and `next_boot` from
`/extlinux/others.env` on the esp by hand.

## Status

Tested with 7.3.7-alt2 on a POCO F5 running ALT Sisyphus (Phosh), with the
`device-xiaomi-marble` package. alt3 differs from alt2 only by the removed
CAMSS debug module parameters.

Working: display (DSI, DSC video mode), touchscreen, GPU (Phosh), Wi-Fi
(2.4 and 5 GHz), Bluetooth, modem (registers on the network), speakers and
microphones through PipeWire, haptics, SSC sensors (accelerometer,
proximity, compass), battery reporting and charging, both rear cameras
(OV64B40 main and IMX355 ultra-wide, RAW10 at 30 fps through CAMSS;
libcamera's simple pipeline with the software ISP lists both).

Not working or not verified:

- Deep suspend does not resume: the phone resets. Mask the sleep targets
  until this is fixed.
- The iris video codec fails core init on 7.3.7.
- The light sensor reports 0 lux.
- GNSS starts, but no position fix has been verified outdoors.
- Mobile data, SMS and voice calls are not tested with this kernel.
- Charging stays at 5 V while the USB gadget is bound.
