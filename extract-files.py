#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).absolute().parents[3] / "tools/extract-utils"))

from extract_utils.fixups_blob import blob_fixup
from extract_utils.fixups_lib import lib_fixups
from extract_utils.main import ExtractUtils, ExtractUtilsModule

from ims_compat import patch_ims_apk


def odm_xml_parser(library, partition):
    return f"{library}_odm" if partition == "odm" else library


def private_library_dependencies(*libraries):
    fixup = blob_fixup()
    for library in libraries:
        fixup.replace_needed(f"{library}.so", f"{library}_mist.so")
    return fixup


# Keep the stock and platform versions at separate vendor install paths.
# Retarget ELF dependencies, init service paths, and dynamically loaded effects.
def fix_ims_apk(_context, _file, file_path, *, tmp_dir=None):
    patch_ims_apk(Path(file_path))


blob_fixups = {
    # Lineage's 4 s / 8 s debounce timers must fit in the retained lux history.
    "product/etc/displayconfig/display_id_4630947209283464321.xml": blob_fixup().regex_replace(
        r"<ambientLightHorizonLong>3000</ambientLightHorizonLong>",
        "<ambientLightHorizonLong>10000</ambientLightHorizonLong>",
    ),
    "system_ext/priv-app/ims/ims.apk": blob_fixup().call(fix_ims_apk, need_tmp_dir=False),
    # Mist's kernel publishes the CPU hotplug event under kernel_kobj.
    "vendor/etc/perf/commonsysnodesconfigs.xml": blob_fixup().regex_replace(
        r"(Idx=\"0x3\" Node=\")/sys/module/msm_performance/events/cpu_hotplug",
        r"\g<1>/sys/kernel/msm_performance/events/cpu_hotplug",
    ),
    # The optional MIUI camera VM tuning script has no Lineage init domain.
    "vendor/etc/init/vendor.qti.camera.provider-service_64.rc": blob_fixup().regex_replace(
        r"(?m)^on property:vendor\.camera\.vm\.status=\*\n"
        r"    exec u:r:vendor_qti_init_shell:s0 -- /vendor/bin/init\.qti\.cam\.perfopt\.sh\n",
        "",
    ),
    "vendor/lib64/hw/anc.hal.so": private_library_dependencies("libdmabufheap"),
    # The vendor LLNDK stub exports these names without LIBNATIVEWINDOW versions.
    "vendor/lib64/libMiPhotoFilter.so": blob_fixup()
    .clear_symbol_version("AHardwareBuffer_allocate")
    .clear_symbol_version("AHardwareBuffer_describe")
    .clear_symbol_version("AHardwareBuffer_isSupported")
    .clear_symbol_version("AHardwareBuffer_lockPlanes")
    .clear_symbol_version("AHardwareBuffer_release")
    .clear_symbol_version("AHardwareBuffer_unlock"),
    "vendor/lib64/libarcsoft_beautyshot.so": blob_fixup()
    .clear_symbol_version("AHardwareBuffer_allocate")
    .clear_symbol_version("AHardwareBuffer_describe")
    .clear_symbol_version("AHardwareBuffer_lock")
    .clear_symbol_version("AHardwareBuffer_release")
    .clear_symbol_version("AHardwareBuffer_unlock"),
    # These stock callers use the 776-byte XMLDocument layout. The platform
    # constructor writes 880 bytes, corrupting the display parser's stack.
    (
        "vendor/bin/hw/audiohalservice.qti",
        "vendor/lib64/hw/libaudioeffecthal.qti.so",
        "vendor/lib64/libaudiocloudctrl.so",
        "vendor/lib64/liblearningmodule.so",
        "vendor/lib64/libsnapdragoncolor-manager.so",
    ): private_library_dependencies("libtinyxml2"),
    "vendor/lib64/libdpps.so": private_library_dependencies(
        "android.frameworks.sensorservice-V1-ndk",
        "libtinyxml2",
    ),
    (
        "vendor/lib64/libmifpext_fod.so",
        "vendor/lib64/libsensorndkbridge_mist.so",
    ): private_library_dependencies("android.frameworks.sensorservice-V1-ndk"),
    "odm/bin/hw/vendor.xiaomi.sensor.citsensorservice.aidl": private_library_dependencies(
        "libtinyxml2",
        "android.frameworks.sensorservice-V1-ndk",
        "android.hardware.graphics.allocator-V2-ndk",
        "android.hardware.graphics.common-V5-ndk",
        "libui",
        "vendor.qti.hardware.display.config-V1-ndk",
    ),
    "vendor/lib64/libCB.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "libgralloctypes",
    ),
    "vendor/lib64/sensors.ssc.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
    ),
    "vendor/lib64/libqtigefar.so": private_library_dependencies(
        "android.hardware.audio.core-V1-ndk",
        "android.media.audio.common.types-V2-ndk",
    ),
    "vendor/lib64/android.hardware.audio.common-V2-ndk_mist.so": private_library_dependencies(
        "android.media.audio.common.types-V2-ndk",
    ),
    "vendor/lib64/android.hardware.audio.core-V1-ndk_mist.so": private_library_dependencies(
        "android.hardware.audio.common-V2-ndk",
        "android.hardware.audio.core.sounddose-V1-ndk",
        "android.hardware.audio.effect-V1-ndk",
        "android.media.audio.common.types-V2-ndk",
    ),
    "vendor/lib64/android.hardware.audio.effect-V1-ndk_mist.so": private_library_dependencies(
        "android.hardware.audio.common-V2-ndk",
        "android.media.audio.common.types-V2-ndk",
    ),
    "vendor/lib64/hw/libaudiocorehal.qti.so": private_library_dependencies(
        "android.hardware.audio.core.sounddose-V1-ndk",
        "libaudioserviceexampleimpl",
    ),
    "vendor/lib64/libaudioserviceexampleimpl_mist.so": private_library_dependencies(
        "android.hardware.bluetooth.audio-impl",
        "libaudio_aidl_conversion_common_ndk",
        "libaudioutils",
        "libbluetooth_audio_session_aidl",
    ),
    "vendor/lib64/vendor.qti.hardware.camera.postproc@1.0-service-impl.so": private_library_dependencies(
        "android.hardware.camera.common-V2-ndk",
        "android.hardware.camera.device-V1-ndk",
        "android.hardware.graphics.allocator-V2-ndk",
        "libgralloctypes",
        "libui",
    ),
    "vendor/lib64/android.hardware.camera.provider-V1-ndk_mist.so": private_library_dependencies(
        "android.hardware.camera.device-V1-ndk",
    ),
    (
        "vendor/bin/hw/vendor.qti.camera.provider-service_64",
        "vendor/lib64/camx.device-impl.so",
        "vendor/lib64/camx.provider-impl.so",
    ): private_library_dependencies(
        "libtinyxml2",
        "android.hardware.camera.device-V1-ndk",
        "android.hardware.camera.provider-V1-ndk",
        "libgralloctypes",
        "libui",
    ),
    "vendor/lib64/hw/libqtigatekeeper.so": private_library_dependencies(
        "android.hardware.gatekeeper-V1-ndk",
    ),
    "vendor/lib64/libops.so": private_library_dependencies(
        "vendor.qti.hardware.display.config-V7-ndk",
    ),
    "vendor/lib64/hw/vulkan.adreno.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
    ),
    "vendor/bin/hw/vendor.qti.hardware.display.composer-service": private_library_dependencies(
        "libtinyxml2",
        "android.hardware.graphics.allocator-V2-ndk",
        "android.hardware.graphics.composer3-V3-ndk",
        "libgralloctypes",
        "libui",
        "vendor.qti.hardware.display.composer3-V1-ndk",
        "vendor.qti.hardware.display.config-V7-ndk",
        "vendor.qti.hardware.display.demura-V1-ndk",
    ),
    (
        "vendor/bin/hw/vendor.qti.hardware.display.allocator-service",
        "vendor/lib64/egl/eglSubDriverAndroid.so",
        "vendor/lib64/hw/android.hardware.graphics.mapper@4.0-impl-qti-display.so",
        "vendor/lib64/hw/com.qti.chi.override.so",
        "vendor/lib64/hw/mapper.qti.so",
        "vendor/lib64/libgrallocutils.so",
        "vendor/lib64/libmapperutils.so",
    ): private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "libgralloctypes",
    ),
    "vendor/lib64/libui_mist.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "android.hardware.graphics.common-V5-ndk",
        "libgralloctypes",
    ),
    (
        "vendor/lib64/android.hardware.camera.device-V1-ndk_mist.so",
        "vendor/lib64/android.hardware.graphics.allocator-V2-ndk_mist.so",
        "vendor/lib64/android.hardware.graphics.composer3-V3-ndk_mist.so",
        "vendor/lib64/libgralloctypes_mist.so",
        "vendor/lib64/libqcodec2_core.so",
    ): private_library_dependencies("android.hardware.graphics.common-V5-ndk"),
    "vendor/lib64/camera/components/com.qti.node.dewarp.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "libgralloctypes",
        "libui",
    ),
    "vendor/lib64/libcamximageformatutils.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "libgralloctypes",
        "vendor.qti.hardware.display.config-V2-ndk",
    ).add_needed("libcamxexternalformatutils.so"),
    "vendor/lib64/libqcodec2_utils.so": private_library_dependencies(
        "android.hardware.graphics.allocator-V2-ndk",
        "vendor.qti.hardware.display.config-V5-ndk",
    ),
    "vendor/lib64/vendor.qti.hardware.display.composer3-V1-ndk_mist.so": private_library_dependencies(
        "android.hardware.graphics.composer3-V3-ndk",
    ),
    (
        "vendor/lib64/android.hardware.audio.core.sounddose-V1-ndk_mist.so",
        "vendor/lib64/hw/libsoundtriggerhal.qti.so",
    ): private_library_dependencies("android.media.audio.common.types-V2-ndk"),
    "vendor/lib64/soundfx/libbundleaidl_mist.so": private_library_dependencies(
        "libaudio_aidl_conversion_common_ndk",
    ),
    (
        "vendor/lib64/hw/android.hardware.bluetooth.audio_sw.so",
        "vendor/lib64/hw/libaudiocorehal.default.so",
    ): private_library_dependencies("libaudioserviceexampleimpl"),
    "vendor/lib64/hw/android.hardware.bluetooth.audio@2.0-impl_mist.so": private_library_dependencies(
        "libbluetooth_audio_session",
    ),
    (
        "vendor/lib64/android.hardware.bluetooth.audio-impl_mist.so",
        "vendor/lib64/libbluetooth_audio_session_mist.so",
    ): private_library_dependencies("libbluetooth_audio_session_aidl"),
    "vendor/lib64/libmiface.so": private_library_dependencies(
        "libcamera2ndk_vendor",
        "libui",
    ),
    (
        "vendor/lib64/libgralloc.qti.so",
        "vendor/lib64/libgralloccore.so",
        "vendor/lib64/libqdMetaData.so",
        "vendor/lib64/libqdutils.so",
    ): private_library_dependencies("libgralloctypes"),
    "vendor/lib64/libgui_mist.so": private_library_dependencies(
        "android.hardware.graphics.common-V5-ndk",
        "libgralloctypes",
        "libui",
    ),
    (
        "vendor/bin/displayfeature",
        "vendor/lib64/libdisplayfeature.so",
        "vendor/lib64/libdisplayfeatureservice.so",
    ): private_library_dependencies("libgui"),
    "vendor/lib64/hw/displayfeature.default.so": private_library_dependencies(
        "libtinyxml2",
        "libgui",
        "vendor.qti.hardware.display.color-V1-ndk",
        "vendor.qti.hardware.display.postproc-V1-ndk",
    ),
    "vendor/bin/slim_daemon": private_library_dependencies(
        "libsensorndkbridge",
    ),
    (
        "vendor/lib64/camera/components/com.qti.node.arcskinbeautifier.so",
        "vendor/lib64/camera/components/com.qti.node.mirror.so",
        "vendor/lib64/libgpu_tonemapper.so",
    ): private_library_dependencies("libui"),
    "vendor/bin/ppd": private_library_dependencies(
        "vendor.qti.hardware.display.color-V1-ndk",
    ),
    "vendor/bin/hw/vendor.qti.hardware.display.color-service": private_library_dependencies(
        "vendor.qti.hardware.display.color-V1-ndk",
        "vendor.qti.hardware.display.postproc-V1-ndk",
    ),
    "vendor/lib64/libqti-perfd.so": private_library_dependencies(
        "vendor.qti.hardware.display.config-V5-ndk",
    ),
    (
        "vendor/bin/hw/vendor.qti.hardware.display.demura-service",
        "vendor/lib64/libfilefinder.so",
    ): private_library_dependencies("vendor.qti.hardware.display.demura-V1-ndk"),
    "vendor/etc/init/android.hardware.sensors-service-multihal.rc": blob_fixup().regex_replace(
        re.escape("/vendor/bin/hw/android.hardware.sensors-service.multihal") + r"(?=\s|$)",
        "/vendor/bin/hw/android.hardware.sensors-service.multihal_mist",
    ),
    "vendor/etc/init/android.hardware.thermal-service.qti.rc": blob_fixup().regex_replace(
        re.escape("/vendor/bin/hw/android.hardware.thermal-service.qti") + r"(?=\s|$)",
        "/vendor/bin/hw/android.hardware.thermal-service.qti_mist",
    ),
    "vendor/etc/init/android.hardware.usb-service.qti.rc": blob_fixup().regex_replace(
        re.escape("/vendor/bin/hw/android.hardware.usb-service.qti") + r"(?=\s|$)",
        "/vendor/bin/hw/android.hardware.usb-service.qti_mist",
    ),
    "vendor/etc/init/android.hardware.wifi-service.rc": blob_fixup().regex_replace(
        re.escape("/vendor/bin/hw/android.hardware.wifi-service") + r"(?=\s|$)",
        "/vendor/bin/hw/android.hardware.wifi-service_mist",
    ),
    # Use the device model without invoking the stock USB shell domain.
    "vendor/etc/init/hw/init.qcom.usb.rc": blob_fixup().regex_replace(
        r"(?m)^    exec u:r:vendor_qti_init_shell:s0(?: - system usb)? -- /vendor/bin/init\.qcom\.usb\.sh$",
        "    setprop vendor.usb.product_string ${ro.product.model}",
    ),
    # The transient LED trigger creates the controls opened once by the vibrator HAL.
    "vendor/etc/init/vendor.qti.hardware.vibrator.service.rc": blob_fixup().regex_replace(
        r'(?m)^on late-init\n    write /sys/class/leds/vibrator/trigger "transient"$',
        """on post-fs-data
    wait /sys/class/leds/vibrator/trigger 5
    write /sys/class/leds/vibrator/trigger transient
    chown system system /sys/class/leds/vibrator/trigger
    chown system system /sys/class/leds/vibrator/activate
    chown system system /sys/class/leds/vibrator/brightness
    chown system system /sys/class/leds/vibrator/duration
    chown system system /sys/class/leds/vibrator/state""",
    ),
    # Make the stock service UIDs explicit for Android's init verifier.
    "vendor/etc/init/qms.rc": blob_fixup().regex_replace(
        r"(?m)^(service vendor\.qms /vendor/bin/qms)$",
        r"\1\n    user root",
    ),
    "vendor/etc/init/fingerprint-odm.rc": blob_fixup().regex_replace(
        re.escape("android.hardware.biometrics.fingerprint.IFingerprint/virtual"),
        "android.hardware.biometrics.fingerprint.IFingerprint/default",
    ),
    # Stock creates this directory in the separate ipacm-diag service.
    "vendor/etc/init/ipacm.rc": blob_fixup().regex_replace(
        r"(?m)^on post-fs-data$",
        "on post-fs-data\n    mkdir /data/vendor/ipa 0770 radio radio",
    ),
    "vendor/etc/init/init.mi_thermald.rc": blob_fixup().regex_replace(
        r"chmod 0666 /sys/class/thermal/thermal_message/temp_state",
        "chmod 0664 /sys/class/thermal/thermal_message/temp_state",
    ),
    "vendor/etc/init/vendor.dpmd.rc": blob_fixup().regex_replace(
        r"(?m)^(service vendor\.dpmd /vendor/bin/vendor\.dpmd\n    class late_start)$",
        r"\1\n    user root",
    ),
    "odm/etc/init/vendor.xiaomi.hw.touchfeature-service.rc": blob_fixup().regex_replace(
        r"(?m)^(service touch-kmsg-init-sh [^\n]+\n    class main)$",
        r"\1\n    user root",
    ),
    "vendor/etc/init/vendor.xiaomi.hardware.displayfeature_aidl-service.rc": blob_fixup().regex_replace(
        r"(?m)^(service svi_on [^\n]+\n    class main)$",
        r"\1\n    user root",
    ),
    # Both interfaces use the platform template plus their respective stock overlays.
    (
        "vendor/etc/wifi/p2p_supplicant_overlay.conf",
        "vendor/etc/wifi/wpa_supplicant_overlay.conf",
    ): blob_fixup().add_line_if_missing("bss_no_flush_when_down=1"),
    (
        "vendor/etc/audio/sku_parrot/audio_effects_config.xml",
        "vendor/etc/audio/sku_parrot/audio_effects_config_stub.xml",
        "vendor/etc/audio/sku_parrotlite/audio_effects_config.xml",
        "vendor/etc/audio/sku_parrotlite/audio_effects_config_stub.xml",
        "vendor/etc/audio/sku_ravelin/audio_effects_config.xml",
        "vendor/etc/audio/sku_ravelin/audio_effects_config_stub.xml",
    ): blob_fixup().regex_replace(
        r'path="('
        + "|".join((
            "libbundleaidl",
            "libdownmixaidl",
            "libdynamicsprocessingaidl",
            "libloudnessenhanceraidl",
            "libreverbaidl",
            "libvisualizeraidl",
        ))
        + r')\.so"',
        r'path="\1_mist.so"',
    ),
}


module = ExtractUtilsModule(
    "mist",
    "xiaomi",
    blob_fixups=blob_fixups,
    lib_fixups={**lib_fixups, "libmiXmlParser": odm_xml_parser},
    namespace_imports=[
        "hardware/qcom-caf/wlan",
        "vendor/qcom/opensource/dataservices",
    ],
)

if __name__ == "__main__":
    ExtractUtils.device(module).run()
