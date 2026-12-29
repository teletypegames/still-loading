; -----------------------------------------------------------
; rules.asm - the rules of the news and of a grail's rumour
; -----------------------------------------------------------

; ---- attach grail s_i to the first free market on or after n_day; carry set when done ----
rumour:
    ldx #0
rm_loop:
    cpx g_evcount
    beq rm_no
    lda ev_type,x
    cmp #EV_MARKET
    bne rm_next
    lda ev_b,x
    bne rm_next
    lda ev_day_lo,x
    cmp n_day
    lda ev_day_hi,x
    sbc n_day+1
    bcc rm_next
    ldy s_i
    iny
    tya
    sta ev_b,x
    sec
    rts
rm_next:
    inx
    bne rm_loop
rm_no:
    clc
    rts

news:
    ldx c_a
    lda news_effect,x
    bne nw_fakes
    ldy news_a,x         ; trend: t + b, clamped 50..200
    lda news_b,x
    bmi nw_down
    clc
    adc g_trend,y
    bcs nw_high
    cmp #201
    bcc nw_tset
nw_high:
    lda #200
    bne nw_tset
nw_down:
    clc
    adc g_trend,y        ; carry set: t + b >= 0
    bcc nw_low
    cmp #50
    bcs nw_tset
nw_low:
    lda #50
nw_tset:
    sta g_trend,y
    jmp nw_done
nw_fakes:
    cmp #NEWS_FAKES
    bne nw_market
    lda news_b,x
    sta g_fakeweeks
    jmp nw_done
nw_market:
    cmp #NEWS_MARKET
    bne nw_cash
    lda #3
    jsr day_plus
    lda #EV_MARKET
    sta n_type
    lda #0
    sta n_a
    sta n_b
    jsr push
    jmp nw_done
nw_cash:
    lda news_b,x
    bpl nw_earn
    eor #$ff
    clc
    adc #1
    ldx #5
    jsr mul8
    lda m_r
    sta v_lo
    lda m_r+1
    sta v_hi
    jsr spend
    jmp nw_done
nw_earn:
    ldx #5
    jsr mul8
    lda m_r
    sta v_lo
    lda m_r+1
    sta v_hi
    jsr earn
nw_done:
    lda #PK_NEWS
    sta pk
    sec
    rts
