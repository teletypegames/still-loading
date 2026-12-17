; -----------------------------------------------------------
; sim3.asm - the hub's actions (tools/sl/sim/game.go) and the
; careful bot that plays the self-test (bot.go)
; -----------------------------------------------------------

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

; ---- v = the cost of job A with solder s_j (recap by hand costs 8) ----
jobcost:
    tax
    lda #0
    sta v_hi
    cpx #JOB_RECAP
    bne jc_table
    lda s_j
    beq jc_table
    lda #8
    sta v_lo
    rts
jc_table:
    lda job_cost,x
    sta v_lo
    rts

; ---- carry set when job s_k can start on item X (no solder: the listed price) ----
job_ok:
    stx s_x
    lda g_benchbusy
    bne jo_no
    lda it_loc,x
    cmp #LOC_SHELF
    bne jo_no
    ldy it_type,x
    lda item_cat,y
    tay
    lda bitmask,y
    ldy s_k
    and job_cats,y
    beq jo_no
    lda s_j
    pha
    lda #0
    sta s_j
    lda s_k
    jsr jobcost
    pla
    sta s_j
    jsr v_le_cash
    ldx s_x
    rts
jo_no:
    ldx s_x
    clc
    rts

; ---- start job s_k on item X, solder s_j (0 auto, 1+hits); carry set when started ----
start_job:
    jsr job_ok
    bcc sj_no
    lda s_k
    jsr jobcost
    jsr spend
    ldx s_x
    lda #LOC_BENCH
    sta it_loc,x
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    lda #1
    sta g_benchbusy
    stx n_a
    ldy s_k
    lda job_days,y
    jsr day_plus
    lda s_j
    asl
    asl
    asl
    asl
    ora s_k
    sta n_b
    lda #EV_BENCH
    sta n_type
    jsr push
    sec
sj_no:
    rts

; ---- stand: mark or unmark shelf item X; carry set when changed ----
toggle_stand:
    lda it_loc,x
    cmp #LOC_SHELF
    bne ts_no
    lda it_flags,x
    and #F_STAND
    beq ts_on
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    sec
    rts
ts_on:
    stx s_x
    jsr stand_count
    cmp #MAX_STAND
    bcs ts_no
    ldx s_x
    lda it_flags,x
    ora #F_STAND
    sta it_flags,x
    sec
    rts
ts_no:
    clc
    rts

; ---- A = the shelf items marked for the stand ----
stand_count:
    lda #0
    sta tmp2
    ldx #MAX_ITEMS-1
sc2_loop:
    lda it_loc,x
    cmp #LOC_SHELF
    bne sc2_next
    lda it_flags,x
    and #F_STAND
    beq sc2_next
    inc tmp2
sc2_next:
    dex
    bpl sc2_loop
    lda tmp2
    rts

book_stand:
    lda g_stand
    bne bs_no
    +ldv STAND_FEE
    jsr v_le_cash
    bcc bs_no
    jsr spend
    lda #1
    sta g_stand
    sec
    rts
bs_no:
    clc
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

; ---- the garage extension; carry set when built ----
extend_garage:
    lda g_cap
    cmp #SPACE_START
    bne eg_no
    +ldv GARAGE_COST
    jsr can_pay
    bcc eg_no
    jsr spend
    lda #SPACE_EXTENDED
    sta g_cap
    sec
    rts
eg_no:
    clc
    rts

; ============================================================
; the careful bot (AUTOPLAY): only the state decides
; ============================================================
!ifdef AUTOPLAY {

; ---- X = the first shelf item for which bt_test (jmp table) says yes; carry clear none ----
; the tests: 0 unknown, 1 recap candidate, 2 sell candidate, 3 known fake
shelf_find:
    sta b_k
    ldx #0
sf_loop:
    lda it_loc,x
    cmp #LOC_SHELF
    bne sf_next
    lda b_k
    bne sf_t1
    lda it_flags,x
    and #F_UNKNOWN
    bne sf_yes
    beq sf_next
sf_t1:
    cmp #1
    bne sf_t2
    lda it_cond,x
    cmp #3
    bcs sf_next
    ldy it_type,x
    lda item_cat,y
    tay
    lda bitmask,y
    and job_cats+JOB_RECAP
    bne sf_yes
    beq sf_next
sf_t2:
    cmp #2
    bne sf_t3
    ldy it_type,x
    lda item_grail,y
    bne sf_next
    lda it_flags,x
    and #F_KNOWNFAKE
    beq sf_yes
    bne sf_next
sf_t3:
    lda it_flags,x
    and #F_KNOWNFAKE
    bne sf_yes
sf_next:
    inx
    cpx #MAX_ITEMS
    bne sf_loop
    clc
    rts
sf_yes:
    sec
    rts

; ---- carry set when cash >= A * 50 (A small): the bot's thresholds ----
cash_ge_k:
    ldx #50
    jsr mul8
    lda m_r
    sta v_lo
    lda m_r+1
    sta v_hi
    jmp v_le_cash

; ---- v = cash / A (cash >= 0 assumed; negative gives 0) ----
cash_div:
    sta tmp5
    lda g_cash+2
    bmi cd2_zero
    lda g_cash
    sta m_r
    lda g_cash+1
    sta m_r+1
    lda g_cash+2
    sta m_r+2
    lda tmp5
    jsr div24
    lda m_r+2
    bne cd2_big
    lda m_r
    sta w_lo
    lda m_r+1
    sta w_hi
    rts
cd2_big:
    lda #$ff
    sta w_lo
    sta w_hi
    rts
cd2_zero:
    lda #0
    sta w_lo
    sta w_hi
    rts

bot_hub:
    lda g_benchbusy
    bne bh_bid
    lda #0
    jsr shelf_find
    bcc bh_recap
    lda #JOB_CLEAN
    sta s_k
    lda #0
    sta s_j
    jsr start_job
    jmp bh_bid
bh_recap:
    lda #1
    jsr shelf_find
    bcc bh_bid
    stx b_i
    lda #2               ; cash >= 100
    jsr cash_ge_k
    bcc bh_bid
    ldx b_i
    lda #JOB_RECAP
    sta s_k
    lda #0
    sta s_j
    jsr start_job

bh_bid:
    lda g_day            ; slot = day / 7 mod 5
    sta m_r
    lda g_day+1
    sta m_r+1
    lda #0
    sta m_r+2
    lda #7
    jsr div24
    lda m_r
    ldx #0
bh_mod:
    cmp #NUM_LISTINGS
    bcc bh_slot
    sbc #NUM_LISTINGS
    jmp bh_mod
bh_slot:
    sta b_j
    tax
    lda li_active,x
    beq bh_sell
    lda li_bid_lo,x
    ora li_bid_hi,x
    bne bh_sell
    lda g_day            ; end > day
    cmp li_end_lo,x
    lda g_day+1
    sbc li_end_hi,x
    bcs bh_sell
    jsr q_listing
    jsr estimate         ; want = est (x 1.2 for a grail)
    ldx b_j
    ldy li_type,x
    lda item_grail,y
    sta b_k
    beq bh_plain
    lda #120
    jsr pct
    jmp bh_want
bh_plain:
    lda li_flags,x
    and #F_BARGAIN
    bne bh_sell
bh_want:
    lda v_lo
    sta x_lo
    lda v_hi
    sta x_hi
    lda #3
    jsr cash_div         ; w = cash / 3
    lda w_lo             ; want <= cash / 3
    cmp x_lo
    lda w_hi
    sbc x_hi
    bcs bh_dobid
    lda b_k
    beq bh_sell
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    jsr v_le_cash
    bcc bh_sell
bh_dobid:
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    ldx b_j
    jsr bid

bh_sell:
    lda #4               ; cash < 200
    jsr cash_ge_k
    bcs bh_fake
    lda #2
    jsr shelf_find
    bcc bh_fake
    stx b_i
    jsr estimate_item
    ldx b_i
    jsr sell
bh_fake:
    lda #3
    jsr shelf_find
    bcc bh_expo
    +ldv 1
    jsr sell
bh_expo:
    jsr next_expo
    cmp #$ff
    beq bh_stand
    sta b_j
    tax
    lda g_expobooked,x
    bne bh_stand
    lda #3               ; cash >= 150
    jsr cash_ge_k
    bcc bh_stand
    ldy #0
    ldx #0
bh_pick:
    lda it_loc,x
    cmp #LOC_SHELF
    bne bh_pnext
    cpy #MAX_EXPO
    bcs bh_pnext
    txa
    sta ui_pick,y
    iny
bh_pnext:
    inx
    cpx #MAX_ITEMS
    bne bh_pick
    sty ui_npick
    cpy #0
    beq bh_stand
    lda b_j
    jsr book_expo
bh_stand:
    lda g_stand
    bne bh_garage
    lda #2               ; cash >= 100
    jsr cash_ge_k
    bcc bh_garage
    lda #0
    sta b_j              ; marked
    sta b_i
bh_sloop:
    ldx b_i
    lda it_loc,x
    cmp #LOC_SHELF
    bne bh_snext
    ldy it_type,x
    lda item_grail,y
    bne bh_snext
    lda it_flags,x
    and #F_UNKNOWN
    bne bh_snext
    lda it_cond,x
    cmp #2
    bcc bh_snext
    lda b_j
    cmp #2
    bcs bh_snext
    jsr toggle_stand
    bcc bh_snext
    inc b_j
bh_snext:
    inc b_i
    lda b_i
    cmp #MAX_ITEMS
    bne bh_sloop
    lda b_j
    beq bh_garage
    jsr book_stand
bh_garage:
    lda g_cap
    cmp #SPACE_START
    bne bh_done
    jsr space_used
    cmp #SPACE_START-4+1
    bcc bh_done
    lda #12              ; cash >= 600
    jsr cash_ge_k
    bcc bh_done
    jsr extend_garage
bh_done:
    rts

; ---- answer pk; pk = PK_NONE when nothing follows ----
bot_answer:
    lda pk
    cmp #PK_MONTH
    bne ba_clash
    ldx #0               ; ask around about the first good item
ba_call:
    lda it_loc,x
    cmp #LOC_SHELF
    bne ba_cnext
    ldy it_type,x
    lda item_grail,y
    bne ba_cnext
    lda it_flags,x
    and #F_UNKNOWN | F_KNOWNFAKE
    bne ba_cnext
    lda it_cond,x
    cmp #3
    bcc ba_cnext
    jsr call_about
    jmp ba_month
ba_cnext:
    inx
    cpx #MAX_ITEMS
    bne ba_call
ba_month:
    jsr cash_neg
    bcs ba_debt
    jmp ba_none
ba_debt:
    ldx #0
ba_ms:
    lda it_loc,x
    bne ba_force
    inx
    cpx #MAX_ITEMS
    bne ba_ms
    jsr check_bankrupt
    jmp ba_none
ba_force:
    jsr force_sell
    jmp ba_month
ba_clash:
    cmp #PK_CLASH
    bne ba_market
    lda p_compromise
    beq ba_cfirst
    lda g_day            ; day mod 3 = 2: the compromise
    sta m_r
    lda g_day+1
    sta m_r+1
    lda #0
    sta m_r+2
    lda #3
    jsr div24
    cmp #2
    bne ba_cfirst
    jmp choose
ba_cfirst:
    lda g_day
    and #1
    jmp choose
ba_market:
    cmp #PK_MARKET
    bne ba_last
    jsr bot_market
    jmp ba_none
ba_last:
    cmp #PK_AUCLAST
    bne ba_trade
    lda p_price          ; can pay x + x/20, x = price + 10
    clc
    adc #10
    sta x_lo
    lda p_price+1
    adc #0
    sta x_hi
    sta v_hi
    lda x_lo
    sta v_lo
    lda #20
    jsr div_v
    lda v_lo
    clc
    adc x_lo
    sta v_lo
    lda v_hi
    adc x_hi
    sta v_hi
    jsr can_pay
    bcc ba_letgo
    ldx pe_a
    lda li_type,x
    jsr fits
    bcc ba_letgo
    lda #0
    jmp raise
ba_letgo:
    lda #$ff
    jmp raise
ba_trade:
    cmp #PK_TRADE
    bne ba_famreq
    lda p_cashdiff+1
    bmi ba_t2
    jsr trade_ok
    bcc ba_t2
    jsr accept
    jmp ba_none
ba_t2:
    lda p_tkind
    cmp #TRADE_GRAILOFFER
    bne ba_none
    jsr trade_ok
    bcc ba_t3
    jsr accept
    jmp ba_none
ba_t3:
    jsr counter
    bcc ba_none
    jsr trade_ok
    bcc ba_none
    jsr accept
    jmp ba_none
ba_famreq:
    cmp #PK_FAMILYREQ
    bne ba_over
    lda #1
    jsr family_answer
    jmp ba_none
ba_over:
    cmp #PK_OVERTIME
    bne ba_none
    lda #6               ; cash < 300
    jsr cash_ge_k
    lda #0
    rol
    eor #1
    jsr overtime_answer
ba_none:
    lda #PK_NONE
    sta pk
    rts

bot_market:
    lda #0
    sta b_i              ; stall
bm_stall:
    lda b_i
    cmp #STALL_BOXLADY
    beq bm_skip
    tax
    lda p_open
    and bitmask,x
    bne bm_open
bm_skip:
    jmp bm_next
bm_open:
    lda #0
    sta b_j
bm_item:
    lda b_i
    asl
    adc b_i
    adc b_j
    sta b_k
    tax
    ldy st_type,x
    lda item_grail,y
    beq bm_plain
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    jsr can_pay
    bcc bm_inext
    ldx b_k
    lda st_type,x
    jsr fits
    bcc bm_inext
    ldx b_k
    jsr buy_ask
    jmp bm_inext
bm_plain:
    lda #80
    sta b_pct
    lda b_i
    cmp #STALL_DEALER
    beq bm_sixty
    cmp #STALL_GRANDPA
    bne bm_inext
    lda g_day
    and #1
    beq bm_cash
bm_sixty:
    lda #60
    sta b_pct
bm_cash:
    lda #4
    jsr cash_div         ; ask > cash / 4: skip
    ldx b_k
    lda w_lo
    cmp st_ask_lo,x
    lda w_hi
    sbc st_ask_hi,x
    bcc bm_inext
bm_haggle:
    ldx b_k
    lda st_state,x
    bne bm_inext
    lda b_pct
    jsr haggle
    lda ret
    beq bm_haggle
bm_inext:
    inc b_j
    lda b_j
    cmp #3
    beq bm_next
    jmp bm_item
bm_next:
    inc b_i
    lda b_i
    cmp #NUM_STALLS
    beq bm_box
    jmp bm_stall
bm_box:
    lda #6               ; cash >= 300: a mystery box
    jsr cash_ge_k
    bcc bm_done
    jsr box
bm_done:
    rts

; ---- the self-test: the careful bot plays the years of gen/selftest.asm; every NEXT's hash is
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
    inc VIC_BORDER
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
