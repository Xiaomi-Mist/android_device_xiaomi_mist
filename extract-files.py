#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).absolute().parents[3] / "tools/extract-utils"))

from extract_utils.fixups_lib import lib_fixups
from extract_utils.main import ExtractUtils, ExtractUtilsModule


def odm_xml_parser(library, partition):
    return f"{library}_odm" if partition == "odm" else library


def mist_sensor_library(library, partition):
    return f"{library}_mist" if partition in {"odm", "vendor"} else library


module = ExtractUtilsModule(
    "mist",
    "xiaomi",
    lib_fixups={
        **lib_fixups,
        "libmiXmlParser": odm_xml_parser,
        ("android.frameworks.sensorservice-V1-ndk", "libsensorndkbridge"): mist_sensor_library,
    },
    namespace_imports=[
        "hardware/qcom-caf/wlan",
        "vendor/qcom/opensource/dataservices",
    ],
)

if __name__ == "__main__":
    ExtractUtils.device(module).run()
