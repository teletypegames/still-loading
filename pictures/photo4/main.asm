; -----------------------------------------------------------
; the family album: Mirabelle spent the year with friends. photo4 on
; the disk, loaded to LOADBUF (core/album.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 11             ; its rows
    !byte 0              ; not used here
    !word picture
picture:
!src "gfx/photo_friends.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
