; -----------------------------------------------------------
; rules.asm - the rules of the trades with collectors
; -----------------------------------------------------------

trade:
    lda #$ff
    sta p_item
    lda #0
    sta p_countered
    lda c_a
    sta p_coll
    lda c_b
    bpl tr_normal
    and #$7f             ; a grail offer
    tax
    lda g_grails,x
    sta p_histype
    jsr owns
    bcc tr_grail
    clc
    rts
tr_grail:
    lda #TRADE_GRAILOFFER
    sta p_tkind
    lda p_histype
    sta q_t
    lda #3
    sta p_hiscond
    sta q_c
    lda #0
    sta q_f
    sta q_fake
    jsr value
    jsr neg_v_to_diff
    jmp tr_done
tr_normal:
    beq tr_find
    tax                  ; a call about item b-1
    dex
    lda it_loc,x
    cmp #LOC_SHELF
    beq tr_have
    clc
    rts
tr_have:
    stx p_item
    jmp tr_offer
tr_find:
    ldx #0
tr_floop:
    lda it_loc,x
    cmp #LOC_SHELF
    bne tr_fnext
    ldy it_type,x
    lda item_grail,y
    bne tr_fnext
    lda item_cat,y
    tay
    lda bitmask,y
    ldy c_a
    and coll_likes,y
    beq tr_fnext
    stx p_item
    jmp tr_offer
tr_fnext:
    inx
    cpx #MAX_ITEMS
    bne tr_floop
tr_offer:
    ldx c_a
    lda coll_likes,x
    jsr random_type
    sta p_histype
    lda #3
    jsr rnd_n
    clc
    adc #2
    sta p_hiscond
    lda p_histype
    sta q_t
    lda p_hiscond
    sta q_c
    lda #0
    sta q_f
    sta q_fake
    jsr value            ; hv
    lda p_item
    bpl tr_swap
    lda #TRADE_SELL
    sta p_tkind
    lda #110
    jsr pct
    jsr neg_v_to_diff
    jmp tr_done
tr_swap:
    lda #TRADE_SWAP
    sta p_tkind
    lda v_lo
    sta x_lo
    lda v_hi
    sta x_hi
    ldx p_item
    jsr value_item_nofake
    lda #110
    jsr pct
    lda v_lo
    sec
    sbc x_lo
    sta p_cashdiff
    lda v_hi
    sbc x_hi
    sta p_cashdiff+1
tr_done:
    lda #PK_TRADE
    sta pk
    sec
    rts

neg_v_to_diff:
    lda #0
    sec
    sbc v_lo
    sta p_cashdiff
    lda #0
    sbc v_hi
    sta p_cashdiff+1
    rts

; ---- v = -cashdiff (the price to pay) ----
diff_neg_to_v:
    lda #0
    sec
    sbc p_cashdiff
    sta v_lo
    lda #0
    sbc p_cashdiff+1
    sta v_hi
    rts

; ---- carry set when the offer can be taken ----
trade_ok:
    lda p_cashdiff+1
    bpl to_room
    jsr diff_neg_to_v
    jsr can_pay
    bcc to_no
to_room:
    lda p_tkind
    beq to_swap
    lda p_histype
    jmp fits
to_swap:
    ldx p_item
    lda it_loc,x
    cmp #LOC_SHELF
    bne to_no
    jsr space_used
    ldx p_item
    ldy it_type,x
    sec
    sbc item_size,y
    ldy p_histype
    clc
    adc item_size,y
    cmp g_cap
    beq to_yes
    bcs to_no
to_yes:
    sec
    rts
to_no:
    clc
    rts

; ---- take the offer; carry set when done ----
accept:
    jsr trade_ok
    bcc ac_no
    lda p_tkind
    bne ac_cash
    ldx p_item
    lda #LOC_NONE
    sta it_loc,x
ac_cash:
    lda p_cashdiff+1
    bpl ac_earn
    jsr diff_neg_to_v
    jsr spend
    jmp ac_add
ac_earn:
    lda p_cashdiff
    sta v_lo
    lda p_cashdiff+1
    sta v_hi
    jsr earn
ac_add:
    lda p_histype
    sta q_t
    lda p_hiscond
    sta q_c
    lda #0
    sta q_f
    sta v_lo
    sta v_hi
    jsr add_item
    lda #GOAL_TRADE
    jsr goal
    sec
ac_no:
    rts

; ---- ask once for a better deal; carry set when the collector agrees ----
counter:
    lda p_countered
    bne co_no
    inc p_countered
    lda g_rep
    asl
    asl
    adc g_rep
    asl                  ; rep * 10
    adc #30
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs co_no
    lda p_tkind
    cmp #TRADE_GRAILOFFER
    bne co_plus
    jsr diff_neg_to_v    ; x = -diff; x -= x / 10; diff = -x
    lda v_lo
    sta x_lo
    lda v_hi
    sta x_hi
    lda #10
    jsr div_v
    lda x_lo
    sec
    sbc v_lo
    sta v_lo
    lda x_hi
    sbc v_hi
    sta v_hi
    jsr neg_v_to_diff
    sec
    rts
co_plus:
    lda p_cashdiff
    clc
    adc #20
    sta p_cashdiff
    bcc co_yes
    inc p_cashdiff+1
co_yes:
    sec
    rts
co_no:
    clc
    rts

; ---- ask around about shelf item X: A = the collector who calls back, $ff nobody ----
call_about:
    lda it_loc,x
    cmp #LOC_SHELF
    bne ca_no
    stx s_x
    ldy it_type,x
    lda item_cat,y
    jsr collector_for
    bmi ca_no
    sta n_a
    sta s_y
    lda #3
    jsr rnd_n
    clc
    adc #2
    jsr day_plus
    ldx s_x
    inx
    stx n_b
    lda #EV_TRADE
    sta n_type
    jsr push
    lda s_y
    rts
ca_no:
    lda #$ff
    rts

; ---- A = a collector for category A who talks to you, $ff none ----
collector_for:
    tay
    lda bitmask,y
    sta tmp5
    ldx #0
cf_loop:
    cpx #COLLECTOR_JANOS
    beq cf_next
    lda coll_likes,x
    and tmp5
    beq cf_next
    lda coll_minrep,x
    cmp g_rep
    beq cf_yes
    bcc cf_yes
cf_next:
    inx
    cpx #NUM_COLLECTORS
    bne cf_loop
    lda g_rep
    cmp coll_minrep+COLLECTOR_JANOS
    bcc cf_none
    lda #COLLECTOR_JANOS
    rts
cf_yes:
    txa
    rts
cf_none:
    lda #$ff
    rts
