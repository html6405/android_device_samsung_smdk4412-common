# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

"""Check physical SYSTEM capacity before a non-A/B OTA writes partitions."""

import json


_SYSTEM = "/dev/block/platform/dw_mmc/by-name/SYSTEM"
# BLKGETSIZE reports 512-byte sectors. Old recovery shells only compare
# signed 32-bit integers, so test the sector count instead of bytes.
_MIN_SECTORS = 2147483648 // 512


def _assert_system_capacity(info):
    command = (
        f"device={_SYSTEM}; "
        'test -b "$device" || exit 1; '
        'if command -v blockdev >/dev/null 2>&1; then '
        'size=$(blockdev --getsz "$device") || exit 1; '
        'else size=$(/sbin/busybox blockdev --getsz "$device") || exit 1; fi; '
        'case "$size" in ""|*[!0-9]*) exit 1;; esac; '
        f'test "$size" -ge {_MIN_SECTORS}'
    )
    message = (
        "Cannot verify a 2 GiB SYSTEM partition. Use a supported recovery and "
        "check the partition layout. If SYSTEM is smaller, use the "
        "repartition ZIP for this exact device from "
        "https://github.com/html6405/exynos4-repartition/releases."
    )
    info.script.AppendExtra(
        'assert(run_program("/sbin/sh", "-c", %s) == "0" || abort(%s));'
        % (json.dumps(command), json.dumps(message))
    )


def FullOTA_Assertions(info):
    _assert_system_capacity(info)


def IncrementalOTA_Assertions(info):
    _assert_system_capacity(info)
