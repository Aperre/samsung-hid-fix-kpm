#!/system/bin/sh
# KernelSU Manager action button: show status or load module on demand.
MODDIR="${0%/*}"
LOG="/data/adb/samsung-hid-fix.log"
MODULE_NAME="samsung_hid_fix"

if [ -d "/sys/module/$MODULE_NAME" ] || grep -q "^${MODULE_NAME} " /proc/modules 2>/dev/null; then
    echo "Status: ACTIVE ($MODULE_NAME loaded)"
else
    echo "Status: NOT LOADED — attempting to load..."
    sh "$MODDIR/service.sh"
    if [ -d "/sys/module/$MODULE_NAME" ]; then
        echo "Status: ACTIVE ($MODULE_NAME loaded)"
    else
        echo "Status: FAILED (see $LOG)"
    fi
fi

echo ""
echo "--- Kernel messages ---"
dmesg | grep "$MODULE_NAME" | tail -n 10

if [ -r "$LOG" ]; then
    echo ""
    echo "--- Recent log ($LOG) ---"
    tail -n 10 "$LOG"
fi
