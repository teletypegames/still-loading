; -----------------------------------------------------------
; shop.asm - the hub's points: BidBox, the bench, the shelf,
; the phone, the expo, the car (markets), the calendar
; -----------------------------------------------------------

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

; ---- a list's "back" entry ($ff) at its end ----
list_add_back:
    ldy ui_count
    lda #$ff
    sta ui_list,y
    inc ui_count
    rts

; ---- X = the item of list entry A; carry set for the "back" entry ----
list_item:
    tax
    lda ui_list,x
    tax
    cmp #$ff
    rts

; ---- an item line, or "back" ----
item_or_back:
    tax
    lda ui_list,x
    cmp #$ff
    bne iob_item
    +sayc DIM, txt_back
    rts
iob_item:
    txa
    jmp item_line

; ---- the common list setup: rows, line and pick handlers, back ----
!macro list .row0, .rows, .line, .pick, .back {
    jsr list_set
    !word .line, .pick
    !byte .row0, .rows
    !word .back
}
list_set:
    jsr inline_args
    ldy #6
ls_arg:
    lda (inlptr),y       ; listvec, pickvec, list_row0, list_rows lie in this order
    sta listvec-1,y
    dey
    bne ls_arg
    ldy #7
    lda (inlptr),y
    sta backvec
    iny
    lda (inlptr),y
    sta backvec+1
    jsr inline_skip
    rts

; ---- a message on row 22 or the window's last one (A lo, X hi) in light red, with the bad sound ----
say_no:
    pha
    txa
    pha
    +sfx SFX_BAD
    +ink LRED
    ldx #22
    lda win_top
    beq sno_row
    ldx win_last
sno_row:
    stx prow
    txa
    tay
    iny
    jsr clear_rows
    lda #1
    sta pcol
    pla
    sta txthi
    pla
    sta txtlo
    jmp print_place

; ---- the condition of ui_item ----
print_item_cond:
    ldx ui_item
    ldy it_flags,x
    lda it_cond,x
    tax
    tya
    jmp print_cond

; ---- what ui_item cost ----
print_paid:
    +ink WHITE
    ldx ui_item
    lda it_paid_lo,x
    sta v_lo
    lda it_paid_hi,x
    sta v_hi
    jmp print_vmoney

; ============================================================
; BidBox
; ============================================================
bid_open:
    +window PLACE_BIDBOX, txt_t_bidbox, 2, 17
    +say 2, 1, DIM, txt_bb_head
    lda #0
    sta ui_i
bo_row:
    lda ui_i
    clc
    adc #3
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda li_active,x
    bne bo_live
    +sayc DIM, txt_bb_gone
    jmp bo_add
bo_live:
    +ink WHITE
    lda li_type,x
    jsr print_item
    ldx ui_i
    lda li_flags,x
    and #F_BARGAIN
    beq bo_cond
    lda #1               ; before the name: the longest leaves no room behind it
    sta pcol
    +sayc YELLOW, txt_bargain
bo_cond:
    lda #21
    sta pcol
    +ink LGREY
    ldx ui_i
    lda li_cond,x
    pha
    lda li_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    lda #26
    sta pcol
    ldx ui_i
    lda li_bid_lo,x
    ora li_bid_hi,x
    beq bo_start
    +ink LGREEN
    lda li_bid_lo,x
    sta v_lo
    lda li_bid_hi,x
    sta v_hi
    jmp bo_price
bo_start:
    +ink LGREY
    lda li_start_lo,x
    sta v_lo
    lda li_start_hi,x
    sta v_hi
bo_price:
    lda #5
    jsr print_v_r
    lda #32
    sta pcol
    +ink LGREY
    ldx ui_i
    lda li_end_lo,x
    sta v_lo
    lda li_end_hi,x
    sta v_hi
    jsr print_short_day
bo_add:
    lda #<bid_pick
    sta tmp6
    lda ui_i
    clc
    adc #3
    ldx #3
    ldy #>bid_pick
    jsr menu_add
    inc ui_i
    lda ui_i
    cmp #NUM_LISTINGS
    beq bo_menu
    jmp bo_row
bo_menu:
    +ink LGREY
    +opt 8, 3, sell_open, txt_bb_sell
    +optback 9, 3, hub_init, txt_back
    lda #<bid_detail
    sta selvec
    lda #>bid_detail
    sta selvec+1
    jmp menu_start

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

; ---- rows 10-16: the selected listing ----
bid_detail:
    +ink LGREY
    ldx #10
    ldy #17
    jsr clear_rows
    lda menu_sel
    cmp #NUM_LISTINGS
    bcs bd2_none
    tax
    lda li_active,x
    bne bd2_go
bd2_none:
    rts
bd2_go:
    ldx #10
    jsr line_row
    +say 11, 1, LGREY, txt_bb_seller
    +ink YELLOW
    ldx menu_sel
    lda li_bot,x
    tax
    +prtab tx_bidder_lo, tx_bidder_hi
    +at 12, 8
    +ink DIM
    ldx menu_sel
    lda li_bot,x
    tax
    +prtab tx_bidderblurb_lo, tx_bidderblurb_hi
    +say 13, 1, LGREY, txt_hg_est
    +ink WHITE
    ldx menu_sel
    jsr q_listing
    jsr estimate
    jsr print_band
    jsr listing_verdict
    jsr print_verdict
    +say 14, 1, LGREY, txt_bb_trend
    ldx menu_sel
    ldy li_type,x
    ldx item_cat,y
    jsr print_cat_trend
    ldx menu_sel
    lda li_flags,x
    and #F_UNKNOWN
    beq bd2_bargain
    +say 15, 1, YELLOW, txt_bb_untested
bd2_bargain:
    ldx menu_sel
    lda li_flags,x
    and #F_BARGAIN
    beq bd2_done
    +say 16, 1, YELLOW, txt_bb_cheap
bd2_done:
    rts

bid_pick:
    lda menu_sel
    sta ui_slot
    tax
    lda li_active,x
    bne bp_go
    +sfx SFX_BAD
    rts
bp_go:
    +window PLACE_BIDBOX, txt_t_bid, 2, 15
    +at 3, 3
    +ink WHITE
    ldx ui_slot
    lda li_type,x
    jsr print_item
    +say 5, 3, LGREY, txt_bb_start
    +ink LGREEN
    ldx ui_slot
    lda li_start_lo,x
    sta v_lo
    lda li_start_hi,x
    sta v_hi
    jsr print_vmoney
    +say 6, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_slot
    jsr q_listing
    jsr estimate
    jsr print_band
    +say 7, 3, LGREY, txt_bb_ends
    +ink WHITE
    ldx ui_slot
    lda li_end_lo,x
    sta v_lo
    lda li_end_hi,x
    sta v_hi
    jsr print_day_v
    +say 9, 3, LGREY, txt_bb_max
    ldx ui_slot
    lda li_bid_lo,x
    ora li_bid_hi,x
    beq bp_est
    lda li_bid_lo,x
    sta v_lo
    lda li_bid_hi,x
    sta v_hi
    jmp bp_field
bp_est:
    jsr q_listing
    jsr estimate
    ldx ui_slot
    lda v_lo
    cmp li_start_lo,x
    lda v_hi
    sbc li_start_hi,x
    bcs bp_field
    lda li_start_lo,x
    sta v_lo
    lda li_start_hi,x
    sta v_hi
bp_field:
    jsr menu_reset
    lda #1
    sta amt_min
    +ink LGREY
    +opt 11, 3, bid_place, txt_bb_place
    +optback 12, 3, bid_return, txt_back
    lda #9
    ldx #17
    jsr amount_open
    lda #<bid_note
    sta amtvec
    lda #>bid_note
    sta amtvec+1
    jsr bid_note
    jmp menu_start

; ---- row 14: a bid that needs Alex ----
bid_note:
    +ink LGREY
    ldx #14
    ldy #15
    jsr clear_rows
    lda #<CONSENT_LIMIT
    cmp ui_amount
    lda #>CONSENT_LIMIT
    sbc ui_amount+1
    bcs bnt_done
    +say 14, 3, YELLOW, txt_bb_note
    jsr print_consent
bnt_done:
    rts

; ---- back to the auctions, on the one looked at ----
bid_return:
    lda ui_slot
    pha
    jsr bid_open
    pla
    sta menu_sel
    jsr menu_draw
    jmp mu_callsel

bid_place:
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldx ui_slot
    jsr bid
    bcc bpl_no
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldy ui_slot
    ldx #DID_BID
    lda li_type,y
    jsr diary_add
    +sfx SFX_OK
    jmp bid_return
bpl_no:
    lda #<txt_cant_bid
    ldx #>txt_cant_bid
    jmp say_no

; ---- sell: pick a shelf item, a reserve, list it ----
sell_open:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_BIDBOX, txt_t_sell, 2, 0
    +say 2, 1, DIM, txt_list_head
    +list 3, 0, sell_line, sell_pick, bid_open
    jmp list_start
sell_line:
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq sln_done
    tax
    lda #31
    sta pcol
    +ink LGREEN
    jsr estimate_item
    lda #6
    jmp print_v_r
sln_done:
    rts
sell_pick:
    jsr list_item
    bne sp2_go
    jmp bid_open
sp2_go:
    stx ui_item
sell_item:
    +window PLACE_BIDBOX, txt_t_sell, 2, 14
    +at 3, 3
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +at 4, 3
    +ink LGREY
    jsr print_item_cond
    +say 5, 3, LGREY, txt_paid
    jsr print_paid
    +say 6, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr estimate_item
    jsr print_band
    +say 8, 3, LGREY, txt_sl_reserve
    jsr menu_reset
    lda #1
    sta amt_min
    +ink LGREY
    +opt 10, 3, sell_list, txt_sl_list
    +optback 11, 3, sell_back, txt_back
    ldx ui_item
    jsr estimate_item
    lda #8
    ldx #17
    jsr amount_open
    lda #<sell_note
    sta amtvec
    lda #>sell_note
    sta amtvec+1
    jsr sell_note
    jmp menu_start
; ---- row 13: what is left of the reserve ----
SELLER_PCT = 95          ; what BidBox leaves of a price

sell_note:
    +ink LGREY
    ldx #13
    ldy #14
    jsr clear_rows
    +say 13, 3, LGREY, txt_sl_note
    +ink LGREEN
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    lda #SELLER_PCT
    jsr pct
    jmp print_vmoney

sell_list:
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldx ui_item
    jsr sell
    bcc sll_no
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldy ui_item
    ldx #DID_LIST
    lda it_type,y
    jsr diary_add
    +sfx SFX_OK
    jmp sell_back        ; with an item in the hand the garage notices that it is gone
sll_no:
    lda #<txt_cant
    ldx #>txt_cant
    jmp say_no

; ============================================================
; the bench
; ============================================================
bench_open:
    lda g_benchbusy
    beq bn_free
    +window PLACE_BENCH, txt_t_fix, 2, 7
    +at 3, 3
    jsr print_bench
    jsr menu_reset
    +ink LGREY
    +optback 6, 3, hub_init, txt_back
    jmp menu_start
bn_free:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_BENCH, txt_t_fix, 2, 0
    +list 3, 0, item_or_back, bench_pick, hub_init
    jmp list_start
bench_pick:
    jsr list_item
    bne bk_go
    jmp hub_init
bk_go:
    stx ui_item
    ; fall through
job_screen:
    +window PLACE_BENCH, txt_t_fix, 2, 14
    +at 3, 3
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +ink LGREY
    lda #$20
    jsr print_ch
    jsr print_item_cond
    +say 4, 3, DIM, txt_job_head
    lda #0
    sta ui_j
js_row:
    lda ui_j
    clc
    adc #5
    sta prow
    lda #3
    sta pcol
    ldx ui_item
    lda ui_j
    sta s_k
    lda #0
    sta s_j
    jsr job_ok
    lda #DIM
    bcc js_ink
    lda #WHITE
js_ink:
    sta pcolor
    ldx ui_j
    +prtab tx_job_lo, tx_job_hi
    lda #21
    sta pcol
    ldx ui_j
    lda job_cost,x
    sta v_lo
    lda #0
    sta v_hi
    lda #4
    jsr print_v_r
    lda #28
    sta pcol
    ldx ui_j
    lda job_days,x
    jsr print_a
    lda #31
    sta pcol
    ldx ui_j
    +prtab tx_jobnote_lo, tx_jobnote_hi
    lda #<job_pick
    sta tmp6
    lda ui_j
    clc
    adc #5
    ldx #3
    ldy #>job_pick
    jsr menu_add
    inc ui_j
    lda ui_j
    cmp #NUM_JOBS
    beq lbr1_shop
    jmp js_row
lbr1_shop:
    +ink LGREY
    +opt 9, 3, solder_start, txt_bn_solder
    +optback 10, 3, bench_back, txt_back
    lda #<job_detail
    sta selvec
    lda #>job_detail
    sta selvec+1
    jmp menu_start

; ---- row 12: what the job under the cursor does ----
job_detail:
    +ink LGREY
    ldx #12
    ldy #13
    jsr clear_rows
    +at 12, 3
    +ink LGREEN
    ldx menu_sel
    +prtab tx_jobinfo_lo, tx_jobinfo_hi
    rts

job_pick:
    lda menu_sel
    sta s_k
    lda #0
    sta s_j
    ldx ui_item
    jsr start_job
    bcc jp_no
    jsr diary_bench
    +sfx SFX_OK
    jmp hub_init
jp_no:
    lda #<txt_cant_job
    ldx #>txt_cant_job
    jmp say_no

; ---- the solder minigame: three joints, fire while the iron is on the pad ----
SOLDER_ROW = 6
SOLDER_LAST = 37         ; the iron's last column
solder_start:
    ldx ui_item
    lda #JOB_RECAP
    sta s_k
    lda #1
    sta s_j
    jsr job_ok
    bcs ss2_go
    lda #<txt_cant_job
    ldx #>txt_cant_job
    jmp say_no
ss2_go:
    +window PLACE_BENCH, txt_t_solder, 2, 10
    +say 3, 3, WHITE, txt_so1
    lda #0
    sta ui_hits
    sta ui_mg            ; joint 0-2
    sta ui_mg+1          ; the iron's column
    lda #1
    sta ui_mg+2          ; direction
    lda #0
    sta ui_mg+3          ; frame divider
    lda #1
    sta fire_now
    jsr solder_draw
    +setupd solder_update
    rts

solder_draw:
    +ink DIM
    ldx #SOLDER_ROW
    lda #$2e             ; '.'
    jsr hline
    lda #SOLDER_ROW
    sta prow
    ldx ui_mg
    lda solder_pad,x
    sta pcol
    +ink YELLOW
    lda #BALL_MARK       ; the pad
    jsr print_ch
    lda #SOLDER_ROW
    sta prow
    lda ui_mg+1
    sta pcol
    +ink LRED
    lda #IRON_MARK
    jsr print_ch
    +say 9, 3, LGREY, txt_so_joint
    lda ui_mg
    clc
    adc #1
    jsr print_a
    +prc txt_of3
    +prc txt_so_hits
    lda ui_hits
    jmp print_a
solder_pad:
    !byte 19, 31, 8

solder_update:
    inc ui_mg+3
    lda ui_mg+3
    and #1
    bne su2_fire
    lda ui_mg+1          ; the iron sweeps faster each joint
    clc
    adc ui_mg+2
    sta ui_mg+1
    beq su2_turn
    cmp #SOLDER_LAST - 1
    bcc su2_draw
su2_turn:
    lda #0
    sec
    sbc ui_mg+2
    sta ui_mg+2
su2_draw:
    jsr solder_draw
su2_fire:
    lda joynew
    and #JOY_FIRE
    beq su2_done
    ldx ui_mg
    lda ui_mg+1
    sec
    sbc solder_pad,x
    bcs su2_abs
    eor #$ff
    adc #1
su2_abs:
    cmp #2
    bcs su2_miss
    inc ui_hits
    +sfx SFX_OK
    jmp su2_next
su2_miss:
    +sfx SFX_BAD
su2_next:
    inc ui_mg
    lda ui_mg
    cmp #3
    bcs su2_end
    lda ui_mg+2          ; faster: two steps a move
    bpl su2_pos
    lda #$fe
    sta ui_mg+2
    jmp su2_redraw
su2_pos:
    lda #2
    sta ui_mg+2
su2_redraw:
    lda ui_mg+1
    and #$fe
    sta ui_mg+1
    jsr solder_draw
su2_done:
    rts
su2_end:
    lda #JOB_RECAP
    sta s_k
    lda ui_hits
    clc
    adc #1
    sta s_j
    ldx ui_item
    jsr start_job
    bcs su2_ok
    jmp hub_init
su2_ok:
    jsr diary_bench
    +window PLACE_BENCH, txt_t_solder, 2, 10
    +say 3, 3, WHITE, txt_so_done
    lda ui_hits
    jsr print_a
    +prc txt_of3
    +at 5, 3
    +ink LGREY
    ldx ui_hits
    +prtab tx_solder_lo, tx_solder_hi
    jsr menu_reset
    +ink LGREY
    +optback 8, 3, hub_init, txt_continue
    jmp menu_start

; ---- ui_item went to the bench ----
diary_bench:
    ldy ui_item
    ldx #DID_BENCH
    lda it_type,y
    jmp diary_cash

; ============================================================
; the shelf
; ============================================================
GRAILS_ENTRY = $fe       ; the shelf list's entry to the grails' screen
shelf_open:
    +window PLACE_GARAGE, txt_t_shelf, 2, 18
    +say 2, 1, DIM, txt_shelf_head
    lda #$ff
    jsr collect_items
    lda #GRAILS_ENTRY
    sta ui_list,y        ; Y = ui_count
    inc ui_count
    jsr list_add_back
    +list 3, 12, shelf_line, shelf_pick, hub_init
    lda #<shelf_detail
    sta selvec
    lda #>shelf_detail
    sta selvec+1
    ldx #15
    jsr line_row
    jmp list_start

; ---- rows 16-17: the item under the cursor ----
shelf_detail:
    +ink LGREY
    ldx #16
    ldy #18
    jsr clear_rows
    ldx ui_sel
    lda ui_list,x
    cmp #GRAILS_ENTRY
    bcs shd_done
    sta ui_item
    lda #16
    jsr print_worth
    +at 17, 1
    jmp print_item_trend
shd_done:
    rts

; ---- the grails, the collection, the garage's size ----
grails_open:
    +window PLACE_GARAGE, txt_t_shelf, 2, 15
    lda #0
    sta ui_i
sh_g:
    lda ui_i
    cmp g_ngrails
    beq sh_menu
    clc
    adc #3
    sta prow
    lda #2
    sta pcol
    ldx ui_i
    lda g_grails,x
    jsr owns
    bcc sh_gno
    +sayc LGREEN, txt_have
    jmp sh_gname
sh_gno:
    +sayc DIM, txt_havenot
sh_gname:
    +ink WHITE
    ldx ui_i
    lda g_grails,x
    jsr print_item
    inc ui_i
    jmp sh_g
sh_menu:
    ldx #9
    jsr line_row
    +say 10, 1, LGREY, txt_m_coll
    +ink WHITE
    jsr collection_value
    jsr print_vmoney
    jsr menu_reset
    +ink LGREY
    lda g_cap
    cmp #SPACE_START
    bne sh_noext
    +opt 12, 3, shelf_extend, txt_sh_extend
sh_noext:
    +optback 13, 3, shelf_open, txt_back
    jmp menu_start

shelf_extend:
    jsr extend_garage
    bcc she_no
    ldx #DID_GARAGE
    jsr diary_cash
    +sfx SFX_CASH
    jmp grails_open
she_no:
    lda #<txt_cant_ext
    ldx #>txt_cant_ext
    jmp say_no

shelf_line:
    tax
    lda ui_list,x
    cmp #GRAILS_ENTRY
    bne shl_item
    +sayc CYAN, txt_sh_more
    rts
shl_item:
    txa
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq shl_done
    tax
    stx it
    lda it_loc,x
    cmp #LOC_SHELF
    beq shl_val
    lda #26
    sta pcol
    +ink LBLUE
    ldx it
    lda it_loc,x
    tax
    +prtab tx_loc_lo, tx_loc_hi
shl_val:
    lda #32
    sta pcol
    +ink LGREEN
    ldx it
    jsr estimate_item
    lda #6
    jmp print_v_r
shl_done:
    rts

shelf_pick:
    jsr list_item
    bne shp_go
    jmp hub_init
shp_go:
    cmp #GRAILS_ENTRY
    bne shp_item
    jmp grails_open
shp_item:
    lda it_loc,x
    cmp #LOC_SHELF
    beq shp_take
    +sfx SFX_BAD
    rts
shp_take:                ; into the hand, and to the point it most likely goes to
    ldy #HOT_BENCH
    lda g_benchbusy
    bne shp_pc
    lda it_flags,x
    and #F_UNKNOWN
    bne shp_hot
    lda it_cond,x
    cmp #3
    bcc shp_hot
shp_pc:
    ldy #HOT_PC
shp_hot:
    sty ui_hot
    inx
    stx ui_hand
    +sfx SFX_OK
    jmp hub_init

; ============================================================
; the phone
; ============================================================
PHONE_MENU_ROW = 10

phone_open:
    +window PLACE_PHONE, txt_t_phone, 2, 12
    lda #0
    sta ui_i
ph_row:
    lda ui_i
    clc
    adc #3
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda coll_minrep,x
    cmp g_rep
    beq ph_known
    bcc ph_known
    +ink DIM
    jmp ph_name
ph_known:
    +ink WHITE
ph_name:
    ldx ui_i
    +prtab tx_coll_lo, tx_coll_hi
    lda #17
    sta pcol
    +ink DIM
    ldx ui_i
    +prtab tx_collint_lo, tx_collint_hi
    ldx ui_i
    lda coll_minrep,x
    beq ph_next
    lda #34
    sta pcol
    +ink YELLOW
    ldx ui_i
    lda coll_minrep,x
    tax
ph_star:
    lda #$2a
    stx tmp4
    jsr print_ch
    ldx tmp4
    dex
    bne ph_star
ph_next:
    inc ui_i
    lda ui_i
    cmp #NUM_COLLECTORS
    bne ph_row
    jsr menu_reset
    +ink LGREY
    +opt PHONE_MENU_ROW, 3, phone_pick, txt_ph_call
    +optback PHONE_MENU_ROW + 1, 3, hub_init, txt_back
    jmp menu_start

phone_pick:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_PHONE, txt_t_phone, 2, 0
    +list 3, 0, item_or_back, phone_item, phone_open
    jmp list_start
phone_item:
    jsr list_item
    bne pi_go
    jmp phone_open
pi_go:
    stx ui_item
call_item:
    ldx ui_item
    jsr call_about
    cmp #$ff
    beq ci2_nobody
    sta ui_j
    ldy ui_item
    ldx #DID_CALL
    lda it_type,y
    jsr diary_free
    +window PLACE_PHONE, txt_t_phone, 2, 7
    +at 3, 3
    +ink WHITE
    ldx ui_j
    +prtab tx_coll_lo, tx_coll_hi
    +sayc LGREY, txt_ph_callback
    +sfx SFX_OK
    jsr menu_reset
    +ink LGREY
    +optback 6, 3, hub_init, txt_continue
    jmp menu_start
ci2_nobody:
    lda #<txt_ph_nobody
    ldx #>txt_ph_nobody
    jmp say_no

; ============================================================
; the expo: book a booth, choose up to six items
; ============================================================
; ---- drop the picked items that have left the shelf ----
expo_prune:
    ldx #0
    ldy #0
epr_loop:
    cpx ui_npick
    beq epr_done
    stx tmp4
    lda ui_pick,x
    tax
    lda it_loc,x
    cmp #LOC_SHELF
    bne epr_next
    txa
    sta ui_pick,y
    iny
epr_next:
    ldx tmp4
    inx
    bne epr_loop
epr_done:
    sty ui_npick
    rts

expo_open:
    jsr expo_prune
    +window PLACE_EXPO, txt_t_expo, 2, 18
    jsr next_expo
    sta ui_slot
    cmp #$ff
    bne eo_go
    +say 3, 3, LGREY, txt_eo_none
    jsr menu_reset
    +ink LGREY
    +optback 5, 3, hub_init, txt_back
    jmp menu_start
eo_go:
    +at 3, 3
    +ink WHITE
    ldx ui_slot
    +prtab tx_expo_lo, tx_expo_hi
    +at 4, 3
    jsr print_expo_day
    +at 5, 3
    jsr print_theme
    ldx ui_slot
    lda g_expobooked,x
    beq eo_free
    +say 7, 3, LGREEN, txt_eo_booked
    lda #LOC_EXPO
    jsr collect_items
    lda #8
    sta ui_i
    ldx #0
eo_show:
    cpx ui_count
    beq eo_bmenu
    stx ui_j
    lda ui_i
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldy ui_j
    ldx ui_list,y
    lda it_type,x
    jsr print_item
    inc ui_i
    ldx ui_j
    inx
    bne eo_show
eo_bmenu:
    jsr menu_reset
    +ink LGREY
    +optback 15, 3, hub_init, txt_back
    jmp menu_start
eo_free:
    +say 7, 3, LGREY, txt_eo_table
    lda #8
    sta ui_i
    ldx #0
eo_pk:
    cpx ui_npick
    beq eo_menu
    stx ui_j
    lda ui_i
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldy ui_j
    ldx ui_pick,y
    lda it_type,x
    jsr print_item
    inc ui_i
    ldx ui_j
    inx
    bne eo_pk
eo_menu:
    jsr menu_reset
    +ink LGREY
    +opt 14, 3, expo_choose, txt_eo_choose
    +opt 15, 3, expo_book, txt_eo_book
    +optback 16, 3, hub_init, txt_back
    lda #<expo_detail
    sta selvec
    lda #>expo_detail
    sta selvec+1
    jmp menu_start

; ---- row 18: what fills the booth, on the first entry ----
expo_detail:
    +ink LGREY
    ldx #18
    ldy #19
    jsr clear_rows
    lda menu_sel
    bne exd_done
    +say 18, 1, LGREY, txt_eo_note
exd_done:
    rts

expo_book:
    lda ui_slot
    jsr book_expo
    bcc eb_no
    ldx #DID_BOOTH
    lda ui_slot
    jsr diary_cash
    +sfx SFX_CASH
    lda #0
    sta ui_npick
    jmp expo_open
eb_no:
    lda #<txt_cant_expo
    ldx #>txt_cant_expo
    jmp say_no

; ---- toggle shelf items in and out of ui_pick ----
expo_choose:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_EXPO, txt_t_expo, 2, 0
    +say 2, 1, DIM, txt_eo_pick
    +list 3, 0, pick_line, expo_toggle, expo_open
    jmp list_start
pick_line:
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq pkl_done
    jsr in_pick
    bcc pkl_done
    lda #34
    sta pcol
    +sayc LGREEN, txt_mark
pkl_done:
    rts

; ---- carry set when item A is in ui_pick (Y = its place) ----
in_pick:
    ldy #0
ip2_loop:
    cpy ui_npick
    beq ip2_no
    cmp ui_pick,y
    beq ip2_yes
    iny
    bne ip2_loop
ip2_no:
    clc
    rts
ip2_yes:
    sec
    rts

expo_toggle:
    jsr list_item
    bne et_go
    jmp expo_open
et_go:
    txa
    jsr in_pick
    bcs et_out
    ldy ui_npick
    cpy #MAX_EXPO
    bcs et_full
    sta ui_pick,y
    inc ui_npick
    +sfx SFX_OK
    jmp list_draw
et_out:
et_shift:                ; drop place Y
    lda ui_pick+1,y
    sta ui_pick,y
    iny
    cpy ui_npick
    bcc et_shift
    dec ui_npick
    +sfx SFX_MOVE
    jmp list_draw
et_full:
    +sfx SFX_BAD
    rts

; ============================================================
; the car: the coming flea markets and the stand
; ============================================================
car_open:
    +window PLACE_GARAGE, txt_t_car, 2, 17
    lda #3
    sta ui_i
    ldx #0
co_loop:
    cpx g_evcount
    bcs co_stand
    lda ui_i
    cmp #8
    bcs co_stand
    lda ev_type,x
    cmp #EV_MARKET
    bne co_next
    stx ui_j
    lda ui_i
    sta prow
    lda #3
    sta pcol
    +ink WHITE
    jsr print_evdate
    ldx ui_j
    jsr ev_clash
    bcc co_ok
    +sayc YELLOW, txt_car_clash
co_ok:
    inc ui_i
    ldx ui_j
co_next:
    inx
    bne co_loop
co_stand:
    ldx #8
    jsr line_row
    +at 9, 1
    jsr print_stand
    +at 10, 1
    jsr hand_info_car
    +at 11, 1
    +ink LBLUE
    ldx g_lili
    +prtab tx_lilimkt_lo, tx_lilimkt_hi
    jsr menu_reset
    +ink LGREY
    +opt 13, 3, stand_choose, txt_car_choose
    lda g_stand
    bne co_back
    +opt 14, 3, stand_book, txt_car_book
co_back:
    +optback 15, 3, hub_init, txt_back
    jmp menu_start

stand_book:
    jsr book_stand
    bcc sb_no
    ldx #DID_STALL
    jsr diary_cash
    +sfx SFX_CASH
    jmp car_open
sb_no:
    lda #<txt_cant
    ldx #>txt_cant
    jmp say_no

stand_choose:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_GARAGE, txt_t_car, 2, 0
    +say 2, 1, DIM, txt_car_pick
    +list 3, 0, stand_line, stand_toggle, car_open
    jmp list_start
stand_line:
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq stl_done
    tax
    lda it_flags,x
    and #F_STAND
    beq stl_done
    lda #34
    sta pcol
    +sayc LGREEN, txt_mark
stl_done:
    rts
stand_toggle:
    jsr list_item
    bne stt_go
    jmp car_open
stt_go:
    jsr toggle_stand
    bcc stt_no
    +sfx SFX_OK
    jmp list_draw
stt_no:
    +sfx SFX_BAD
    rts

; ============================================================
; the calendar: a month, the coming events, NEXT
; ============================================================
cal_open:
    lda #0
    sta ui_mode          ; months ahead of today's
    ; fall through
cal_screen:
    +window PLACE_GARAGE, txt_t_cal, 2, 18
    jsr month_of_day
    clc
    adc ui_mode
    cmp #12
    bcc cs2_m
    lda #11
cs2_m:
    sta ui_month
    sta ui_slot
    jsr title_more
    ldx ui_slot
    +prtab tx_monthname_lo, tx_monthname_hi
    jsr title_close
    +say 2, 1, DIM, txt_cal_head
    ; the first day's weekday
    ldx ui_slot
    lda month_start_lo,x
    clc
    adc first_weekday
    sta m_r
    lda month_start_hi,x
    adc #0
    sta m_r+1
    lda #0
    sta m_r+2
    lda #7
    jsr div24
    sta ui_j             ; the column of day 1
    lda #3
    sta ui_i             ; the row
    ldx ui_slot
    lda month_start_lo,x
    sta x_lo
    lda month_start_hi,x
    sta x_hi             ; the day in the year
    lda #1
    sta ui_flash         ; the day of the month
cs2_day:
    ldx ui_slot
    lda x_lo
    cmp month_start_lo+1,x
    lda x_hi
    sbc month_start_hi+1,x
    bcc cs2_draw
    jmp cs2_list
cs2_draw:
    lda ui_i
    sta prow
    lda ui_j
    asl
    asl
    clc
    adc ui_j
    adc #1
    sta pcol
    lda x_lo             ; today white, the past grey, the rest light grey
    cmp g_day
    bne cs2_notday
    lda x_hi
    cmp g_day+1
    bne cs2_notday
    +ink WHITE
    jmp cs2_num
cs2_notday:
    lda x_lo
    cmp g_day
    lda x_hi
    sbc g_day+1
    lda #DIM
    bcc cs2_ink
    lda #LGREY
cs2_ink:
    sta pcolor
cs2_num:
    lda ui_flash
    cmp #10
    bcs cs2_two
    lda #$20
    jsr print_ch
cs2_two:
    lda ui_flash
    jsr print_a
    jsr cal_mark
    inc ui_flash
    inc x_lo
    bne cs2_col
    inc x_hi
cs2_col:
    inc ui_j
    lda ui_j
    cmp #7
    bcc cs2_day
    lda #0
    sta ui_j
    inc ui_i
    jmp cs2_day
cs2_list:
    ldx #9
    jsr line_row
    lda #UPCOMING_OTHERS
    sta ui_upcoming
    lda #5
    ldx #10
    jsr print_upcoming
    jsr menu_reset
    +ink LGREY
    +opt 16, 3, next_event, txt_cal_next
    +opt 17, 3, cal_more, txt_cal_month
    +optback 18, 3, hub_init, txt_back
    jmp menu_start

cal_more:
    inc ui_mode
    lda ui_mode
    cmp #3
    bcc cm_ok
    lda #0
    sta ui_mode
cm_ok:
    jsr cal_screen
    lda #1
    sta menu_sel
    jmp menu_draw

; ---- the letter of the first known event on day x, '!' when two need you ----
cal_mark:
    ldx #0
cmk_loop:
    cpx g_evcount
    bcs cmk_done
    lda ev_day_lo,x
    cmp x_lo
    bne cmk_next
    lda ev_day_hi,x
    cmp x_hi
    bne cmk_next
    jsr ev_visible
    bcc cmk_next
    stx tmp4
    ldy ev_type,x
    lda #YELLOW
    sta pcolor
    lda ev_letter,y
    jsr print_ch
    ldx tmp4
    jsr ev_clash
    bcc cmk_done
    lda #LRED
    sta pcolor
    lda #$21
    jmp print_ch
cmk_next:
    inx
    bne cmk_loop
cmk_done:
    rts
;              none month market expo auc sale bench trade news family work grail end
ev_letter: !scr " ", " ", "M", "E", "A", "S", "W", " ", " ", "F", "J", " ", "X"
