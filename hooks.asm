; -----------------------------------------------------------
; hooks.asm - what lib/still-loading-core asks of the machine:
; macros and names (its README lists them; no bytes)
; -----------------------------------------------------------

BORDER = VIC_BORDER
SEED_TIMER  = CIA1_TALO
SEED_RASTER = VIC_RASTER
PHONE_PIC_ROW  = 15
PHONE_MENU_ROW = 12

; ---- tables of the flashing point's code ----
!macro hub_light_tables {
; a lighter colour for each
lighter:   !byte 11, 1, 10, 1, 14, 13, 14, 1, 10, 8, 7, 12, 15, 1, 3, 1
}

; ---- the garage's picture into rows 0 .. HUB_ROWS-1 (pic_row and pic_h are set), and a copy of its colours for the flashing point ----
!macro hub_draw {
    lda #<hub
    ldx #>hub
    jsr pic_draw
    ldx #0               ; the picture's screen colours, for the flashing point
.copy:
    !for p, 0, 2 {
    lda SCREEN + p * 200,x
    sta HUBSCR + p * 200,x
    }
    inx
    cpx #200
    bne .copy
}

; ---- the status bar is drawn, A = 0: the picture may show ----
!macro hub_shown {
    ldx #HUB_ROWS
    jsr band_set
}

; ---- row X of the picture: ptr1 the colour bytes on the screen, ptr3 the ones as drawn ----
!macro hub_light_row {
    lda mul40lo,x
    sta ptr1
    sta ptr2
    sta ptr3
    lda mul40hi,x
    clc
    adc #>SCREEN
    sta ptr1+1
    lda mul40hi,x
    clc
    adc #>COLRAM
    sta ptr2+1
    lda mul40hi,x        ; ptr3: the picture's screen colours of the row
    sta ptr3+1
    lda ptr3
    clc
    adc #<HUBSCR
    sta ptr3
    lda ptr3+1
    adc #>HUBSCR
    sta ptr3+1
}

; ---- A = a colour byte as drawn (it lies in the RAM under the KERNAL) ----
!macro hub_light_get {
    sei
    ldx #BANK_IO             ; the KERNAL out, the I/O in
    stx CPU_PORT
    lda (ptr3),y
    ldx #BANK_KERNAL
    stx CPU_PORT
    cli
}

; ---- A = a colour byte as drawn -> A = the same, lighter (uses tmp4) ----
!macro hub_lighter {
    pha
    and #15
    tax
    lda lighter,x
    sta tmp4
    pla
    lsr
    lsr
    lsr
    lsr
    tax
    lda lighter,x
    asl
    asl
    asl
    asl
    ora tmp4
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
