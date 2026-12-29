; -----------------------------------------------------------
; rules.asm - the rules of BidBox: listings, bids, sales
; -----------------------------------------------------------

; ---- a new auction in slot X (s_i keeps the slot) ----
new_listing:
    stx s_x
    lda #1
    sta li_active,x
    lda #0
    sta li_bid_lo,x
    sta li_bid_hi,x
    sta li_flags,x
    lda #$ff
    jsr random_type
    ldx s_x
    sta li_type,x
    lda #5
    jsr rnd_n
    ldx s_x
    sta li_cond,x
    lda #100
    jsr rnd_n
    cmp #25
    bcs nl_known
    ldx s_x
    lda #F_UNKNOWN
    sta li_flags,x
nl_known:
    lda #100
    jsr rnd_n
    cmp #15
    bcs nl_nobox
    ldx s_x
    lda li_flags,x
    ora #F_BOXED
    sta li_flags,x
nl_nobox:
    jsr fake_chance
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs nl_genuine
    ldx s_x
    lda li_flags,x
    ora #F_FAKE
    sta li_flags,x
nl_genuine:
    ldx s_x
    lda li_type,x
    sta q_t
    lda li_cond,x
    sta q_c
    lda li_flags,x
    sta q_f
    lda #0
    sta q_fake
    jsr value
    lda #31
    jsr rnd_n
    clc
    adc #40
    sta tmp6
    ldx s_x
    lda li_flags,x
    and #F_FAKE
    bne nl_bargain
    lda #100
    jsr rnd_n
    cmp #10
    bcs nl_price
nl_bargain:
    lda #30
    sta tmp6
    ldx s_x
    lda li_flags,x
    ora #F_BARGAIN
    sta li_flags,x
nl_price:
    lda tmp6
    jsr pct
    lda v_lo
    ora v_hi
    bne nl_start
    inc v_lo
nl_start:
    ldx s_x
    lda v_lo
    sta li_start_lo,x
    lda v_hi
    sta li_start_hi,x
    lda #5
    jsr rnd_n
    clc
    adc #2
    jsr day_plus
    ldx s_x
    lda n_day
    sta li_end_lo,x
    lda n_day+1
    sta li_end_hi,x
    lda #3
    jsr rnd_n
    ldx s_x
    sta li_bot,x
    rts

; ---- q_* from listing X, no fake ----
q_listing:
    lda li_type,x
    sta q_t
    lda li_cond,x
    sta q_c
    lda li_flags,x
    sta q_f
    lda #0
    sta q_fake
    rts

auction_end:
    ldx c_a
    lda li_active,x
    beq ae_none
    lda li_bid_lo,x
    ora li_bid_hi,x
    bne ae_go
ae_none:
    clc
    rts
ae_go:
    jsr q_listing
    jsr value
    lda #51
    jsr rnd_n
    clc
    adc #75
    jsr pct              ; c
    ldx c_a
    lda li_bot,x
    cmp #1
    bne ae_start
    lda v_hi             ; the sniper: c + c/4
    lsr
    sta w_hi
    lda v_lo
    ror
    lsr w_hi
    ror
    clc
    adc v_lo
    sta v_lo
    lda w_hi
    adc v_hi
    sta v_hi
ae_start:
    ldx c_a
    lda li_start_lo,x
    sta w_lo
    lda li_start_hi,x
    sta w_hi
    jsr v_ge_w
    bcs ae_c
    lda w_lo
    sta v_lo
    lda w_hi
    sta v_hi
ae_c:
    lda v_lo             ; c into p_price
    sta p_price
    lda v_hi
    sta p_price+1
    ldx c_a
    lda li_bid_lo,x
    sta w_lo
    lda li_bid_hi,x
    sta w_hi
    lda w_lo             ; bid >= c: won at min(c + 5, bid)
    cmp v_lo
    lda w_hi
    sbc v_hi
    bcc ae_last
    lda #5
    jsr v_add_a
    lda w_lo
    cmp v_lo
    lda w_hi
    sbc v_hi
    bcs ae_win
    lda w_lo
    sta v_lo
    lda w_hi
    sta v_hi
ae_win:
    jmp win
ae_last:
    lda #41
    ldx c_a
    ldy li_bot,x
    cpy #1
    bne ae_r
    lda #61
ae_r:
    jsr rnd_n
    clc
    adc p_price
    sta p_rival
    lda p_price+1
    adc #0
    sta p_rival+1
    lda #PK_AUCLAST
    sta pk
    sec
    rts

; ---- answer the last minute: A = 0 / 1 raise, $ff let go ----
raise:
    cmp #$ff
    beq rs_lost
    tax
    lda raise_steps,x
    clc
    adc p_price
    sta v_lo
    lda p_price+1
    adc #0
    sta v_hi
    lda p_rival
    sta w_lo
    lda p_rival+1
    sta w_hi
    jsr v_ge_w
    bcc rs_lost2
    lda pe_a
    sta c_a
    jmp win
rs_lost2:
    lda p_rival
    sta p_price
    lda p_rival+1
    sta p_price+1
rs_lost:
    ldx pe_a
    lda #0
    sta li_active,x
    lda #PK_AUCLOST
    sta pk
    sec
    rts

; ---- won listing c_a at v: pay price + 5% ----
win:
    ldx c_a
    lda #0
    sta li_active,x
    lda v_lo
    sta p_price
    lda v_hi
    sta p_price+1
    lda #20
    jsr div_v
    lda v_lo
    clc
    adc p_price
    sta v_lo
    lda v_hi
    adc p_price+1
    sta v_hi
    jsr v_le_cash
    bcc wn_fail
    ldx c_a
    lda li_type,x
    jsr fits
    bcc wn_fail
    jsr spend
    ldx c_a
    jsr q_listing
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
    jsr add_item
    stx p_item
    lda #PK_AUCWON
    sta pk
    sec
    rts
wn_fail:
    jsr rep_down
    lda #$ff
    sta p_price
    sta p_price+1
    lda #PK_AUCLOST
    sta pk
    sec
    rts

grail_auction:
    ldx #NUM_LISTINGS-1
ga_find:
    lda li_active,x
    beq ga_slot
    lda li_bid_lo,x
    ora li_bid_hi,x
    beq ga_slot
    dex
    bpl ga_find
    clc
    rts
ga_slot:
    stx s_x
    stx p_item
    ldy c_a
    lda g_grails,y
    sta li_type,x
    sta q_t
    lda #3
    sta li_cond,x
    sta q_c
    lda #0
    sta li_flags,x
    sta li_bid_lo,x
    sta li_bid_hi,x
    sta q_f
    sta q_fake
    lda #1
    sta li_active,x
    sta li_bot,x
    jsr value
    lda #60
    jsr pct
    ldx s_x
    lda v_lo
    sta li_start_lo,x
    lda v_hi
    sta li_start_hi,x
    lda #5
    jsr day_plus
    ldx s_x
    lda n_day
    sta li_end_lo,x
    lda n_day+1
    sta li_end_hi,x
    lda #PK_RUMOUR
    sta pk
    sec
    rts

sale_end:
    ldx c_a
    lda it_loc,x
    cmp #LOC_LISTED
    beq se_go
    clc
    rts
se_go:
    stx p_item
    lda #0
    sta p_sold
    sta p_refund
    jsr value_item_nofake
    lda g_rep
    asl
    asl
    sta tmp5
    lda #61
    jsr rnd_n
    clc
    adc #70
    adc tmp5
    jsr pct              ; d
    lda v_lo
    sta p_price
    lda v_hi
    sta p_price+1
    ldx p_item
    lda it_res_lo,x
    sta w_lo
    lda it_res_hi,x
    sta w_hi
    jsr v_ge_w
    bcs se_sold
    ldx p_item
    lda #LOC_SHELF
    sta it_loc,x
    jmp se_done
se_sold:
    inc p_sold
    lda #20
    jsr div_v
    lda p_price
    sec
    sbc v_lo
    sta v_lo
    lda p_price+1
    sbc v_hi
    sta v_hi
    jsr earn
    ldx p_item
    lda it_flags,x
    and #F_FAKE
    beq se_gone
    lda v_lo
    pha
    lda v_hi
    pha
    lda #100
    jsr rnd_n
    tax
    pla
    sta v_hi
    pla
    sta v_lo
    cpx #50
    bcs se_gone
    jsr spend
    inc p_refund
    jsr rep_down
se_gone:
    lda #GOAL_SALE
    jsr goal
    ldx p_item
    lda #LOC_NONE
    sta it_loc,x
se_done:
    lda #PK_SALE
    sta pk
    sec
    rts

; ---- bid v on listing X; carry set when placed ----
bid:
    stx s_x
    lda li_active,x
    beq bi_no
    lda g_day            ; end <= day: closed
    cmp li_end_lo,x
    lda g_day+1
    sbc li_end_hi,x
    bcs bi_no
    lda li_start_lo,x
    sta w_lo
    lda li_start_hi,x
    sta w_hi
    jsr v_ge_w
    bcc bi_no
    jsr can_pay
    bcc bi_no
    ldx s_x
    lda li_type,x
    jsr fits
    bcc bi_no
    ldx s_x
    lda li_bid_lo,x
    ora li_bid_hi,x
    bne bi_set
    lda li_end_lo,x
    sta n_day
    lda li_end_hi,x
    sta n_day+1
    lda #EV_AUCEND
    sta n_type
    stx n_a
    lda #0
    sta n_b
    jsr push
    ldx s_x
bi_set:
    lda v_lo
    sta li_bid_lo,x
    lda v_hi
    sta li_bid_hi,x
    sec
    rts
bi_no:
    clc
    rts

; ---- put shelf item X on BidBox for a week, reserve v; carry set when listed ----
sell:
    lda it_loc,x
    cmp #LOC_SHELF
    bne sl_no
    lda #LOC_LISTED
    sta it_loc,x
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    lda v_lo
    sta it_res_lo,x
    lda v_hi
    sta it_res_hi,x
    stx n_a
    lda #7
    jsr day_plus
    lda #EV_SALEEND
    sta n_type
    lda #0
    sta n_b
    jsr push
    sec
    rts
sl_no:
    clc
    rts
