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
    ldx #$34
    stx $01
    lda (rl_ptr),y
    ldx #$36
    stx $01
    cli
    rts

; ---- skip pc_n (16 bits) stream bytes ----
rl_skip:
    lda pc_n
    ora pc_n+1
    beq rs_done
    jsr rl_get
    lda pc_n
    bne rs_lo
    dec pc_n+1
rs_lo:
    dec pc_n
    jmp rl_skip
rs_done:
    rts

; ---- pc_n = A * 40 (A < 32) ----
times40:
    asl
    asl
    asl
    sta pc_n             ; A * 8
    sta tmp1
    lda #0
    sta pc_n+1
    asl pc_n             ; A * 32
    rol pc_n+1
    asl pc_n
    rol pc_n+1
    lda pc_n
    clc
    adc tmp1
    sta pc_n
    bcc t4_done
    inc pc_n+1
t4_done:
    rts

; ---- draw the packed picture at A/X (lo/hi): its top pic_h rows to the screen rows from pic_row
; on; the bitmap of the row above and of the row below is cleared ----
pic_draw:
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
    lda #$34
    sta $01
pd_copy:
    lda (ptr4),y
    sta (pd_dst),y
    dey
    bpl pd_copy
    lda #$36
    sta $01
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
    jsr rl_skip
    ; -- pass 2 and 3: the colour pairs to screen RAM, the third colours to colour RAM --
    lda #>SCREEN
    jsr pd_colours
    lda #>COLRAM
    ; fall through

; ---- one colour table: the top pic_h rows to the page A, from row pic_row on ----
pd_colours:
    sta tmp4
    lda pic_row
    jsr times40
    lda pc_n
    sta pd_dst
    lda pc_n+1
    clc
    adc tmp4
    sta pd_dst+1
    lda pic_h
    jsr times40
pc_loop:
    lda pc_n
    ora pc_n+1
    beq pc_done
    jsr rl_get
    ldy #0
    sta (pd_dst),y
    inc pd_dst
    bne pc_a
    inc pd_dst+1
pc_a:
    jsr pc_dec
    jmp pc_loop
pc_done:
    lda #25
    sec
    sbc pic_h
    jsr times40
    jmp rl_skip

pc_dec:
    lda pc_n
    bne pcd_lo
    dec pc_n+1
pcd_lo:
    dec pc_n
    rts

; ---- pd_dst = the bitmap's row A ----
bm_row_ptr:
    sta pd_dst+1         ; A * 320 = A * 256 + A * 64
    lda #0
    sta pd_dst
    lda pd_dst+1
    lsr
    ror pd_dst
    lsr
    ror pd_dst
    clc
    adc pd_dst+1
    adc #>BITMAP
    sta pd_dst+1
    rts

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
    cli
    rts

; ---- a picture in a band: A/X the picture, Y its first screen row, pic_h its rows ----
pic_show:
    sty pic_row
    jsr pic_draw
    lda pic_row
    clc
    adc pic_h
    tax
    lda pic_row
    jmp band_set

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
}

; ---- the variables (the pointers are in zero page: rl_ptr, pd_src, pd_dict, pd_dst) ----
rl_n:    !byte 0
rl_rep:  !byte 0
rl_val:  !byte 0
pc_n:    !word 0
pic_h:   !byte 0         ; pic_draw: rows, first screen row
pic_row: !byte 0
band_r0: !byte 0         ; the bitmap band's rows: band_r0 .. band_r1-1 (band_r1 = 0: none)
band_r1: !byte 0
band_on: !byte 0         ; its raster lines
band_off: !byte 0

; ---- the pictures: their packed data and their height in rows (the self-test build leaves them out) ----
PIC_TITLE   = 0
PIC_FAMILY  = 1
PIC_WORK    = 2
PIC_AUCTION = 3
PIC_BENCH   = 4
PIC_NEWS    = 5
PIC_EXPO    = 6
PIC_MARKET  = 7
PIC_PHONE   = 8

; ---- the picture a screen asked for (+setpic), drawn when its menu starts ----
pic_pending:
!ifndef AUTOPLAY {
    lda scr_pic
    beq pp_none
    tax
    dex
    lda #0
    sta scr_pic
    ldy scr_prow
    jmp pic_at
}
pp_none:
    rts

scr_pic:  !byte 0        ; the screen's picture + 1 (0: none) and its first row
scr_prow: !byte 0

!ifndef AUTOPLAY {
pic_lo:   !byte <pic_title, <pic_family, <pic_work, <pic_auction, <pic_bench, <pic_news, <pic_expo, <pic_market, <pic_phone
pic_hi:   !byte >pic_title, >pic_family, >pic_work, >pic_auction, >pic_bench, >pic_news, >pic_expo, >pic_market, >pic_phone
pic_rows: !byte 9, 8, 8, 8, 8, 8, 8, 8, 8
}
