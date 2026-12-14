#!/vendor/bin/sh
# SPDX-License-Identifier: Apache-2.0

set -eu
umask 027
PATH=/vendor/bin

# QCRIL reads the active slot's carrier profiles from /data. Mist ships the
# HW and SW indexes and digests, but no verinfo/ver_info.txt on the modem.
configs=/vendor/firmware_mnt/image/modem_pr/mcfg/configs
cd /data/vendor/modem_config
for kind in hw sw; do
    name=mcfg_$kind
    digest=mbn_$kind.dig
    index=mbn_$kind.txt
    src=$configs/$name
    [ -s "$src/$digest" ] && [ -s "$src/$index" ] || exit 1
    if cmp -s "$src/$digest" "$name/$digest" && cmp -s "$src/$index" "$name/$index"; then
        continue
    fi

    # Publish only complete directories. A failed copy leaves the old set
    # untouched and the completion flag clear until the next boot.
    rm -rf ".$name.next"
    cp -R "$src" ".$name.next"
    chmod -R u+w ".$name.next"
    rm -rf ".$name.old"
    if [ -d "$name" ]; then
        mv "$name" ".$name.old"
    fi
    mv ".$name.next" "$name"
    rm -rf ".$name.old"
done
setprop ro.vendor.ril.mbn_copy_completed 1
