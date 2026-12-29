; -----------------------------------------------------------
; trade.asm - the window of a collector's offer
; -----------------------------------------------------------

trade_screen:
    +window PLACE_PHONE, txt_t_trade, 2, 18
    +say 3, 2, LGREY, txt_tr_from
    +ink WHITE
    ldx p_coll
    +prtab tx_coll_lo, tx_coll_hi
    +at 4, 8
    +ink DIM
    ldx p_coll
    +prtab tx_collint_lo, tx_collint_hi
    +say 6, 2, LGREY, txt_tr_gives
    +ink WHITE
    lda p_histype
    jsr print_item
    lda #30
    sta pcol
    +ink LGREY
    ldx p_hiscond
    +prtab tx_cond_lo, tx_cond_hi
    lda p_tkind
    beq tr_swap2
    +say 8, 2, LGREY, txt_tr_youpay
    +ink LRED
    jsr diff_neg_to_v
    jsr print_vmoney
    lda p_tkind
    cmp #TRADE_GRAILOFFER
    beq lbr3_screens
    jmp tr_menu
lbr3_screens:
    +say 9, 2, YELLOW, txt_tr_grail
    jmp tr_menu
tr_swap2:
    +say 7, 2, LGREY, txt_tr_yougive
    +ink WHITE
    ldx p_item
    lda it_type,x
    jsr print_item
    lda #30
    sta pcol
    +ink LGREY
    ldx p_item
    lda it_cond,x
    tax
    +prtab tx_cond_lo, tx_cond_hi
    +at 9, 2
    lda p_cashdiff+1
    bmi tr_pay
    +sayc LGREY, txt_tr_plus
    +ink LGREEN
    lda p_cashdiff
    sta v_lo
    lda p_cashdiff+1
    sta v_hi
    jsr print_vmoney
    jmp tr_menu
tr_pay:
    +sayc LGREY, txt_tr_youpay
    +ink LRED
    jsr diff_neg_to_v
    jsr print_vmoney
tr_menu:
    +say 11, 2, LGREY, txt_hg_est
    +ink WHITE
    lda p_histype
    sta q_t
    lda p_hiscond
    sta q_c
    lda #0
    sta q_f
    jsr estimate
    jsr print_band
    lda ui_msg
    beq tr_opts
    +at 13, 2
    cmp #1
    bne tr_m2
    +sayc LGREEN, txt_tr_better
    jmp tr_opts
tr_m2:
    +sayc LRED, txt_tr_cant
tr_opts:
    +ink LGREY
    +opt 15, 3, trade_accept, txt_tr_accept
    lda p_countered
    bne tr_nocounter
    +opt 16, 3, trade_counter, txt_tr_counter
tr_nocounter:
    +opt 17, 3, trade_decline, txt_tr_decline
    jmp menu_start

trade_accept:
    jsr accept
    bcc ta_no
    ldx #DID_TRADE
    lda p_histype
    jsr diary_cash
    +sfx SFX_CASH
    lda #0
    sta ui_msg
    jmp answer_done
ta_no:
    +sfx SFX_BAD
    lda #2
    sta ui_msg
    jmp trade_screen
trade_counter:
    jsr counter
    bcc tc_no
    +sfx SFX_OK
    lda #1
    sta ui_msg
    jmp trade_screen
tc_no:
    +sfx SFX_BAD
    +window PLACE_PHONE, txt_t_trade, 2, 7
    +say 3, 3, LRED, txt_tr_hungup
    lda #0
    sta ui_msg
    jmp ok_menu
trade_decline:
    lda #0
    sta ui_msg
    jmp answer_done
