#!/system/bin/sh
# Run only from the dedicated Advanced action. No persistent flags.
set -u
fail() { echo "Clean install: $*" >&2; exit 1; }
slot=$(getprop ro.boot.slot_suffix)
case "$slot" in _a|_b) ;; *) fail "Unknown slot." ;; esac
[ "$slot" = "$1" ] || fail "Slot changed. Reboot recovery first."
[ "$(getprop ro.boot.verifiedbootstate)" = orange ] &&
    [ "$(getprop ro.boot.vbmeta.device_state)" != locked ] || fail "Unlocked bootloader required."
[ "$(bootctl get-snapshot-merge-status)" = none ] || fail "Finish the OTA first."
command -v mke2fs >/dev/null || fail "Missing mke2fs."
super=$(readlink -f /dev/block/by-name/super) || fail "Missing super."
[ -b "$super" ] || fail "No physical super device."
check() {
    name=$1$slot
    dev=$(readlink -f "/dev/block/mapper/$name") || fail "Missing $name."
    case "$dev" in /dev/block/dm-*) ;; *) fail "Unexpected mapper for $name." ;; esac
    sys=/sys/block/${dev##*/}
    [ -b "$dev" ] && [ "$(cat "$sys/dm/name")" = "$name" ] || fail "Wrong device for $name."
    set -- "$sys"/slaves/*
    [ "$#" = 1 ] && [ -e "$1" ] && [ "${1##*/}" = "${super##*/}" ] || fail "Unexpected backing for $name."
    for h in "$sys"/holders/*; do [ ! -e "$h" ] || fail "$name is in use."; done
    number=$(cat "$sys/dev") || fail "No device number."
    awk -v n="$number" '$3 == n {exit 1}' /proc/self/mountinfo || fail "Unmount $name first."
    ro=$(blockdev --getro "$dev") || fail "Cannot check $name."
    case "$ro" in 0|1) ;; *) fail "Unknown read-only state." ;; esac
}
for part in system system_ext product; do check "$part"; done
case "$2" in check) exit 0 ;; erase) ;; *) fail "Invalid operation." ;; esac
restore() {
    if [ "$ro" = 1 ]; then blockdev --setro "$dev" || fail "Cannot restore read-only mode."; fi
}
for part in system system_ext product; do
    check "$part"
    echo "Formatting $name"
    trap restore EXIT
    blockdev --setrw "$dev" || fail "Cannot write $name."
    mke2fs -q -F -t ext4 -b 4096 -m 0 "$dev" || fail "Failed to format $name."
    sync
    trap - EXIT
    restore
done
