; -----------------------------------------------------------
; pic_band.asm - the band of a picture on and off the screen
; without a glimpse of its bytes as text
; -----------------------------------------------------------

; ---- the band's cells black: neither their text nor the bitmap shows while a picture is drawn ----
pic_black:
    lda pic_row
    sta tmp4
pbl_row:
    ldx tmp4
    jsr row_ptr
    ldy #39
    lda #0
pbl_cell:
    sta (scrlo),y
    sta (collo),y
    dey
    bpl pbl_cell
    inc tmp4
    lda tmp4
    sec
    sbc pic_row
    cmp pic_h
    bcc pbl_row
    rts

; ---- show the band of the picture being drawn ----
pic_band:
    lda pic_row
    clc
    adc pic_h
    tax
    lda pic_row
    jmp band_set

; ---- the picture off: its band is empty text before the beam is back at it. The disk needs it too: the
; KERNAL holds up the raster interrupt that switches between the text and the picture ----
picture_off:
    lda band_r1
    beq pof_done
pof_beam:
    lda band_off
    cmp SEED_RASTER
    bcs pof_beam         ; until the beam is below the picture
    ldy band_r1
    lda band_r0
    pha
    lda #0
    tax
    jsr band_set
    pla
    tax
    jmp clear_rows
pof_done:
    rts
