; -----------------------------------------------------------
; the picture and the story of the first C64: grail14 on the disk, loaded to
; LOADBUF (core/showcase.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 11             ; its rows
    !byte 0              ; not used here
    !word picture
!src "lib/still-loading-core/core/gen/grail14.asm"
picture:
!src "gfx/grail_number1.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
