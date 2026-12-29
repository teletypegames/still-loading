; -----------------------------------------------------------
; haggle.asm - the screen of a haggle: the offer is a slider
; -----------------------------------------------------------

haggle_pick:
    lda menu_sel
    sta ui_j
    lda ui_slot
    asl
    adc ui_slot
    adc ui_j
    sta ui_item
    lda #0
    sta ui_msg
    lda #1
    sta ui_offer
    +screen PLACE_MARKET, txt_t_haggle
    +setpic PIC_MARKET, 14
    jsr title_more
    ldx ui_slot
    +prtab tx_stall_lo, tx_stall_hi
    jsr title_close
    jsr haggle_body
    jmp menu_start

; ---- the seller's answer, on the same screen ----
haggle_again:
    jsr bar_draw
    jsr status_row
    jsr haggle_body
    jmp menu_draw

HG_ROW   = 10            ; the slider's row
HG_STEPS = 5             ; its steps: the four offers and the ask

; ---- rows 3-12: the item, what the seller says, the slider ----
haggle_body:
    ldx #3
    ldy #13
    jsr clear_rows
    jsr menu_reset
    +say 3, 3, LGREY, txt_hg_item
    +ink WHITE
    ldx ui_item
    lda st_type,x
    jsr print_item
    +say 4, 3, LGREY, txt_hg_cond
    ldx ui_item
    ldy st_flags,x
    lda st_cond,x
    tax
    tya
    jsr print_cond
    ldx ui_item
    lda st_flags,x
    and #F_BOXED
    beq hs_asks
    +sayc CYAN, txt_boxed2
hs_asks:
    +say 5, 3, LGREY, txt_hg_asks
    +ink LGREEN
    jsr haggle_ask
    jsr print_vmoney
    ldx ui_item
    jsr stall_verdict
    jsr print_verdict
    +say 6, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr stall_band
    +say 7, 3, LGREY, txt_hg_round
    ldx ui_item          ; the round open now, or the last one played
    lda st_state,x
    cmp #2
    lda st_rounds,x
    bcs hs_round
    adc #1
    cmp #4               ; paid after the final price
    bcc hs_round
    lda #3
hs_round:
    jsr print_a
    +prc txt_of3
    +at 8, 3
    ldx ui_item
    lda st_state,x
    cmp #1
    bne hs_nodeal
    +sayc LGREEN, txt_hg_deal
    jmp hs_back
hs_nodeal:
    cmp #3
    bne hs_canbuy
    +sayc LRED, txt_hg_insult
    jmp hs_back
hs_canbuy:
    pha                  ; the state: 0 open, 2 the final price
    ldx ui_msg
    beq hs_nomsg
    dex
    beq hs_down
    +sayc LRED, txt_hg_cant
    jmp hs_buy
hs_nomsg:
    cmp #2
    bne hs_buy
hs_final:
    +sayc YELLOW, txt_hg_final
    jmp hs_buy
hs_down:
    cmp #2
    beq hs_final
    +sayc YELLOW, txt_hg_down
hs_buy:
    +ink LGREY
    pla
    beq hs_slider
    +opt HG_ROW, 3, haggle_pay, txt_hg_pay
    jmp hs_back
hs_slider:
    +opt HG_ROW, 3, haggle_say, txt_hg_offer
    lda #<haggle_adjust
    sta adjvec
    lda #>haggle_adjust
    sta adjvec+1
    jsr offer_draw
hs_back:
    +ink LGREY
    +optback HG_ROW + 1, 3, haggle_leave, txt_hg_walk
    rts
offer_pct:
    !byte 60, 70, 80, 90, 100

; ---- v = the ask ----
haggle_ask:
    ldx ui_item
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    rts

; ---- back to the stall, on the item looked at ----
haggle_leave:
    lda ui_slot
    asl
    adc ui_slot
    sta tmp1
    lda ui_item
    sec
    sbc tmp1
    pha
    jsr stall_screen
    pla
    sta menu_sel
    jsr menu_draw
    jmp stall_detail

; ---- left / right: the next step of the slider ----
haggle_adjust:
    clc
    adc ui_offer
    cmp #HG_STEPS
    bcs ha2_done         ; at its end ($ff below 0)
    sta ui_offer
    +sfx SFX_MOVE
    jsr bar_off
    jsr offer_draw
    jmp menu_draw
ha2_done:
    rts

; ---- "< $45    ..o.. 80% of it", the amount in its colour against the estimate ----
offer_draw:
    ldx ui_item
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr haggle_ask
    ldx ui_offer
    lda offer_pct,x
    jsr pct
    lda v_lo
    pha
    lda v_hi
    pha
    jsr estimate
    pla
    sta w_hi
    pla
    sta w_lo
    jsr verdict
    tay
    lda verdict_ink,y
    pha
    +at HG_ROW, 9
    +ink WHITE
    lda #$3c             ; '<'
    jsr print_ch
    lda #$20
    jsr print_ch
    pla
    sta pcolor
    lda w_lo
    sta v_lo
    lda w_hi
    sta v_hi
    jsr print_vmoney
od_pad:
    lda #$20
    jsr print_ch
    lda pcol
    cmp #17
    bcc od_pad
    lda #0
    sta ui_i
od_step:
    +ink DIM
    lda #$2e             ; '.'
    ldx ui_i
    cpx ui_offer
    bne od_put
    +ink YELLOW
    lda #BALL_MARK
od_put:
    jsr print_ch
    inc ui_i
    lda ui_i
    cmp #HG_STEPS
    bne od_step
    +ink WHITE
    lda #$20
    jsr print_ch
    lda #$3e             ; '>'
    jsr print_ch
    lda #$20
    jsr print_ch
    +ink LGREY
    ldx ui_offer
    cpx #HG_STEPS - 1
    beq od_full
    lda offer_pct,x
    jsr print_a
    lda #$25             ; '%'
    jsr print_ch
    lda #$20
    jsr print_ch
    +prc txt_hg_less
    rts
od_full:
    +prc txt_hg_full
    rts

haggle_say:
    ldx ui_offer
    cpx #HG_STEPS - 1
    beq haggle_pay
    lda offer_pct,x
    ldx ui_item
    jsr haggle
    ldy #0
    lda ret
    bmi ho_end
    beq ho_down
ho_bought:
    ldy ui_item
    ldx #DID_BUY
    lda st_type,y
    jsr diary_cash
    lda #0
    sta ui_msg
    +sfx SFX_CASH
    jmp haggle_again
ho_down:
    lda #1
    sta ui_msg
    +sfx SFX_MOVE
    jmp haggle_again
ho_end:                  ; insulted, the final price - or no money, room or consent
    ldx ui_item
    lda st_state,x
    bne ho_msg
ho_cant:
    ldy #2
ho_msg:
    sty ui_msg
    +sfx SFX_BAD
    jmp haggle_again

haggle_pay:
    ldx ui_item
    jsr buy_ask
    bcs ho_bought
    ldy #2
    bne ho_msg
