# Instruction Cache — Design Invariants

Status: provisional design specification; includes the planned `queue_read_reg`.

## Bus transactions

1. Each issued bus read has exactly one corresponding BRAQ entry containing its address and cacheability. BAR and BRAQ are updated consistently with request issuance; if the bus supports backpressure, an unaccepted request must not be counted twice.
2. Bus responses arrive in request order. When BDR is valid, the BRAQ head identifies the response held in BDR.
3. Each valid BDR response is processed exactly once: written to cache RAM, enqueued to PAQ/PDQ, or discarded. BRAQ is popped only when the response is processed.
4. PAQ and PDQ are pushed together, using the address from BRAQ and data from BDR. They share identical pop events, ordering and occupancy.
5. Queue occupancy never exceeds capacity. PDQ occupancy plus all pending responses reserved for PDQ (including any in BDR) must not exceed PDQ capacity. BRAQ capacity must also be respected.

## CPU read interface

6. `CACHE_HIT_REG` and `CACHE_READ_REG` refer to the same fetch address and lookup cycle. `QUEUE_HIT_REG` and `queue_read_reg` likewise refer to the same fetch address and queue entry sampled in the same cycle.
7. Access type, source selection, hit status, data and CPU fetch validity remain aligned across the read pipeline. A valid CPU instruction must correspond to the intended fetch address.
8. Each non-cancelled fetch is delivered exactly once and in order. CPU stall prevents consumption and preserves any pending valid response until consumption or cancellation.
9. CPU stall inhibits normal PAQ/PDQ consumption. A queue entry transferred into `queue_read_reg` must not be lost or delivered twice, regardless of subsequent queue advancement.
10. A mismatching PAQ/PDQ head may be discarded only when known to be obsolete. A future instruction must not be discarded merely because it does not match the current fetch address.
11. Cacheable fetches use the cache RAM path; non-cacheable fetches (including cache-disabled accesses) use the prefetch queue path. At most one source supplies each valid CPU response.

## Redirection and prefetch

12. CPU redirect cancels obsolete CPU-facing fetch results, including registered hit/data pairs. Obsolete outstanding non-cacheable responses must not re-enter the active prefetch stream.
13. A redirect to a non-cacheable address, or a redirect with caching disabled, makes the target address the next newly issued bus request. Otherwise, permitted prefetch requests advance sequentially from the last issued address, subject to refill wraparound.

## Cache refill

14. A line fill allocates and evicts at most one way. The destination line and way remain fixed until fill completion.
15. Refill requests start at the missed word and advance modulo the cache line size, requesting each word exactly once during a successful fill.
16. Evicted data cannot produce a hit after allocation. A word in the active fill becomes readable only after its RAM write completes and read/write collision restrictions are satisfied.
17. A miss to the active fill line does not allocate another way or start another fill. A miss to a different line cannot replace the active fill context.
18. Fill completion requires all expected responses to be committed to cache RAM, not merely all requests to be issued. Allocation and eviction remain disarmed until completion or a defined abort.
19. CPU redirection does not retarget an active fill. Cache invalidation must prevent outstanding obsolete fills from restoring invalidated data.

## Open timing decisions

- Exact PAQ/PDQ pop edge relative to `queue_read_reg` capture and CPU consumption; ownership of the buffered instruction during stalls.
- How obsolete prefetch entries and outstanding responses are identified and discarded, including during CPU stall.
- BRAM same-address read/write behavior and earliest legal hit after a fill write.
- Priority of simultaneous redirect, invalidation, response processing and fill completion.
