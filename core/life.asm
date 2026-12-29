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
; the car drives out to the right, cell by cell, past what stands there. LOADBUF, free now, keeps the floor
; behind it, a page a row: CAR_KEPT columns from CAR_SIDE on, their bitmap, then their two rows of colours
; ============================================================
CAR_ROW   = 10
CAR_ROWS  = 5
CAR_COL   = 1            ; its first column
CAR_SIDE  = 15
CAR_KEPT  = 40 - CAR_SIDE
CAR_INKS  = CAR_KEPT * 8 ; the place of the colours in the page
CAR_LUMS  = CAR_INKS + CAR_KEPT
!if CAR_LUMS + CAR_KEPT > 256 or <LOADBUF != 0 or CAR_ROWS * 256 > LOADBUF_SIZE { !error "the floor behind the car has no place" }
car_cells: !byte 11, 14, 15, 15, 15 ; how many cells each row of it has
car_clear: !byte 15, 15, 16, 16, 16 ; the first column kept without the car
car_floor: !byte 15, 17, 17, 17, 17 ; what the columns before it show

hub_drive:
    lda #0
    sta ui_i
hdr_keep:
    jsr car_row
    lda ptr3
    clc
    adc #CAR_SIDE * 8
    sta ptr3
    bcc hdr_kept
    inc ptr3+1
hdr_kept:
    ldy #0
hdr_line:
    +hub_peek
    sta (ptr2),y
    iny
    cpy #CAR_INKS
    bne hdr_line
    ldy #39
hdr_ink:
    lda #CAR_INKS - CAR_SIDE
    sta ptr2
    lda (ptr1),y
    sta (ptr2),y
    lda #CAR_LUMS - CAR_SIDE
    sta ptr2
    lda (ptr4),y
    sta (ptr2),y
    dey
    cpy #CAR_SIDE
    bcs hdr_ink
    inc ui_i
    lda ui_i
    cmp #CAR_ROWS
    bne hdr_keep
    lda #CAR_COL
    sta ui_j             ; the column it leaves
hdr_step:
    lda ui_j
    and #3
    bne hdr_quiet
    +sfx SFX_NEXT
hdr_quiet:
    lda #0
    sta ui_i
hdr_row:
    jsr car_row
    lda #0
    sta tmp1
    lda ui_j
    asl
    asl
    asl
    rol tmp1             ; (the columns end at 39: the first two shifts lose nothing)
    clc
    adc ptr3
    sta ptr3
    lda tmp1
    adc ptr3+1
    sta ptr3+1
    ldx ui_i
    lda #39              ; the cells that still go on: as many as the screen has room for
    sec
    sbc ui_j
    cmp car_cells,x
    bcc hdr_cells
    lda car_cells,x
hdr_cells:
    sta ui_mg
    tax
    beq hdr_floor
    lda ptr3
    clc
    adc #8
    sta ptr2
    lda ptr3+1
    adc #0
    sta ptr2+1
    lda ui_mg
    asl
    asl
    asl
    tay
hdr_byte:
    dey
    +hub_peek
    sta (ptr2),y
    cpy #0
    bne hdr_byte
    lda ui_j
    clc
    adc ui_mg
    tay
hdr_colour:
    dey
    lda (ptr1),y
    pha
    lda (ptr4),y
    iny
    sta (ptr4),y
    pla
    sta (ptr1),y
    dey
    cpy ui_j
    bne hdr_colour
hdr_floor:
    ldx ui_i             ; the floor into the cell it left
    lda #>LOADBUF
    clc
    adc ui_i
    sta ptr2+1
    lda ui_j
    cmp car_clear,x
    bcs hdr_behind
    lda car_floor,x
hdr_behind:
    sec
    sbc #CAR_SIDE
    sta ui_mg
    asl
    asl
    asl
    sta ptr2
    ldy #7
hdr_dots:
    lda (ptr2),y
    sta (ptr3),y
    dey
    bpl hdr_dots
    lda ui_mg
    sta ptr2
    ldy #CAR_INKS
    lda (ptr2),y
    ldy ui_j
    sta (ptr1),y
    ldy #CAR_LUMS
    lda (ptr2),y
    ldy ui_j
    sta (ptr4),y
    inc ui_i
    lda ui_i
    cmp #CAR_ROWS
    beq hdr_next
    jmp hdr_row
hdr_next:
    jsr win_wait
    inc ui_j
    lda ui_j
    cmp #40
    beq hdr_done
    jmp hdr_step
hdr_done:
    rts

; ---- row ui_i of the car: ptr1 and ptr4 its colours, ptr3 its bitmap, ptr2 its page in LOADBUF ----
car_row:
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
    lda pd_dst+1
    sta ptr3+1
    lda #0
    sta ptr2
    lda #>LOADBUF
    clc
    adc ui_i
    sta ptr2+1
    rts
