; -----------------------------------------------------------
; window.asm - the windows over the garage: they grow from the
; panel up over the picture, which stays above them. A screen
; that is a place of its own takes the whole screen (scr_open)
;
; A window has its own rows and columns: win_dy, win_left and
; win_right (base/text.asm) put what is printed inside its walls
; -----------------------------------------------------------

WIN_LAST   = 22          ; the last screen row inside; the bottom edge is below it
WIN_LEAST  = 6           ; rows inside, at least
WIN_MOST   = 17          ; and at most, of a window as long as its list
WIN_START  = 18          ; the top edge before the first step, under the picture
WIN_STEP   = 2           ; rows a frame pair
WALL_LEFT  = $75         ; a block at the left of its character
WALL_RIGHT = $76
WALL_BELOW = $78         ; at the top of its row: it meets the walls above in square corners
SOLID      = $a0         ; a space, reversed

win_top:   !byte 0       ; the screen row of its top edge (0: no window)
win_ink:   !byte 0
win_first: !byte 0       ; its first and last row, as the screen's code counts them
win_last:  !byte 0
win_title: !word 0
win_to:    !byte 0       ; the row the top edge grows to
title_row: !byte 1       ; where the title is
win_inks:  !byte LBLUE, CYAN, LRED, LGREEN, LGREY, PURPLE, LRED, LGREY ; by PLACE_*

; ---- +window: place, title, first row, last row (0: as many as the list in ui_count needs) follow the jsr ----
win_open:
    jsr inline_args
    ldy #5
    lda (inlptr),y
    sta win_last
    dey
    lda (inlptr),y
    sta win_first
    dey
    lda (inlptr),y
    sta txthi
    dey
    lda (inlptr),y
    sta txtlo
    dey
    lda (inlptr),y
    sta ui_place
    tax
    lda win_inks,x
    sta win_ink
    ldy #5
    jsr inline_skip
    jsr text_of
    lda txtlo
    sta win_title
    lda txthi
    sta win_title+1
    jsr menu_reset
    lda #0
    sta scr_pic
    sta firehold         ; a press the old screen saw does not choose on the new one
    sta fire_now
    lda win_last
    bne wo_sized
    lda ui_count         ; the list's rows, the head above them, a message below
    clc
    adc #2
    cmp #WIN_LEAST
    bcs wo_most
    lda #WIN_LEAST
wo_most:
    cmp #WIN_MOST
    bcc wo_rows
    lda #WIN_MOST
wo_rows:
    clc
    adc win_first
    sbc #0               ; (carry clear: one less)
    sta win_last
wo_sized:
    lda ui_i             ; the caller's
    pha
    lda ui_j
    pha
    lda hub_drawn
    bne wo_garage
    jsr hub_picture
wo_garage:
    jsr hub_unframe      ; the window takes the eye now
    pla
    sta ui_j
    pla
    sta ui_i
    lda #WIN_LAST - 1
    sec
    sbc win_last
    clc
    adc win_first
    sta win_to
    jsr win_whole
    jsr bar_draw
    lda win_top
    bne wo_open
    lda #WIN_START
    sta win_top
    +sfx SFX_MOVE
    lda win_top
wo_open:
    cmp win_to
    bcs wo_status
    sta win_to           ; a window over a window does not shrink
wo_status:
    jsr status_row
    jsr win_edges
wo_grow:
    lda win_top
    sta win_from
    cmp win_to
    beq wo_grown
    sbc #WIN_STEP
    cmp win_to
    bcs wo_step
    lda win_to
wo_step:
    sta win_top
    tax
    dex                  ; the row above the edge is black: the raster switches there
    jsr win_black
    jsr win_band
    jsr win_edges
    jmp wo_grow
wo_grown:
    ldx win_top
    inx
    txa
    sec
    sbc win_first
    sta win_dy
    lda #1
    sta win_left
    sta ui_titleend
    lda #38
    sta win_right
    ldx win_first
    dex
    stx title_row
    jsr title_more
    lda win_title
    ldx win_title+1
    jsr print_z
    jmp title_close

win_from: !byte 0

; ---- the picture's band ends above row win_top - 1 ----
win_band:
    ldx win_top
    dex
win_band_to:
    lda #HUB_ROW
    jsr band_set
; ---- the next frame; the effects go on ----
win_wait:
    lda frame
wwt_loop:
    cmp frame
    beq wwt_loop
    jmp sfx_update

; ---- rows X .. win_from black in both modes ----
win_black:
    jsr row_ptr
    ldy #39
    lda #0
wbl_cell:
    sta (scrlo),y
    sta (collo),y
    dey
    bpl wbl_cell
    inx
    cpx win_from
    bcc win_black
    beq win_black
    rts

; ---- the whole screen again, for what is printed ----
win_whole:
    lda #0
    sta win_dy
    sta win_left
    lda #39
    sta win_right
    rts

; ---- no window, no garage: a screen of its own comes ----
win_off:
    jsr win_whole
    lda #0
    sta win_top
    sta hub_drawn
    lda #1
    sta title_row
    rts

; ---- the edges and the empty inside, from row win_top on ----
win_edges:
    lda win_ink
    sta pcolor
    ldx win_top
    lda #SOLID
    jsr hline
    ldx win_top
    inx
    ldy #WIN_LAST + 1
    jsr clear_rows
    ldx win_top
wed_row:
    inx
    cpx #WIN_LAST + 1
    beq wed_below
    jsr row_ptr
    ldy #0
    lda #WALL_LEFT
    sta (scrlo),y
    ldy #39
    lda #WALL_RIGHT
    sta (scrlo),y
    bne wed_row
wed_below:
    lda #WALL_BELOW
    jmp hline

; ---- the top edge with its title, reversed ----
win_tint:
    ldx win_top
    jsr row_ptr
    ldy #39
wti_cell:
    lda (scrlo),y
    ora #REVERSED
    sta (scrlo),y
    dey
    bpl wti_cell
    rts

; ============================================================
; the bar over the selected row
; ============================================================
BAR_INK  = YELLOW
BAR_END  = 37            ; its last column, but for an entry to the right
BAR_NONE = $ff

bar_row:  !byte BAR_NONE
bar_from: !byte 0
bar_to:   !byte 0

; ---- row A, columns X .. Y: reversed, in one colour ----
bar_on:
    sta bar_row
    txa
    clc
    adc win_left
    sta bar_from
    tya
    clc
    adc win_left
    sta bar_to
    jsr bar_ptr
bon_cell:
    lda (collo),y
    sta ui_ink,y
    lda #BAR_INK
    sta (collo),y
    lda (scrlo),y
    ora #REVERSED
    sta (scrlo),y
    dey
    bmi bon_done
    cpy bar_from
    bcs bon_cell
bon_done:
    rts

; ---- off again: the row as it was ----
bar_off:
    lda bar_row
    cmp #BAR_NONE
    beq bon_done
    jsr bar_ptr
bof_cell:
    lda ui_ink,y
    sta (collo),y
    lda (scrlo),y
    and #$ff - REVERSED
    sta (scrlo),y
    dey
    bmi bar_forget
    cpy bar_from
    bcs bof_cell
bar_forget:
    lda #BAR_NONE
    sta bar_row
    rts

bar_ptr:
    ldx bar_row
    jsr win_row_ptr
    ldy bar_to
    rts
