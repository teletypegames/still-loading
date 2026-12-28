; -----------------------------------------------------------
; the picture of the Amiga Sidecar: grail7 on the disk, loaded to
; LOADBUF (core/showcase.asm)
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = LOADBUF
    !byte 9              ; its rows
    !byte 0              ; not used here
!src "gfx/grail_sidecar.asm"
!if * > LOADBUF + LOADBUF_SIZE { !error "the picture takes more than its place" }
