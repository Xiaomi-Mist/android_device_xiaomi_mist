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

# Never depend on a hard reset delivering a shutdown notification. Split each
# stream at exact byte offsets, leaving the open segment readable after a reset.
# Concatenate numbered segments in order, decompressing .gz files individually.
save_stream() {
    dir=$current/$1
    budget=$2
    keep=$3
    rm -f "$dir/pipe"
    seq=10000000
    for file in "$dir"/????????.*; do
        [ -f "$file" ] || continue
        number=${file##*/}
        seq=$((${number%%.*} + 1))
    done
    while :; do
        raw=$dir/$seq.txt
        dd bs=4096 iflag=count_bytes count=262144 status=none of="$raw"
        if [ ! -s "$raw" ]; then
            rm -f "$raw"
            return
        fi
        fsync "$raw" "$dir"
        # Keep a compact index independent of the rotating tail.
        if [ ! -f "$dir/events.txt" ] || [ "$(stat -c %s "$dir/events.txt")" -lt 131072 ]; then
            grep -aE 'mist-boot-log:|Service .* (exited|killed)|Fatal (signal|exception)|FATAL EXCEPTION|Signal Received:|Abort message:|Kernel panic|watchdog bite' \
                "$raw" >>"$dir/events.txt" || true
            fsync "$dir/events.txt"
        fi

        # Budget includes filesystem allocation. Keep the earliest compressed
        # history and roll only the tail when we run short of space.
        usage=$(du -sk "$dir")
        if [ ! -e "$dir/rolling" ] && [ "${usage%%[!0-9]*}" -lt "$budget" ] && \
                space_available && gzip -1c "$raw" >"$dir/next.gz"; then
            fsync "$dir/next.gz"
            mv "$dir/next.gz" "$dir/$seq.gz"
            fsync "$dir"
            rm "$raw"
        else
            rm -f "$dir/next.gz"
            if [ ! -e "$dir/rolling" ]; then
                echo "$seq" >"$dir/rolling"
                fsync "$dir/rolling"
            fi
            rm -f "$dir/$((seq - keep)).txt"
        fi
        fsync "$dir"
        seq=$((seq + 1))
    done
}

space_available() {
    set -- $(stat -f -c '%a %S' "$logs")
    [ "$#" -eq 2 ] && [ "$(($1 * $2))" -gt 4194304 ]
}

start_stream() {
    name=$1
    budget=$2
    keep=$3
    shift 3
    dir=$current/$name
    mkdir -p "$dir"
    rm -f "$dir/pipe"
    mkfifo "$dir/pipe"
    save_stream "$name" "$budget" "$keep" <"$dir/pipe" 2>"$dir/reader-error.txt" &
    reader=$!
    "$@" >"$dir/pipe" 2>"$dir/source-error.txt" &
    source_pid=$!
}

stop_stream() {
    kill "$1" 2>/dev/null || true
    wait "$1" 2>/dev/null || true
    # Closing the writer drains the pipe and seals the final partial segment.
    wait "$2" 2>/dev/null || true
}

kernel=
android=
stop_recording() {
    if [ -n "$android" ]; then stop_stream "$android" "$android_reader"; fi
    if [ -n "$kernel" ]; then stop_stream "$kernel" "$kernel_reader"; fi
}
trap stop_recording EXIT

start_recording() {
    if [ -z "$kernel" ] || ! kill -0 "$kernel" 2>/dev/null || ! kill -0 "$kernel_reader" 2>/dev/null; then
        if [ -n "$kernel" ]; then stop_stream "$kernel" "$kernel_reader"; fi
        start_stream kernel 1024 2 dmesg -w
        kernel=$source_pid
        kernel_reader=$reader
    fi
    [ "$(getprop logd.ready)" = true ] || return 0
    if [ -z "$android" ] || ! kill -0 "$android" 2>/dev/null || ! kill -0 "$android_reader" 2>/dev/null; then
        if [ -n "$android" ]; then stop_stream "$android" "$android_reader"; fi
        start_stream android 3072 4 logcat -b main -b system -b crash \
            -v threadtime -v monotonic -v usec '*:V'
        android=$source_pid
        android_reader=$reader
    fi
}

save_state() {
    {
        read -r uptime unused </proc/uptime
        printf 'uptime=%s\n' "$uptime"
        for prop in ro.build.fingerprint ro.boot.slot_suffix \
            dalvik.vm.heapsize dalvik.vm.heapgrowthlimit \
            ro.boot.product.vendor.sku ro.boottime.vendor.audio-hal-aidl ro.boottime.audioserver \
            logd.ready init.svc.logd ro.boottime.vendor.qseecomd ro.boottime.vendor.keymint-qti \
            init.svc.keystore2 init.svc.vold ro.boottime.init.mount.data \
            init.svc.surfaceflinger ro.boottime.vendor.qti.hardware.display.composer \
            ro.boottime.vendor.imsdaemon ro.boottime.vendor.qcrild ro.boottime.vendor.qcrild2 \
            ro.boottime.vendor.nicmd ro.boottime.vendor.ipacm ro.boottime.vendor.dpmd \
            init.svc.mi_thermald init.svc.cnss-daemon init.svc.wpa_supplicant \
            init.svc.bootanim service.bootanim.exit init.svc.zygote sys.boot_completed; do
            printf '%s=%s\n' "$prop" "$(getprop "$prop")"
        done
    } >"$current/state.next"
    fsync "$current/state.next"
    mv -f "$current/state.next" "$current/state.txt"
    for zone in /sys/class/thermal/thermal_zone*/type; do
        if [ -r "$zone" ] && read -r sensor <"$zone"; then
            printf '%s %s\n' "$zone" "$sensor"
        fi
    done >"$current/thermal.next"
    mv -f "$current/thermal.next" "$current/thermal.txt"
    # A segment may finish between glob expansion and fsync.
    for file in "$current"/*/*.txt; do
        [ ! -f "$file" ] || fsync "$file" 2>/dev/null || true
    done
    fsync "$current/thermal.txt" "$current"
}

boot_finished() {
    [ "$(getprop sys.boot_completed)" = 1 ] &&
        [ "$(getprop init.svc.surfaceflinger)" = running ] &&
        [ "$(getprop service.bootanim.exit)" = 1 ]
}

samples=0
# A framework crash can restart boot animation after BOOT_COMPLETED.
# Keep recording until the completed state persists for about 30 seconds.
stable_samples=0
while [ "$stable_samples" -lt 15 ]; do
    if boot_finished; then
        stable_samples=$((stable_samples + 1))
    else
        stable_samples=0
    fi
    # Stop before the two active segments can consume the filesystem reserve.
    if ! space_available; then
        echo "Low metadata space" >"$current/stopped.txt"
        break
    fi
    start_recording
    save_state
    # Recovery mounts F2FS read-only with roll-forward disabled.
    if [ "$((samples % 2))" -eq 0 ]; then
        sync
    fi
    samples=$((samples + 1))
    sleep 2
done
stop_recording
trap - EXIT
save_state
sync
