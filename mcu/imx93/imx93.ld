ENTRY(Reset_Handler)

MEMORY
{
  OCRAM (rwx) : ORIGIN = 0x20480000, LENGTH = 640K
  DRAM  (rwx) : ORIGIN = 0x80000000, LENGTH = 1024M
}

SECTIONS
{
  .text :
  {
    KEEP(*(.isr_vector))
    *(.text*)
    *(.rodata*)
    _etext = .;
  } > DRAM

  .data : 
  {
    _sdata = .;
    *(.data*)
    _edata = .;
  } > DRAM

  .bss :
  {
    _sbss = .;
    *(.bss*)
    *(COMMON)
    _ebss = .;
  } > DRAM

  _estack = ORIGIN(DRAM) + LENGTH(DRAM);
}
