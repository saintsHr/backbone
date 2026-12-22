
ENTRY(_start)

PHDRS
{
    text   PT_LOAD FLAGS(5);
    rodata PT_LOAD FLAGS(4);
    data   PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0xffffffff80000000;

    .text ALIGN(4K) :
    {
        KEEP(*(.text.entry))
        *(.text)
        *(.text.*)
    } :text

    .rodata ALIGN(4K) :
    {
        *(.rodata)
        *(.rodata.*)

        *(.srodata)
        *(.srodata.*)
    } :rodata

    .limine_requests ALIGN(4K) :
    {
        KEEP(*(.limine_requests_start))
        KEEP(*(.limine_requests))
        KEEP(*(.limine_requests_end))
    } :data

    .data ALIGN(4K) :
    {
        *(.data)
        *(.data.*)

        *(.sdata)
        *(.sdata.*)
    } :data

    .bss ALIGN(4K) (NOLOAD) :
    {
        *(COMMON)

        *(.bss)
        *(.bss.*)

        *(.sbss)
        *(.sbss.*)
    } :data

    .tdata ALIGN(4K) :
    {
        *(.tdata)
        *(.tdata.*)
    } :data

    .tbss ALIGN(4K) (NOLOAD) :
    {
        *(.tbss)
        *(.tbss.*)
    } :data

    /DISCARD/ :
    {
        *(.eh_frame)
        *(.eh_frame_hdr)
        *(.comment)
        *(.note*)
    }
}
