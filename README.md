# Samsung HID Fix

Fixes a freeze reported on some Samsung SM8550 devices when a USB HID gadget
is created through configfs and connected to a PC. Symptoms may include a
severely slowed/frozen UI and USB monitor, GPU fence, or workqueue errors.

The affected path is Samsung's `usb_f_ss_mon_gadget` monitor code. The fix
suppresses two functions:

- `usb_reset_notify`
- `make_suspend_current_event`

## KernelSU Module (no KPM)

The [`kernelsu-module/`](kernelsu-module/) directory provides a standalone
KernelSU module backed by a tiny native ARM64 kprobe LKM (`samsung_hid_fix.ko`).
It is built in CI against prebuilt Android GKI DDK images
(`ghcr.io/ylarod/ddk-min`) — (we love em dashes) **no kernel source checkout or kernel compilation
required** — and packaged into a universal multi-KMI GKI KernelSU ZIP.

See [`kernelsu-module/README.md`](kernelsu-module/README.md) for installation,
local Docker DDK builds, and custom non-GKI kernel instructions.

## KPM Build (KernelPatch / SukiSU)

```sh
git clone --recursive https://github.com/Aperre/samsung-hid-fix-kpm
cd samsung-hid-fix-kpm/
make TARGET_COMPILE=aarch64-linux-gnu-
```

Output: `build/samsung_hid_fix.kpm`.
