#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).absolute().parents[3] / "tools/extract-utils"))

from extract_utils.fixups_blob import blob_fixup
from extract_utils.fixups_lib import lib_fixups
from extract_utils.main import ExtractUtils, ExtractUtilsModule


def odm_xml_parser(library, partition):
    return f"{library}_odm" if partition == "odm" else library


def mist_vendor_library(library, partition):
    return f"{library}_mist" if partition in {"odm", "vendor"} else library


def private_library_dependencies(*libraries):
    fixup = blob_fixup()
    for library in libraries:
        fixup.replace_needed(f"{library}.so", f"{library}_mist.so")
    return fixup


# Soong also installs the platform versions of these shared libraries. Give the
# stock copies private SONAMEs and retarget their stock ELF consumers.
blob_fixups = {
    "vendor/lib64/hw/vulkan.adreno.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk"
    ),
    (
        "vendor/bin/hw/vendor.qti.hardware.display.allocator-service",
        "vendor/lib64/egl/eglSubDriverAndroid.so",
        "vendor/lib64/hw/android.hardware.graphics.mapper@4.0-impl-qti-display.so",
        "vendor/lib64/hw/com.qti.chi.override.so",
        "vendor/lib64/hw/mapper.qti.so",
        "vendor/lib64/libcamximageformatutils.so",
        "vendor/lib64/libgrallocutils.so",
        "vendor/lib64/libmapperutils.so",
        "vendor/lib64/libui_mist.so",
    ): private_library_dependencies("android.hardware.graphics.allocator-V2-ndk", "libgralloctypes"),
    (
        "vendor/bin/hw/vendor.qti.hardware.display.composer-service",
        "vendor/lib64/camera/components/com.qti.node.dewarp.so",
        "vendor/lib64/vendor.qti.hardware.camera.postproc@1.0-service-impl.so",
    ): private_library_dependencies("android.hardware.graphics.allocator-V2-ndk", "libgralloctypes", "libui"),
    "odm/bin/hw/vendor.xiaomi.sensor.citsensorservice.aidl": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk", "libui"
    ),
    (
        "vendor/lib64/android.hardware.audio.core.sounddose-V1-ndk.so",
        "vendor/lib64/hw/libsoundtriggerhal.qti.so",
    ): private_library_dependencies("android.media.audio.common.types-V2-ndk"),
    "vendor/lib64/hw/android.hardware.bluetooth.audio@2.0-impl.so": private_library_dependencies(
        "libbluetooth_audio_session"
    ),
    (
        "vendor/lib64/android.hardware.bluetooth.audio-impl.so",
        "vendor/lib64/libaudioserviceexampleimpl.so",
        "vendor/lib64/libbluetooth_audio_session_mist.so",
    ): private_library_dependencies("libbluetooth_audio_session_aidl"),
    (
        "vendor/lib64/libgralloc.qti.so",
        "vendor/lib64/libgralloccore.so",
        "vendor/lib64/libqdMetaData.so",
    ): private_library_dependencies("libgralloctypes"),
    (
        "vendor/bin/hw/vendor.qti.camera.provider-service_64",
        "vendor/lib64/camx.device-impl.so",
        "vendor/lib64/camx.provider-impl.so",
        "vendor/lib64/libgui.so",
    ): private_library_dependencies("libgralloctypes", "libui"),
    (
        "vendor/lib64/camera/components/com.qti.node.arcskinbeautifier.so",
        "vendor/lib64/camera/components/com.qti.node.mirror.so",
        "vendor/lib64/libgpu_tonemapper.so",
        "vendor/lib64/libmiface.so",
    ): private_library_dependencies("libui"),
}


module = ExtractUtilsModule(
    "mist",
    "xiaomi",
    blob_fixups=blob_fixups,
    lib_fixups={
        **lib_fixups,
        "libmiXmlParser": odm_xml_parser,
        (
            "android.frameworks.sensorservice-V1-ndk",
            "android.hardware.audio.core.sounddose-V1-ndk",
            "android.hardware.bluetooth.audio-impl",
            "android.hardware.bluetooth.audio@2.0-impl",
            "android.hardware.camera.common-V2-ndk",
            "android.hardware.camera.device-V1-ndk",
            "android.hardware.camera.provider-V1-ndk",
            "android.hardware.gatekeeper-V1-ndk",
            "android.hardware.graphics.composer3-V3-ndk",
            "libaudio_aidl_conversion_common_ndk",
            "libaudioserviceexampleimpl",
            "libcamera2ndk_vendor",
            "libgui",
            "libsensorndkbridge",
            "vendor.qti.hardware.display.color-V1-ndk",
            "vendor.qti.hardware.display.composer3-V1-ndk",
            "vendor.qti.hardware.display.config-V1-ndk",
            "vendor.qti.hardware.display.config-V2-ndk",
            "vendor.qti.hardware.display.config-V5-ndk",
            "vendor.qti.hardware.display.config-V7-ndk",
            "vendor.qti.hardware.display.demura-V1-ndk",
            "vendor.qti.hardware.display.postproc-V1-ndk",
        ): mist_vendor_library,
    },
    namespace_imports=[
        "hardware/qcom-caf/wlan",
        "vendor/qcom/opensource/dataservices",
    ],
)

if __name__ == "__main__":
    ExtractUtils.device(module).run()
