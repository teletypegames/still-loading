; -----------------------------------------------------------
; years.asm - the self-test: the bot plays the years of
; gen/selftest_<year>.asm, the state is checked after every NEXT
; -----------------------------------------------------------

!ifdef AUTOPLAY {

; ---- the self-test's state hash (tools/sl/sim/bot.go Hash) ----
state_hash:
    lda #$54
    sta hash
    lda #$53
    sta hash+1
    lda g_day
    jsr hb
    lda g_day+1
    jsr hb
    lda g_cash
    jsr hb
    lda g_cash+1
    jsr hb
    lda g_cash+2
    jsr hb
    lda g_rep
    jsr hb
    lda g_sunshine
    jsr hb
    lda g_mirabelle
    jsr hb
    lda g_hist
    jsr hb
    lda g_cap
    jsr hb
    lda g_goals
    jsr hb
    ldx #0
sh_t:
    lda g_trend,x
    jsr hbx
    inx
    cpx #NUM_CATS
    bne sh_t
    lda rng
    jsr hb
    lda rng+1
    jsr hb
    ldx #0
sh_i:
    lda it_type,x
    jsr hbx
    lda it_cond,x
    jsr hbx
    lda it_flags,x
    jsr hbx
    lda it_loc,x
    jsr hbx
    lda it_paid_lo,x
    jsr hbx
    lda it_paid_hi,x
    jsr hbx
    inx
    cpx #MAX_ITEMS
    bne sh_i
    rts
hbx:
    stx tmp6
    jsr hb
    ldx tmp6
    rts
hb:
    pha
    asl hash
    rol hash+1
    lda hash
    adc #0
    sta hash
    pla
    eor hash
    sta hash
    rts

; ---- the self-test: the careful bot plays the years of gen/selftest_<year>.asm; every NEXT's hash is
; checked; ui_fail = 1 on the first difference (ui_slot = the year, ui_step = the step) ----
selftest:
    lda #0
    sta ui_fail
    sta ui_slot
sty_year:
    ldx ui_slot
    lda st_seed_lo,x
    sta seed
    lda st_seed_hi,x
    sta seed+1
    lda st_len,x
    sta ui_len
    lda st_hlo_lo,x
    sta ptr3
    lda st_hlo_hi,x
    sta ptr3+1
    jsr new_year
    lda #0
    sta ui_step
    sta ui_step+1
st_loop:
    lda g_over
    bne st_end
    jsr bot_hub
    jsr advance
st_ans:
    lda pk
    beq st_step
    cmp #PK_END
    beq st_step
    jsr bot_answer
    jmp st_ans
st_step:
    jsr state_hash
    ldx ui_slot
    lda ui_step+1
    cmp st_steps_hi,x
    bne st_inrange
    lda ui_step
    cmp st_steps_lo,x
    bcs st_bad
st_inrange:
    lda st_hlo_lo,x      ; ptr3 = the expected low bytes + step
    clc
    adc ui_step
    sta ptr3
    lda st_hlo_hi,x
    adc ui_step+1
    sta ptr3+1
    lda st_hhi_lo,x
    clc
    adc ui_step
    sta ptr2
    lda st_hhi_hi,x
    adc ui_step+1
    sta ptr2+1
    ldy #0
    lda hash
    cmp (ptr3),y
    bne st_bad
    lda hash+1
    cmp (ptr2),y
    bne st_bad
    inc ui_step
    bne st_nohi
    inc ui_step+1
st_nohi:
    inc BORDER
    jmp st_loop
st_bad:
    lda #1
    sta ui_fail
    rts
st_end:
    ldx ui_slot
    lda ui_step
    cmp st_steps_lo,x
    bne st_bad
    lda ui_step+1
    cmp st_steps_hi,x
    bne st_bad
    jsr score
    ldx ui_slot
    lda p_score
    cmp st_score_lo,x
    bne st_bad
    lda p_score+1
    cmp st_score_hi,x
    bne st_bad
    lda p_score+2
    cmp st_score_top,x
    bne st_bad
    inc ui_slot
    lda ui_slot
    cmp #SELFTEST_YEARS
    beq st_done
    jmp sty_year
st_done:
    ; the trend clamp: every trend news on a trend near its end (gen: st_tr_*)
    lda #0
    sta b_k
st_tr:
    ldx b_k
    lda st_tr_news,x
    sta c_a
    tax
    ldy news_a,x
    ldx b_k
    lda st_tr_start,x
    sta g_trend,y
    jsr news
    ldx b_k
    lda st_tr_news,x
    tax
    ldy news_a,x
    ldx b_k
    lda g_trend,y
    cmp st_tr_want,x
    bne st_trbad
    inc b_k
    lda b_k
    cmp #ST_TRENDS
    bne st_tr
    rts
st_trbad:
    lda #1
    sta ui_fail
    lda #$ff             ; year $ff: the trend checks
    sta ui_slot
    lda b_k
    sta ui_step
    lda #0
    sta ui_step+1
    rts
}
