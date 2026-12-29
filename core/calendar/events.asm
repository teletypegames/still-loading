; -----------------------------------------------------------
; events.asm - events and days as text: a date, an event, the coming
; ones
; -----------------------------------------------------------

; ---- the day of event X of the queue into g_day's place for print_date (keeps g_day) ----
print_evdate:
    lda g_day
    pha
    lda g_day+1
    pha
    lda ev_day_lo,x
    sta g_day
    lda ev_day_hi,x
    sta g_day+1
    jsr print_date
    pla
    sta g_day+1
    pla
    sta g_day
    rts

; ---- carry set when queue event X is one the player knows about ----
ev_visible:
    lda ev_type,x
    cmp #EV_TRADE
    beq evv_no
    cmp #EV_NEWS
    beq evv_no
    cmp #EV_GRAILAUC
    beq evv_no
    cmp #EV_EXPO
    beq evv_yes
    cmp #EV_MONTH
    beq evv_no
evv_yes:
    sec
    rts
evv_no:
    clc
    rts

; ---- the text of queue event X ----
print_event:
    lda ev_type,x
    sta e_type
    lda ev_a,x
    sta e_a
    lda ev_b,x
    sta e_b

; ---- the text of the event e_type / e_a / e_b ----
print_evt:
    lda e_type
    asl
    tay
    lda evtext,y
    sta txtlo
    lda evtext+1,y
    sta txthi
    jsr print_place
    lda e_type
    cmp #EV_MARKET
    bne pev_expo
    lda e_b
    beq pev_done
    +prc txt_rumour
    rts
pev_expo:
    cmp #EV_EXPO
    bne pev_item
    ldx e_a
    +prtab tx_expo_lo, tx_expo_hi
    rts
pev_item:
    cmp #EV_AUCEND
    bne pev_sale
    ldy e_a
    lda li_type,y
    jmp print_item
pev_sale:
    cmp #EV_SALEEND
    beq pev_own
    cmp #EV_BENCH
    bne pev_fam
pev_own:
    ldy e_a
    lda it_type,y
    jmp print_item
pev_fam:
    cmp #EV_FAMILY
    bne pev_work
    ldx e_a
    +prtab tx_fam_lo, tx_fam_hi
    rts
pev_work:
    cmp #EV_WORK
    bne pev_done
    ldx e_a
    +prtab tx_work_lo, tx_work_hi
pev_done:
    rts

evtext:
    !word txt_ev_none, txt_ev_month, txt_ev_market, txt_ev_expo, txt_ev_auc, txt_ev_sale
    !word txt_ev_bench, txt_ev_none, txt_ev_none, txt_ev_none, txt_ev_none, txt_ev_none
    !word txt_ev_end

; ---- carry set when queue event X clashes with the one after it ----
ev_clash:
    stx ecl_x
    lda ev_type,x
    pha
    lda ev_a,x
    tax
    pla
    jsr is_presence
    bcc ecl_no
    ldx ecl_x
    inx
    cpx g_evcount
    bcs ecl_no
    lda ev_day_lo,x
    ldy ecl_x
    cmp ev_day_lo,y
    bne ecl_no
    lda ev_day_hi,x
    cmp ev_day_hi,y
    bne ecl_no
    lda ev_type,x
    pha
    lda ev_a,x
    tax
    pla
    jsr is_presence
    ldx ecl_x
    rts
ecl_no:
    ldx ecl_x
    clc
    rts

; ---- the next A visible events from row X on: "sat 19 jun  flea market" ----
print_upcoming:
    sta ui_count
    stx ui_top
    ldx #0
pu2_loop:
    cpx g_evcount
    bcs pu2_done
    lda ui_count
    beq pu2_done
    jsr ev_visible
    bcc pu2_next
    lda ui_upcoming
    beq pu2_take
    lda ev_type,x
    eor #EV_FAMILY
    beq pu2_family
    lda #UPCOMING_FAMILY XOR UPCOMING_OTHERS
pu2_family:              ; 0 a day of the family, else another
    eor ui_upcoming
    cmp #UPCOMING_FAMILY
    bne pu2_next
pu2_take:
    stx ui_sel
    lda ui_top
    sta prow
    lda #1
    sta pcol
    +ink LGREY
    jsr print_evdate
    lda #12
    sta pcol
    +ink WHITE
    ldx ui_sel
    jsr ev_clash
    bcc pu2_text
    +ink YELLOW
    lda #$21             ; '!'
    jsr print_ch
    lda #$20
    jsr print_ch
pu2_text:
    ldx ui_sel
    jsr print_event
    inc ui_top
    dec ui_count
    ldx ui_sel
pu2_next:
    inx
    bne pu2_loop
pu2_done:
    rts

; ---- print day v (2 bytes) as "sat 19 jun" ----
print_day_v:
    lda g_day
    pha
    lda g_day+1
    pha
    lda v_lo
    sta g_day
    lda v_hi
    sta g_day+1
    jsr print_date
    pla
    sta g_day+1
    pla
    sta g_day
    rts

; ---- "19 jun" of day v, or "jun 19" ----
print_short_day:
    lda g_day
    pha
    lda g_day+1
    pha
    lda v_lo
    sta g_day
    lda v_hi
    sta g_day+1
    jsr month_of_day
    sta ui_month
    lda text_order
    bne psd_month
    jsr print_monthday
    jsr print_blank
    jsr print_month
    jmp psd_done
psd_month:
    jsr print_month
    jsr print_blank
    jsr print_monthday
psd_done:
    pla
    sta g_day+1
    pla
    sta g_day
    rts
