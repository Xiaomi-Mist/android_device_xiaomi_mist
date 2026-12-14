# Redmi Note 17 5G (mist)

LineageOS 24.0 device configuration for the SM4450 Global model. The primary
firmware is the verified HyperOS 4 full OTA
`17OS4.0.261119.210009701.QCPEGL.S`.

Use `lineage-mist.xml` as a local manifest to obtain the three mist trees.
Extract the OTA's logical filesystems and stage the pinned QTEEConnector
listener below, then pass the stock dump to `device/xiaomi/mist/extract-files.py`.
Follow the kernel repository's instructions to stage the stock kernel and
matching module set before building.

The listener comes from the working Mist 23.2 vendor tree. Stage it once from
the root of the LineageOS checkout. The extractor preserves and checks this
pinned file on subsequent extractions.

```sh
(
    set -e
    listener=vendor/xiaomi/mist/proprietary/vendor/lib64/libQTEEConnector_listener.so
    download=$(mktemp)
    trap 'rm "$download"' EXIT
    curl --fail --location --silent --show-error \
        https://raw.githubusercontent.com/nobodyAtall-dev/android_vendor_xiaomi_mist/c015fb683b2ceceb766510e652e3ce6b64beb7dc/proprietary/vendor/lib64/libQTEEConnector_listener.so \
        --output "$download"
    printf '%s  %s\n' b16125eb5786280a1572216b62ef5f3c984564df9dcb43bf19d9ff85ac356385 "$download" | sha256sum -c -
    install -D -m 0644 "$download" "$listener"
)
```

Recovery carries forward the touch, USB, sideload, and `RGBX_8888`
configuration from the LineageOS 23.2 mist recovery tree at
`43a9a7c5818154903667384b725fc2cfcd67f8f3`.

Debug builds keep the current and preceding Android boot captures in
`/metadata/mist-logs`. The recorder starts before userdata mount, preserves
early kernel and logcat output, and periodically saves recent logs and boot
service state. If the phone stays on the Mi logo, reboot directly to Lineage
Recovery and enable ADB so the capture can be pulled before another Android
boot. The recorder depends on `/metadata` and second-stage init. Failures before
that point still require pstore or first-stage diagnostics.
