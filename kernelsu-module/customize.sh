#!/system/bin/sh
# KernelSU installer hook for Samsung HID Fix.

if [ "$ARCH" != "arm64" ]; then
    abort "! Unsupported architecture: $ARCH (arm64 required)"
fi

KVER="$(uname -r)"
MAJMIN="${KVER%%.*}"
REST="${KVER#*.}"
MAJMIN="${MAJMIN}.${REST%%[!0-9]*}"

ui_print "- Target kernel: $KVER (series $MAJMIN)"

FOUND=0
for ko in "$MODPATH"/ko/*-"${MAJMIN}"_samsung_hid_fix.ko "$MODPATH"/ko/samsung_hid_fix.ko; do
    if [ -s "$ko" ]; then
        ui_print "- Bundled candidate: ${ko##*/}"
        FOUND=1
    fi
done

if [ "$FOUND" -eq 0 ]; then
    ui_print "! Warning: no prebuilt module bundled for kernel series $MAJMIN"
    ui_print "! You can place a custom-built module at /data/adb/samsung-hid-fix.ko"
fi

set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
