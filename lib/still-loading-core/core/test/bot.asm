; -----------------------------------------------------------
; bot.asm - the careful bot that plays the self-test: only the state
; decides (tools/sl/sim/bot.go)
; -----------------------------------------------------------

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
}
