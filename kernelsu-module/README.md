# Samsung HID Fix — KernelSU Module (no KPM)

This directory contains a standalone KernelSU module that loads a tiny native
ARM64 kprobe LKM (`samsung_hid_fix.ko`) to suppress Samsung's
`usb_f_ss_mon_gadget` callbacks at function entry:

- `usb_reset_notify`
- `make_suspend_current_event`

This matches the behavior of the root KPM (`ssmon_guard.c`) without requiring
KernelPatch / SukiSU KPM support, and **without cloning or compiling a device
kernel tree**.

## How It Works Without Compiling the Kernel

`samsung_hid_fix.ko` imports only 4 frozen Android GKI KMI symbols
(`module_layout`, `_printk`/`printk`, `register_kprobe`, `unregister_kprobe`)
and resolves `usb_reset_notify` and `make_suspend_current_event` dynamically at
load time.

- Built inside prebuilt **Android GKI DDK** containers
  (`ghcr.io/ylarod/ddk-min`, the same containers used by upstream KernelSU's
  LKM workflow), which include the matching Clang toolchain, CFI/LTO/SCS/BTI
  settings, headers, and `Module.symvers`.
- On Android GKI kernels (`CONFIG_MODVERSIONS=y`), the module loader ignores
  the exact kernel release prefix in `vermagic` and validates the vermagic
  flags plus the 4 symbol CRCs. That means a single `android13-5.15` build
  works on stock Samsung SM8550 GKI kernels as well as GKI-compatible custom
  kernels (e.g., `5.15.207-g...` SUSFS/KernelSU builds).
- The universal KernelSU ZIP bundles modules for multiple GKI KMIs
  (`android12-5.10` through `android16-6.12`), and `service.sh` picks the
  matching `.ko` automatically at boot.

## Installation

1. Download `samsung-hid-fix-ksu.zip` from the latest **Build KernelSU Module**
   GitHub Actions run.
2. Flash it in KernelSU Manager and reboot.
3. Verify status via KernelSU Manager's **Action** button, or check:
   - `/data/adb/samsung-hid-fix.log`
   - `dmesg | grep samsung_hid_fix`
   - `lsmod | grep samsung_hid_fix`

## Local Build (Docker + GKI DDK)

Build for SM8550 (`android13-5.15`) in ~10 seconds without pulling any kernel
source:

```sh
docker run --rm -v "$PWD:/work" -w /work/kernelsu-module/lkm \
  ghcr.io/ylarod/ddk-min:android13-5.15-20260828 \
  bash -c 'make CC=clang && llvm-strip -d samsung_hid_fix.ko'

bash kernelsu-module/package-ksu-zip.sh \
  samsung-hid-fix-ksu.zip \
  kernelsu-module/lkm/samsung_hid_fix.ko
```

## Custom / Non-GKI Kernels

If your kernel does not follow Android GKI KMI (e.g. non-GKI or modified
`module_layout` / `register_kprobe` CRCs), compile directly against your
prepared kernel build directory (`KDIR`):

```sh
make -C kernelsu-module/lkm KDIR=/path/to/kernel/out CC=clang LLVM=1
```

Then either package it with `package-ksu-zip.sh`, or place the resulting `.ko`
at `/data/adb/samsung-hid-fix.ko` (which `service.sh` checks first before the
bundled GKI modules).
