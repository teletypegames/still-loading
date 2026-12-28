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

; ---- tables of the garage's light ----
!macro hub_light_tables {
; each colour in the dark: a grey, the wall's black
dimmed:    !byte 0, 15, 12, 12, 11, 12, 11, 15, 12, 11, 12, 0, 11, 15, 12, 12
}

; ---- the garage's picture into HUB_ROWS rows from HUB_ROW on (pic_row and pic_h are set), still black: its colours
; go to HUBSCR and HUBCOL ----
!macro hub_draw {
    lda #<hub
    ldx #>hub
    jsr pic_cells
    jsr hub_year
    jsr pic_band
    lda #>HUBSCR
    jsr pd_colours
    lda #>HUBCOL
    jsr pd_colours
}

; ---- row X of the picture: the cells' colours on the screen, ptr3 and ptr4 as drawn (Y kept) ----
!macro hub_light_row {
    lda mul40lo+HUB_ROW,x
    sta ptr1
    sta ptr2
    sta ptr3
    sta ptr4
    lda mul40hi+HUB_ROW,x
    clc
    adc #>SCREEN
    sta ptr1+1
    adc #COLOFF
    sta ptr2+1
    lda mul40hi+HUB_ROW,x
    clc
    adc #>HUBSCR
    sta ptr3+1
    adc #(>HUBCOL) - (>HUBSCR)
    sta ptr4+1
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

; ---- the light is on the point ui_hot ----
!macro hub_light_ink {
}

; ---- the cell in column Y in the light (tmp3 not 0) or in the dark (Y kept) ----
!macro hub_light_cell {
    sei
    ldx #BANK_IO             ; the KERNAL out, the I/O in
    stx CPU_PORT
    lda (ptr4),y
    sta tmp4
    lda (ptr3),y
    ldx #BANK_KERNAL
    stx CPU_PORT
    cli
    ldx tmp3
    bne .put
    pha
    and #15
    tax
    lda dimmed,x
    sta tmp5
    pla
    lsr
    lsr
    lsr
    lsr
    tax
    lda dimmed,x
    asl
    asl
    asl
    asl
    ora tmp5
    ldx tmp4
    pha
    lda dimmed,x
    sta tmp4
    pla
.put:
    sta (ptr1),y
    lda tmp4
    sta (ptr2),y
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
