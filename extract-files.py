#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).absolute().parents[3] / "tools/extract-utils"))

from extract_utils.fixups_lib import lib_fixups
from extract_utils.main import ExtractUtils, ExtractUtilsModule


def odm_xml_parser(library, partition):
    return f"{library}_odm" if partition == "odm" else library


def mist_vendor_library(library, partition):
    return f"{library}_mist" if partition in {"odm", "vendor"} else library


module = ExtractUtilsModule(
    "mist",
    "xiaomi",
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
            "android.hardware.graphics.allocator-V2-ndk",
            "android.hardware.graphics.composer3-V3-ndk",
            "android.media.audio.common.types-V2-ndk",
            "libaudio_aidl_conversion_common_ndk",
            "libaudioserviceexampleimpl",
            "libbluetooth_audio_session",
            "libbluetooth_audio_session_aidl",
            "libcamera2ndk_vendor",
            "libgralloctypes",
            "libgui",
            "libsensorndkbridge",
            "libui",
        ): mist_vendor_library,
    },
    namespace_imports=[
        "hardware/qcom-caf/wlan",
        "vendor/qcom/opensource/dataservices",
    ],
)

if __name__ == "__main__":
    ExtractUtils.device(module).run()
