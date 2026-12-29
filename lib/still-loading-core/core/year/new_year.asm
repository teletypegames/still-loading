; -----------------------------------------------------------
; new_year.asm - the rules of a new year: g_seed0 and g_len are set
; -----------------------------------------------------------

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
    lda first_monday
    sta g_nextmon
    lda year_edition
    sta g_edition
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
    ldx s_i
    stx n_a
    lda fam_day_lo,x
    sta n_day
    lda fam_day_hi,x
    sta n_day+1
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
