; -----------------------------------------------------------
; info.asm - the garage's panel, rows 19-21: what is known about
; the point the player stands on, with or without an item in the hand
; -----------------------------------------------------------

INFO_ROW = 19

info_lo:      !byte <info_expo, <info_calendar, <info_shelf, <info_phone, <info_pc, <info_bench, <info_car, <info_family, <info_diary, <info_next, <info_menu
info_hi:      !byte >info_expo, >info_calendar, >info_shelf, >info_phone, >info_pc, >info_bench, >info_car, >info_family, >info_diary, >info_next, >info_menu
; row 21 with an item in the hand
info_hand_lo: !byte <hand_info_expo, <hand_info_day, <info_none, <hand_info_phone, <hand_info_pc, <hand_info_bench, <hand_info_car, <info_none, <info_none, <hand_info_day, <info_menu
info_hand_hi: !byte >hand_info_expo, >hand_info_day, >info_none, >hand_info_phone, >hand_info_pc, >hand_info_bench, >hand_info_car, >info_none, >info_none, >hand_info_day, >info_menu

; ---- the panel of the point ui_hot ----
hub_info:
    +ink LGREY
    ldx #INFO_ROW
    ldy #INFO_ROW + 4    ; a refusal on row 22 goes too
    jsr clear_rows
    lda ui_hand
    bne hin_hand
    ldx ui_hot
    lda info_lo,x
    sta ptr4
    lda info_hi,x
    sta ptr4+1
    jmp (ptr4)
hin_hand:
    +say INFO_ROW, 1, LGREY, txt_hand
    +ink WHITE
    ldx ui_hand
    dex
    stx ui_item
    lda it_type,x
    jsr print_item
    jsr print_blank
    +ink LGREY
    jsr print_item_cond
    lda #INFO_ROW + 1
    jsr print_worth
    +at INFO_ROW + 2, 1
    +ink LGREY
    ldx ui_hot
    lda info_hand_lo,x
    sta ptr4
    lda info_hand_hi,x
    sta ptr4+1
    jmp (ptr4)
info_none:
    rts

; ---- row A: "worth $79-106  paid $60" of ui_item ----
print_worth:
    sta prow
    lda #1
    sta pcol
    +sayc LGREY, txt_worth
    +ink LGREEN
    ldx ui_item
    jsr estimate_item
    jsr print_band
    +sayc LGREY, txt_paid
    jmp print_paid

; ---- "trend monitors 112%" of ui_item at the cursor ----
print_item_trend:
    +sayc LGREY, txt_bb_trend
    ldx ui_item
    ldy it_type,x
    ldx item_cat,y
; ---- "monitors 112%", category X ----
print_cat_trend:
    stx ui_j
    +ink WHITE
    +prtab tx_cat_lo, tx_cat_hi
    jsr print_blank
    ldx ui_j
    lda g_trend,x
    jsr print_a
    lda #$25             ; '%'
    jmp print_ch

; ---- "3 of 6 collectors take your call" ----
info_phone:
    +at INFO_ROW, 1
hand_info_phone:
    ldx #NUM_COLLECTORS - 1
    ldy #0
iph_loop:
    lda g_rep
    cmp coll_minrep,x
    bcc iph_next
    iny
iph_next:
    dex
    bpl iph_loop
    +ink WHITE
    tya
    jsr print_a
    +sayc LGREY, txt_in_callers
    rts

; ---- the auctions, the hottest and the coldest category, what there is to sell ----
info_pc:
    ldx #NUM_LISTINGS - 1
    lda #$ff
    sta v_lo
    sta v_hi
    lda #0
    sta ui_j
ipc_loop:
    lda li_active,x
    beq ipc_next
    inc ui_j
    lda li_end_lo,x      ; the first to close
    cmp v_lo
    lda li_end_hi,x
    sbc v_hi
    bcs ipc_next
    lda li_end_lo,x
    sta v_lo
    lda li_end_hi,x
    sta v_hi
ipc_next:
    dex
    bpl ipc_loop
    +at INFO_ROW, 1
    +ink WHITE
    lda ui_j
    jsr print_a
    +sayc LGREY, txt_in_auctions
    lda ui_j
    beq ipc_trends
    +prc txt_in_closes
    +ink WHITE
    jsr print_day_v
ipc_trends:
    +at INFO_ROW + 1, 1
    jsr print_trends
    lda hs_goods
    beq ipc_buy
    +say INFO_ROW + 2, 1, LGREY, txt_in_sell
    +ink YELLOW
    lda hs_goods
    jmp print_a
ipc_buy:
    lda hs_count
    cmp #2
    bcs ipc_done
    +say INFO_ROW + 2, 1, YELLOW, txt_in_buy
ipc_done:
    rts
hand_info_pc:
    jmp print_item_trend

; ---- what is on the bench, how many machines need it ----
info_bench:
    +at INFO_ROW, 1
    jsr print_bench
    lda hs_wrecks
    beq ibn_done
    +say INFO_ROW + 1, 1, LGREY, txt_in_wrecks
    +ink YELLOW
    lda hs_wrecks
    jmp print_a
ibn_done:
    rts
hand_info_bench:
; ---- "c64c  ready sat 9 jan", or that the bench is free ----
print_bench:
    lda g_benchbusy
    bne pbn_busy
    +sayc LGREEN, txt_in_free
    rts
pbn_busy:
    ldx #MAX_ITEMS - 1
pbn_item:
    lda it_loc,x
    cmp #LOC_BENCH
    beq pbn_found
    dex
    bpl pbn_item
    rts
pbn_found:
    +ink WHITE
    lda it_type,x
    jsr print_item
    +sayc LGREY, txt_bn_ready
    lda #EV_BENCH
    jsr find_event
    bcc pbn_done
    +ink WHITE
    jmp print_evdate
pbn_done:
    rts

; ---- X = the first event of type A in the queue; carry set when there is one ----
find_event:
    sta tmp1
    ldx #0
fev_loop:
    cpx g_evcount
    bcs fev_none
    lda ev_type,x
    cmp tmp1
    beq fev_found        ; (carry set)
    inx
    bne fev_loop
fev_none:
    clc
fev_found:
    rts

; ---- how many items, what they are worth ----
info_shelf:
    lda #$ff
    jsr collect_items
    +say INFO_ROW, 1, LGREY, txt_in_items
    +ink WHITE
    lda ui_count
    jsr print_a
    jsr print_blank
    jsr print_blank
    +sayc LGREY, txt_worth
    +ink LGREEN
    jsr collection_value
    jmp print_vmoney

; ---- the next flea market, the stand ----
info_car:
    lda #EV_MARKET
    jsr find_event
    bcc icr_stand
    stx ui_sel
    +say INFO_ROW, 1, LGREY, txt_in_market
    +ink WHITE
    ldx ui_sel
    jsr print_evdate
    ldx ui_sel
    jsr ev_clash
    bcc icr_stand
    +sayc YELLOW, txt_car_clash
icr_stand:
    +at INFO_ROW + 1, 1
    jsr print_stand
    +at INFO_ROW + 2, 1
hand_info_car:
    +sayc LGREY, txt_car_marked
    jsr stand_count
    pha
    +ink WHITE
    pla
    jsr print_a
    +prc txt_car_of4
    rts

; ---- "your stand: booked" ----
print_stand:
    +sayc LGREY, txt_car_stand
    lda g_stand
    beq pst_no
    +sayc LGREEN, txt_car_booked
    rts
pst_no:
    +sayc DIM, txt_car_notbooked
    rts

; ---- the next expo, its theme, the table ----
info_expo:
    +at INFO_ROW, 1
    jsr next_expo
    cmp #$ff
    beq iex_none
    sta ui_slot
    +ink WHITE
    ldx ui_slot
    +prtab tx_expo_lo, tx_expo_hi
    jsr print_blank
    jsr print_expo_day
    +at INFO_ROW + 1, 1
    jsr print_theme
    +at INFO_ROW + 2, 1
    ldx ui_slot
    lda g_expobooked,x
    beq iex_table
    +sayc LGREEN, txt_car_booked
    rts
iex_table:
    +sayc LGREY, txt_in_table
    jsr expo_prune
    +ink WHITE
    lda ui_npick
    jsr print_a
    +prc txt_in_of6
    rts
iex_none:
    +sayc LGREY, txt_eo_none
    rts
hand_info_expo:
    jsr next_expo
    cmp #$ff
    beq iex_none
    sta ui_slot
    tax
    lda g_expobooked,x
    beq hie_theme
    +sayc LGREEN, txt_car_booked
    rts
hie_theme:
    jsr print_theme
    ldx ui_item
    ldy it_type,x
    lda item_cat,y
    ldx ui_slot
    cmp expo_theme,x
    bne hie_done
    +sayc LGREEN, txt_in_fits
hie_done:
    rts

print_expo_day:
    ldx ui_slot
    lda expo_day_lo,x
    sta v_lo
    lda expo_day_hi,x
    sta v_hi
    +ink LGREY
    jmp print_day_v

print_theme:
    +sayc LGREY, txt_eo_theme
    +ink YELLOW
    ldx ui_slot
    lda expo_theme,x
    tax
    +prtab tx_cat_lo, tx_cat_hi
    rts

; ---- the coming days ----
info_calendar:
    lda #UPCOMING_OTHERS
    sta ui_upcoming
    lda #3
    ldx #INFO_ROW
    jmp print_upcoming
hand_info_day:
    lda #UPCOMING_ALL
    sta ui_upcoming
    lda #1
    ldx #INFO_ROW + 2
    jmp print_upcoming

; ---- the next day in the calendar, the next small goal ----
info_next:
    lda #UPCOMING_ALL
    sta ui_upcoming
    lda #1
    ldx #INFO_ROW
    jsr print_upcoming
    ldx #0
inx_goal:
    lda g_goals
    and bitmask,x
    beq inx_print
    inx
    cpx #NUM_GOALS
    bne inx_goal
    rts
inx_print:
    stx ui_j
    +say INFO_ROW + 2, 1, LGREY, txt_tip_goal
    ldx ui_j
    +prtab tx_goal_lo, tx_goal_hi
    rts

; ---- the diary's newest three ----
info_diary:
    lda #0
    sta ui_i
idy_row:
    ldx ui_i
    cpx dg_count
    beq idy_done
    txa
    clc
    adc #INFO_ROW
    sta prow
    lda #1
    sta pcol
    +ink WHITE
    jsr diary_line
    inc ui_i
    lda ui_i
    cmp #3
    bne idy_row
idy_done:
    rts

; ---- what the main menu is for ----
info_menu:
    lda ui_hand
    bne imn_done         ; the item's rows are there
    +say INFO_ROW, 1, LGREY, txt_in_menu
imn_done:
    rts
