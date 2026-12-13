#!/vendor/bin/sh
# SPDX-License-Identifier: Apache-2.0

load_modules() {
    modules_dir="$1"
    if [ ! -r "$modules_dir/modules.load" ]; then
        echo "Missing module load list for $modules_dir" >&2
        return 1
    fi
    set --
    while IFS= read -r module; do
        [ -n "$module" ] && set -- "$@" "$module"
    done < "$modules_dir/modules.load"
    [ "$#" -eq 0 ] || /vendor/bin/modprobe -b -a -d "$modules_dir" "$@"
}

status=0
load_modules /system_dlkm/lib/modules || status=1
load_modules /vendor_dlkm/lib/modules || status=1
exit "$status"
