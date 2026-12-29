; -----------------------------------------------------------
; life.asm - what moves in the garage: the cat, and the car on
; its way to a market or an expo
; -----------------------------------------------------------

; ============================================================
; the cat. The picture shows it without its tail, its eyes open. gfx/cat.asm has masks, eight bytes a cell:
; the dots a mask leaves out turn black. CAT_TAILS tails of CAT_TAIL cells, then the eyes shut
; ============================================================
CAT_CELLS = 6
CAT_TAIL  = 4
CAT_TAILS = 4
CAT_BLINK = CAT_TAILS * CAT_TAIL * 8 ; the place of the eyes' masks
CAT_ROW   = 12           ; the picture's rows and columns
CAT_TAIL_COL = 38
CAT_EYES_COL = 34

!macro cat_cell .row, .col {
    !word BITMAP + (HUB_ROW + .row) * 320 + .col * 8
}
cat_at:
    +cat_cell CAT_ROW, CAT_TAIL_COL
    +cat_cell CAT_ROW, CAT_TAIL_COL + 1
    +cat_cell CAT_ROW + 1, CAT_TAIL_COL
    +cat_cell CAT_ROW + 1, CAT_TAIL_COL + 1
    +cat_cell CAT_ROW, CAT_EYES_COL
    +cat_cell CAT_ROW, CAT_EYES_COL + 1
; the tail's way, a step each CAT_TIME frames: it lies still for a while, then swings
cat_way:   !byte 0, 0, 0, 0, 0, 1, 2, 3, 2, 1, 2, 3, 3, 2, 1, 0
cat_time:  !byte 0

; ---- X = cell ui_i: ptr3 its bytes in the bitmap, ptr2 its unmasked ones ----
cat_ptrs:
    lda ui_i
    asl
    tax
    lda cat_at,x
    sta ptr3
    lda cat_at+1,x
    sta ptr3+1
    lda ui_i
    asl
    asl
    asl
    adc #<CATSAVE
    sta ptr2
    lda #>CATSAVE
    adc #0
    sta ptr2+1
    ldy #7
    rts

; ---- a new picture: keep the cells as they are ----
cat_new:
    lda #CAT_CELLS - 1
    sta ui_i
cnw_cell:
    jsr cat_ptrs
cnw_line:
    +hub_peek
    sta (ptr2),y
    dey
    bpl cnw_line
    dec ui_i
    bpl cnw_cell
    lda #0
    sta cat_time
    ; fall through

; ---- the cat's next moment ----
cat_move:
    lda cat_time
    inc cat_time
    lsr
    and #15
    tax
    lda cat_way,x        ; the tail: its masks from * 32 on
    asl
    asl
    asl
    asl
    asl
    sta cat_mask
    lda #0
cmv_cell:
    sta ui_i
    cmp #CAT_TAIL
    bne cmv_mask
    lda #CAT_BLINK
    sta cat_mask
cmv_mask:
    jsr cat_ptrs
cmv_line:
    +hub_peek_saved
    sta tmp1
    lda ui_i
    cmp #CAT_TAIL
    bcc cmv_shut
    lda cat_time         ; the eyes: shut for one moment of 32
    and #31
    bne cmv_open
cmv_shut:
    tya
    clc
    adc cat_mask
    tax
    lda cat,x
    and tmp1
    sta tmp1
cmv_open:
    lda tmp1
    sta (ptr3),y
    dey
    bpl cmv_line
    lda cat_mask
    clc
    adc #8
    sta cat_mask
    lda ui_i
    clc
    adc #1
    cmp #CAT_CELLS
    bne cmv_cell
    rts
cat_mask: !byte 0

; ============================================================
; the car drives out: its rows go to the left, cell by cell, and what is behind it shows again
; ============================================================
CAR_ROW   = 10
CAR_ROWS  = 5
CAR_STEPS = 16           ; its last column is the one before the steps left
CAR_FLOOR = 17           ; a column without the car: what is behind it
DESK_LEG  = 12           ; but for the desk's leg in its first row,
DESK_TWIN = 21           ; which looks like the other one

hub_drive:
    lda #CAR_STEPS
    sta ui_mg
hdr_step:
    lda ui_mg
    and #3
    bne hdr_quiet
    +sfx SFX_NEXT
hdr_quiet:
    lda #0
    sta ui_i
hdr_row:
    lda ui_i
    clc
    adc #CAR_ROW
    tax
    +hub_row
    txa
    clc
    adc #HUB_ROW
    jsr bm_row_ptr
    lda pd_dst
    sta ptr3
    sec
    sbc #8
    sta ptr2             ; a cell to the left
    lda pd_dst+1
    sta ptr3+1
    sbc #0
    sta ptr2+1
    ldx ui_mg
    dex
    stx ui_j
    beq hdr_left         ; no cell of it is left to move
    txa
    asl
    asl
    asl
    adc #8
    sta ui_mg+1          ; the byte after its last cell
    ldy #8
hdr_byte:
    +hub_peek
    sta (ptr2),y
    iny
    cpy ui_mg+1
    bne hdr_byte
    ldy #0               ; the colours the same way
hdr_colour:
    iny
    lda (ptr1),y
    pha
    lda (ptr4),y
    dey
    sta (ptr4),y
    pla
    sta (ptr1),y
    iny
    cpy ui_j
    bne hdr_colour
hdr_left:
    ldx #CAR_FLOOR       ; what was behind its last cell
    lda ui_i
    bne hdr_behind
    lda ui_j
    cmp #DESK_LEG
    bne hdr_behind
    ldx #DESK_TWIN
hdr_behind:
    txa
    tay
    lda (ptr1),y
    pha
    lda (ptr4),y
    ldy ui_j
    sta (ptr4),y
    pla
    sta (ptr1),y
    txa
    asl
    asl
    asl
    adc ptr3
    sta ptr2
    lda ptr3+1
    adc #0
    sta ptr2+1
    lda ui_j
    asl
    asl
    asl
    adc ptr3
    sta ptr3
    bcc hdr_floor
    inc ptr3+1
hdr_floor:
    ldy #7
hdr_line:
    +hub_peek_saved
    sta (ptr3),y
    dey
    bpl hdr_line
    inc ui_i
    lda ui_i
    cmp #CAR_ROWS
    beq hdr_next
    jmp hdr_row
hdr_next:
    jsr win_wait
    jsr win_wait
    dec ui_mg
    beq hdr_done
    jmp hdr_step
hdr_done:
    rts
