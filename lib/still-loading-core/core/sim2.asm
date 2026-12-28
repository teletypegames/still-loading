; -----------------------------------------------------------
; sim2.asm - NEXT and the events (tools/sl/sim/events.go)
; -----------------------------------------------------------

p_score = STATE + $42c   ; 3 bytes: score()

; ---- carry set when event type A, a X needs the player there ----
is_presence:
    cmp #EV_MARKET
    beq ip_yes
    cmp #EV_EXPO
    bne ip_fam
    lda g_expobooked,x
    beq ip_no
    sec
    rts
ip_yes:
    sec
    rts
ip_fam:
    cmp #EV_FAMILY
    bne ip_work
    lda fam_kind,x
    beq ip_yes
    clc
    rts
ip_work:
    cmp #EV_WORK
    bne ip_no
    lda work_kind,x
    cmp #WORK_DEADLINE
    beq ip_yes
ip_no:
    clc
    rts

; ============================================================
; advance: jump to the next event that needs the player; pk
; ============================================================
advance:
    lda g_over
    bne adv_end
    lda g_evcount
    bne adv_week
    lda #1
    sta g_over
adv_end:
    lda #PK_END
    sta pk
    rts
adv_week:                ; the weeks before the first event: a tick may push an earlier one
    lda ev_day_lo
    cmp g_nextmon
    lda ev_day_hi
    sbc g_nextmon+1
    bcc adv_today        ; the event comes before the next Monday
    lda g_nextmon
    sta g_day
    lda g_nextmon+1
    sta g_day+1
    jsr week_tick
    lda g_nextmon
    clc
    adc #7
    sta g_nextmon
    bcc adv_week
    inc g_nextmon+1
    jmp adv_week
adv_today:
    jsr pop
    lda c_day
    sta g_day
    lda c_day+1
    sta g_day+1
    lda c_type
    ldx c_a
    jsr is_presence
    bcc adv_one
    lda g_evcount
    beq adv_one
    lda ev_day_lo
    cmp c_day
    bne adv_one
    lda ev_day_hi
    cmp c_day+1
    bne adv_one
    lda ev_type
    ldx ev_a
    jsr is_presence
    bcc adv_one
    jsr c_to_pe
    jsr pop
    lda c_day
    sta pe2_day
    lda c_day+1
    sta pe2_day+1
    lda c_type
    sta pe2_type
    lda c_a
    sta pe2_a
    lda c_b
    sta pe2_b
    lda #0
    sta p_compromise
    lda pe_type
    cmp #EV_MARKET
    bne adv_c2
    lda pe2_type
    cmp #EV_FAMILY
    beq adv_comp
    bne adv_cdone
adv_c2:
    cmp #EV_FAMILY
    bne adv_cdone
    lda pe2_type
    cmp #EV_MARKET
    bne adv_cdone
adv_comp:
    inc p_compromise
adv_cdone:
    lda #PK_CLASH
    sta pk
    rts
adv_one:
    jsr dispatch
    bcs adv_done
    jmp advance
adv_done:
    rts

c_to_pe:
    lda c_day
    sta pe_day
    lda c_day+1
    sta pe_day+1
    lda c_type
    sta pe_type
    lda c_a
    sta pe_a
    lda c_b
    sta pe_b
    rts

; ---- run event c_*; carry set when there is a screen (pk) ----
dispatch:
    jsr c_to_pe
    ldx c_type
    lda disp_lo,x
    sta ptr1
    lda disp_hi,x
    sta ptr1+1
    jmp (ptr1)
disp_lo:
    !byte <ds_none, <ds_month, <open_market0, <ds_expo, <auction_end, <sale_end, <bench_done
    !byte <trade, <news, <ds_family, <ds_work, <grail_auction, <ds_end
disp_hi:
    !byte >ds_none, >ds_month, >open_market0, >ds_expo, >auction_end, >sale_end, >bench_done
    !byte >trade, >news, >ds_family, >ds_work, >grail_auction, >ds_end

ds_none:
    clc
    rts

ds_month:
    +ldv ALLOWANCE
    jsr earn
    ldx #2
dm_copy:
    lda g_monthin,x
    sta p_monthin,x
    lda g_monthout,x
    sta p_monthout,x
    lda #0
    sta g_monthin,x
    sta g_monthout,x
    dex
    bpl dm_copy
    lda #PK_MONTH
    sta pk
    sec
    rts

ds_expo:
    ldx c_a
    lda g_expobooked,x
    bne ds_expo2
    clc
    rts
ds_expo2:
    jmp expo

ds_family:
    ldx c_a
    lda fam_kind,x
    beq dfa_presence
    lda #PK_FAMILYREQ
    sta pk
    sec
    rts
dfa_presence:
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr spend
    ldx c_a
    lda fam_member,x
    ldx #1
    jsr family_result
    lda #PK_FAMILY
    sta pk
    sec
    rts

ds_work:
    ldx c_a
    lda work_kind,x
    bne dw_deadline
    lda #PK_OVERTIME
    sta pk
    sec
    rts
dw_deadline:
    lda #PK_DEADLINE
    sta pk
    sec
    rts

ds_end:
    lda #1
    sta g_over
    lda #PK_END
    sta pk
    sec
    rts

; ---- the event A (type), X (a) the player did not choose ----
missed:
    cmp #EV_MARKET
    bne mi_expo
    lda #0
    sta g_stand
    rts
mi_expo:
    cmp #EV_EXPO
    bne mi_family
    ldx #MAX_ITEMS-1
mi_eloop:
    lda it_loc,x
    cmp #LOC_EXPO
    bne mi_enext
    lda #LOC_SHELF
    sta it_loc,x
mi_enext:
    dex
    bpl mi_eloop
    rts
mi_family:
    cmp #EV_FAMILY
    bne mi_work
    lda fam_member,x
    ldx #0
    jmp family_result
mi_work:
    cmp #EV_WORK
    bne mi_done
    +ldv DEADLINE_PENALTY
    jmp spend
mi_done:
    rts

; ---- settle a clash: A = 0 the first, 1 the second, 2 the compromise ----
choose:
    cmp #2
    bne ch_pick
    lda p_compromise
    beq ch_first
    ; market at dawn: pe becomes the market, the family one is late or not
    lda pe_type
    cmp #EV_MARKET
    beq ch_fam2
    ldx pe_a             ; the family event is pe: swap with pe2
    lda pe2_a
    sta pe_a
    stx pe2_a
    lda pe2_b
    sta pe_b
    lda #EV_MARKET
    sta pe_type
ch_fam2:
    lda #2
    jsr rnd_n
    sta p_late
    beq ch_late
    lda #0
    sta p_late
    ldx pe2_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr spend
    ldx pe2_a
    lda fam_member,x
    ldx #1
    jsr family_result
    jmp ch_dawn
ch_late:
    lda #1
    sta p_late
    ldx pe2_a
    lda fam_member,x
    ldx #0
    jsr family_result
ch_dawn:
    lda pe_b
    sta c_b
    lda #1
    jmp open_market
ch_first:
    lda #0
ch_pick:
    cmp #1
    beq ch_second
    lda pe2_type
    ldx pe2_a
    jsr missed
    lda pe_day
    sta c_day
    lda pe_day+1
    sta c_day+1
    lda pe_type
    sta c_type
    lda pe_a
    sta c_a
    lda pe_b
    sta c_b
    jmp ch_run
ch_second:
    lda pe_type
    ldx pe_a
    jsr missed
    lda pe2_day
    sta c_day
    lda pe2_day+1
    sta c_day+1
    lda pe2_type
    sta c_type
    lda pe2_a
    sta c_a
    lda pe2_b
    sta c_b
ch_run:
    jsr dispatch
    bcs ch_done
    jmp advance
ch_done:
    rts

; ---- the family: A = members, X = 1 there / 0 not ----
family_result:
    sta tmp5
    stx tmp6
    lda g_hist
    asl
    and #7
    ora tmp6
    sta g_hist
    lda tmp5
    and #MEMBER_ALEX
    beq fr_lili
    lda tmp6
    eor #1
    sta g_alex
fr_lili:
    lda tmp5
    and #MEMBER_LILI
    beq fr_done
    ldx g_lili
    lda tmp6
    beq fr_miss
    lda lili_there,x
    sta g_lili
    rts
fr_miss:
    lda lili_away,x
    sta g_lili
fr_done:
    rts
lili_there:
    !byte 1, 2, 2, 0     ; curious -> helps -> companion; bored -> curious
lili_away:
    !byte 3, 3, 1, 3     ; curious, helps -> bored; companion -> helps

; ============================================================
; month end, forced sale, bankruptcy
; ============================================================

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

; ============================================================
; news
; ============================================================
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

; ============================================================
; the flea market
; ============================================================
open_market0:
    lda #0
; ---- A = 1 at dawn (only grandpa and cable charlie) ----
open_market:
    sta s_z
    lda #$0f
    ldx s_z
    beq om_open
    lda #(1 << STALL_GRANDPA) | (1 << STALL_CABLE)
om_open:
    sta p_open
    lda #$fe
    sta p_boxresult
    lda #0
    sta p_standsold
    sta p_standcash
    sta p_standcash+1
    sta p_standback
    lda g_stand
    bne om_stand
    jmp om_nostand
om_stand:
    lda #0
    sta g_stand
    sta s_i
    lda #GOAL_STAND
    jsr goal
om_sloop:
    ldx s_i
    lda it_loc,x
    cmp #LOC_SHELF
    bne om_snext
    lda it_flags,x
    and #F_STAND
    beq om_snext
    lda #55
    ldy g_lili
    cpy #1
    beq om_help
    cpy #2
    bne om_nohelp
om_help:
    lda #75
om_nohelp:
    ldy s_z
    beq om_ch
    lsr
om_ch:
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs om_snext
    ldx s_i
    jsr value_item_nofake
    lda #30
    jsr rnd_n
    clc
    adc #90
    jsr pct
    jsr earn
    inc p_standsold
    lda p_standcash
    clc
    adc v_lo
    sta p_standcash
    lda p_standcash+1
    adc v_hi
    sta p_standcash+1
    ldx s_i
    lda #LOC_NONE
    sta it_loc,x
    lda it_flags,x
    and #F_FAKE
    beq om_snext
    lda #100
    jsr rnd_n
    cmp #40
    bcs om_snext
    jsr spend
    inc p_standback
    jsr rep_down
om_snext:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne om_sloop
om_nostand:
    ldx #MAX_ITEMS-1
om_clr:
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    dex
    bpl om_clr

    lda #0
    sta s_k
om_stall:
    lda s_k
    cmp #STALL_BOXLADY
    beq om_stnext
    lda #0
    sta s_j
om_item:
    lda s_k
    asl
    adc s_k
    adc s_j
    sta s_n
    jsr stall_item
    inc s_j
    lda s_j
    cmp #3
    bne om_item
om_stnext:
    inc s_k
    lda s_k
    cmp #NUM_STALLS
    bne om_stall
    lda #1
    sta st_state+3
    sta st_state+4
    sta st_state+5

    lda c_b
    beq om_done
    tax
    lda g_grails-1,x
    sta q_t
    ldx #STALL_DEALER*3
    sta st_type,x
    lda #3
    sta q_c
    sta st_cond,x
    lda #0
    sta q_f
    sta q_fake
    sta st_flags,x
    sta st_rounds,x
    sta st_state,x
    jsr value
    ldx #STALL_DEALER*3
    lda v_lo
    sta st_ask_lo,x
    lda v_hi
    sta st_ask_hi,x
    lda #90
    jsr pct
    ldx #STALL_DEALER*3
    lda v_lo
    sta st_min_lo,x
    lda v_hi
    sta st_min_hi,x
om_done:
    lda #PK_MARKET
    sta pk
    sec
    rts

; ---- stall s_k's item s_n ----
stall_item:
    ldx s_k
    lda stall_cats,x
    jsr random_type
    ldx s_n
    sta st_type,x
    lda #0
    sta st_flags,x
    sta st_rounds,x
    sta st_state,x
    lda #5
    jsr rnd_n
    ldx s_n
    sta st_cond,x
    lda #25
    ldx s_k
    bne si_unk
    lda #50
si_unk:
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs si_known
    ldx s_n
    lda #F_UNKNOWN
    sta st_flags,x
si_known:
    lda #100
    jsr rnd_n
    cmp #10
    bcs si_nobox
    ldx s_n
    lda st_flags,x
    ora #F_BOXED
    sta st_flags,x
si_nobox:
    lda s_k
    cmp #STALL_DEALER
    beq si_value
    jsr fake_chance
    lsr
    sta tmp5
    lda #100
    jsr rnd_n
    cmp tmp5
    bcs si_value
    ldx s_n
    lda st_flags,x
    ora #F_FAKE
    sta st_flags,x
si_value:
    ldx s_n
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    lda #0
    sta q_fake
    jsr value
    ldx s_k
    lda stall_ask,x
    jsr pct
    lda v_hi
    bne si_ask
    lda v_lo
    cmp #2
    bcs si_ask
    lda #2
    sta v_lo
si_ask:
    ldx s_n
    lda v_lo
    sta st_ask_lo,x
    lda v_hi
    sta st_ask_hi,x
    ldx s_k
    lda stall_min,x
    jsr pct
    ldx s_n
    lda v_lo
    sta st_min_lo,x
    lda v_hi
    sta st_min_hi,x
    rts

; ---- haggle on stall item X (= k*3+j) with A percent of the ask: ret = 1 bought, 0 down, $ff done ----
haggle:
    stx s_n
    sta tmp6
    lda #$ff
    sta ret
    jsr stall_open
    bcc hg_out
    ldx s_n
    lda st_state,x
    beq hg_go
hg_out:
    rts
hg_go:
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    lda tmp6
    jsr pct              ; the offer
    ldx s_n
    lda st_min_lo,x
    sta w_lo
    lda st_min_hi,x
    sta w_hi
    jsr v_ge_w
    bcc hg_low
    jsr can_pay
    bcc hg_done
    ldx s_n
    lda st_type,x
    jsr fits
    bcc hg_done
    ldx s_n
    jsr buy_stall
    lda #1
    sta ret
    rts
hg_low:
    ldx s_n
    inc st_rounds,x
    lda v_lo             ; the offer under 75% of the minimum: insulted
    sta x_lo
    lda v_hi
    sta x_hi
    lda w_lo
    sta v_lo
    lda w_hi
    sta v_hi
    lda #75
    jsr pct
    lda x_lo
    cmp v_lo
    lda x_hi
    sbc v_hi
    bcs hg_down
    ldx s_n
    lda #3
    sta st_state,x
    rts
hg_down:
    ldx s_n
    lda st_ask_lo,x
    clc
    adc st_min_lo,x
    sta v_lo
    lda st_ask_hi,x
    adc st_min_hi,x
    ror
    sta st_ask_hi,x
    lda v_lo
    ror
    sta st_ask_lo,x
    lda st_rounds,x
    cmp #3
    bcc hg_more
    lda #2
    sta st_state,x
    rts
hg_more:
    lda #0
    sta ret
hg_done:
    rts

; ---- carry set when stall item s_n's stall is open ----
stall_open:
    lda s_n
    ldx #0
so_div:
    cmp #3
    bcc so_k
    sbc #3
    inx
    bne so_div
so_k:
    lda p_open
    and bitmask,x
    beq so_no
    sec
    rts
so_no:
    clc
    rts

; ---- pay the ask of stall item X; carry set when bought ----
buy_ask:
    stx s_n
    jsr stall_open
    bcc ba_no
    ldx s_n
    lda st_state,x
    cmp #1
    beq ba_no
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    jsr can_pay
    bcc ba_no
    ldx s_n
    lda st_type,x
    jsr fits
    bcc ba_no
    ldx s_n
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    jsr buy_stall
    sec
    rts
ba_no:
    clc
    rts

; ---- stall item X bought for v ----
buy_stall:
    stx s_n
    jsr spend
    ldx s_n
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr add_item
    ldx s_n
    lda #1
    sta st_state,x
    rts

; ---- a mystery box; carry set when bought ----
box:
    lda p_open
    and #1 << STALL_BOXLADY
    beq bx_no
    +ldv BOX_PRICE
    jsr v_le_cash
    bcc bx_no
    jsr free_slot
    bcs bx_no
    +ldv BOX_PRICE
    jsr spend
    lda #$ff
    sta p_boxresult
    lda #100
    jsr rnd_n
    cmp #55
    bcc bx_yes
    ldx #(1 << 4) | (1 << 5) | (1 << 6)
    cmp #85
    bcc bx_mask
    ldx #(1 << 3) | (1 << 1)
bx_mask:
    txa
    jsr random_type
    sta q_t
    lda #5
    jsr rnd_n
    sta q_c
    lda q_t
    jsr fits
    bcc bx_yes
    lda #F_UNKNOWN
    sta q_f
    +ldv BOX_PRICE
    jsr add_item
    stx p_boxresult
bx_yes:
    sec
    rts
bx_no:
    clc
    rts

; ============================================================
; the exhibition
; ============================================================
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
    bne ex_lili
    lda #30
    jsr ex_tickets
ex_lili:
    lda g_lili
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

; ============================================================
; BidBox
; ============================================================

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

; ============================================================
; the bench
; ============================================================
bench_done:
    ldx c_a
    stx p_item
    lda #0
    sta g_benchbusy
    sta p_fake
    lda it_cond,x
    sta p_old
    sta s_y              ; the condition, signed while it changes
    lda c_b
    and #15
    sta s_k              ; the job
    lda c_b
    lsr
    lsr
    lsr
    lsr
    sta s_j              ; solder: 0 auto, 1+hits
    lda s_k
    bne bd_recap
    lda it_flags,x       ; clean & test
    and #F_FAKE
    beq bd_clean
    lda it_flags,x
    ora #F_KNOWNFAKE
    sta it_flags,x
    inc p_fake
bd_clean:
    lda s_y
    cmp #2
    bcs bd_set
    inc s_y
    jmp bd_set
bd_recap:
    cmp #JOB_RECAP
    bne bd_retro
    lda s_j
    beq bd_rauto
    tax
    lda s_y
    clc
    adc solder_add-1,x
    sta s_y
    jmp bd_set
bd_rauto:
    lda #100
    jsr rnd_n
    cmp #10
    bcs bd_rup
    dec s_y
    jmp bd_set
bd_rup:
    inc s_y
    lda #100
    jsr rnd_n
    cmp #40
    bcs bd_set
    inc s_y
    jmp bd_set
bd_retro:
    cmp #JOB_RETRO
    bne bd_chip
    jsr month_of_day
    cmp #5
    bcc bd_rtry
    cmp #9
    bcc bd_rplus
bd_rtry:
    lda #100
    jsr rnd_n
    cmp #30
    bcs bd_set
bd_rplus:
    inc s_y
    jmp bd_set
bd_chip:
    inc s_y
    inc s_y
bd_set:
    lda s_y
    bpl bd_pos
    lda #0
bd_pos:
    cmp #5
    bcc bd_ok
    lda #4
bd_ok:
    ldx p_item
    sta it_cond,x
    sta p_new
    lda it_flags,x
    and #$ff - F_UNKNOWN
    sta it_flags,x
    lda #LOC_SHELF
    sta it_loc,x
    lda #GOAL_FIX
    jsr goal
    lda #PK_BENCH
    sta pk
    sec
    rts
solder_add:
    !byte $ff, 0, 1, 2

; ---- A = the month of g_day ----
month_of_day:
    ldx #0
md_loop:
    lda g_day
    cmp month_start_lo+1,x
    lda g_day+1
    sbc month_start_hi+1,x
    bcc md_done
    inx
    bne md_loop
md_done:
    txa
    rts

; ============================================================
; trades
; ============================================================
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

; ---- a family request: A = 1 yes ----
family_answer:
    sta tmp6
    beq fa_no
    ldx pe_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr spend
fa_no:
    ldx pe_a
    lda fam_member,x
    ldx tmp6
    jmp family_result

; ---- overtime: A = 1 yes (paid, the evening gone) ----
overtime_answer:
    sta tmp6
    beq oa_home
    +ldv OVERTIME_PAY
    jsr earn
oa_home:
    lda tmp6
    eor #1
    tax
    lda #MEMBER_ALEX
    jmp family_result

; ============================================================
; the score
; ============================================================

; ---- A = the year's grails owned ----
grails_owned:
    lda #0
    sta s_n
    sta s_i
go_loop:
    lda s_i
    cmp g_ngrails
    beq go_done
    tax
    lda g_grails,x
    jsr owns
    bcc go_next
    inc s_n
go_next:
    inc s_i
    jmp go_loop
go_done:
    lda s_n
    rts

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
    lda g_alex
    jsr hb
    lda g_lili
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
