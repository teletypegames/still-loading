; -----------------------------------------------------------
; the expo's day. photo7 on the disk, after the album's photos,
; loaded to LOADBUF (core/screens.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 8              ; its rows
    !byte 0              ; not used here
    !word picture
picture:
!src "gfx/pic_expo.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
