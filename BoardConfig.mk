# SPDX-License-Identifier: Apache-2.0

DEVICE_PATH := device/xiaomi/mist
MIST_KERNEL_PREBUILTS := kernel/xiaomi/mist/prebuilts

TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := kryo300

TARGET_BOARD_PLATFORM := parrot
TARGET_BOOTLOADER_BOARD_NAME := parrot
TARGET_NO_BOOTLOADER := true
TARGET_SCREEN_DENSITY := 450
BOARD_USES_QCOM_HARDWARE := true
BOARD_SHIPPING_API_LEVEL := 202404
VENDOR_SECURITY_PATCH := 2026-05-05
TARGET_PROVIDES_AUDIO_HAL := true
# Use the mist Qualcomm prebuilts and the matching stock VINTF fragments.
# Qualcomm consumers resolve libdisplayconfig.qti through this namespace.
QCOM_SOONG_NAMESPACE := vendor/xiaomi/mist
USE_DEVICE_SPECIFIC_DATA_IPA_CFG_MGR := true
BOARD_WLAN_DEVICE := qcwcn
BOARD_HOSTAPD_DRIVER := NL80211
BOARD_HOSTAPD_PRIVATE_LIB := lib_driver_cmd_qcwcn
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_qcwcn
WPA_SUPPLICANT_VERSION := VER_0_8_X
WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY := true
WIFI_FEATURE_HOSTAPD_11AX := true
WIFI_FEATURE_SUPPLICANT_11AX := true

# Stock uses a kernel-only boot image, a separate init_boot and dedicated recovery.
BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_USES_FULL_RECOVERY_IMAGE := true
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
BOARD_RAMDISK_USE_LZ4 := true
BOARD_BOOT_HEADER_VERSION := 4
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_CMDLINE := video=vfb:640x400,bpp=32,memsize=3072000 android_arch_task_struct_size=1024 erofs.reserved_pages=64
BOARD_BOOTCONFIG := \
    androidboot.hardware=qcom \
    androidboot.memcg=1 \
    androidboot.usbcontroller=a600000.dwc3 \
    androidboot.load_modules_parallel=true \
    androidboot.hypervisor.protected_vm.supported=true
BOARD_MKBOOTIMG_ARGS := --header_version $(BOARD_BOOT_HEADER_VERSION) \
    --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 \
    --tags_offset 0x00000100 --dtb_offset 0x01f00000
BOARD_MKBOOTIMG_INIT_ARGS := --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)
BOARD_RECOVERY_MKBOOTIMG_ARGS := --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(MIST_KERNEL_PREBUILTS)/dtbs
BOARD_PREBUILT_DTBOIMAGE := $(MIST_KERNEL_PREBUILTS)/dtbo.img
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_KERNEL_VERSION := 6.6
# The kernel/mist checkout contains prebuilts, so leave the source selector empty.
TARGET_KERNEL_SOURCE :=
TARGET_PREBUILT_KERNEL := $(MIST_KERNEL_PREBUILTS)/Image
$(call soong_config_set_bool,mist_kernel,use_prebuilt_headers,true)

MIST_VENDOR_RAMDISK_MODULES := $(MIST_KERNEL_PREBUILTS)/modules/vendor_boot
MIST_VENDOR_MODULES := $(MIST_KERNEL_PREBUILTS)/modules/vendor_dlkm
MIST_SYSTEM_MODULES := $(MIST_KERNEL_PREBUILTS)/modules/system_dlkm
# Kati expands these values in eval-generated rules, so remove file newlines
# while preserving the stock order of the module names.
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(wildcard $(MIST_VENDOR_RAMDISK_MODULES)/*.ko)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(file <$(MIST_VENDOR_RAMDISK_MODULES)/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(strip $(file <$(MIST_VENDOR_RAMDISK_MODULES)/modules.load.recovery))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_RAMDISK_MODULES)/modules.blocklist
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true
BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(MIST_VENDOR_MODULES)/*.ko)
# Adrastea binds to ICNSS2. Keep the unused CNSS2 module out of auto-load.
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(filter-out cnss2.ko,$(strip $(file <$(MIST_VENDOR_MODULES)/modules.load)))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_MODULES)/modules.blocklist
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true
BOARD_SYSTEM_KERNEL_MODULES := $(wildcard $(MIST_SYSTEM_MODULES)/*.ko)
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(strip $(file <$(MIST_SYSTEM_MODULES)/modules.load))

# A/B physical partition lengths and logical group limits from the active device.
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600
BOARD_DTBOIMG_PARTITION_SIZE := 25165824
BOARD_SUPER_PARTITION_SIZE := 10200547328
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 10190061568
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := odm product system system_dlkm system_ext vendor vendor_dlkm

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_EROFS_COMPRESSOR := lz4hc,9
BOARD_EROFS_SHARE_DUP_BLOCKS := true
BOARD_ROOT_EXTRA_SYMLINKS += \
    /vendor/firmware_mnt:/firmware \
    /vendor/bt_firmware:/bt_firmware \
    /vendor/dsp:/dsp
TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_USES_METADATA_PARTITION := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USERIMAGES_USE_EXT4 := true

AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += boot dtbo init_boot odm product recovery system \
    system_dlkm system_ext vbmeta vbmeta_system vendor vendor_boot vendor_dlkm

BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --include_descriptors_from_image $(DEVICE_PATH)/avb/stock-firmware.vbmeta
MIST_AVB_DEVELOPMENT_KEY := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_ALGORITHM := SHA256_RSA2048
BOARD_AVB_KEY_PATH := $(MIST_AVB_DEVELOPMENT_KEY)
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA2048
BOARD_AVB_BOOT_KEY_PATH := $(MIST_AVB_DEVELOPMENT_KEY)
BOARD_AVB_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 3
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA2048
BOARD_AVB_RECOVERY_KEY_PATH := $(MIST_AVB_DEVELOPMENT_KEY)
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1
BOARD_AVB_VBMETA_SYSTEM := product system system_ext
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := $(MIST_AVB_DEVELOPMENT_KEY)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_RECOVERY_DENSITY := hdpi
TARGET_RECOVERY_UI_LIB := librecovery_ui_mist
$(call soong_config_set_bool,QTI_GPT_UTILS,USE_BSG_FRAMEWORK,true)

BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/private
include device/qcom/sepolicy_vndr/SEPolicy.mk

DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += $(DEVICE_PATH)/vintf/compatibility_matrix.xml

# Merge stock HAL fragments whose filenames are also used by platform modules.
MIST_VENDOR_MANIFESTS := vendor/xiaomi/mist/proprietary/vendor/etc/vintf/manifest
DEVICE_MANIFEST_FILE := \
    $(DEVICE_PATH)/vintf/manifest.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.ir-service.example.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.sensors-multihal.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.thermal-service.qti.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.usb-service.qti.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.usb.gadget-service.qti.xml \
    $(MIST_VENDOR_MANIFESTS)/android.hardware.wifi-service.xml \
    $(MIST_VENDOR_MANIFESTS)/bluetooth_audio.xml \
    $(MIST_VENDOR_MANIFESTS)/memtrack_qti.xml \
    $(MIST_VENDOR_MANIFESTS)/power.xml \
    $(MIST_VENDOR_MANIFESTS)/vendor.qti.hardware.vibrator.service.xml
ifneq (,$(filter eng userdebug,$(TARGET_BUILD_VARIANT)))
DEVICE_MANIFEST_FILE += $(MIST_VENDOR_MANIFESTS)/vendor.qti.diag.hal.service.xml
endif
ODM_MANIFEST_FILES := vendor/xiaomi/mist/proprietary/odm/etc/vintf/manifest_hcesim_dsds.xml
TARGET_FS_CONFIG_GEN := $(DEVICE_PATH)/config.fs
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

include vendor/xiaomi/mist/BoardConfigVendor.mk
