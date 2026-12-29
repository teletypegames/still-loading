; -----------------------------------------------------------
; stalls.asm - the screen of the flea market: its stalls
; -----------------------------------------------------------

market_screen:
    +screen PLACE_MARKET, txt_t_market
    lda p_open
    cmp #$0f
    beq mk_full
    +say 2, 1, YELLOW, txt_mk_dawn
    +at 3, 1
    lda p_late
    beq mk_ontime
    +sayc LRED, txt_mk_late
    jmp mk_full
mk_ontime:
    +sayc LGREEN, txt_mk_ontime
mk_full:
    +say 5, 1, LGREY, txt_mk_stalls
    lda #0
    sta ui_i
mk_stall:
    lda ui_i
    clc
    adc #6
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda p_open
    and bitmask,x
    beq mk_closed
    +ink WHITE
    ldx ui_i
    +prtab tx_stall_lo, tx_stall_hi
    lda #20
    sta pcol
    +ink DIM
    ldx ui_i
    +prtab tx_stallblurb_lo, tx_stallblurb_hi
    lda #<stall_pick
    sta tmp6
    lda ui_i
    clc
    adc #6
    ldx #3
    ldy #>stall_pick
    jsr menu_add
    jmp mk_snext
mk_closed:
    +ink DIM
    ldx ui_i
    +prtab tx_stall_lo, tx_stall_hi
    lda #20
    sta pcol
    +prc txt_closed
mk_snext:
    inc ui_i
    lda ui_i
    cmp #NUM_STALLS
    beq lbr0_screens
    jmp mk_stall
lbr0_screens:
    +say 11, 1, LGREY, txt_mk_stand
    lda p_standsold
    bne mk_sold
    +sayc DIM, txt_mk_nostand
    jmp mk_mirabelle
mk_sold:
    +ink LGREEN
    lda p_standsold
    jsr print_a
    +prc txt_mk_sold
    lda p_standcash
    sta v_lo
    lda p_standcash+1
    sta v_hi
    jsr print_vmoney
    lda p_standback
    beq mk_mirabelle
    +at 12, 3
    +ink LRED
    lda p_standback
    jsr print_a
    +prc txt_mk_back
mk_mirabelle:
    +at 13, 1
    +ink LBLUE
    ldx g_mirabelle
    +prtab tx_mirabellemkt_lo, tx_mirabellemkt_hi
    +at 15, 1
    lda p_boxresult
    cmp #$fe
    beq mk_menu
    cmp #$ff
    bne mk_find
    +sayc DIM, txt_box_junk
    jmp mk_menu
mk_find:
    +sayc YELLOW, txt_box_find
    ldx p_boxresult
    lda it_type,x
    jsr print_item
mk_menu:
    +ink LGREY
    +opt 18, 3, answer_done, txt_mk_leave
    lda menu_sel
    cmp menu_count
    bcc mk_go
    lda #0
    sta menu_sel
mk_go:
    lda ui_mode          ; come back to the stall last visited
    cmp menu_count
    bcs mk_start
    sta menu_sel
mk_start:
    jmp menu_start
