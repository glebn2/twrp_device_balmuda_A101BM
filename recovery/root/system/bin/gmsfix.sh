#!/system/bin/sh
# Explicit Advanced action only. Keep the APEX until all three files are durable.
set -u
fail() { echo "GApps: $*" >&2; exit 1; }
slot=$(getprop ro.boot.slot_suffix)
case "$slot" in _a|_b) ;; *) fail "Unknown boot slot." ;; esac
[ "$slot" = "$1" ] || fail "Slot changed. Reboot recovery first."
[ "$(getprop ro.boot.verifiedbootstate)" = orange ] &&
    [ "$(getprop ro.boot.vbmeta.device_state)" != locked ] || fail "Unlocked bootloader required."
[ "$(bootctl get-snapshot-merge-status)" = none ] || fail "Check pending OTA before changing product."
dev=/dev/block/mapper/product$slot
[ -b "$dev" ] || fail "Missing product$slot."
real=$(readlink -f "$dev") || fail "Cannot resolve product."
if grep -qE "^($dev|$real) | /product " /proc/mounts; then
    fail "Unmount Product first."
fi
W=/tmp/balmuda-gmsfix
mkdir "$W" || fail "Busy. Restart recovery."
P=$W/product
mounted=0
wasro=0
stage=
added=
cleanup() {
    rc=$?
    trap - EXIT
    if [ "$mounted" = 1 ]; then
        if [ "$rc" != 0 ] && [ -f "$apex" ]; then
            for f in $added; do rm -f "$P/$f"; done
        fi
        [ -z "$stage" ] || rm -rf "$stage"
        sync
        umount "$P" || { echo "Unmount failed. Reboot recovery."; exit 1; }
    fi
    if [ "$wasro" = 1 ]; then blockdev --setro "$dev" || rc=1; fi
    rm -rf "$W"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
mkdir "$P" "$W/x" || fail "Cannot prepare workspace."
apex=$P/apex/com.google.android.gmssystem.prodvic.apex
apk=priv-app/PrebuiltGmsCoreVic/PrebuiltGmsCoreVic.apk
permissions=etc/permissions/privapp_allowlist_com.google.android.gmssystem.xml
config=etc/sysconfig/preinstalled_packages_com.google.android.gmssystem.xml
mount -o ro "$dev" "$P" || fail "Cannot mount product$slot."
mounted=1
set -- "$P"/apex/com.google.android.gmssystem*.apex
if [ ! -f "$1" ]; then
    if [ -s "$P/$apk" ] && [ -s "$P/$permissions" ] && [ -s "$P/$config" ]; then
        echo "Play services already extracted. No changes."
        exit 0
    fi
    fail "No supported MindTheGapps APEX on product$slot."
fi
[ "$#" = 1 ] && [ "$1" = "$apex" ] && [ ! -L "$apex" ] || fail "Unexpected GMS APEX layout."
unzip -qo "$apex" apex_payload.img -d "$W" || fail "Cannot read APEX."
/system/bin/fsck.erofs --extract="$W/x" "$W/apex_payload.img" >/dev/null 2>&1 || fail "Cannot unpack EROFS."
set -- "$W"/x/priv-app/PrebuiltGmsCoreVic@*/PrebuiltGmsCoreVic.apk
[ "$#" = 1 ] && [ -s "$1" ] && [ ! -L "$1" ] || fail "Unexpected APK."
mv "${1%/*}" "$W/x/priv-app/PrebuiltGmsCoreVic" || fail "Cannot prepare APK."
need=8192
pending=
for f in "$apk" "$permissions" "$config"; do
    src=$W/x/$f
    [ -f "$src" ] && [ -s "$src" ] && [ ! -L "$src" ] || fail "Incomplete payload."
    for path in "${f%%/*}" "${f%/*}" "$f"; do
        [ ! -L "$P/$path" ] || fail "Unexpected link in product."
    done
    if [ -e "$P/$f" ]; then
        cmp -s "$src" "$P/$f" || fail "Existing $f differs. No changes."
    else
        pending="$pending $f"
        n=$(stat -c %s "$src") || fail "Cannot size payload."
        need=$((need + n/1024 + 1))
    fi
done
available=$(df -k "$P" | tail -1 | awk '{print $4}')
[ "$available" -ge "$need" ] || fail "Need $need KiB free on product. APEX kept."
umount "$P" || fail "Product busy."
mounted=0
wasro=$(blockdev --getro "$dev") || fail "Cannot check block device."
blockdev --setrw "$dev" || fail "Product is read-only."
mount -o rw "$dev" "$P" || fail "Cannot write product."
mounted=1
stage=$(mktemp -d "$P/.gmsfix.XXXXXX") || fail "Cannot stage files."
for f in $pending; do
    dir=$P/${f%/*}
    if [ ! -d "$dir" ]; then
        mkdir -m 755 "$dir" && chcon u:object_r:system_file:s0 "$dir" || fail "Cannot prepare $dir."
    fi
    tmp=$stage/${f##*/}
    cp "$W/x/$f" "$tmp" && chmod 644 "$tmp" &&
        chcon u:object_r:system_file:s0 "$tmp" &&
        cmp -s "$tmp" "$W/x/$f" || fail "Staging failed. APEX kept."
done
for f in $pending; do
    [ ! -e "$P/$f" ] && mv "$stage/${f##*/}" "$P/$f" || fail "Cannot install $f."
    added="$added $f"
done
sync || fail "Cannot sync product."
for f in "$apk" "$permissions" "$config"; do
    cmp -s "$W/x/$f" "$P/$f" || fail "Verification failed. APEX kept."
done
rm "$apex" || fail "Cannot remove APEX."
echo "Play services ready on product$slot."
