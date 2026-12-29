; -----------------------------------------------------------
; booth.asm - the window of the expo: book a booth, choose up to six
; items
; -----------------------------------------------------------

; ---- drop the picked items that have left the shelf ----
expo_prune:
    ldx #0
    ldy #0
epr_loop:
    cpx ui_npick
    beq epr_done
    stx tmp4
    lda ui_pick,x
    tax
    lda it_loc,x
    cmp #LOC_SHELF
    bne epr_next
    txa
    sta ui_pick,y
    iny
epr_next:
    ldx tmp4
    inx
    bne epr_loop
epr_done:
    sty ui_npick
    rts

expo_open:
    jsr expo_prune
    +window PLACE_EXPO, txt_t_expo, 2, 18
    jsr next_expo
    sta ui_slot
    cmp #$ff
    bne eo_go
    +say 3, 3, LGREY, txt_eo_none
    jsr menu_reset
    +ink LGREY
    +optback 5, 3, hub_init, txt_back
    jmp menu_start
eo_go:
    +at 3, 3
    +ink WHITE
    ldx ui_slot
    +prtab tx_expo_lo, tx_expo_hi
    +at 4, 3
    jsr print_expo_day
    +at 5, 3
    jsr print_theme
    ldx ui_slot
    lda g_expobooked,x
    beq eo_free
    +say 7, 3, LGREEN, txt_eo_booked
    lda #LOC_EXPO
    jsr collect_items
    lda #8
    sta ui_i
    ldx #0
eo_show:
    cpx ui_count
    beq eo_bmenu
    stx ui_j
    lda ui_i
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldy ui_j
    ldx ui_list,y
    lda it_type,x
    jsr print_item
    inc ui_i
    ldx ui_j
    inx
    bne eo_show
eo_bmenu:
    jsr menu_reset
    +ink LGREY
    +optback 15, 3, hub_init, txt_back
    jmp menu_start
eo_free:
    +say 7, 3, LGREY, txt_eo_table
    lda #8
    sta ui_i
    ldx #0
eo_pk:
    cpx ui_npick
    beq eo_menu
    stx ui_j
    lda ui_i
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldy ui_j
    ldx ui_pick,y
    lda it_type,x
    jsr print_item
    inc ui_i
    ldx ui_j
    inx
    bne eo_pk
eo_menu:
    jsr menu_reset
    +ink LGREY
    +opt 14, 3, expo_choose, txt_eo_choose
    +opt 15, 3, expo_book, txt_eo_book
    +optback 16, 3, hub_init, txt_back
    lda #<expo_detail
    sta selvec
    lda #>expo_detail
    sta selvec+1
    jmp menu_start

; ---- row 18: what fills the booth, on the first entry ----
expo_detail:
    +ink LGREY
    ldx #18
    ldy #19
    jsr clear_rows
    lda menu_sel
    bne exd_done
    +say 18, 1, LGREY, txt_eo_note
exd_done:
    rts

expo_book:
    lda ui_slot
    jsr book_expo
    bcc eb_no
    ldx #DID_BOOTH
    lda ui_slot
    jsr diary_cash
    +sfx SFX_CASH
    lda #0
    sta ui_npick
    jmp expo_open
eb_no:
    lda #<txt_cant_expo
    ldx #>txt_cant_expo
    jmp say_no

; ---- toggle shelf items in and out of ui_pick ----
expo_choose:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_EXPO, txt_t_expo, 2, 0
    +say 2, 1, DIM, txt_eo_pick
    +list 3, 0, pick_line, expo_toggle, expo_open
    jmp list_start
pick_line:
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq pkl_done
    jsr in_pick
    bcc pkl_done
    lda #34
    sta pcol
    +sayc LGREEN, txt_mark
pkl_done:
    rts

; ---- carry set when item A is in ui_pick (Y = its place) ----
in_pick:
    ldy #0
ip2_loop:
    cpy ui_npick
    beq ip2_no
    cmp ui_pick,y
    beq ip2_yes
    iny
    bne ip2_loop
ip2_no:
    clc
    rts
ip2_yes:
    sec
    rts

expo_toggle:
    jsr list_item
    bne et_go
    jmp expo_open
et_go:
    txa
    jsr in_pick
    bcs et_out
    ldy ui_npick
    cpy #MAX_EXPO
    bcs et_full
    sta ui_pick,y
    inc ui_npick
    +sfx SFX_OK
    jmp list_draw
et_out:
et_shift:                ; drop place Y
    lda ui_pick+1,y
    sta ui_pick,y
    iny
    cpy ui_npick
    bcc et_shift
    dec ui_npick
    +sfx SFX_MOVE
    jmp list_draw
et_full:
    +sfx SFX_BAD
    rts
