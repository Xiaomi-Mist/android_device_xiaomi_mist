# Redmi Note 17 5G (mist)

LineageOS 24.0 device configuration for the SM4450 Global model. The primary
firmware is the verified HyperOS 4 full OTA
`17OS4.0.261119.210009701.QCPEGL.S`.

Use `lineage-mist.xml` as a local manifest to obtain the three mist trees.
Extract the OTA's logical filesystems, then pass the stock dump to
`device/xiaomi/mist/extract-files.py`. Follow the kernel repository's
instructions to stage the stock kernel and matching module set before building.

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
