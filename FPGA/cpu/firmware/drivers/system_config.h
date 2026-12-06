#include <stdint.h>
#include <stdbool.h>

#include "linker/mem_map.h"

#define ICACHE_CFG_REG ((volatile uint32_t*)(SYSCFG_BASE + 0U))

#define ICACHE_CFG_CACHE_ENABLE_OFFSET 2U
#define ICACHE_CFG_CACHE_INVALIDATE_DONE_OFFSET 1U
#define ICACHE_CFG_CACHE_INVALIDATE_REQ_OFFSET 0U

#define ICACHE_CFG_CACHE_ENABLE (1U << ICACHE_CFG_CACHE_ENABLE_OFFSET)
#define ICACHE_CFG_CACHE_INVALIDATE_DONE (1U << ICACHE_CFG_CACHE_INVALIDATE_DONE_OFFSET)
#define ICACHE_CFG_CACHE_INVALIDATE_REQ (1U << ICACHE_CFG_CACHE_INVALIDATE_REQ_OFFSET)

void system_config_icache_invalidate();
void system_config_icache_enable(bool enabled);
