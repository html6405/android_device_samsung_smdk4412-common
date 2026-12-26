#
# Copyright (C) 2012 The CyanogenMod Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

COMMON_PATH := device/samsung/smdk4412-common

DEVICE_PACKAGE_OVERLAYS := $(COMMON_PATH)/overlay

# Analog dock call routing is shared by the telephony-capable Exynos4 products.
EXYNOS4_ANALOG_DOCK_CALL_PRODUCTS := lineage_n8000 lineage_n8020 lineage_n5100 \
    lineage_n5120 lineage_i9300 lineage_i9305 lineage_n7100 lineage_t0lte
ifneq ($(filter $(TARGET_PRODUCT),$(EXYNOS4_ANALOG_DOCK_CALL_PRODUCTS)),)
DEVICE_PACKAGE_OVERLAYS += $(COMMON_PATH)/overlay-analog-dock-call
endif

# Vendor properties
-include $(LOCAL_PATH)/vendor_prop.mk

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    hardware/google/interfaces \
    hardware/google/pixel

# RRO (Runtime Resource Overlay)
PRODUCT_ENFORCE_RRO_TARGETS += *
PRODUCT_ENFORCE_RRO_EXCLUDED_OVERLAYS  += * \
    $(COMMON_PATH)/overlay-lineage/lineage-sdk \
    $(COMMON_PATH)/overlay/hardware

# Component overrides
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/component-overrides.xml:$(TARGET_COPY_OUT_VENDOR)/etc/sysconfig/component-overrides.xml

# Init files
PRODUCT_COPY_FILES := \
    $(COMMON_PATH)/rootdir/init.smdk4x12.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.smdk4x12.rc \
    $(COMMON_PATH)/rootdir/init.smdk4x12.usb.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.smdk4x12.usb.rc \
    $(COMMON_PATH)/rootdir/init.trace.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.trace.rc \
    $(COMMON_PATH)/rootdir/ueventd.smdk4x12.rc:$(TARGET_COPY_OUT_VENDOR)/etc/ueventd.rc \
    $(COMMON_PATH)/rootdir/ueventd.smdk4x12.rc:root/ueventd.smdk4x12.rc\
    $(COMMON_PATH)/rootdir/ueventd.smdk4x12.rc:recovery/root/ueventd.smdk4x12.rc

# init.d
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/tweaks.rc:vendor/etc/init/tweaks.rc

# parted binary
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/prebuilt/parted:vendor/bin/parted \

# Mali-400 needs ES2 fallback during Chromium GPU capability collection.
PRODUCT_PACKAGES += exynos4_webview_gles2

# Include Go Package
PRODUCT_PACKAGES += \
    SystemUIGo

PRODUCT_DEXPREOPT_SPEED_APPS += SystemUIGo \
                                Settings \
                                Launcher3Overlay

# Reduce client buffer size for fast audio output tracks
PRODUCT_PROPERTY_OVERRIDES += \
    af.fast_track_multiplier=1

# ConfigStore
PRODUCT_PACKAGES += \
    disable_configstore

# Disable multiuser by default unless the device opts in.
PRODUCT_PROPERTY_OVERRIDES += \
    fw.max_users?=1

# APEX
PRODUCT_COMPRESSED_APEX := false

# ART
PRODUCT_ENABLE_UFFD_GC := false

# Disable iorapd
PRODUCT_PROPERTY_OVERRIDES += \
	ro.iorapd.enable=false


ifneq ($(filter lineage_n8000 lineage_n8010 lineage_n8020 lineage_n5100 lineage_n5110 lineage_n5120,$(TARGET_PRODUCT)),)
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/param-logo.sh:vendor/bin/param.sh \
    $(COMMON_PATH)/configs/param-logo.rc:vendor/etc/init/param.rc
else
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/param.sh:vendor/bin/param.sh \
    $(COMMON_PATH)/configs/param.rc:vendor/etc/init/param.rc
endif

# Gps
ifeq ($(filter lineage_n8020 lineage_n5120 lineage_i9305 lineage_t0lte,$(TARGET_PRODUCT)),)
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/gps.conf:$(TARGET_COPY_OUT_SYSTEM)/etc/gps.conf
endif
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/gps_debug.conf:$(TARGET_COPY_OUT_SYSTEM)/etc/gps_debug.conf

# USB
PRODUCT_PACKAGES += \
    android.hardware.usb@1.3-service.basic \
    com.android.future.usb.accessory

# Battery
PRODUCT_PROPERTY_OVERRIDES += \
    ro.config.small_battery=true

# Power HAL
PRODUCT_PACKAGES += \
    android.hardware.power-service.pixel-libperfmgr

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/power/powerhint.json:$(TARGET_COPY_OUT_VENDOR)/etc/powerhint.json  

# LiveDisplay
PRODUCT_PACKAGES += \
	vendor.lineage.livedisplay-service.samsung-exynos

# SamsungDoze
PRODUCT_PACKAGES += \
    SamsungDoze

# Audio
PRODUCT_PACKAGES += \
    android.hardware.audio@7.0-impl \
    android.hardware.audio.effect@7.0-impl \
    android.hardware.audio.service.exynos4 \
    android.hardware.bluetooth.audio@2.0-impl \
    audio.bluetooth.default \
    audio.primary.smdk4x12 \
    audio.r_submix.default \
    audio.usb.default \
    tinymix

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/audio_effects.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_effects.xml \
    $(COMMON_PATH)/audio/silence.wav:vendor/etc/sound/silence.wav \
    $(COMMON_PATH)/configs/$(if $(filter-out lineage_n8000 lineage_n8020,$(filter $(TARGET_PRODUCT),$(EXYNOS4_ANALOG_DOCK_CALL_PRODUCTS))),audio_policy_configuration_analog_dock.xml,audio_policy_configuration.xml):$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
    frameworks/av/services/audiopolicy/config/a2dp_in_audio_policy_configuration_7_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/a2dp_in_audio_policy_configuration_7_0.xml \
    frameworks/av/services/audiopolicy/config/bluetooth_audio_policy_configuration_7_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/bluetooth_audio_policy_configuration_7_0.xml \
    $(COMMON_PATH)/configs/usb_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_policy_configuration.xml \
    $(COMMON_PATH)/configs/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml

PRODUCT_COPY_FILES += \
    frameworks/av/services/audiopolicy/config/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml \
    frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml

# Bluetooth
PRODUCT_PACKAGES += \
    android.hardware.bluetooth@1.0-impl \
    android.hardware.bluetooth@1.0-service \
    libbt-vendor

# Camera
PRODUCT_PACKAGES += \
    android.hardware.camera.provider-service_32.samsung \
    camera.smdk4x12

# Graphics
PRODUCT_PACKAGES += \
    AdvancedDisplay \
    android.hardware.graphics.allocator-service.exynos4 \
    mapper.exynos4 \
    android.hardware.graphics.composer3-service.exynos4 \
    gralloc.exynos4 \
    libUMP \
    libMali \
    libEGL_mali \
    libGLESv2_mali \
    smdk4412_mali_gles1_path \
    smdk4412_mali_gles2_path \
    libfimc \
    libfimg \
    libhwjpeg \
    libsecion \
    libsync

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/80cfw:vendor/etc/init.d/80cfw

# Seccomp Policy
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/seccomp_policy/mediacodec.policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/mediacodec.policy

# Sensors
PRODUCT_PACKAGES += \
    android.hardware.sensors@1.0-impl

# Legacy GPS
PRODUCT_PACKAGES += \
    android.hardware.gnss@1.0-impl \
    android.hardware.gnss@1.0-service.exynos4

# Vibrator
PRODUCT_PACKAGES += \
    android.hardware.vibrator-service.samsung

# Keymaster
PRODUCT_PACKAGES += \
    android.hardware.keymaster@3.0-impl \
    android.hardware.keymaster@3.0-service \
    android.hardware.authsecret@1.0-service \
    android.hardware.gatekeeper@1.0-service.software

# Misc stuff
PRODUCT_PACKAGES += \
    libC

# Health
PRODUCT_PACKAGES += \
    android.hardware.health@2.1-impl \
    android.hardware.health@2.1-service

# Charger
PRODUCT_PRODUCT_PROPERTIES += \
    ro.charger.enable_suspend=true

# DRM
PRODUCT_PACKAGES += \
    android.hardware.drm@1.0-impl \
    android.hardware.drm@1.0-service

# MFC API
PRODUCT_PACKAGES += \
    libsecmfcdecapi \
    libsecmfcencapi

# Light
PRODUCT_PACKAGES += \
    android.hardware.light-service.samsung

# OMX
PRODUCT_PACKAGES += \
    libhwconverter \
    libstagefrighthw \
    libstagefright_soft_avcdec \
    libstagefright_softomx_plugin \
    libSEC_OMX_Resourcemanager \
    libSEC_OMX_Core \
    libOMX.SEC.AVC.Decoder \
    libOMX.SEC.M4V.Decoder \
    libOMX.SEC.WMV.Decoder \
    libOMX.SEC.AVC.Encoder \
    libOMX.SEC.M4V.Encoder
#   libOMX.SEC.VP8.Decoder

# VNDK
PRODUCT_PACKAGES += \
    libstdc++_vendor \
    smdk4412_libstdc++_compat

PRODUCT_PROPERTY_OVERRIDES += \
    media.settings.xml=/vendor/etc/media_profiles.xml \
    media.stagefright.legacyencoder=true \
    media.stagefright.less-secure=true \
    debug.stagefright.omx_default_rank.sw-audio=1 \
    debug.stagefright.omx_default_rank=0 \
    vendor.mediacodec.binder.size=4 \
    media.stagefright.thumbnail.prefer_hw_codecs=true

# LOS23 no longer builds the legacy OMX software audio codecs. Enable the
# platform Codec2 audio codecs for all products inheriting this Exynos4 tree
# while retaining the existing OMX hardware video ranks.
PRODUCT_PROPERTY_OVERRIDES += debug.stagefright.ccodec=1

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/media_profiles.xml:vendor/etc/media_profiles.xml \
    $(COMMON_PATH)/configs/media_profiles.xml:vendor/etc/media_profiles_V1_0.xml \
    $(COMMON_PATH)/configs/media_codecs.xml:vendor/etc/media_codecs.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_audio.xml:vendor/etc/media_codecs_google_audio.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_telephony.xml:vendor/etc/media_codecs_google_telephony.xml \
    $(COMMON_PATH)/configs/media_codecs_google_video_le.xml:vendor/etc/media_codecs_google_video_le.xml \
    $(COMMON_PATH)/configs/media_codecs_c2.xml:vendor/etc/media_codecs_c2.xml

# GAPPS
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/google.xml:$(TARGET_COPY_OUT_VENDOR)/etc/sysconfig/google.xml

# Memory Optimizations
PRODUCT_PROPERTY_OVERRIDES += \
    ro.lmk.use_psi=false \
    ro.lmk.critical=200 \
    ro.lmk.low=650 \
    ro.lmk.swap_free_low_percentage=10 \
    ro.lmk.thrashing_limit=30 \
    ro.lmk.thrashing_limit_decay=50 \
    ro.config.max_starting_bg=2

# Watchdog
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hw_timeout_multiplier=6

# Reduces GC frequency of foreground apps by 50%
PRODUCT_PROPERTY_OVERRIDES += \
    dalvik.vm.foreground-heap-growth-multiplier=2.0

# F2FS Filesystem
PRODUCT_PACKAGES += \
    fsck.f2fs

# NTFS Filesystem
PRODUCT_PACKAGES += \
    fsck.ntfs \
    mkfs.ntfs \
    mount.ntfs

# Exfat Filesystem
PRODUCT_PACKAGES += \
    fsck.exfat \
    mkfs.exfat

# Live Wallpapers
PRODUCT_PACKAGES += \
    LiveWallpapersPicker \
    librs_jni

# Wifi
PRODUCT_PACKAGES += \
    android.hardware.wifi-service \
    android.hardware.wifi.supplicant@1.0 \
    macloader \
    wificond \
    libwpa_client \
    hostapd \
    WifiOverlay \
    TetheringOverlay \
    wpa_supplicant \
    wpa_supplicant.conf \
    android.hardware.wifi.supplicant-V1-ndk \
    android.hardware.wifi.hostapd-V1-ndk

PRODUCT_PACKAGES += exynos4-wifi-cmd

PRODUCT_COPY_FILES += \
	$(LOCAL_PATH)/configs/wifi-sleep.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/wifi-sleep.rc \
	$(LOCAL_PATH)/configs/exynos-wifi-sleep.sh:$(TARGET_COPY_OUT_SYSTEM_EXT)/bin/exynos-wifi-sleep.sh

# Bluetooth
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/bluetooth/bt_vendor.conf:$(TARGET_COPY_OUT_VENDOR)/etc/bluetooth/bt_vendor.conf

PRODUCT_PROPERTY_OVERRIDES += \
    wifi.interface=wlan0 \
    wifi.supplicant_scan_interval=240 \
    net.tethering.noprovisioning=true

PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/configs/wpa_supplicant_overlay.conf:vendor/etc/wifi/wpa_supplicant_overlay.conf \
    $(COMMON_PATH)/configs/p2p_supplicant_overlay.conf:vendor/etc/wifi/p2p_supplicant_overlay.conf

# These are the hardware-specific features
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:vendor/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.camera.autofocus.xml:vendor/etc/permissions/android.hardware.camera.autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:vendor/etc/permissions/android.hardware.camera.flash-autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:vendor/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.camera.xml:vendor/etc/permissions/android.hardware.camera.xml \
    frameworks/native/data/etc/android.hardware.location.gps.xml:vendor/etc/permissions/android.hardware.location.gps.xml \
    frameworks/native/data/etc/android.hardware.location.xml:vendor/etc/permissions/android.hardware.location.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:vendor/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.compass.xml:vendor/etc/permissions/android.hardware.sensor.compass.xml \
    frameworks/native/data/etc/android.hardware.sensor.gyroscope.xml:vendor/etc/permissions/android.hardware.sensor.gyroscope.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:vendor/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.sensor.proximity.xml:vendor/etc/permissions/android.hardware.sensor.proximity.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:vendor/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.xml:vendor/etc/permissions/android.hardware.touchscreen.multitouch.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.xml:vendor/etc/permissions/android.hardware.touchscreen.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:vendor/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:vendor/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:vendor/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:vendor/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.software.sip.voip.xml:vendor/etc/permissions/android.software.sip.voip.xml \
    frameworks/native/data/etc/android.software.sip.xml:vendor/etc/permissions/android.software.sip.xml


PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-cellbroadcastappplatform.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-cellbroadcastappplatform.xml \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-cellbroadcastservice.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-cellbroadcastservice.xml

# Feature live wallpaper
PRODUCT_COPY_FILES += \
    packages/wallpapers/LivePicker/android.software.live_wallpaper.xml:vendor/etc/permissions/android.software.live_wallpaper.xml

PRODUCT_TAGS += dalvik.gc.type-precise

# Keylayouts
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/excluded-input-devices.xml:system/etc/excluded-input-devices.xml

# Stylus gestures
PRODUCT_PACKAGES += \
    com.lineageos.keyhandler \
# Touch features
$(call soong_config_set,samsungVars,target_specific_header_path,$(COMMON_PATH)/include)

PRODUCT_PACKAGES += \
    vendor.lineage.touch-service.samsung

# Graphics
PRODUCT_PROPERTY_OVERRIDES += \
    ro.zygote.disable_gl_preload=1 \
    ro.opengles.version=196610 \
    ro.bq.gpu_to_cpu_unsupported=1 \
    debug.hwui.render_dirty_regions=false

# Include exynos4 platform specific parts
TARGET_HAL_PATH := hardware/samsung/exynos4/hal
TARGET_OMX_PATH := hardware/samsung/exynos/multimedia/openmax
$(call inherit-product, hardware/samsung/exynos4x12.mk)

# Shipping API level
$(call inherit-product, $(SRC_TARGET_DIR)/product/product_launched_with_k.mk)

# Include non-opensource parts
$(call inherit-product, device/samsung/smdk4412-common/vendor_compat.mk)

# Art
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    dalvik.vm.dex2oat-threads=1 \
    dalvik.vm.image-dex2oat-threads=1

# Vendor security patch level
PRODUCT_PROPERTY_OVERRIDES += \
    ro.lineage.build.vendor_security_patch=2015-11-05

# Pixel/SystemUI lockscreen clocks
PRODUCT_PACKAGES += \
    SystemUIClocks-BigNum \
    SystemUIClocks-Calligraphy \
    SystemUIClocks-Growth \
    SystemUIClocks-Inflate \
    SystemUIClocks-Metro \
    SystemUIClocks-NumOverlap

# Keep the 2 GiB n80xx and n50xx tablets out of Android Go.
ifeq ($(filter lineage_n8000 lineage_n8010 lineage_n8013 lineage_n8020 lineage_n5100 lineage_n5110 lineage_n5120,$(TARGET_PRODUCT)),)
# Inherit go defaults configs
$(call inherit-product, build/make/target/product/go_defaults.mk)
endif

# Bound the ARM32 heap even on 2 GiB tablets: a 512 MiB heap leaves too
# little virtual address space for APK resource mappings in system_server.
$(call inherit-product, device/samsung/smdk4412-common/phone-xhdpi-1024-dalvik-heap.mk)

# Include debugging props
$(call inherit-product, device/samsung/smdk4412-common/system_prop_debug.mk)

# Legacy FunctionFS transport for the Exynos4412 USB gadget.
PRODUCT_VENDOR_PROPERTIES += \
    ro.adb.nonblocking_ffs=false
