# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := device/xiaomi/mist

$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/vabc_features.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/generic_ramdisk.mk)
$(call inherit-product, hardware/qcom-caf/common/common.mk)

PRODUCT_SHIPPING_API_LEVEL := 36
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_VIRTUAL_AB_COMPRESSION_METHOD := lz4
PRODUCT_MAX_PAGE_SIZE_SUPPORTED := 4096
TARGET_USES_VULKAN := true

PRODUCT_SOONG_NAMESPACES += hardware/qcom-caf/bootctrl
PRODUCT_PACKAGES_DEBUG += mist_boot_log

PRODUCT_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay-no-rro
PRODUCT_ENFORCE_RRO_EXCLUDED_OVERLAYS += $(LOCAL_PATH)/overlay-no-rro

PRODUCT_PACKAGES += \
    MistFrameworkOverlay \
    MistSettingsOverlay \
    MistSystemUIOverlay \
    mist-fingerprint-lifecycle \
    mist_display_param_init \
    qtiaudiohalvendorextn \
    MistTelephonyOverlay \
    NfcNci \
    Tag \
    android.hardware.boot-service.qti \
    android.hardware.boot-service.qti.recovery \
    android.hardware.fastboot-service.example_recovery \
    android.hardware.health-service.qti \
    android.hardware.health-service.qti_recovery \
    vendor.lineage.health-service.default \
    audio.bluetooth.default \
    audio.r_submix.default \
    audio.usb.default \
    extphonelib \
    extphonelib.xml \
    fastbootd \
    firmware_wlanmdsp.otaupdate_symlink \
    hostapd \
    hwservicemanager \
    ims-ext-common \
    ims_ext_common.xml \
    mist_ims_surface_jni_symlink \
    mist_ims_media_jni_symlink \
    libcodec2_hidl_plugin \
    libwifi-hal-ctrl \
    mist-load-modules \
    mist-modem-config \
    mist_mixer_paths_ravelin_qrd \
    mist_pal_resource_config \
    mist_audio_effects_config \
    mist_audio_effects_stub_config \
    mist_cnss_board_data \
    mist_cnss_regdb \
    mist_wlan_adrastea_config \
    qti-telephony-hidl-wrapper \
    qti-telephony-utils \
    qti_telephony_hidl_wrapper.xml \
    qti_telephony_utils.xml \
    update_engine \
    update_engine_sideload \
    update_verifier \
    vendor_bt_firmware_mountpoint \
    vendor_dsp_mountpoint \
    vendor_firmware_mnt_mountpoint \
    vndservicemanager \
    wpa_supplicant \
    wpa_supplicant.conf

# Select the Ravelin audio policy when bootconfig supplies no vendor SKU.
PRODUCT_VENDOR_PROPERTIES += ro.boot.product.vendor.sku?=ravelin

PRODUCT_SYSTEM_PROPERTIES += \
    dalvik.vm.heapstartsize=8m \
    dalvik.vm.heapsize=512m \
    dalvik.vm.heapgrowthlimit=256m \
    dalvik.vm.heaptargetutilization=0.75 \
    dalvik.vm.heapminfree=2m \
    dalvik.vm.heapmaxfree=8m \
    ro.fastbootd.available=true \
    ro.opengles.version=196610

# Match stock radio slot selection and the 5G-capable network default.
PRODUCT_SYSTEM_EXT_PROPERTIES += ro.telephony.sim_slots.count=2
PRODUCT_SYSTEM_PROPERTIES += ro.telephony.default_network=33,33 telephony.lteOnCdmaDevice=1
PRODUCT_PRODUCT_PROPERTIES += \
    ro.vendor.radio.5g=3 \
    ro.vendor.radio.features_common=3

# The stock HALs and the software codec APEX both register AIDL stores.
PRODUCT_VENDOR_PROPERTIES += media.c2.hal.selection=aidl
PRODUCT_SYSTEM_PROPERTIES += debug.stagefright.c2inputsurface=-1

MIST_FEATURES := \
    android.hardware.biometrics.face \
    android.hardware.bluetooth \
    android.hardware.bluetooth_le \
    android.hardware.camera.flash-autofocus \
    android.hardware.camera.front \
    android.hardware.camera.full \
    android.hardware.camera.raw \
    android.hardware.consumerir \
    android.hardware.fingerprint \
    android.hardware.location.gps \
    android.hardware.nfc \
    android.hardware.nfc.hce \
    android.hardware.nfc.hcef \
    android.hardware.nfc.uicc \
    android.hardware.se.omapi.uicc \
    android.hardware.sensor.accelerometer \
    android.hardware.sensor.compass \
    android.hardware.sensor.light \
    android.hardware.sensor.proximity \
    android.hardware.sensor.stepcounter \
    android.hardware.sensor.stepdetector \
    android.hardware.telephony.gsm \
    android.hardware.telephony.ims \
    android.hardware.touchscreen.multitouch.jazzhand \
    android.hardware.usb.accessory \
    android.hardware.usb.host \
    android.hardware.wifi \
    android.hardware.wifi.direct \
    android.hardware.wifi.passpoint
PRODUCT_COPY_FILES += $(foreach feature,$(MIST_FEATURES), \
    frameworks/native/data/etc/$(feature).xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(feature).xml)

PRODUCT_COPY_FILES += \
    external/wireless-regdb/regulatory.db:$(TARGET_COPY_OUT_VENDOR)/firmware/regulatory.db \
    external/wireless-regdb/regulatory.db.p7s:$(TARGET_COPY_OUT_VENDOR)/firmware/regulatory.db.p7s \
    vendor/xiaomi/mist/proprietary/vendor/etc/init/hw/init.qcom.usb.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.qcom.usb.rc \
    $(LOCAL_PATH)/rootdir/init.qcom.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.qcom.rc \
    $(LOCAL_PATH)/rootdir/ueventd.rc:$(TARGET_COPY_OUT_VENDOR)/etc/ueventd.rc \
    $(LOCAL_PATH)/rootdir/fstab.qcom:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.qcom \
    $(LOCAL_PATH)/rootdir/fstab.qcom:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.qcom \
    $(LOCAL_PATH)/recovery/init.recovery.qcom.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.qcom.rc \
    $(LOCAL_PATH)/recovery/charger_fstab.qti:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/etc/charger_fstab.qti \
    $(LOCAL_PATH)/recovery/task_profiles.json:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/task_profiles.json

# Keep the OTA init scripts paired with the Mist HALs under distinct filenames.
MIST_STOCK_INIT_SCRIPTS := \
    android.hardware.ir-service.example \
    android.hardware.sensors-service-multihal \
    android.hardware.thermal-service.qti \
    android.hardware.usb-service.qti \
    android.hardware.usb.gadget-service.qti \
    android.hardware.wifi-service \
    memtrack_qti \
    vendor.qti.hardware.vibrator.service
PRODUCT_COPY_FILES += $(foreach script,$(MIST_STOCK_INIT_SCRIPTS), \
    vendor/xiaomi/mist/proprietary/vendor/etc/init/$(script).rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/$(script)_mist.rc)

ifneq (,$(filter eng userdebug,$(TARGET_BUILD_VARIANT)))
PRODUCT_COPY_FILES += \
    $(foreach cfg,audio charger sensor, \
        vendor/xiaomi/mist/proprietary/vendor/etc/$(cfg)_diag.cfg:$(TARGET_COPY_OUT_VENDOR)/etc/$(cfg)_diag.cfg) \
    $(LOCAL_PATH)/rootdir/init.mist-diag.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.mist-diag.rc
endif

# The USB gadget service reads the device compositions from ODM after vendor.
PRODUCT_COPY_FILES += \
    vendor/xiaomi/mist/proprietary/vendor/etc/usb_compositions.conf:$(TARGET_COPY_OUT_ODM)/etc/usb_compositions.conf

# First-stage init loads the touch drivers before ueventd starts. Put their
# firmware in the kernel's direct firmware search path in the recovery ramdisk.
MIST_RECOVERY_TOUCH_FIRMWARE := \
    focaltech_ts_fw_sanxing.bin \
    focaltech_ts_fw_sanxing1.bin \
    focaltech_ts_fw_sanxing2.bin \
    focaltech_ts_fw_sanxing3.bin \
    focaltech_ts_fw_sanxing4.bin \
    goodix_cfg_group.bin \
    goodix_firmware.bin
PRODUCT_COPY_FILES += $(foreach firmware,$(MIST_RECOVERY_TOUCH_FIRMWARE), \
    vendor/xiaomi/mist/proprietary/vendor/firmware/$(firmware):$(TARGET_COPY_OUT_RECOVERY)/root/lib/firmware/$(firmware))

# The stock Qualcomm battery class exposes input suspend, with 0 allowing input.
$(call soong_config_set,lineage_health,charging_control_charging_path,/sys/class/qcom-battery/input_suspend)
$(call soong_config_set,lineage_health,charging_control_charging_enabled,0)
$(call soong_config_set,lineage_health,charging_control_charging_disabled,1)
$(call soong_config_set_bool,lineage_health,charging_control_supports_bypass,false)

PRODUCT_SYSTEM_SERVER_JARS_EXTRA += system_ext:mist-fingerprint-lifecycle

PRODUCT_SYSTEM_EXT_PROPERTIES += ro.audio.ihaladaptervendorextension_enabled=true
PRODUCT_SYSTEM_PROPERTIES += \
    ro.surface_flinger.set_touch_timer_ms=200 \
    ro.surface_flinger.set_idle_timer_ms=1100 \
    ro.surface_flinger.use_content_detection_for_refresh_rate=true

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/qti-telephony-sysconfig.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/sysconfig/qti-telephony-sysconfig.xml \
    $(LOCAL_PATH)/configs/display/DF_Param.defaults.xml:$(TARGET_COPY_OUT_VENDOR)/etc/DF_Param.defaults.xml

$(call inherit-product, vendor/xiaomi/mist/mist-vendor.mk)
