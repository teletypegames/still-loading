; -----------------------------------------------------------
; the family album: Mirabelle helps at the stand. photo2 on
; the disk, loaded to LOADBUF (core/album.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 11             ; its rows
    !byte 0              ; not used here
    !word picture
picture:
!src "gfx/photo_helps.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
