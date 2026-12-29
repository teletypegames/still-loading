; -----------------------------------------------------------
; month_end.asm - the window of the month's end, the sale that a debt
; forces
; -----------------------------------------------------------

month_screen:
    +window PLACE_GARAGE, txt_t_month, 2, 18
    jsr title_more
    ldx pe_a
    +prtab tx_monthname_lo, tx_monthname_hi
    jsr title_close
    +say 3, 3, LGREY, txt_m_allow
    +at 3, 28
    +ink LGREEN
    +ldv ALLOWANCE
    jsr print_vmoney
    +say 4, 3, LGREY, txt_m_in
    +at 4, 28
    +ink LGREEN
    +prmoney p_monthin
    +say 5, 3, LGREY, txt_m_out
    +at 5, 28
    +ink LRED
    +prmoney p_monthout
    +say 6, 3, WHITE, txt_m_cash
    +at 6, 28
    +ink LGREEN
    +prmoney g_cash
    +say 7, 3, LGREY, txt_m_coll
    +at 7, 28
    +ink WHITE
    jsr collection_value
    jsr print_vmoney
    +say 8, 3, LGREY, txt_grails
    +at 8, 28
    +ink WHITE
    jsr print_grails
    jsr family_moods
    jsr cash_neg
    bcs ms_debt
    jmp ok_menu
ms_debt:
    +say 13, 3, LRED, txt_m_debt
    +at 14, 3
    +prc txt_m_debt2
    +ink LGREY
    +opt 17, 3, force_list, txt_m_sell
    jmp menu_start

; ---- v = the estimate of everything owned (capped at 65535) ----
collection_value:
    lda #0
    sta x_lo
    sta x_hi
    sta s_i
cv_loop:
    ldx s_i
    lda it_loc,x
    beq cv_next
    jsr estimate_item
    lda v_lo
    clc
    adc x_lo
    sta x_lo
    lda v_hi
    adc x_hi
    sta x_hi
    bcc cv_next
    lda #$ff
    sta x_lo
    sta x_hi
cv_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne cv_loop
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    rts

; ---- in debt: pick what goes at 60% ----
force_list:
    lda #$ff
    jsr collect_items
    +window PLACE_GARAGE, txt_t_force, 2, 0
    lda ui_count
    bne fl_some
    jsr check_bankrupt
    jmp album_open
fl_some:
    lda #3
    sta list_row0
    lda #0
    sta list_rows
    lda #<force_line
    sta listvec
    lda #>force_line
    sta listvec+1
    lda #<force_pick
    sta pickvec
    lda #>force_pick
    sta pickvec+1
    lda #<force_list
    sta backvec
    lda #>force_list
    sta backvec+1
    jmp list_start
force_line:
    jsr item_line
    lda #31
    sta pcol
    +ink LGREEN
    ldx it
    jsr value_item
    lda #60
    jsr pct
    jmp print_vmoney
force_pick:
    tax
    lda ui_list,x
    tax
    jsr force_sell
    +sfx SFX_CASH
    jsr cash_neg
    bcs force_list
    jmp month_screen
