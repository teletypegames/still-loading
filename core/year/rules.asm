; -----------------------------------------------------------
; rules.asm - the rules of a year: the week (trends drift, BidBox
; refills, a collector may call), a debt, the score
; -----------------------------------------------------------

week_tick:
    ldx #0
    stx s_i
wt_trend:
    ldx s_i
    lda #100
    sec
    sbc g_trend,x        ; 100 - t as a signed byte
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    sta tmp5
    lda #5
    jsr rnd_n
    sec
    sbc #2
    clc
    adc tmp5
    ldx s_i
    clc
    adc g_trend,x        ; t + d + r - 2 (a small signed change)
    sta tmp5
    lda g_trend,x
    cmp #128
    bcs wt_big
    lda tmp5             ; t < 128: below 50 (or wrapped) clamps to 50
    cmp #50
    bcs wt_set
    lda #50
    bne wt_set
wt_big:
    lda tmp5             ; t >= 128: above 200 clamps to 200
    cmp #201
    bcc wt_set
    lda #200
wt_set:
    sta g_trend,x
    inc s_i
    lda s_i
    cmp #NUM_CATS
    bne wt_trend

    lda g_fakeweeks
    beq wt_lists
    dec g_fakeweeks
wt_lists:
    lda #0
    sta s_i
wt_l:
    ldx s_i
    lda li_active,x
    beq wt_new
    lda li_bid_lo,x
    ora li_bid_hi,x
    bne wt_lnext
    lda li_end_lo,x      ; end < day: gone
    cmp g_day
    lda li_end_hi,x
    sbc g_day+1
    bcs wt_lnext
    lda #0
    sta li_active,x
wt_new:
    jsr new_listing
wt_lnext:
    inc s_i
    lda s_i
    cmp #NUM_LISTINGS
    bne wt_l

    lda g_rep
    asl
    asl
    adc g_rep
    adc #30
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs wt_done
    lda #NUM_COLLECTORS
    jsr rnd_n
    tax
    lda coll_minrep,x
    cmp g_rep
    beq wt_c
    bcc wt_c
    ldx #0
wt_c:
    stx n_a
    lda #5
    jsr rnd_n
    jsr day_plus
    lda #EV_TRADE
    sta n_type
    lda #0
    sta n_b
    jsr push
wt_done:
    rts

; ---- X = an item: sell it at 60% to cover a debt ----
force_sell:
    lda it_loc,x
    beq fsl_no
    cmp #LOC_BENCH
    bne fsl_go
    lda #0
    sta g_benchbusy
fsl_go:
    stx it
    jsr value_item
    lda #60
    jsr pct
    jsr earn
    ldx it
    lda #LOC_NONE
    sta it_loc,x
    sec
    rts
fsl_no:
    clc
    rts

; ---- carry set (and the year over) when in debt with nothing to sell ----
check_bankrupt:
    jsr cash_neg
    bcc cb_no
    ldx #MAX_ITEMS-1
cb_loop:
    lda it_loc,x
    bne cb_no
    dex
    bpl cb_loop
    lda #1
    sta g_bankrupt
    sta g_over
    sec
    rts
cb_no:
    clc
    rts

p_score = STATE + $42c   ; 3 bytes: score()

; ---- p_score (3 bytes) = cash + the collection + the grail bonuses ----
score:
    lda g_cash
    sta p_score
    lda g_cash+1
    sta p_score+1
    lda g_cash+2
    sta p_score+2
    lda #0
    sta s_i
sc_loop:
    ldx s_i
    lda it_loc,x
    beq sc_next
    jsr value_item
    lda v_lo
    clc
    adc p_score
    sta p_score
    lda v_hi
    adc p_score+1
    sta p_score+1
    lda p_score+2
    adc #0
    sta p_score+2
sc_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne sc_loop
    jsr grails_owned
    sta s_k
    tax
    beq sc_all
sc_g:
    lda p_score
    clc
    adc #<GRAIL_BONUS
    sta p_score
    lda p_score+1
    adc #>GRAIL_BONUS
    sta p_score+1
    lda p_score+2
    adc #0
    sta p_score+2
    dex
    bne sc_g
sc_all:
    lda s_k
    cmp g_ngrails
    bne sc_done
    lda p_score
    clc
    adc #<ALL_GRAIL_BONUS
    sta p_score
    lda p_score+1
    adc #>ALL_GRAIL_BONUS
    sta p_score+1
    lda p_score+2
    adc #0
    sta p_score+2
sc_done:
    rts
