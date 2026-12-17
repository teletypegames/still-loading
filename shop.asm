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
    +ink DGREY
    +prc txt_back
    rts
iob_item:
    txa
    jmp item_line

; ---- the common list setup: rows, line and pick handlers, back ----
!macro list .row0, .rows, .line, .pick, .back {
    lda #.row0
    sta list_row0
    lda #.rows
    sta list_rows
    lda #<.line
    sta listvec
    lda #>.line
    sta listvec+1
    lda #<.pick
    sta pickvec
    lda #>.pick
    sta pickvec+1
    lda #<.back
    sta backvec
    lda #>.back
    sta backvec+1
}

; ---- a message on row 22 (A lo, X hi) in light red, with the bad sound ----
say_no:
    pha
    txa
    pha
    +sfx SFX_BAD
    +ink LRED
    ldx #22
    ldy #23
    jsr clear_rows
    +at 22, 1
    pla
    tax
    pla
    jmp print_z

; ============================================================
; BidBox
; ============================================================
bid_open:
    lda #<txt_t_bidbox
    ldx #>txt_t_bidbox
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_bb_head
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
    +ink DGREY
    +prc txt_bb_gone
    jmp bo_add
bo_live:
    +ink WHITE
    lda li_type,x
    jsr print_item
    ldx ui_i
    lda li_flags,x
    and #F_BARGAIN
    beq bo_cond
    +ink YELLOW
    +prc txt_bargain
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
    +opt 9, 3, sell_open, txt_bb_sell
    +opt 10, 3, hub_init, txt_back
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
    lda #<bid_detail
    sta selvec
    lda #>bid_detail
    sta selvec+1
    jmp menu_start

; ---- "19 jun" of day v ----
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
    tax
    lda g_day
    sec
    sbc month_start_lo,x
    sta num
    lda g_day+1
    sbc month_start_hi,x
    sta num+1
    lda #0
    sta num+2
    inc num
    jsr print_num
    lda #$20
    jsr print_ch
    ldx ui_month
    +prtab tx_mon1_lo, tx_mon1_hi
    pla
    sta g_day+1
    pla
    sta g_day
    rts

; ---- rows 12-20: the selected listing ----
bid_detail:
    +ink LGREY
    ldx #12
    ldy #21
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
    ldx #12
    jsr line_row
    +at 13, 1
    +ink LGREY
    +prc txt_bb_seller
    +ink YELLOW
    ldx menu_sel
    lda li_bot,x
    tax
    +prtab tx_bidder_lo, tx_bidder_hi
    +at 14, 8
    +ink DGREY
    ldx menu_sel
    lda li_bot,x
    tax
    +prtab tx_bidderblurb_lo, tx_bidderblurb_hi
    +at 15, 1
    +ink LGREY
    +prc txt_hg_est
    +ink WHITE
    ldx menu_sel
    jsr q_listing
    jsr estimate
    jsr print_band
    jsr listing_verdict
    jsr print_verdict
    +at 16, 1
    +ink LGREY
    +prc txt_bb_trend
    ldx menu_sel
    ldy li_type,x
    lda item_cat,y
    sta ui_j
    tax
    +ink WHITE
    +prtab tx_cat_lo, tx_cat_hi
    lda #$20
    jsr print_ch
    ldx ui_j
    lda g_trend,x
    jsr print_a
    lda #$25
    jsr print_ch
    ldx menu_sel
    lda li_flags,x
    and #F_UNKNOWN
    beq bd2_bargain
    +at 17, 1
    +ink YELLOW
    +prc txt_bb_untested
bd2_bargain:
    ldx menu_sel
    lda li_flags,x
    and #F_BARGAIN
    beq bd2_done
    +at 18, 1
    +ink YELLOW
    +prc txt_bb_cheap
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
    lda #<txt_t_bid
    ldx #>txt_t_bid
    jsr scr_begin
    +at 3, 3
    +ink WHITE
    ldx ui_slot
    lda li_type,x
    jsr print_item
    +at 5, 3
    +ink LGREY
    +prc txt_bb_start
    +ink LGREEN
    ldx ui_slot
    lda li_start_lo,x
    sta v_lo
    lda li_start_hi,x
    sta v_hi
    jsr print_vmoney
    +at 6, 3
    +ink LGREY
    +prc txt_hg_est
    +ink WHITE
    ldx ui_slot
    jsr q_listing
    jsr estimate
    jsr print_band
    +at 7, 3
    +ink LGREY
    +prc txt_bb_ends
    +ink WHITE
    ldx ui_slot
    lda li_end_lo,x
    sta v_lo
    lda li_end_hi,x
    sta v_hi
    jsr print_day_v
    +at 10, 3
    +ink LGREY
    +prc txt_bb_max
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
    +opt 12, 3, bid_place, txt_bb_place
    +opt 13, 3, bid_open, txt_back
    lda #10
    ldx #17
    jsr amount_open
    +at 15, 3
    +ink DGREY
    +prc txt_bb_note
    +at 16, 3
    +prc txt_bb_note2
    lda #<bid_open
    sta backvec
    lda #>bid_open
    sta backvec+1
    jmp menu_start

bid_place:
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldx ui_slot
    jsr bid
    bcc bpl_no
    +sfx SFX_OK
    jmp bid_open
bpl_no:
    lda #<txt_cant_bid
    ldx #>txt_cant_bid
    jmp say_no

; ---- sell: pick a shelf item, a reserve, list it ----
sell_open:
    lda #<txt_t_sell
    ldx #>txt_t_sell
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_list_head
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +list 3, 17, sell_line, sell_pick, bid_open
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
    lda #<txt_t_sell
    ldx #>txt_t_sell
    jsr scr_begin
    +at 3, 3
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +at 4, 3
    +ink LGREY
    ldx ui_item
    lda it_cond,x
    pha
    lda it_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    +at 5, 3
    +ink LGREY
    +prc txt_paid
    +ink WHITE
    ldx ui_item
    lda it_paid_lo,x
    sta v_lo
    lda it_paid_hi,x
    sta v_hi
    jsr print_vmoney
    +at 6, 3
    +ink LGREY
    +prc txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr estimate_item
    jsr print_band
    +at 9, 3
    +ink LGREY
    +prc txt_sl_reserve
    jsr menu_reset
    lda #1
    sta amt_min
    +ink LGREY
    +opt 11, 3, sell_list, txt_sl_list
    +opt 12, 3, sell_open, txt_back
    ldx ui_item
    jsr estimate_item
    lda #9
    ldx #17
    jsr amount_open
    +at 14, 3
    +ink DGREY
    +prc txt_sl_note
    +at 15, 3
    +prc txt_sl_note2
    lda #<sell_open
    sta backvec
    lda #>sell_open
    sta backvec+1
    jmp menu_start
sell_list:
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    ldx ui_item
    jsr sell
    bcc sll_no
    +sfx SFX_OK
    jmp sell_open
sll_no:
    lda #<txt_cant
    ldx #>txt_cant
    jmp say_no

; ============================================================
; the bench
; ============================================================
bench_open:
    lda #<txt_t_bench
    ldx #>txt_t_bench
    jsr scr_begin
    lda g_benchbusy
    beq bn_free
    +at 3, 3
    +ink LGREY
    +prc txt_bn_on
    ldx #0
bn_find:
    lda it_loc,x
    cmp #LOC_BENCH
    beq bn_found
    inx
    cpx #MAX_ITEMS
    bne bn_find
    jmp bn_wait
bn_found:
    +ink WHITE
    lda it_type,x
    jsr print_item
bn_wait:
    +at 5, 3
    +ink LGREY
    +prc txt_bn_ready
    ldx #0
bn_ev:
    cpx g_evcount
    bcs bn_menu
    lda ev_type,x
    cmp #EV_BENCH
    beq bn_day
    inx
    bne bn_ev
bn_day:
    +ink WHITE
    jsr print_evdate
bn_menu:
    jsr menu_reset
    +ink LGREY
    +opt 8, 3, hub_init, txt_back
    jmp menu_start
bn_free:
    +at 2, 1
    +ink DGREY
    +prc txt_bn_pick
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +list 4, 17, item_or_back, bench_pick, hub_init
    jmp list_start
bench_pick:
    jsr list_item
    bne bk_go
    jmp hub_init
bk_go:
    stx ui_item
    ; fall through
job_screen:
    lda #<txt_t_bench
    ldx #>txt_t_bench
    jsr scr_begin
    +at 2, 1
    +ink LGREY
    +prc txt_bn_item
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +ink LGREY
    lda #$20
    jsr print_ch
    ldx ui_item
    lda it_cond,x
    pha
    lda it_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    +at 4, 3
    +ink DGREY
    +prc txt_job_head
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
    lda #DGREY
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
    +opt 10, 3, solder_start, txt_bn_solder
    +opt 11, 3, bench_open, txt_back
    +at 13, 3
    +ink DGREY
    +prc txt_bn_note1
    +at 14, 3
    +prc txt_bn_note2
    +at 15, 3
    +prc txt_bn_note3
    lda #<bench_open
    sta backvec
    lda #>bench_open
    sta backvec+1
    jmp menu_start

job_pick:
    lda menu_sel
    sta s_k
    lda #0
    sta s_j
    ldx ui_item
    jsr start_job
    bcc jp_no
    +sfx SFX_OK
    jmp hub_init
jp_no:
    lda #<txt_cant_job
    ldx #>txt_cant_job
    jmp say_no

; ---- the solder minigame: three joints, fire while the iron is on the pad ----
SOLDER_ROW = 12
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
    lda #<txt_t_solder
    ldx #>txt_t_solder
    jsr scr_begin
    +at 3, 3
    +ink WHITE
    +prc txt_so1
    +at 4, 3
    +ink LGREY
    +prc txt_so2
    +at 5, 3
    +prc txt_so3
    lda #0
    sta ui_hits
    sta ui_mg            ; joint 0-2
    sta ui_mg+1          ; the iron's column
    lda #1
    sta ui_mg+2          ; direction
    lda #0
    sta ui_mg+3          ; frame divider
    jsr solder_draw
    +setupd solder_update
    rts

solder_draw:
    +ink DGREY
    ldx #SOLDER_ROW
    lda #$2e             ; '.'
    jsr hline
    lda #SOLDER_ROW
    sta prow
    ldx ui_mg
    lda solder_pad,x
    sta pcol
    +ink YELLOW
    lda #$51             ; a ball: the pad
    jsr print_ch
    lda #SOLDER_ROW
    sta prow
    lda ui_mg+1
    sta pcol
    +ink LRED
    lda #$5e             ; the iron
    jsr print_ch
    +at 15, 3
    +ink LGREY
    +prc txt_so_joint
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
    cmp #39
    bne su2_draw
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
    lda #<txt_t_solder
    ldx #>txt_t_solder
    jsr scr_begin
    +at 4, 3
    +ink WHITE
    +prc txt_so_done
    lda ui_hits
    jsr print_a
    +prc txt_of3
    +at 6, 3
    +ink LGREY
    ldx ui_hits
    +prtab tx_solder_lo, tx_solder_hi
    jsr menu_reset
    +ink LGREY
    +opt 10, 3, hub_init, txt_continue
    jmp menu_start

; ============================================================
; the shelf
; ============================================================
shelf_open:
    lda #<txt_t_shelf
    ldx #>txt_t_shelf
    jsr scr_begin
    +at 0, 28
    +ink LGREY
    +prc txt_space
    +ink WHITE
    jsr print_space
    +at 2, 1
    +ink LGREY
    +prc txt_sh_grails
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
    +ink LGREEN
    +prc txt_have
    jmp sh_gname
sh_gno:
    +ink DGREY
    +prc txt_havenot
sh_gname:
    +ink WHITE
    ldx ui_i
    lda g_grails,x
    jsr print_item
    inc ui_i
    jmp sh_g
sh_menu:
    ldx #10
    jsr line_row
    +at 11, 1
    +ink LGREY
    +prc txt_m_coll
    +ink WHITE
    jsr collection_value
    jsr print_vmoney
    jsr menu_reset
    +ink LGREY
    +opt 13, 3, shelf_list, txt_sh_browse
    lda g_cap
    cmp #SPACE_START
    bne sh_noext
    +opt 14, 3, shelf_extend, txt_sh_extend
sh_noext:
    +opt 15, 3, hub_init, txt_back
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
    jmp menu_start

shelf_extend:
    jsr extend_garage
    bcc she_no
    +sfx SFX_CASH
    jmp shelf_open
she_no:
    lda #<txt_cant_ext
    ldx #>txt_cant_ext
    jmp say_no

shelf_list:
    lda #<txt_t_shelf
    ldx #>txt_t_shelf
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_shelf_head
    lda #$ff
    jsr collect_items
    jsr list_add_back
    +list 3, 19, shelf_line, shelf_pick, shelf_open
    jmp list_start
shelf_line:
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
    ldy it_loc,x
    lda loc_lo,y
    ldx loc_hi,y
    jsr print_z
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
loc_lo: !byte <txt_back, <txt_back, <txt_loc_bench, <txt_loc_listed, <txt_loc_expo
loc_hi: !byte >txt_back, >txt_back, >txt_loc_bench, >txt_loc_listed, >txt_loc_expo

shelf_pick:
    jsr list_item
    bne shp_go
    jmp shelf_open
shp_go:
    stx ui_item
    lda it_loc,x
    cmp #LOC_SHELF
    beq shp_menu
    +sfx SFX_BAD
    rts
shp_menu:
    lda #<txt_t_shelf
    ldx #>txt_t_shelf
    jsr scr_begin
    +at 3, 3
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +at 4, 3
    +ink LGREY
    ldx ui_item
    lda it_cond,x
    pha
    lda it_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    +at 5, 3
    +ink LGREY
    +prc txt_paid
    +ink WHITE
    ldx ui_item
    lda it_paid_lo,x
    sta v_lo
    lda it_paid_hi,x
    sta v_hi
    jsr print_vmoney
    +at 6, 3
    +ink LGREY
    +prc txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr estimate_item
    jsr print_band
    jsr menu_reset
    +ink LGREY
    +opt 9, 3, sp2_go, txt_sh_sell
    +opt 10, 3, job_screen, txt_sh_bench
    +opt 11, 3, call_item, txt_sh_call
    +opt 12, 3, shelf_list, txt_back
    lda #<shelf_list
    sta backvec
    lda #>shelf_list
    sta backvec+1
    jmp menu_start

; ============================================================
; the phone
; ============================================================
phone_open:
    lda #<txt_t_phone
    ldx #>txt_t_phone
    jsr scr_begin
    +setpic PIC_PHONE, 15
    +at 2, 1
    +ink LGREY
    +prc txt_ph_contacts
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
    +ink DGREY
    jmp ph_name
ph_known:
    +ink WHITE
ph_name:
    ldx ui_i
    +prtab tx_coll_lo, tx_coll_hi
    lda #17
    sta pcol
    +ink DGREY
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
    +at 10, 1
    +ink LGREY
    +prc txt_ph_rep
    +ink YELLOW
    jsr print_rep
    jsr menu_reset
    +ink LGREY
    +opt 12, 3, phone_pick, txt_ph_call
    +opt 13, 3, hub_init, txt_back
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
    jmp menu_start

phone_pick:
    lda #<txt_t_phone
    ldx #>txt_t_phone
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_ph_which
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +list 4, 17, item_or_back, phone_item, phone_open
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
    lda #<txt_t_phone
    ldx #>txt_t_phone
    jsr scr_begin
    +at 4, 3
    +ink WHITE
    ldx ui_j
    +prtab tx_coll_lo, tx_coll_hi
    +ink LGREY
    +prc txt_ph_callback
    +sfx SFX_OK
    jsr menu_reset
    +ink LGREY
    +opt 8, 3, hub_init, txt_continue
    jmp menu_start
ci2_nobody:
    lda #<txt_ph_nobody
    ldx #>txt_ph_nobody
    jmp say_no

; ============================================================
; the expo: book a booth, choose up to six items
; ============================================================
expo_open:
    lda #<txt_t_expo
    ldx #>txt_t_expo
    jsr scr_begin
    jsr next_expo
    sta ui_slot
    cmp #$ff
    bne eo_go
    +at 4, 3
    +ink LGREY
    +prc txt_eo_none
    jsr menu_reset
    +opt 8, 3, hub_init, txt_back
    jmp menu_start
eo_go:
    +at 3, 3
    +ink WHITE
    ldx ui_slot
    +prtab tx_expo_lo, tx_expo_hi
    +at 4, 3
    +ink LGREY
    ldx ui_slot
    lda expo_day_lo,x
    sta v_lo
    lda expo_day_hi,x
    sta v_hi
    jsr print_day_v
    +at 5, 3
    +ink LGREY
    +prc txt_eo_theme
    +ink YELLOW
    ldx ui_slot
    lda expo_theme,x
    tax
    +prtab tx_cat_lo, tx_cat_hi
    +at 6, 3
    +ink LGREY
    +prc txt_eo_fee
    ldx ui_slot
    lda g_expobooked,x
    beq eo_free
    +at 8, 3
    +ink LGREEN
    +prc txt_eo_booked
    lda #LOC_EXPO
    jsr collect_items
    lda #10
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
    +opt 18, 3, hub_init, txt_back
    jmp menu_start
eo_free:
    +at 8, 3
    +ink LGREY
    +prc txt_eo_table
    lda #10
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
    +opt 17, 3, expo_choose, txt_eo_choose
    +opt 18, 3, expo_book, txt_eo_book
    +opt 19, 3, hub_init, txt_back
    +at 21, 3
    +ink DGREY
    +prc txt_eo_note
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
    jmp menu_start

expo_book:
    lda ui_slot
    jsr book_expo
    bcc eb_no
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
    lda #0
    sta ui_npick
    lda #<txt_t_expo
    ldx #>txt_t_expo
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_eo_pick
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +list 4, 17, pick_line, expo_toggle, expo_open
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
    lda #36
    sta pcol
    +ink LGREEN
    +prc txt_mark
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
    lda #<txt_t_car
    ldx #>txt_t_car
    jsr scr_begin
    +at 2, 1
    +ink LGREY
    +prc txt_car_next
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
    +ink YELLOW
    +prc txt_car_clash
co_ok:
    inc ui_i
    ldx ui_j
co_next:
    inx
    bne co_loop
co_stand:
    ldx #9
    jsr line_row
    +at 10, 1
    +ink LGREY
    +prc txt_car_stand
    lda g_stand
    beq co_nostand
    +ink LGREEN
    +prc txt_car_booked
    jmp co_marked
co_nostand:
    +ink DGREY
    +prc txt_car_notbooked
co_marked:
    +at 11, 1
    +ink LGREY
    +prc txt_car_marked
    jsr stand_count
    +ink WHITE
    jsr print_a
    +prc txt_car_of4
    +at 12, 1
    +ink LBLUE
    ldx g_lili
    +prtab tx_lilimkt_lo, tx_lilimkt_hi
    jsr menu_reset
    +ink LGREY
    +opt 14, 3, stand_choose, txt_car_choose
    lda g_stand
    bne co_back
    +opt 15, 3, stand_book, txt_car_book
co_back:
    +opt 16, 3, hub_init, txt_back
    +at 19, 1
    +ink DGREY
    +prc txt_car_note
    +at 20, 1
    +prc txt_car_note2
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
    jmp menu_start

stand_book:
    jsr book_stand
    bcc sb_no
    +sfx SFX_CASH
    jmp car_open
sb_no:
    lda #<txt_cant
    ldx #>txt_cant
    jmp say_no

stand_choose:
    lda #<txt_t_car
    ldx #>txt_t_car
    jsr scr_begin
    +at 2, 1
    +ink DGREY
    +prc txt_car_pick
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +list 4, 17, stand_line, stand_toggle, car_open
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
    lda #36
    sta pcol
    +ink LGREEN
    +prc txt_mark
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
    lda #<txt_t_cal
    ldx #>txt_t_cal
    jsr scr_begin
    jsr month_of_day
    clc
    adc ui_mode
    cmp #12
    bcc cs2_m
    lda #11
cs2_m:
    sta ui_month
    sta ui_slot
    +at 0, 28
    +ink WHITE
    ldx ui_slot
    +prtab tx_monthname_lo, tx_monthname_hi
    +at 2, 1
    +ink DGREY
    +prc txt_cal_head
    ; the first day's weekday
    ldx ui_slot
    lda month_start_lo,x
    clc
    adc #4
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
    lda #DGREY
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
    ldx #10
    jsr line_row
    lda #5
    ldx #11
    jsr print_upcoming
    ldx #16
    jsr line_row
    +at 17, 1
    +ink LGREY
    +prc txt_famlately
    jsr print_hist
    +at 18, 1
    +ink LGREY
    +prc txt_consent
    jsr print_consent
    +at 19, 1
    +ink DGREY
    +prc txt_cal_key
    jsr menu_reset
    +ink LGREY
    +opt 21, 3, next_event, txt_cal_next
    +opt 21, 18, cal_more, txt_cal_month
    +opt 21, 32, hub_init, txt_back
    lda #<hub_init
    sta backvec
    lda #>hub_init
    sta backvec+1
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
ev_letter: !scr " ", " ", "m", "e", "a", "s", "w", " ", " ", "f", "j", " ", "x"
