// SPDX-License-Identifier: Apache-2.0

#include <stdint.h>

// Legacy libcutils callers expect zero when the exchange succeeds.
extern "C" int android_atomic_release_cas(int32_t old_value, int32_t new_value,
                                          volatile int32_t* address) {
    return !__atomic_compare_exchange_n(address, &old_value, new_value, false,
                                        __ATOMIC_RELEASE, __ATOMIC_RELAXED);
}
