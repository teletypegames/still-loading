; -----------------------------------------------------------
; pic_colours.asm - the pictures: a colour table onto the screen, the
; bitmap address of a row
; -----------------------------------------------------------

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
