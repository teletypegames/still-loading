; -----------------------------------------------------------
; hooks.asm - what lib/still-loading-core asks of the machine:
; macros and names (its README lists them; no bytes)
; -----------------------------------------------------------

BORDER = VIC_BORDER
SEED_TIMER  = CIA1_TALO
RASTER_LINE = VIC_RASTER

; ---- around the KERNAL's disk calls: it is always in here ----
!macro disk_in {
}
!macro disk_out {
}
; ---- A = the byte at (ptr1),y for the disk ----
!macro disk_peek {
    lda (ptr1),y
}

; ---- the garage: its colour codes and tables; the frame's bit pair is %11, the colour RAM's ----
HUB_YELLOW  = YELLOW
HUB_BLUE    = BLUE
HUB_OFF     = GREY
HUB_DAY     = RED
HUB_DAY_OFF = LGREY
!macro hub_tables {
pulse:     !byte ORANGE, LRED, YELLOW, WHITE, WHITE, WHITE, YELLOW, LRED
hub_ink:   !byte 0       ; the frame's colour now
}

; ---- the garage's picture into HUB_ROWS rows from HUB_ROW on (pic_row and pic_h are set) ----
!macro hub_draw {
    lda #<hub
    ldx #>hub
    jsr pic_cells
    jsr hub_year         ; before it shows
    jsr pic_paint
}

; ---- row X of the picture: ptr1 the colour pairs, ptr4 the third colours (Y kept) ----
!macro hub_row {
    lda mul40lo+HUB_ROW,x
    sta ptr1
    sta ptr4
    lda mul40hi+HUB_ROW,x
    clc
    adc #>SCREEN
    sta ptr1+1
    adc #COLOFF
    sta ptr4+1
}

; ---- A = a byte of the RAM under the KERNAL: the bitmap's at (ptr3),y, the saved one at (ptr2),y ----
!macro hub_peek_at .pointer {
    sei
    ldx #BANK_IO             ; the KERNAL out, the I/O in
    stx CPU_PORT
    lda (.pointer),y
    ldx #BANK_KERNAL
    stx CPU_PORT
    cli
}
!macro hub_peek {
    +hub_peek_at ptr3
}
!macro hub_peek_saved {
    +hub_peek_at ptr2
}

; ---- the cell in column Y: the colour tmp3 becomes another, tmp4 = the two exclusive-ored ----
!macro hub_recolour {
    lda (ptr1),y
    eor tmp3
    and #$0f
    bne .high
    lda tmp4
    and #$0f
    eor (ptr1),y
    sta (ptr1),y
.high:
    lda (ptr1),y
    eor tmp3
    and #$f0
    bne .third
    lda tmp4
    and #$f0
    eor (ptr1),y
    sta (ptr1),y
.third:
    lda (ptr4),y
    eor tmp3
    and #$0f
    bne .done
    lda tmp4
    eor (ptr4),y
    sta (ptr4),y
.done:
}

; ---- the frame's colour in the cell of column ui_j ----
!macro hub_frame_ink {
    ldy ui_j
    lda hub_ink
    sta (ptr4),y
    lda tmp3
    cmp #FRAME_INK
    bne .bitmap
    rts
.bitmap:
}

; ---- the frame's colour becomes A ----
!macro hub_pulse_frame {
    sta hub_ink
    lda #FRAME_INK
    jmp hub_frame
}

; ---- the end of text_mode: wait until the whole screen shows text ----
!macro text_mode_done {
    lda frame
.wait:
    cmp frame
    beq .wait
    lda #BLACK
    sta VIC_BG
    rts
}
