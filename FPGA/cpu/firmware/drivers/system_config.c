#include "drivers/system_config.h"

void system_config_icache_enable(bool enabled) {
    if (enabled) {
        *ICACHE_CFG_REG |= ICACHE_CFG_CACHE_ENABLE;
    } else {
        *ICACHE_CFG_REG &= ~ICACHE_CFG_CACHE_ENABLE;
    }
    (void)*ICACHE_CFG_REG;  // Read to ensure the write is complete
}

void system_config_icache_invalidate() {
    system_config_icache_enable(false);

    *ICACHE_CFG_REG |= ICACHE_CFG_CACHE_INVALIDATE_REQ;

    while ((*ICACHE_CFG_REG & ICACHE_CFG_CACHE_INVALIDATE_DONE) == 0U) {
        ;  // wait for invalidation to finish
    }
}
