; -----------------------------------------------------------
; rules.asm - the rules of the expo: the booth, its day
; -----------------------------------------------------------

expo:
    lda #40
    sta p_tickets
    lda #0
    sta p_tickets+1
    sta s_x              ; bits: 1 machine, 2 drive, 4 monitor
    sta s_i
ex_loop:
    ldx s_i
    lda it_loc,x
    cmp #LOC_EXPO
    bne ex_next
    jsr estimate_item
    lda #50
    jsr div_v
    lda v_hi
    bne ex_cap
    lda v_lo
    cmp #21
    bcc ex_add
ex_cap:
    lda #20
ex_add:
    jsr ex_tickets
    ldx s_i
    ldy it_type,x
    lda item_cat,y
    sta tmp5
    cmp #3
    bcs ex_theme
    tay
    lda bitmask,y
    ora s_x
    sta s_x
ex_theme:
    ldx pe_a
    lda expo_theme,x
    cmp tmp5
    bne ex_back
    lda #10
    jsr ex_tickets
ex_back:
    ldx s_i
    lda #LOC_SHELF
    sta it_loc,x
ex_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne ex_loop
    lda s_x
    cmp #7
    bne ex_mirabelle
    lda #30
    jsr ex_tickets
ex_mirabelle:
    lda g_mirabelle
    cmp #2
    bne ex_pay
    lda p_tickets+1
    lsr
    sta tmp5
    lda p_tickets
    ror
    lsr tmp5
    ror
    jsr ex_tickets
    lda tmp5
    clc
    adc p_tickets+1
    sta p_tickets+1
ex_pay:
    lda p_tickets
    sta v_lo
    lda p_tickets+1
    sta v_hi
    jsr earn
    jsr rep_up
    lda #GOAL_EXPO
    jsr goal
    lda #0
    sta s_i
ex_grail:
    lda s_i
    cmp g_ngrails
    beq ex_done
    tax
    lda g_contacted
    and bitmask,x
    bne ex_gnext
    lda g_grails,x
    jsr owns
    bcs ex_gnext
    ldx s_i
    lda g_contacted
    ora bitmask,x
    sta g_contacted
    lda #5
    jsr rnd_n
    clc
    adc #3
    jsr day_plus
    lda #EV_TRADE
    sta n_type
    lda #COLLECTOR_JANOS
    sta n_a
    lda s_i
    ora #TRADE_GRAIL
    sta n_b
    jsr push
    jmp ex_done
ex_gnext:
    inc s_i
    jmp ex_grail
ex_done:
    lda #PK_EXPO
    sta pk
    sec
    rts

ex_tickets:
    clc
    adc p_tickets
    sta p_tickets
    bcc ext_ok
    inc p_tickets+1
ext_ok:
    rts

; ---- A = the next exhibition still to come, $ff when none ----
next_expo:
    ldx #0
ne_loop:
    lda g_day            ; expo day > day
    cmp expo_day_lo,x
    lda g_day+1
    sbc expo_day_hi,x
    bcc ne_found
    inx
    cpx #3
    bne ne_loop
    lda #$ff
    rts
ne_found:
    txa
    rts

; ---- book exhibition A with the ui_npick items of ui_pick; carry set when booked ----
book_expo:
    sta s_x
    cmp #3
    bcs be_no
    tax
    lda g_expobooked,x
    bne be_no
    lda g_day
    cmp expo_day_lo,x
    lda g_day+1
    sbc expo_day_hi,x
    bcs be_no
    +ldv EXPO_FEE
    jsr v_le_cash
    bcc be_no
    lda ui_npick
    beq be_no
    cmp #MAX_EXPO+1
    bcs be_no
    ldy #0
be_check:
    ldx ui_pick,y
    lda it_loc,x
    cmp #LOC_SHELF
    bne be_no
    iny
    cpy ui_npick
    bne be_check
    +ldv EXPO_FEE
    jsr spend
    ldx s_x
    lda #1
    sta g_expobooked,x
    ldy #0
be_put:
    ldx ui_pick,y
    lda #LOC_EXPO
    sta it_loc,x
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    iny
    cpy ui_npick
    bne be_put
    sec
    rts
be_no:
    clc
    rts
