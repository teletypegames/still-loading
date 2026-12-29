; -----------------------------------------------------------
; rules.asm - the rules of the flea market: the stalls, the haggling,
; the mystery box, the own stand
; -----------------------------------------------------------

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
    ldy g_mirabelle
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
