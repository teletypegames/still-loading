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
; background. pic_draw draws rows pic_r0 .. pic_r1-1 and clears the bitmap of the row above and
; the row below as well, so the raster's switch in those (empty) rows never shows.

; ---- read the next byte of the run-length stream ----
rl_get:
    lda rl_n
    bne rg_have
    ldy #0
    lda (rl_ptr),y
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
    lda (rl_ptr),y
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
    lda (rl_ptr),y
    inc rl_ptr
    bne rg_c
    inc rl_ptr+1
rg_c:
    rts
rg_rep:
    lda rl_val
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

; ---- draw the packed picture at A/X (lo/hi) in rows pic_r0 .. pic_r1-1 ----
pic_draw:
    sta pd_src
    stx pd_src+1
    ; the bitmap: rows pic_r0-1 .. pic_r1 (within the screen)
    ldx pic_r0
    beq pd_top
    dex
pd_top:
    stx pd_b0
    ldx pic_r1
    cpx #25
    bcs pd_bot
    inx
pd_bot:
    stx pd_b1
    ; the dictionary at src+1, the stream after it
    lda pd_src
    clc
    adc #1
    sta pd_dict
    lda pd_src+1
    adc #0
    sta pd_dict+1
    ldy #0
    lda (pd_src),y       ; cells (0 = 256): the stream starts 8 bytes a cell later
    sta tmp2
    lda #0
    sta tmp3
    lda tmp2
    bne pd_n
    inc tmp3             ; 256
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

    ; -- pass 1: the cells' bitmap bytes --
    lda pd_b0
    jsr times40
    jsr rl_skip
    lda pd_b0            ; dst = BITMAP + b0 * 320
    sta pd_dst+1
    lda #0
    sta pd_dst
    lda pd_b0
    lsr
    ror pd_dst
    lsr
    ror pd_dst           ; b0 * 64
    clc
    adc pd_dst+1
    adc #>BITMAP
    sta pd_dst+1
    lda pd_b1
    sec
    sbc pd_b0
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
pd_copy:
    lda (ptr4),y
    sta (pd_dst),y
    dey
    bpl pd_copy
    lda pd_dst
    clc
    adc #8
    sta pd_dst
    bcc pd_c1
    inc pd_dst+1
pd_c1:
    lda pc_n
    bne pd_c2
    dec pc_n+1
pd_c2:
    dec pc_n
    jmp pd_cells
pd_cells_done:
    lda #25
    sec
    sbc pd_b1
    jsr times40
    jsr rl_skip

    ; -- pass 2 and 3: the colour pairs to screen RAM, the third colours to colour RAM --
    lda #>SCREEN
    jsr pd_colours
    lda #>COLRAM
    ; fall through

; ---- one colour table: rows pic_r0 .. pic_r1-1 to the page A ----
pd_colours:
    sta tmp4
    lda pic_r0
    jsr times40
    lda pc_n
    sta pd_dst
    lda pc_n+1
    clc
    adc tmp4
    sta pd_dst+1
    jsr rl_skip
    lda pic_r1
    sec
    sbc pic_r0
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
    lda pc_n
    bne pc_b
    dec pc_n+1
pc_b:
    dec pc_n
    jmp pc_loop
pc_done:
    lda #25
    sec
    sbc pic_r1
    jsr times40
    jmp rl_skip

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

; ---- a picture in its band: A/X the picture, Y the first row, tmp6 the row after it ----
pic_show:
    sty pic_r0
    pha
    lda tmp6
    sta pic_r1
    pla
    jsr pic_draw
    lda pic_r0
    ldx pic_r1
    jmp band_set

; ---- the variables (the pointers are in zero page: rl_ptr, pd_src, pd_dict, pd_dst) ----
rl_n:    !byte 0
rl_rep:  !byte 0
rl_val:  !byte 0
pc_n:    !word 0
pd_b0:   !byte 0
pd_b1:   !byte 0
pic_r0:  !byte 0
pic_r1:  !byte 0
band_r0: !byte 0         ; the bitmap band's rows: band_r0 .. band_r1-1 (band_r1 = 0: none)
band_r1: !byte 0
band_on: !byte 0         ; its raster lines
band_off: !byte 0
