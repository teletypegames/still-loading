; -----------------------------------------------------------
; menu.asm - menus: entries at a row and a column, the bar over the
; selected one; the "continue" entry, a message with the bad sound
; -----------------------------------------------------------

menu_reset:
    lda #0
    sta menu_count
    sta menu_sel
    sta adjvec+1
    sta backvec+1
    sta selvec+1
    sta cm_rows
    jmp bar_forget

; ---- add an entry: A = row, X = col, tmp6 = handler lo, Y = handler hi ----
menu_add:
    stx tmp5
    ldx menu_count
    sta menu_row,x
    lda tmp5
    sta menu_col,x
    lda tmp6
    sta menu_lo,x
    tya
    sta menu_hi,x
    inc menu_count
    rts

; ---- +opt: row, col, handler, text follow the jsr ----
menu_opt:
    jsr inline_args
    ldy #1
    ldx menu_count
    lda (inlptr),y
    sta menu_row,x
    sta prow
    iny
    lda (inlptr),y
    sta menu_col,x
    sta pcol
    iny
    lda (inlptr),y
    sta menu_lo,x
    iny
    lda (inlptr),y
    sta menu_hi,x
    iny
    lda (inlptr),y
    sta txtlo
    iny
    lda (inlptr),y
    sta txthi
    inc menu_count
    jsr inline_skip
    jmp print_place

; ---- "back" does what the entry added last does ----
menu_back:
    ldx menu_count
    lda menu_lo-1,x
    sta backvec
    lda menu_hi-1,x
    sta backvec+1
    rts

; ---- the bar over the selected entry, up to the next one in its row ----
menu_draw:
    lda cm_rows
    beq md2_rows
    jmp center_draw
md2_rows:
    jsr bar_off
    ldx menu_sel
    cpx menu_count
    bcs md2_done
    lda menu_row,x
    sta tmp3
    ldy #BAR_END
    ldx menu_count
    dex
md2_find:
    lda menu_row,x
    cmp tmp3
    bne md2_fnext
    stx tmp4
    lda menu_col,x
    ldx menu_sel
    cmp menu_col,x
    beq md2_fback
    bcc md2_fback
    sbc #3
    tay
    bne md2_bar
md2_fback:
    ldx tmp4
md2_fnext:
    dex
    bpl md2_find
md2_bar:
    ldx menu_sel
    lda menu_col,x
    tax
    dex
    lda tmp3
    jmp bar_on
md2_done:
    rts

; ---- a menu's frame: move, adjust, choose, go back ----
menu_update:
    lda menu_count
    beq mu_keys
    lda joyrep
    and #JOY_UP
    bne mu_prev
    lda joyrep
    and #JOY_DOWN
    bne mu_next
    lda adjvec+1
    bne mu_adjust
    lda joyrep
    and #JOY_LEFT
    bne mu_prev
    lda joyrep
    and #JOY_RIGHT
    bne mu_next
    jmp mu_fire
mu_adjust:
    lda joyrep
    and #JOY_LEFT
    beq mu_right
    lda #$ff
    jmp mu_adj
mu_right:
    lda joyrep
    and #JOY_RIGHT
    beq mu_fire
    lda #1
mu_adj:
    jsr mu_calladj
    jmp mu_fire
mu_prev:
    lda menu_sel
    bne mu_dec
    lda menu_count
    sta menu_sel
mu_dec:
    dec menu_sel
    jmp mu_moved
mu_next:
    inc menu_sel
    lda menu_sel
    cmp menu_count
    bcc mu_moved
    lda #0
    sta menu_sel
mu_moved:
    +sfx SFX_MOVE
    jsr menu_draw
    lda selvec+1
    beq mu_fire
    jsr mu_callsel
mu_fire:
    lda joynew
    and #JOY_FIRE
    beq mu_keys
    ldx menu_sel
    lda menu_lo,x
    sta ptr4
    lda menu_hi,x
    sta ptr4+1
    jmp (ptr4)
mu_keys:
    lda key
    cmp #KEY_BACK
    bne mu_done
    lda backvec+1
    beq mu_done
    jmp (backvec)
mu_done:
    rts
mu_calladj:
    jmp (adjvec)
mu_callsel:
    jmp (selvec)

; ---- start a menu screen: draw the cursor, run the menu each frame ----
menu_start:
    jsr pic_pending
    jsr menu_draw
    lda selvec+1
    beq ms_go
    jsr mu_callsel
ms_go:
    +setupd menu_update
    rts

; ---- "continue" at row 22, or above the window's last row: back to the garage ----
ok_menu:
    +ink LGREY
    ldx #22
    lda win_top
    beq okm_row
    ldx win_last
    dex
okm_row:
    stx okm_at
    jsr menu_opt
okm_at:
    !byte 22, 3
    !word answer_done, txt_continue
    jsr menu_back
    jmp menu_start

; ---- a message on row 22 or the window's last one (A lo, X hi) in light red, with the bad sound ----
say_no:
    pha
    txa
    pha
    +sfx SFX_BAD
    +ink LRED
    ldx #22
    lda win_top
    beq sno_row
    ldx win_last
sno_row:
    stx prow
    txa
    tay
    iny
    jsr clear_rows
    lda #1
    sta pcol
    pla
    sta txthi
    pla
    sta txtlo
    jmp print_place
