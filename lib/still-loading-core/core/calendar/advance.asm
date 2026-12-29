; -----------------------------------------------------------
; advance.asm - the rules of NEXT: jump to the next event that needs
; the player, settle a clash (tools/sl/sim/events.go)
; -----------------------------------------------------------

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
