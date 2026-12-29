; -----------------------------------------------------------
; hints.asm - the hints: which point of the garage has something to do
; -----------------------------------------------------------

; ---- the hints, in priority order: one bit each in hint_mask ----
HINT_FAMILY = 1          ; a family day within a week
HINT_WRECK  = 2          ; a machine on the shelf needs the bench (and the bench is free)
HINT_EXPO   = 4          ; an expo within three weeks, no booth yet
HINT_MARKET = 8          ; a flea market within a week, no stand, something good to put on it
HINT_SELL   = 16         ; a good machine on the shelf
HINT_BUY    = 32         ; little on the shelf
NUM_HINTS   = 6

; the garage point where each hint switches something on
hint_point: !byte HOT_FAMILY, HOT_BENCH, HOT_POSTER, HOT_CAR, HOT_PC, HOT_PC

hint_mask:  !byte 0
hint_hot:   !byte 0      ; bit per garage point with something to do
hs_count:   !byte 0      ; items on the shelf
hs_wrecks:  !byte 0      ; of them: to fix
hs_goods:   !byte 0      ; good ones, to sell
hs_seen:    !byte 0      ; 1 a machine to fix, 2 a good one, 4 a flea market soon
hs_d:       !byte 0

; ---- hint_mask and hint_hot from the state ----
hint_scan:
    lda #0
    sta hint_mask
    sta hint_hot
    sta hs_count
    sta hs_seen
    sta hs_wrecks
    sta hs_goods
    ldx #MAX_ITEMS-1
hs_item:
    lda it_loc,x
    cmp #LOC_SHELF
    bne hs_inext
    inc hs_count
    lda it_flags,x
    and #F_UNKNOWN
    bne hs_wreck
    lda it_cond,x
    cmp #3
    bcc hs_wreck
    lda it_type,x        ; good: not a grail, not a known fake
    cmp #NUM_COMMON
    bcs hs_inext
    lda it_flags,x
    and #F_KNOWNFAKE
    bne hs_inext
    inc hs_goods
    lda #2
    bne hs_mark
hs_wreck:
    inc hs_wrecks
    lda #1
hs_mark:
    ora hs_seen
    sta hs_seen
hs_inext:
    dex
    bpl hs_item
    ldx #0               ; the calendar: three weeks ahead
hs_ev:
    cpx g_evcount
    bcs hs_evdone
    lda ev_day_lo,x
    sec
    sbc g_day
    sta hs_d
    lda ev_day_hi,x
    sbc g_day+1
    bne hs_evdone
    lda hs_d
    cmp #22
    bcs hs_evdone
    lda ev_type,x
    cmp #EV_EXPO
    bne hs_e1
    ldy ev_a,x
    lda g_expobooked,y
    bne hs_enext
    lda hs_count
    beq hs_enext
    lda #HINT_EXPO
    bne hs_eset
hs_e1:
    ldy hs_d
    cpy #8
    bcs hs_enext
    cmp #EV_MARKET
    bne hs_e2
    lda #4
    ora hs_seen
    sta hs_seen
    bne hs_enext
hs_e2:
    cmp #EV_FAMILY
    bne hs_enext
    ldy ev_a,x
    lda fam_kind,y
    bne hs_enext         ; only the days to be there
    lda #HINT_FAMILY
hs_eset:
    ora hint_mask
    sta hint_mask
hs_enext:
    inx
    bne hs_ev
hs_evdone:
    lda hs_seen
    and #1
    beq hs_nowreck
    lda g_benchbusy
    bne hs_nowreck
    lda #HINT_WRECK
    jsr hs_or
hs_nowreck:
    lda hs_seen
    and #6
    cmp #6
    bne hs_nomarket
    lda g_stand
    bne hs_nomarket
    lda #HINT_MARKET
    jsr hs_or
hs_nomarket:
    lda hs_seen
    and #2
    beq hs_nosell
    lda #HINT_SELL
    jsr hs_or
hs_nosell:
    lda hs_count
    cmp #2
    bcs hs_points
    lda #HINT_BUY
    jsr hs_or
hs_points:
    ldx #NUM_HINTS-1
hs_pt:
    lda hint_mask
    and bitmask,x
    beq hs_ptnext
    ldy hint_point,x
    lda bitmask,y
    ora hint_hot
    sta hint_hot
hs_ptnext:
    dex
    bpl hs_pt
    rts
hs_or:
    ora hint_mask
    sta hint_mask
    rts
