; -----------------------------------------------------------
; list.asm - lists: ui_count entries of ui_list, list_rows of them
; shown from row list_row0, the bar over one of them
; -----------------------------------------------------------

; ---- the shelf items (loc A, or all owned when A = $ff) into ui_list ----
collect_items:
    sta tmp3
    ldx #0
    ldy #0
ci_loop:
    lda it_loc,x
    beq ci_next
    lda tmp3
    cmp #$ff
    beq ci_take
    cmp it_loc,x
    bne ci_next
ci_take:
    txa
    sta ui_list,y
    iny
ci_next:
    inx
    cpx #MAX_ITEMS
    bne ci_loop
    sty ui_count
    rts

; ---- start a list: listvec, pickvec, backvec set; list_row0 / list_rows ----
list_start:
    ldy #0
    lda pickvec
    cmp ui_listof
    bne ls_new
    lda pickvec+1
    cmp ui_listof+1
    bne ls_new
    ldy ui_listsel       ; the same list again: where it was left
    cpy ui_count
    bcc ls_new
    ldy ui_count
    beq ls_new
    dey
ls_new:
    lda list_rows
    bne ls_sized
    lda win_last         ; all of the window but its last row
    sec
    sbc list_row0
    sta list_rows
ls_sized:
    sty ui_sel
    sty ui_listsel
    lda pickvec
    sta ui_listof
    lda pickvec+1
    sta ui_listof+1
    ldx #0
    tya                  ; the last row at most
    sec
    sbc list_rows
    bcc ls_top
    tax
    inx
ls_top:
    stx ui_top
    jsr list_draw
    lda selvec+1
    beq ls_go
    jsr mu_callsel
ls_go:
    +setupd list_update
    rts

list_draw:
    jsr bar_forget       ; its row is drawn anew
    ldx list_row0
    lda list_row0
    clc
    adc list_rows
    tay
    +ink LGREY
    jsr clear_rows
    lda ui_count
    bne ld_some
    lda list_row0
    sta prow
    lda #2
    sta pcol
    +sayc DIM, txt_nothing
    rts
ld_some:
    lda #0
    sta ui_i
ld_loop:
    lda ui_top
    clc
    adc ui_i
    cmp ui_count
    bcs ld_end
    sta ui_j
    lda list_row0
    clc
    adc ui_i
    tax
    lda ui_j
    jsr ld_call
    inc ui_i
    lda ui_i
    cmp list_rows
    bne ld_loop
ld_end:
    lda list_row0        ; the wall at the last row, or "more"
    clc
    adc list_rows
    sec
    sbc #1
    sta prow
    lda #38
    sta pcol
    +ink YELLOW
    lda ui_count
    sec
    sbc ui_top
    cmp list_rows
    beq ld_wall
    bcc ld_wall
    lda #$2b             ; '+'
    bne ld_mark
ld_wall:
    lda win_ink
    sta pcolor
    lda #$20
    ldx win_top
    beq ld_mark
    lda #WALL_RIGHT
ld_mark:
    jsr print_ch
    lda ui_sel
    sec
    sbc ui_top
    clc
    adc list_row0
    ldx #1
    ldy #BAR_END
    jmp bar_on
ld_call:
    sta tmp1
    stx prow
    lda #2
    sta pcol
    +ink LGREY
    lda tmp1
    jmp (listvec)

list_update:
    lda ui_count
    bne lu_some
    lda joynew
    and #JOY_FIRE
    bne lu_goback
    beq lu_keys
lu_some:
    lda joyrep
    and #JOY_UP | JOY_LEFT
    beq lu_down
    lda ui_sel
    beq lu_fire
    dec ui_sel
    lda ui_sel
    cmp ui_top
    bcs lu_moved
    sta ui_top
    jmp lu_moved
lu_down:
    lda joyrep
    and #JOY_DOWN | JOY_RIGHT
    beq lu_fire
    lda ui_sel
    clc
    adc #1
    cmp ui_count
    bcs lu_fire
    sta ui_sel
    sec
    sbc ui_top
    cmp list_rows
    bcc lu_moved
    inc ui_top
lu_moved:
    +sfx SFX_MOVE
    jsr list_draw
    lda selvec+1
    beq lu_fire
    jsr mu_callsel
lu_fire:
    lda joynew
    and #JOY_FIRE
    beq lu_keys
    lda ui_sel
    sta ui_listsel
    jmp (pickvec)
lu_keys:
    lda key
    cmp #KEY_BACK
    bne lu_done
lu_goback:
    jmp (backvec)
lu_done:
    rts

; ---- a standard item line: name (col 2), cond (col 21), A = list index ----
item_line:
    tax
    lda ui_list,x
    sta it
    tax
    lda it_type,x
    jsr print_item
    lda #20
    sta pcol
    ldx it
    lda it_cond,x
    pha
    lda it_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    ldx it
    lda it_flags,x
    and #F_KNOWNFAKE
    beq il_box
    +ink LRED
    lda #26
    sta pcol
    +prc txt_fake
    rts
il_box:
    lda it_flags,x
    and #F_BOXED
    beq il_done
    lda #26
    sta pcol
    +sayc CYAN, txt_boxed
il_done:
    rts

; ---- a list's "back" entry ($ff) at its end ----
list_add_back:
    ldy ui_count
    lda #$ff
    sta ui_list,y
    inc ui_count
    rts

; ---- X = the item of list entry A; carry set for the "back" entry ----
list_item:
    tax
    lda ui_list,x
    tax
    cmp #$ff
    rts

; ---- an item line, or "back" ----
item_or_back:
    tax
    lda ui_list,x
    cmp #$ff
    bne iob_item
    +sayc DIM, txt_back
    rts
iob_item:
    txa
    jmp item_line

; ---- the common list setup: rows, line and pick handlers, back ----
!macro list .row0, .rows, .line, .pick, .back {
    jsr list_set
    !word .line, .pick
    !byte .row0, .rows
    !word .back
}
list_set:
    jsr inline_args
    ldy #6
ls_arg:
    lda (inlptr),y       ; listvec, pickvec, list_row0, list_rows lie in this order
    sta listvec-1,y
    dey
    bne ls_arg
    ldy #7
    lda (inlptr),y
    sta backvec
    iny
    lda (inlptr),y
    sta backvec+1
    jsr inline_skip
    rts
