#include "drivers/system_config.h"

void system_config_icache_enable(bool enabled) {
    *ICACHE_CFG_REG |= enabled ? ICACHE_CFG_CACHE_ENABLE : 0U;
}

void system_config_icache_invalidate() {
    system_config_icache_enable(false);

    *ICACHE_CFG_REG |= ICACHE_CFG_CACHE_INVALIDATE_REQ;

    while ((*ICACHE_CFG_REG & ICACHE_CFG_CACHE_INVALIDATE_REQ) == 0U) {
        ;  // wait for invalidation to finish
    }
}
