#!/system/bin/sh
# SPDX-License-Identifier: Apache-2.0

set -eu
umask 077
PATH=/system/bin

logs=/metadata/mist-logs
current=$logs/current
previous=$logs/previous

metadata_mounted=false
while read -r source mountpoint type rest; do
    if [ "$mountpoint" = /metadata ] && [ "$type" = f2fs ]; then
        metadata_mounted=true
        break
    fi
done </proc/mounts
"$metadata_mounted" || exit 1
read -r boot_id </proc/sys/kernel/random/boot_id
[ -n "$boot_id" ] || exit 1

# Keep the preceding boot and never rotate twice during the same boot.
if [ -f "$current/boot-id" ] && [ "$(cat "$current/boot-id")" = "$boot_id" ]; then
    exit 0
fi
if [ -d "$current" ]; then
    rm -rf "$previous"
    mv "$current" "$previous"
    fsync "$logs"
fi
mkdir "$current"
printf '%s\n' "$boot_id" >"$current/boot-id"
fsync "$current/boot-id" "$current" "$logs"

# Keep the first kernel messages even if later retries fill the kernel ring.
dmesg -S 2>"$current/dmesg-first-error.txt" | head -c 524288 >"$current/kernel-first.txt"
fsync "$current/kernel-first.txt"

first_logger=
rolling_logger=
start_logcat() {
    # Wait for logd without delaying kernel and service-state capture.
    [ "$(getprop logd.ready)" = true ] || return 0
    if [ -z "$first_logger" ]; then
        (
            ulimit -f 2048
            exec logcat -b main -b system -b crash -v threadtime -v monotonic -v usec \
                -f "$current/android-first.txt" '*:I'
        ) 2>"$current/logcat-first-error.txt" &
        first_logger=$!
    fi
    if [ -z "$rolling_logger" ] || ! kill -0 "$rolling_logger" 2>/dev/null; then
        logcat -b main -b system -b crash -v threadtime -v monotonic -v usec \
            -f "$current/android-latest.txt" -r 256 -n 3 '*:W' audioadsprpcd:S \
            init:I keystore2:I vold:I servicemanager:I hwservicemanager:I \
            SurfaceFlinger:I BootAnimation:I 2>"$current/logcat-error.txt" &
        rolling_logger=$!
    fi
}

stop_logcat() {
    for child in "$first_logger" "$rolling_logger"; do
        if [ -n "$child" ]; then
            kill "$child" 2>/dev/null || true
            wait "$child" 2>/dev/null || true
        fi
    done
}
trap stop_logcat EXIT

save_state() {
    {
        read -r uptime unused </proc/uptime
        printf 'uptime=%s\n' "$uptime"
        for prop in ro.build.fingerprint ro.boot.slot_suffix \
            logd.ready init.svc.logd ro.boottime.vendor.qseecomd ro.boottime.vendor.keymint-qti \
            init.svc.keystore2 init.svc.vold ro.boottime.init.mount.data \
            init.svc.surfaceflinger ro.boottime.vendor.qti.hardware.display.composer \
            init.svc.bootanim service.bootanim.exit init.svc.zygote sys.boot_completed; do
            printf '%s=%s\n' "$prop" "$(getprop "$prop")"
        done
    } >"$current/state.next"
    mv -f "$current/state.next" "$current/state.txt"
    dmesg -S 2>"$current/dmesg-error.txt" | tail -c 524288 >"$current/kernel.next"
    mv -f "$current/kernel.next" "$current/kernel-latest.txt"
    for file in "$current"/*.txt "$current"/android-latest.txt.[1-3]; do
        # logcat may rotate a file between the lookup and fsync.
        [ ! -f "$file" ] || fsync "$file" 2>/dev/null || true
    done
    fsync "$current"
}

# A forced reboot may provide no shutdown callback. Flush throughout the hang,
# with fixed-size files so an unattended hang cannot fill /metadata.
boot_finished() {
    [ "$(getprop sys.boot_completed)" = 1 ] &&
        [ "$(getprop init.svc.surfaceflinger)" = running ] &&
        [ "$(getprop service.bootanim.exit)" = 1 ]
}

samples=0
while ! boot_finished; do
    start_logcat
    save_state
    # Recovery inspects F2FS read-only with roll-forward disabled.
    if [ "$((samples % 4))" -eq 0 ]; then
        sync
    fi
    samples=$((samples + 1))
    sleep 3
done
stop_logcat
trap - EXIT
save_state
sync
