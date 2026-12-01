ENTRY(_start)
MEMORY {
    TCM_SRAM_TEXT (rx) : ORIGIN = 0x10002000, LENGTH = 32K
}

SECTIONS {
    /DISCARD/ :
    {
        *(.eh_frame*)
        *(.eh_frame_hdr*)
        *(.comment)
    }

    .text :
    {
        . = ALIGN(4);
        *(.text*)
        *(.text.*)
        . = ALIGN(4);
    } > TCM_SRAM_TEXT
}
