; -----------------------------------------------------------
; pic.asm - the pictures: WarpEngine Paint's packed multicolor
; pictures (gfx/pic_*.asm, gfx/hub.asm) drawn into a band of
; rows, and the raster band that shows those rows in bitmap mode
; -----------------------------------------------------------
;
; A packed picture (the format Paint writes): the number of distinct 4x8 cells (0 = 256), their
; 8 bitmap bytes each, then one run-length stream of three tables of 1000 entries each, cell by
; cell, row by row: the cell's dictionary index, its colour pair (screen RAM) and its third colour
; (colour RAM). A stream byte below $80 is followed by that many plus one literal bytes; a byte
; b of $80 or more by one byte repeated b - $7d times.
;
; Every picture is a whole 160x200 canvas, drawn where it shows on the screen; the rest is the
; background. A picture is drawn at the top of its canvas; pic_draw puts its top rows at any
; screen row, and clears the bitmap of the row above and below, where the raster switches.

; ---- read the next byte of the run-length stream ----
rl_get:
    lda rl_n
    bne rg_have
    ldy #0
    jsr rl_byte
    inc rl_ptr
    bne rg_a
    inc rl_ptr+1
rg_a:
    cmp #$80
    bcs rg_run
    adc #1               ; a literal run of A+1 bytes
    sta rl_n
    lda #0
    sta rl_rep
    beq rg_have
rg_run:
    sbc #$7d             ; carry set: a repeat of A-$7d
    sta rl_n
    jsr rl_byte
    sta rl_val
    inc rl_ptr
    bne rg_b
    inc rl_ptr+1
rg_b:
    lda #1
    sta rl_rep
rg_have:
    dec rl_n
    lda rl_rep
    bne rg_rep
    ldy #0
    jsr rl_byte
    inc rl_ptr
    bne rg_c
    inc rl_ptr+1
rg_c:
    rts
rg_rep:
    lda rl_val
    rts

; ---- A = (rl_ptr),y with RAM everywhere: a picture may lie under the I/O area (X is lost) ----
rl_byte:
    sei
    ldx #BANK_RAM
    stx CPU_PORT
    lda (rl_ptr),y
    ldx #BANK_KERNAL
    stx CPU_PORT
    cli
    rts

!src "lib/still-loading-core/core/picture/stream.asm"

; ---- draw the packed picture at A/X (lo/hi): its top pic_h rows to the screen rows from pic_row
; on; the bitmap of the row above and of the row below is cleared ----
pic_draw:
    jsr pic_cells
    jmp pic_paint

; ---- its first half: the bitmap, its cells black ----
pic_cells:
    sta pd_src
    stx pd_src+1
    lda pd_src           ; the dictionary at src+1, the stream after it
    clc
    adc #1
    sta pd_dict
    lda pd_src+1
    adc #0
    sta pd_dict+1
    lda pd_src           ; cells (0 = 256): the stream starts 8 bytes a cell later
    sta rl_ptr
    lda pd_src+1
    sta rl_ptr+1
    ldy #0
    jsr rl_byte
    sta tmp2
    lda #0
    sta tmp3
    lda tmp2
    bne pd_n
    inc tmp3
pd_n:
    asl tmp2
    rol tmp3
    asl tmp2
    rol tmp3
    asl tmp2
    rol tmp3
    lda pd_dict
    clc
    adc tmp2
    sta rl_ptr
    lda pd_dict+1
    adc tmp3
    sta rl_ptr+1
    lda #0
    sta rl_n
    ; the empty rows around it
    ldx pic_row
    beq pd_noabove
    dex
    jsr clear_bmrow
pd_noabove:
    lda pic_row
    clc
    adc pic_h
    cmp #25
    bcs pd_nobelow
    tax
    jsr clear_bmrow
pd_nobelow:
    jsr pic_black
    ; -- pass 1: the cells' bitmap bytes --
    lda pic_row
    jsr bm_row_ptr
    lda pic_h
    jsr times40
pd_cells:
    lda pc_n
    ora pc_n+1
    beq pd_cells_done
    jsr rl_get
    sta tmp2             ; dict + index * 8
    lda #0
    sta tmp3
    asl tmp2
    rol tmp3
    asl tmp2
    rol tmp3
    asl tmp2
    rol tmp3
    lda pd_dict
    clc
    adc tmp2
    sta ptr4
    lda pd_dict+1
    adc tmp3
    sta ptr4+1
    ldy #7
    sei
    lda #BANK_RAM
    sta CPU_PORT
pd_copy:
    lda (ptr4),y
    sta (pd_dst),y
    dey
    bpl pd_copy
    lda #BANK_KERNAL
    sta CPU_PORT
    cli
    lda pd_dst
    clc
    adc #8
    sta pd_dst
    bcc pd_c1
    inc pd_dst+1
pd_c1:
    jsr pc_dec
    jmp pd_cells
pd_cells_done:
    lda #25
    sec
    sbc pic_h
    jsr times40
    jmp rl_skip

; ---- its second half: the band shows, the colours come ----
pic_paint:
    jsr pic_band         ; the bitmap shows, still black
    ; -- pass 2 and 3: the colour pairs to screen RAM, the third colours to colour RAM --
    lda #>SCREEN
    jsr pd_colours
    lda #>COLRAM
    ; fall through

!src "lib/still-loading-core/core/picture/colours.asm"

; ---- clear the bitmap's row X, and make its colour RAM black: the raster switches inside it ----
clear_bmrow:
    txa
    pha
    jsr times40
    lda pc_n
    sta pd_dst
    lda pc_n+1
    clc
    adc #>COLRAM
    sta pd_dst+1
    lda #0
    ldy #39
cb_col:
    sta (pd_dst),y
    dey
    bpl cb_col
    pla
    jsr bm_row_ptr
    lda #0
    ldy #0
cb_a:
    sta (pd_dst),y
    iny
    bne cb_a
    inc pd_dst+1
    ldy #63
cb_b:
    sta (pd_dst),y
    dey
    bpl cb_b
    rts

; ---- show rows A .. X-1 in multicolor bitmap mode (X = 0: none) ----
band_set:
    sei
    sta band_r0
    stx band_r1
    asl                  ; the switch on: two lines into the row above
    asl
    asl
    clc
    adc #45
    sta band_on
    txa
    asl                  ; the switch off: three lines into the row below
    asl
    asl
    clc
    adc #54
    sta band_off
    cpx #0
    bne bs_done
    jsr irq_text         ; none: the frame's switches may be set already, and would show the bitmap once more
    jsr irq_first
bs_done:
    cli
    rts

; ---- a picture in a band: A/X the picture, Y its first screen row, pic_h its rows ----
pic_show:
    sty pic_row
    jmp pic_draw

!ifndef AUTOPLAY {
; ---- the same, from a table entry: X the picture's number, Y the first screen row ----
pic_at:
    lda pic_rows,x
    sta pic_h
    lda pic_lo,x
    pha
    lda pic_hi,x
    tax
    pla
    jmp pic_show

; ---- the picture loaded to LOADBUF (PF_*); Y the first screen row ----
pic_loaded:
    lda PF_ROWS
    sta pic_h
    lda PF_PICTURE
    ldx PF_PICTURE + 1
    jmp pic_show
}

!src "lib/still-loading-core/core/picture/band.asm"
!src "lib/still-loading-core/core/picture/vars.asm"
!src "lib/still-loading-core/core/picture/table.asm"
