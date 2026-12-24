# RV32 CPU RTL Optimization Ideas


* Prune the 2 unnecessary (constant 1) opcode bits from ID stage

## Interrupt Architecture
* Move IRQ prioritization out of CPU, into VIC
* Allow IRQ to be taken when there is a bubble in the MEM stage

## Bus Interface
* MEM stage in general
* Separate `wr_en, rd_en` signals; `byte_enables` is gated on `wr_en`


## Streamline Controls -> IF
* `memory_stall` can be pre-computed `true` for loads and stores, gets cleared when response is ready.

* Decode stall -- fewer inputs / cases?
* Exception entry logic
* Branch prediction / resolution logic 
* Register the `exception_redirect` and `exception_redirect_pc`; they are used 1 cycle late
* Static branch predict in IF (pre-decode)?


## Relocate CSRs
* Shadow CSRs: exception handling portion of CSRs should be close to IF stage.
  Registers like MIE will be shadow (duplicate) registers in the main CSR file.


