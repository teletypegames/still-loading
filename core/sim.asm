; -----------------------------------------------------------
; sim.asm - the rules of a year: the same steps, in the same
; order, as tools/sl/sim (game.go). The random numbers are
; drawn exactly where the Go draws them, so a seed gives the
; same year on both (make selftest checks it).
; -----------------------------------------------------------

; ---- v = the value of q_t / q_c / q_f, divided by 10 when q_fake ----
value:
    ldx q_t
    lda item_base_lo,x
    sta v_lo
    lda item_base_hi,x
    sta v_hi
    ldx q_c
    lda cond_pct,x
    jsr pct
    lda q_f
    and #F_BOXED
    beq val_noboxed
    lda v_hi
    lsr
    sta w_hi
    lda v_lo
    ror
    clc
    adc v_lo
    sta v_lo
    lda v_hi
    adc w_hi
    sta v_hi
val_noboxed:
    ldx q_t
    lda item_cat,x
    tax
    lda g_trend,x
    jsr pct
    lda q_fake
    beq val_done
    lda #10
    jsr div_v
val_done:
    rts

; ---- set q_* from item X; q_fake from its fake flag (the true value) ----
q_item:
    lda it_type,x
    sta q_t
    lda it_cond,x
    sta q_c
    lda it_flags,x
    sta q_f
    and #F_FAKE
    sta q_fake
    rts

; ---- v = the true value of item X ----
value_item:
    jsr q_item
    jmp value

; ---- v = the value of item X as if genuine ----
value_item_nofake:
    jsr q_item
    lda #0
    sta q_fake
    jmp value

; ---- v = the estimate of q_t / q_c / q_f: unknown counts as fair, a fake once known ----
estimate:
    lda q_f
    and #F_UNKNOWN
    beq est_cond
    lda #2
    sta q_c
est_cond:
    lda q_f
    and #F_KNOWNFAKE
    sta q_fake
    jmp value

estimate_item:
    jsr q_item
    jmp estimate

; ---- A = the space every owned item takes ----
space_used:
    lda #0
    sta tmp2
    ldx #MAX_ITEMS-1
su_loop:
    lda it_loc,x
    beq su_next
    ldy it_type,x
    lda item_size,y
    clc
    adc tmp2
    sta tmp2
su_next:
    dex
    bpl su_loop
    lda tmp2
    rts

; ---- X = the first free item slot, carry set when none ----
free_slot:
    ldx #0
fs_loop:
    lda it_loc,x
    beq fs_found
    inx
    cpx #MAX_ITEMS
    bne fs_loop
    sec
    rts
fs_found:
    clc
    rts

; ---- carry set when type A fits: a free slot and room in the garage ----
fits:
    sta tmp3
    jsr free_slot
    bcs fits_no
    jsr space_used
    ldx tmp3
    clc
    adc item_size,x
    bcs fits_no
    cmp g_cap
    beq fits_yes
    bcs fits_no
fits_yes:
    sec
    rts
fits_no:
    clc
    rts

; ---- add an item: q_t, q_c, q_f, paid in v; X = its index (carry set when full) ----
add_item:
    jsr free_slot
    bcs ai_done
    lda q_t
    sta it_type,x
    lda q_c
    sta it_cond,x
    lda q_f
    and #$ff - (F_STAND | F_BARGAIN)
    sta it_flags,x
    lda #LOC_SHELF
    sta it_loc,x
    lda v_lo
    sta it_paid_lo,x
    lda v_hi
    sta it_paid_hi,x
    lda #0
    sta it_res_lo,x
    sta it_res_hi,x
    clc
ai_done:
    rts

; ---- carry set when an item of type A is owned ----
owns:
    ldx #MAX_ITEMS-1
ow_loop:
    ldy it_loc,x
    beq ow_next
    cmp it_type,x
    beq ow_yes
ow_next:
    dex
    bpl ow_loop
    clc
    rts
ow_yes:
    sec
    rts

rep_up:
    lda g_rep
    cmp #5
    bcs ru_done
    inc g_rep
ru_done:
    rts

; ---- a small goal reached (A its bit): the first time, a point of reputation ----
goal:
    bit g_goals
    bne go_had
    ora g_goals
    sta g_goals
    jmp rep_up
go_had:
    rts

rep_down:
    lda g_rep
    beq rd_done
    dec g_rep
rd_done:
    rts

; ---- A = 25 in a fake wave, else 10 ----
fake_chance:
    lda g_fakeweeks
    beq fc_calm
    lda #25
    rts
fc_calm:
    lda #10
    rts

; ---- A = a random common item type whose category is in the mask A ----
random_type:
    sta tmp4
rt_loop:
    lda #NUM_COMMON
    jsr rnd_n
    tax
    ldy item_cat,x
    lda tmp4
    and bitmask,y
    beq rt_loop
    txa
    rts
bitmask:
    !byte 1, 2, 4, 8, 16, 32, 64, 128

; ============================================================
; the calendar
; ============================================================

; ---- insert n_* after every event of the same day or earlier ----
push:
    lda g_evcount
    bmi pu_done          ; 128 events: full
    lda n_day+1
    beq pu_ok
    cmp #>365
    bcc pu_ok
    bne pu_done
    lda n_day
    cmp #<365
    bcs pu_done
pu_ok:
    ldx g_evcount
pu_find:
    cpx #0
    beq pu_here
    lda n_day
    cmp ev_day_lo-1,x
    lda n_day+1
    sbc ev_day_hi-1,x
    bcs pu_here          ; new day >= the one before: insert here
    dex
    bne pu_find
pu_here:
    stx tmp2
    ldy g_evcount
pu_shift:
    cpy tmp2
    beq pu_put
    lda ev_day_lo-1,y
    sta ev_day_lo,y
    lda ev_day_hi-1,y
    sta ev_day_hi,y
    lda ev_type-1,y
    sta ev_type,y
    lda ev_a-1,y
    sta ev_a,y
    lda ev_b-1,y
    sta ev_b,y
    dey
    jmp pu_shift
pu_put:
    lda n_day
    sta ev_day_lo,y
    lda n_day+1
    sta ev_day_hi,y
    lda n_type
    sta ev_type,y
    lda n_a
    sta ev_a,y
    lda n_b
    sta ev_b,y
    inc g_evcount
pu_done:
    rts

; ---- c_* = the first event, removed ----
pop:
    lda ev_day_lo
    sta c_day
    lda ev_day_hi
    sta c_day+1
    lda ev_type
    sta c_type
    lda ev_a
    sta c_a
    lda ev_b
    sta c_b
    ldx #0
po_loop:
    inx
    cpx g_evcount
    bcs po_end
    lda ev_day_lo,x
    sta ev_day_lo-1,x
    lda ev_day_hi,x
    sta ev_day_hi-1,x
    lda ev_type,x
    sta ev_type-1,x
    lda ev_a,x
    sta ev_a-1,x
    lda ev_b,x
    sta ev_b-1,x
    jmp po_loop
po_end:
    dec g_evcount
    rts

; ---- n_day = the Saturday of week A (8 + 7w, the last one 358) ----
saturday:
    ldx #7
    jsr mul8
    lda m_r
    clc
    adc #8
    sta n_day
    lda m_r+1
    adc #0
    sta n_day+1
    beq sat_ok           ; < 256
    lda n_day
    cmp #<364
    bcc sat_ok
    sbc #7
    sta n_day
sat_ok:
    rts

; ---- n_day = the Monday of week A ----
monday:
    ldx #7
    jsr mul8
    lda m_r
    clc
    adc #FIRST_MONDAY
    sta n_day
    lda m_r+1
    adc #0
    sta n_day+1
    rts

; ---- n_day = g_day + A ----
day_plus:
    clc
    adc g_day
    sta n_day
    lda g_day+1
    adc #0
    sta n_day+1
    rts

; ---- n_day += A ----
nday_add:
    clc
    adc n_day
    sta n_day
    bcc nda_ok
    inc n_day+1
nda_ok:
    rts

; ---- n_day = a Saturday: half the time one with a flea market ----
clash_day:
    lda #2
    jsr rnd_n
    bne cd_any
    ldx #0
    stx tmp5
cd_count:
    cpx g_evcount
    beq cd_counted
    lda ev_type,x
    cmp #EV_MARKET
    bne cd_c2
    inc tmp5
cd_c2:
    inx
    bne cd_count
cd_counted:
    lda tmp5
    beq cd_any
    jsr rnd_n
    sta tmp5
    ldx #0
cd_find:
    lda ev_type,x
    cmp #EV_MARKET
    bne cd_f2
    lda tmp5
    beq cd_found
    dec tmp5
cd_f2:
    inx
    bne cd_find
cd_found:
    lda ev_day_lo,x
    sta n_day
    lda ev_day_hi,x
    sta n_day+1
    rts
cd_any:
    lda #52
    jsr rnd_n
    jmp saturday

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

; ============================================================
; a new year: g_seed0 and g_len are set
; ============================================================
new_year:
    ldx #0
    lda #0
ny_clear:
    sta STATE,x
    sta STATE+$100,x
    sta STATE+$200,x
    sta STATE+$300,x
    sta STATE+$400,x
    inx
    bne ny_clear
    ldx #MAX_ITEMS-1
ny_clres:
    sta it_res_lo,x
    sta it_res_hi,x
    dex
    bpl ny_clres
    lda ui_len
    sta g_len
    lda seed
    sta g_seed0
    lda seed+1
    sta g_seed0+1
    lda g_seed0
    ora g_seed0+1
    bne ny_seed
    inc g_seed0
ny_seed:
    lda g_seed0
    sta rng
    lda g_seed0+1
    sta rng+1
    lda #FIRST_MONDAY
    sta g_nextmon
    lda #<START_CASH
    sta g_cash
    lda #>START_CASH
    sta g_cash+1
    lda #SPACE_START
    sta g_cap
    lda #7
    sta g_hist
    ldx #NUM_CATS-1
    lda #100
ny_trend:
    sta g_trend,x
    dex
    bpl ny_trend
    lda #1                ; the c64c the year starts with
    sta it_type
    lda #3
    sta it_cond
    lda #LOC_SHELF
    sta it_loc

    ; the grails of the year
ny_grail:
    ldx g_len
    lda len_grails,x
    cmp g_ngrails
    beq ny_months
    lda #NUM_GRAILS
    jsr rnd_n
    clc
    adc #NUM_COMMON
    ldx g_ngrails
ny_dup:
    dex
    bmi ny_new
    cmp g_grails,x
    beq ny_grail
    jmp ny_dup
ny_new:
    ldx g_ngrails
    sta g_grails,x
    inc g_ngrails
    jmp ny_grail

ny_months:
    lda #0
    sta s_i
ny_m:
    ldx s_i
    lda month_start_lo+1,x
    sec
    sbc #1
    sta n_day
    lda month_start_hi+1,x
    sbc #0
    sta n_day+1
    lda #EV_MONTH
    sta n_type
    stx n_a
    lda #0
    sta n_b
    jsr push
    inc s_i
    lda s_i
    cmp #12
    bne ny_m

    lda #0
    sta s_i
ny_e:
    ldx s_i
    lda expo_day_lo,x
    sta n_day
    lda expo_day_hi,x
    sta n_day+1
    lda #EV_EXPO
    sta n_type
    stx n_a
    jsr push
    inc s_i
    lda s_i
    cmp #3
    bne ny_e

    lda #0
    sta s_i
ny_w:
    lda s_i
    jsr saturday
    ldx #2
ny_wexpo:
    lda n_day
    cmp expo_day_lo,x
    bne ny_wx
    lda n_day+1
    cmp expo_day_hi,x
    beq ny_wnext
ny_wx:
    dex
    bpl ny_wexpo
    jsr rng_next
    ldx g_len
    cmp len_market,x
    bcs ny_wnext
    lda #EV_MARKET
    sta n_type
    lda #0
    sta n_a
    sta n_b
    jsr push
ny_wnext:
    inc s_i
    lda s_i
    cmp #52
    bne ny_w

    ; the fixed family events
    lda #EV_FAMILY
    sta n_type
    lda #0
    sta n_b
    sta s_i
ny_ff:
    lda #52
    jsr rnd_n
    jsr saturday
    lda s_i
    sta n_a
    jsr push
    inc s_i
    lda s_i
    cmp #3
    bne ny_ff
    lda #8
    jsr rnd_n
    clc
    adc #26
    jsr saturday
    lda #EV_FAMILY
    sta n_type
    lda #3
    sta n_a
    jsr push
    lda #<357
    sta n_day
    lda #>357
    sta n_day+1
    lda #4
    sta n_a
    jsr push

    ; the random family events
    lda #0
    sta s_i
ny_rf:
    ldx g_len
    lda s_i
    cmp len_family,x
    beq ny_work
    lda #NUM_FAMILY-NUM_FIXED_FAMILY
    jsr rnd_n
    clc
    adc #NUM_FIXED_FAMILY
    sta s_j
    tax
    lda fam_kind,x
    cmp #FAM_REQUEST
    bne ny_rfp
    lda #52
    jsr rnd_n
    jsr saturday
    lda #1
    jsr nday_add
    jmp ny_rfpush
ny_rfp:
    jsr clash_day
ny_rfpush:
    lda #EV_FAMILY
    sta n_type
    lda s_j
    sta n_a
    lda #0
    sta n_b
    jsr push
    inc s_i
    jmp ny_rf

ny_work:
    lda #0
    sta s_i
ny_wk:
    ldx g_len
    lda s_i
    cmp len_work,x
    beq ny_news
    lda #NUM_WORK
    jsr rnd_n
    sta s_j
    tax
    lda work_kind,x
    cmp #WORK_DEADLINE
    beq ny_wkd
    lda #52
    jsr rnd_n
    jsr monday
    lda #3
    jsr rnd_n
    clc
    adc #1
    jsr nday_add
    jmp ny_wkpush
ny_wkd:
    jsr clash_day
ny_wkpush:
    lda #EV_WORK
    sta n_type
    lda s_j
    sta n_a
    lda #0
    sta n_b
    jsr push
    inc s_i
    jmp ny_wk

ny_news:
    lda #NUM_NEWS
    jsr rnd_n
    sta s_k              ; the first news, then every 7th
    lda #0
    sta s_i
ny_nw:
    ldx g_len
    lda s_i
    cmp len_news,x
    beq ny_appear
    lda #250
    jsr rnd_n
    clc
    adc #5
    sta n_day
    lda #0
    adc #0
    sta n_day+1
    lda #105
    jsr rnd_n
    jsr nday_add
    lda #EV_NEWS
    sta n_type
    lda s_k
    sta n_a
    lda #0
    sta n_b
    jsr push
    lda s_k
    clc
    adc #7
ny_nwmod:
    cmp #NUM_NEWS
    bcc ny_nwok
    sbc #NUM_NEWS
    jmp ny_nwmod
ny_nwok:
    sta s_k
    inc s_i
    jmp ny_nw

ny_appear:
    lda #0
    sta s_i              ; the grail
ny_ag:
    lda s_i
    cmp g_ngrails
    beq ny_end
    lda #0
    sta s_j              ; the appearance
ny_aa:
    ldx g_len
    lda s_j
    cmp len_appears,x
    beq ny_agnext
    lda #3
    jsr rnd_n
    sta s_k
    lda #200
    jsr rnd_n
    clc
    adc #20
    sta n_day
    lda #0
    adc #0
    sta n_day+1
    lda #140
    jsr rnd_n
    jsr nday_add
    lda s_k
    cmp #1
    bne ny_akind
    jsr rumour
    bcs ny_aanext
    jmp ny_aauc
ny_akind:
    cmp #2
    bne ny_aauc
    lda #EV_TRADE
    sta n_type
    lda #COLLECTOR_JANOS
    sta n_a
    lda s_i
    ora #TRADE_GRAIL
    sta n_b
    jsr push
    jmp ny_aanext
ny_aauc:
    lda #EV_GRAILAUC
    sta n_type
    lda s_i
    sta n_a
    lda #0
    sta n_b
    jsr push
ny_aanext:
    inc s_j
    jmp ny_aa
ny_agnext:
    inc s_i
    jmp ny_ag

ny_end:
    lda #<364
    sta n_day
    lda #>364
    sta n_day+1
    lda #EV_END
    sta n_type
    lda #0
    sta n_a
    sta n_b
    jsr push
    lda #0
    sta s_i
ny_list:
    ldx s_i
    jsr new_listing
    inc s_i
    lda s_i
    cmp #NUM_LISTINGS
    bne ny_list
    rts

; ============================================================
; the week: trends drift, BidBox refills, a collector may call
; ============================================================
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
