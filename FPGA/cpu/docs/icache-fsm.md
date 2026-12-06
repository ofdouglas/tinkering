# Instruction Cache State Machines


## Fetch FSM States
* Fetch redirect
* Prefetch (sequential)
* Line fill: Cache miss
* Cache hit (Idle)


### Fetch FSM Inputs
Internal:
* `FsmStateReg`
* `CacheHitReg`
* `QueueHitReg`
* `IsCacheable`
* `IsCacheableReg`
* `FillCountReg`

Address Registers:
* `TargetWayIndex`
* `PrevCpuAddressReg`
* `FillAddressReg`

External:
* `CpuFetchRedirect`
* `CpuStall`
* `BusReadValidReg`

### Fetch FSM Outputs
* `FsmStateReg`
* `BusRequestValid`
* `FillAddressReg`
* `FillCountReg`


## Read FSM States
N/A - just `CpuFetchValid` output

### Read FSM Inputs
* `CacheHitReg`
* `QueueHitReg`
* `CacheReadReg`
* `QueueReadReg`
* `IsCacheableReg`

### Read FSM Outputs
* `CpuFetchValid`
* `CpuInstruction`


Read Stage 1 Logic:

isCacheable = cacheEnabled && regionDescriptorMatch; // Non-MVP
ways = cacheTags[cpuFetchAddr.setIndex];
{cacheHit, wayHitIndex} = last w in ways, where:
    (w.addrTag == cpuFetchAddr.addrTagBits) &&
    (w.valid == 1);

cacheReadReg <= cacheMemory[cpuFetchAddr.wordIndex][wayHitIndex];
isCacheableReg <= isCacheable;
cacheHitReg <= cacheHit;

readEpochMatch = prefetchQueue.fetchEpoch == currentPrefetchEpoch;
readAddrMatch  = prefetchQueue.fetchAddress == cpuFetchAddr;
queueBufConsumed = queueReadBufValid && !isCacheableReg && !cpuStall;
queueBufReady    = !queueReadBufValid || queueBufConsumed;
queueHeadDequeue = prefetchQueue.outValid && !isCacheable && readAddrMatch && readEpochMatch && queueBufReady;
queueHeadDrop    = prefetchQueue.outValid && !isCacheable && !readEpochMatch;

if (queueBufConsumed || !queueReadBufValid):
    queueReadBufValid <= queueHeadDequeue ? 1 : 0;
end

prefetchQueue.dequeue <= queueHeadDequeue || queueHeadDrop;

if (queueHeadDequeue):
    queueReadReg <= prefetchQueue.dataOut;
end


Read Stage 2 Logic:

cacheAvailable = isCacheableReg && cacheHitReg;
queueAvailable = !isCacheableReg && queueReadBufValid;

cpuFetchValid  = cacheAvailable || queueAvailable;
cpuInstruction = cacheAvailable ? cacheReadReg : queueReadReg;














Read Stage 1 Logic:

isCacheable = cacheEnabled && regionDescriptorMatch; // Non-MVP
ways = cacheTags[cpuFetchAddr.setIndex];
{cacheHit, wayHitIndex} = last w in ways, where:
    (w.addrTag == cpuFetchAddr.addrTagBits) &&
    (w.valid == 1);

cacheReadReg <= cacheMemory[cpuFetchAddr.wordIndex][wayHitIndex];
isCacheableReg <= isCacheable;
cacheHitReg <= cacheHit;

// Dequeue from both Prefetch Data Queue and Prefetch Address Queue
if (dequeueAvailable):
    queueReadReg <= prefetchQueueHead.dataOut;
    queueReadValidReg <= prefetchQueue.outValid;
    prefetchDequeueEnable <= 1;
else:
    prefetchDequeueEnable <= 0;


Read Stage 2 Logic:

cacheAvailable = isCacheableReg && cacheHitReg;

readEpochMatch = queueReadReg.prefetchEpoch == currentPrefetchEpoch;
readAddrMatch  = queueReadReg.fetchAddress == cpuFetchAddr;

queueAvailable     = queueReadValidReg && readAddrMatch && readEpochMatch && !isCacheableReg;
queueReadAccepted  = queueAvailable && !cpuStall;
queueReadDiscarded = queueReadValidReg && !readEpochMatch;
dequeueAvailable   = !queueReadValidReg || queueReadAccepted || queueReadDiscarded;

cpuFetchValid  = cacheAvailable || queueAvailable;
cpuInstruction = cacheAvailable ? cacheReadReg : queueReadReg;