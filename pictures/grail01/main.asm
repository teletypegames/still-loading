; -----------------------------------------------------------
; the picture and the story of the golden C64: grail01 on the disk, loaded to
; LOADBUF (core/showcase.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 11             ; its rows
    !byte 0              ; not used here
    !word picture
!src "lib/still-loading-core/core/gen/grail01.asm"
picture:
!src "gfx/grail_golden.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
