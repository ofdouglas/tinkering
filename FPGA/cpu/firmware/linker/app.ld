ENTRY(_start)
MEMORY {
    /* TCM_SRAM_DATA  (rwx) : ORIGIN = 0x10000000, LENGTH = 8K */
    TCM_SRAM_TEXT  (rx)  : ORIGIN = 0x10000000, LENGTH = 32K
    MAIN_SRAM_DATA  (rwx) : ORIGIN = 0x20000000, LENGTH = 128K
    MAIN_SRAM_TEXT  (rx)  : ORIGIN = 0x20020000, LENGTH = 128K
}

STACK_SIZE = 512 * 6;
HEAP_SIZE  = 1024 * 32;

SECTIONS {
    /DISCARD/ :
    {
        *(.eh_frame*)
        *(.eh_frame_hdr*)
    }

    /**************************************************************************
     * Text sections 
     *************************************************************************/
    .text_section : 
    { 
        . = ALIGN(4);
        *(.startup_text*)

        . = ALIGN(4);
        *(.text*)

        . = ALIGN(4);
        *(.rodata*)
        *(.srodata*)

        . = ALIGN(4);
        _init_array_start = .;
        KEEP (*(SORT(.init_array.*)))
        KEEP (*(.init_array .init_array.*))
        _init_array_end = .;
    } > TCM_SRAM_TEXT


    /**************************************************************************
     * RAM sections 
     *************************************************************************/
    .bss  (NOLOAD) :
    { 
        . = ALIGN(4);
        _bss_start = .;
        *(.log_buffer)
        *(.bss*)
        *(.sbss*)
        *(.scommon)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;

    } > MAIN_SRAM_DATA

    .data :
    {
        . = ALIGN(4);
        _data_start = .;
        *(.data .data.* .sdata .sdata.*)
        . = ALIGN(4);
        _data_end = .;
    } > MAIN_SRAM_DATA AT> MAIN_SRAM_TEXT

    _copy_data = LOADADDR(.data);

    .heap :
    {
        . = ALIGN(4);
        _heap_start = .;
        . = . + HEAP_SIZE;
        _heap_end = .;
    } > MAIN_SRAM_DATA

    /* .tcm_sram_data :
    {
        _tcm_sram_data_start = .;
        *(.tcm_sram_data*)
        . = ALIGN(4);
        _tcm_sram_data_end = .;
    } > TCM_SRAM_DATA */

    /* .stack :
    {
        _stack_top = ORIGIN(TCM_SRAM_DATA) + LENGTH(TCM_SRAM_DATA);
        _stack_bottom = _stack_top - STACK_SIZE;
        . = _stack_bottom;
        . = . + STACK_SIZE;
    } > TCM_SRAM_DATA */

    .stack :
    {
        _stack_top = ORIGIN(MAIN_SRAM_DATA) + LENGTH(MAIN_SRAM_DATA);
        _stack_bottom = _stack_top - STACK_SIZE;
        . = _stack_bottom;
        . = . + STACK_SIZE;
    } > MAIN_SRAM_DATA
}