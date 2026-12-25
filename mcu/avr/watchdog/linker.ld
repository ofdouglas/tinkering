ENTRY(_init)

MEMORY
{
    flash    (rx)   : ORIGIN = 0x000000, LENGTH = 2K
    ram      (rw!x) : ORIGIN = 0x800060, LENGTH = 128
    eeprom   (rw!x) : ORIGIN = 0x810060, LENGTH = 128
}

StackSize = 64;
StackPointerInitial = ORIGIN(ram) + LENGTH(ram) - 1;
StackLimit = ORIGIN(ram) + LENGTH(ram) - StackSize;

SECTIONS
{
    .text :
    {
        *(.vectors)
        *(.text)
        *(.text*)
    } > flash

    .rodata :
    {
        *(.rodata)
        *(.rodata*)
    } > flash

    .persistent_sram (NOLOAD) :
    {
        PersistentSramStart = .;
        *(.persistent_sram)
        *(.persistent_sram*)
        PersistentSramEnd = .;
    } > ram

    .bss (NOLOAD) :
    {
        BssStart = .;
        *(.bss)
        *(.bss*)
        *(COMMON)
        BssEnd = .;
    } > ram
}

ASSERT(BssEnd <= StackLimit, "BSS overlaps with Stack");
