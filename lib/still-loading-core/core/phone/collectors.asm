; -----------------------------------------------------------
; collectors.asm - the phone's window: the collectors
; -----------------------------------------------------------

PHONE_MENU_ROW = 10

phone_open:
    +window PLACE_PHONE, txt_t_phone, 2, 12
    lda #0
    sta ui_i
ph_row:
    lda ui_i
    clc
    adc #3
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda coll_minrep,x
    cmp g_rep
    beq ph_known
    bcc ph_known
    +ink DIM
    jmp ph_name
ph_known:
    +ink WHITE
ph_name:
    ldx ui_i
    +prtab tx_coll_lo, tx_coll_hi
    lda #17
    sta pcol
    +ink DIM
    ldx ui_i
    +prtab tx_collint_lo, tx_collint_hi
    ldx ui_i
    lda coll_minrep,x
    beq ph_next
    lda #34
    sta pcol
    +ink YELLOW
    ldx ui_i
    lda coll_minrep,x
    tax
ph_star:
    lda #$2a
    stx tmp4
    jsr print_ch
    ldx tmp4
    dex
    bne ph_star
ph_next:
    inc ui_i
    lda ui_i
    cmp #NUM_COLLECTORS
    bne ph_row
    jsr menu_reset
    +ink LGREY
    +opt PHONE_MENU_ROW, 3, phone_pick, txt_ph_call
    +optback PHONE_MENU_ROW + 1, 3, hub_init, txt_back
    jmp menu_start

phone_pick:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_PHONE, txt_t_phone, 2, 0
    +list 3, 0, item_or_back, phone_item, phone_open
    jmp list_start
phone_item:
    jsr list_item
    bne pi_go
    jmp phone_open
pi_go:
    stx ui_item
call_item:
    ldx ui_item
    jsr call_about
    cmp #$ff
    beq ci2_nobody
    sta ui_j
    ldy ui_item
    ldx #DID_CALL
    lda it_type,y
    jsr diary_free
    +window PLACE_PHONE, txt_t_phone, 2, 7
    +at 3, 3
    +ink WHITE
    ldx ui_j
    +prtab tx_coll_lo, tx_coll_hi
    +sayc LGREY, txt_ph_callback
    +sfx SFX_OK
    jsr menu_reset
    +ink LGREY
    +optback 6, 3, hub_init, txt_continue
    jmp menu_start
ci2_nobody:
    lda #<txt_ph_nobody
    ldx #>txt_ph_nobody
    jmp say_no
