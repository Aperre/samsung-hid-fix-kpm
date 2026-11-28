#!/system/bin/sh
# Load the matching Samsung HID Fix kprobe LKM on boot.
MODDIR="${0%/*}"
LOG="/data/adb/samsung-hid-fix.log"
MODULE_NAME="samsung_hid_fix"
CUSTOM_KO="/data/adb/samsung-hid-fix.ko"

mkdir -p /data/adb 2>/dev/null
exec >>"$LOG" 2>&1

echo "[$(date)] Samsung HID Fix starting (kernel: $(uname -r))"

is_loaded() {
    [ -d "/sys/module/$MODULE_NAME" ] || grep -q "^${MODULE_NAME} " /proc/modules 2>/dev/null
}

if is_loaded; then
    echo "$MODULE_NAME is already loaded; skipping."
    exit 0
fi

KVER="$(uname -r)"
MAJ="${KVER%%.*}"
REST="${KVER#*.}"
MIN="${REST%%[!0-9]*}"
MAJMIN="${MAJ}.${MIN}"

# Extract explicit GKI tag (e.g. android13 from 5.15.178-android13-8-...) if present.
EXACT_KMI=""
case "$KVER" in
    *-android[0-9]*-*)
        AFTER="${KVER#*-android}"
        GEN="${AFTER%%[!0-9]*}"
        if [ -n "$GEN" ]; then
            EXACT_KMI="android${GEN}-${MAJMIN}"
        fi
        ;;
esac

CANDIDATES=""
add_candidate() {
    cand="$1"
    [ -s "$cand" ] || return 0
    case " $CANDIDATES " in
        *" $cand "*) return 0 ;;
    esac
    CANDIDATES="$CANDIDATES $cand"
}

# 1. Optional user-supplied custom build override.
add_candidate "$CUSTOM_KO"

# 2. Exact GKI KMI match (when uname -r carries -androidXX-).
if [ -n "$EXACT_KMI" ]; then
    add_candidate "$MODDIR/ko/${EXACT_KMI}_samsung_hid_fix.ko"
fi

# 3. Series-matched GKI fallbacks (handles custom GKI kernels whose LOCALVERSION
#    omits -androidXX-, e.g. 5.15.207-g7980fd0e on SM8550).
for ko in "$MODDIR"/ko/android*-"${MAJMIN}"_samsung_hid_fix.ko; do
    add_candidate "$ko"
done

# 4. Single-module local package fallback.
add_candidate "$MODDIR/ko/samsung_hid_fix.ko"
add_candidate "$MODDIR/samsung_hid_fix.ko"

if [ -z "$CANDIDATES" ]; then
    echo "ERROR: no candidate .ko found for kernel $KVER (series $MAJMIN)"
    exit 1
fi

try_load_all() {
    for ko in $CANDIDATES; do
        echo "Trying: $ko"
        if insmod "$ko"; then
            echo "Loaded $ko"
            dmesg | grep "$MODULE_NAME" | tail -n 10
            return 0
        fi
    done
    return 1
}

if try_load_all; then
    exit 0
fi

# If vendor USB modules were still initializing, wait briefly for boot_completed and retry once.
if [ "$(getprop sys.boot_completed)" != "1" ]; then
    echo "Initial insmod failed before boot_completed; waiting up to 20s to retry..."
    i=0
    while [ "$i" -lt 20 ]; do
        [ "$(getprop sys.boot_completed)" = "1" ] && break
        sleep 1
        i=$((i + 1))
    done
    if try_load_all; then
        exit 0
    fi
fi

echo "ERROR: failed to load any candidate module for $KVER"
dmesg | grep -iE "$MODULE_NAME|vermagic|modversions|Unknown symbol|disagrees about version" | tail -n 30
exit 1
