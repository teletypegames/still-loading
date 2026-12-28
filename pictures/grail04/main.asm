; -----------------------------------------------------------
; the picture and the story of the C900 prototype: grail04 on the disk, loaded to
; LOADBUF (core/showcase.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 9              ; its rows
    !byte 0              ; not used here
    !word picture
!src "lib/still-loading-core/core/gen/grail04.asm"
picture:
!src "gfx/grail_c900.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
