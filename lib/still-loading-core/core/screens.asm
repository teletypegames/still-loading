; -----------------------------------------------------------
; screens.asm - what NEXT brings: one screen a pending kind
; -----------------------------------------------------------

; ---- the pending event (pe_*) as the event to describe ----
pe_evt:
    lda pe_type
    sta e_type
    lda pe_a
    sta e_a
    lda pe_b
    sta e_b
    rts

; ---- a quote line of the family (A) or work (A | $80) table at the cursor ----
print_famline:
    tax
    +prtab tx_famline_lo, tx_famline_hi
    rts
print_workline:
    tax
    +prtab tx_workline_lo, tx_workline_hi
    rts

; ---- "continue" at row 22, or above the window's last row: back to the garage ----
ok_menu:
    +ink LGREY
    ldx #22
    lda win_top
    beq okm_row
    ldx win_last
    dex
okm_row:
    stx okm_at
    jsr menu_opt
okm_at:
    !byte 22, 3
    !word answer_done, txt_continue
    jsr menu_back
    jmp menu_start

; ============================================================
; the month's end
; ============================================================
month_screen:
    +window PLACE_GARAGE, txt_t_month, 2, 18
    jsr title_more
    ldx pe_a
    +prtab tx_monthname_lo, tx_monthname_hi
    jsr title_close
    +say 3, 3, LGREY, txt_m_allow
    +at 3, 28
    +ink LGREEN
    +ldv ALLOWANCE
    jsr print_vmoney
    +say 4, 3, LGREY, txt_m_in
    +at 4, 28
    +ink LGREEN
    +prmoney p_monthin
    +say 5, 3, LGREY, txt_m_out
    +at 5, 28
    +ink LRED
    +prmoney p_monthout
    +say 6, 3, WHITE, txt_m_cash
    +at 6, 28
    +ink LGREEN
    +prmoney g_cash
    +say 7, 3, LGREY, txt_m_coll
    +at 7, 28
    +ink WHITE
    jsr collection_value
    jsr print_vmoney
    +say 8, 3, LGREY, txt_grails
    +at 8, 28
    +ink WHITE
    jsr print_grails
    jsr family_moods
    jsr cash_neg
    bcs ms_debt
    jmp ok_menu
ms_debt:
    +say 13, 3, LRED, txt_m_debt
    +at 14, 3
    +prc txt_m_debt2
    +ink LGREY
    +opt 17, 3, force_list, txt_m_sell
    jmp menu_start

; ---- v = the estimate of everything owned (capped at 65535) ----
collection_value:
    lda #0
    sta x_lo
    sta x_hi
    sta s_i
cv_loop:
    ldx s_i
    lda it_loc,x
    beq cv_next
    jsr estimate_item
    lda v_lo
    clc
    adc x_lo
    sta x_lo
    lda v_hi
    adc x_hi
    sta x_hi
    bcc cv_next
    lda #$ff
    sta x_lo
    sta x_hi
cv_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne cv_loop
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    rts

; ---- in debt: pick what goes at 60% ----
force_list:
    lda #$ff
    jsr collect_items
    +window PLACE_GARAGE, txt_t_force, 2, 0
    lda ui_count
    bne fl_some
    jsr check_bankrupt
    jmp album_open
fl_some:
    lda #3
    sta list_row0
    lda #0
    sta list_rows
    lda #<force_line
    sta listvec
    lda #>force_line
    sta listvec+1
    lda #<force_pick
    sta pickvec
    lda #>force_pick
    sta pickvec+1
    lda #<force_list
    sta backvec
    lda #>force_list
    sta backvec+1
    jmp list_start
force_line:
    jsr item_line
    lda #31
    sta pcol
    +ink LGREEN
    ldx it
    jsr value_item
    lda #60
    jsr pct
    jmp print_vmoney
force_pick:
    tax
    lda ui_list,x
    tax
    jsr force_sell
    +sfx SFX_CASH
    jsr cash_neg
    bcs force_list
    jmp month_screen

; ============================================================
; news, a grail rumour
; ============================================================
news_screen:
    +window PLACE_GARAGE, txt_wire, 2, 10
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_news1_lo, tx_news1_hi
    +at 4, 3
    ldx pe_a
    +prtab tx_news2_lo, tx_news2_hi
    +at 5, 3
    ldx pe_a
    +prtab tx_news3_lo, tx_news3_hi
    +at 7, 3
    +ink LGREEN
    ldx pe_a
    +prtab tx_newstag_lo, tx_newstag_hi
    jmp ok_menu

rumour_screen:
    +window PLACE_GARAGE, txt_t_rumour, 2, 11
    +say 3, 3, WHITE, txt_rum1
    +at 5, 5
    +ink YELLOW
    ldx p_item
    lda li_type,x
    jsr print_item
    +say 7, 3, WHITE, txt_rum2
    +say 8, 3, LGREY, txt_rum3
    ldx p_item
    lda li_start_lo,x
    sta v_lo
    lda li_start_hi,x
    sta v_hi
    +ink LGREEN
    jsr print_vmoney
    jmp ok_menu

; ============================================================
; a clash
; ============================================================
clash_screen:
    +window PLACE_GARAGE, txt_t_clash, 3, 19
    +say 3, 2, WHITE, txt_cl_two
    +say 5, 2, YELLOW, txt_cl_a
    +ink WHITE
    jsr pe_evt
    jsr print_evt
    +at 6, 3
    +ink LBLUE
    jsr pe_quote
    +say 8, 2, YELLOW, txt_cl_b
    +ink WHITE
    jsr pe2_evt
    jsr print_evt
    +at 9, 3
    +ink LBLUE
    jsr pe2_evt
    jsr evt_quote
    ldx #11
    jsr line_row
    +say 12, 3, LGREY, txt_famlately
    jsr print_hist
    ldx #13
    jsr line_row
    +ink LGREY
    +opt 15, 3, clash_a, txt_cl_goa
    +opt 16, 3, clash_b, txt_cl_gob
    lda p_compromise
    beq cs_two
    +ink LGREY
    +opt 17, 3, clash_c, txt_cl_dawn
    +say 18, 5, DIM, txt_cl_dawn2
cs_two:
    jmp menu_start

pe2_evt:
    lda pe2_type
    sta e_type
    lda pe2_a
    sta e_a
    lda pe2_b
    sta e_b
    rts

pe_quote:
    jsr pe_evt
; ---- the quote of e_type / e_a (family and work); a market says what is known ----
evt_quote:
    lda e_type
    cmp #EV_FAMILY
    bne eq_work
    lda e_a
    jmp print_famline
eq_work:
    cmp #EV_WORK
    bne eq_market
    lda e_a
    jmp print_workline
eq_market:
    cmp #EV_MARKET
    bne eq_expo
    +prc txt_cl_market
    rts
eq_expo:
    +prc txt_cl_expo
    rts

clash_a:
    lda #0
    beq clash_go
clash_b:
    lda #1
    bne clash_go
clash_c:
    lda #2
clash_go:
    pha
    cmp #1               ; the day not gone to: is it the family's?
    beq clg_first
    bcs clg_choose       ; to both
    jsr pe2_evt
    jmp clg_missed
clg_first:
    jsr pe_evt
clg_missed:
    lda e_type
    cmp #EV_FAMILY
    bne clg_choose
    ldx #DID_MISS
    lda e_a
    jsr diary_free
clg_choose:
    pla
    jsr choose
    +sfx SFX_OK
    jmp show_pending

; ============================================================
; the flea market
; ============================================================
market_screen:
    +screen PLACE_MARKET, txt_t_market
    lda p_open
    cmp #$0f
    beq mk_full
    +say 2, 1, YELLOW, txt_mk_dawn
    +at 3, 1
    lda p_late
    beq mk_ontime
    +sayc LRED, txt_mk_late
    jmp mk_full
mk_ontime:
    +sayc LGREEN, txt_mk_ontime
mk_full:
    +say 5, 1, LGREY, txt_mk_stalls
    lda #0
    sta ui_i
mk_stall:
    lda ui_i
    clc
    adc #6
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda p_open
    and bitmask,x
    beq mk_closed
    +ink WHITE
    ldx ui_i
    +prtab tx_stall_lo, tx_stall_hi
    lda #20
    sta pcol
    +ink DIM
    ldx ui_i
    +prtab tx_stallblurb_lo, tx_stallblurb_hi
    lda #<stall_pick
    sta tmp6
    lda ui_i
    clc
    adc #6
    ldx #3
    ldy #>stall_pick
    jsr menu_add
    jmp mk_snext
mk_closed:
    +ink DIM
    ldx ui_i
    +prtab tx_stall_lo, tx_stall_hi
    lda #20
    sta pcol
    +prc txt_closed
mk_snext:
    inc ui_i
    lda ui_i
    cmp #NUM_STALLS
    beq lbr0_screens
    jmp mk_stall
lbr0_screens:
    +say 11, 1, LGREY, txt_mk_stand
    lda p_standsold
    bne mk_sold
    +sayc DIM, txt_mk_nostand
    jmp mk_lili
mk_sold:
    +ink LGREEN
    lda p_standsold
    jsr print_a
    +prc txt_mk_sold
    lda p_standcash
    sta v_lo
    lda p_standcash+1
    sta v_hi
    jsr print_vmoney
    lda p_standback
    beq mk_lili
    +at 12, 3
    +ink LRED
    lda p_standback
    jsr print_a
    +prc txt_mk_back
mk_lili:
    +at 13, 1
    +ink LBLUE
    ldx g_lili
    +prtab tx_lilimkt_lo, tx_lilimkt_hi
    +at 15, 1
    lda p_boxresult
    cmp #$fe
    beq mk_menu
    cmp #$ff
    bne mk_find
    +sayc DIM, txt_box_junk
    jmp mk_menu
mk_find:
    +sayc YELLOW, txt_box_find
    ldx p_boxresult
    lda it_type,x
    jsr print_item
mk_menu:
    +ink LGREY
    +opt 18, 3, answer_done, txt_mk_leave
    lda menu_sel
    cmp menu_count
    bcc mk_go
    lda #0
    sta menu_sel
mk_go:
    lda ui_mode          ; come back to the stall last visited
    cmp menu_count
    bcs mk_start
    sta menu_sel
mk_start:
    jmp menu_start

; ---- fire on a stall: menu_sel is the open stall's entry ----
stall_pick:
    ldx menu_sel
    stx ui_mode
    lda menu_row,x
    sec
    sbc #6
    sta ui_slot          ; the stall
    cmp #STALL_BOXLADY
    bne stall_screen
    jmp box_screen

stall_screen:
    +screen PLACE_MARKET, txt_t_stall
    +setpic PIC_MARKET, 14
    jsr title_more
    ldx ui_slot
    +prtab tx_stall_lo, tx_stall_hi
    jsr title_close
    +say 4, 3, LGREY, txt_st_head
    lda #0
    sta ui_j
ss_item:
    lda ui_slot
    asl
    adc ui_slot
    adc ui_j
    sta ui_i             ; stall item
    lda ui_j
    clc
    adc #5
    sta prow
    lda #3
    sta pcol
    +ink WHITE
    ldx ui_i
    lda st_type,x
    jsr print_item
    lda #21
    sta pcol
    +ink LGREY
    ldx ui_i
    lda st_cond,x
    pha
    lda st_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    ldx ui_i
    lda st_flags,x
    and #F_BOXED
    beq ss_ask
    +ink CYAN
    lda #$2b
    jsr print_ch
ss_ask:
    lda #27
    sta pcol
    ldx ui_i
    lda st_state,x
    cmp #1
    bne ss_price
    +sayc DIM, txt_bought
    jmp ss_add
ss_price:
    jsr stall_ink
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    jsr print_vmoney
    ldx ui_i
    lda st_state,x
    cmp #2
    bne ss_ins
    +sayc YELLOW, txt_final
    jmp ss_add
ss_ins:
    cmp #3
    bne ss_add
    +sayc LRED, txt_insult
ss_add:
    lda #<haggle_pick
    sta tmp6
    lda ui_j
    clc
    adc #5
    ldx #3
    ldy #>haggle_pick
    jsr menu_add
    inc ui_j
    lda ui_j
    cmp #3
    beq ss_done
    jmp ss_item
ss_done:
    +ink LGREY
    +optback 9, 3, market_screen, txt_back
    lda #<stall_detail
    sta selvec
    lda #>stall_detail
    sta selvec+1
    jmp menu_start

; ---- row 11: the estimate of the item under the cursor ----
stall_detail:
    +ink LGREY
    ldx #11
    ldy #12
    jsr clear_rows
    lda menu_sel
    cmp #3
    bcs sd_done
    lda ui_slot
    asl
    adc ui_slot
    adc menu_sel
    sta ui_item
    +say 11, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr stall_band
    ldx ui_item
    jsr stall_verdict
    jmp print_verdict
sd_done:
    rts

haggle_pick:
    lda menu_sel
    sta ui_j
    lda ui_slot
    asl
    adc ui_slot
    adc ui_j
    sta ui_item
    lda #0
    sta ui_msg
    lda #1
    sta ui_offer
    +screen PLACE_MARKET, txt_t_haggle
    +setpic PIC_MARKET, 14
    jsr title_more
    ldx ui_slot
    +prtab tx_stall_lo, tx_stall_hi
    jsr title_close
    jsr haggle_body
    jmp menu_start

; ---- the seller's answer, on the same screen ----
haggle_again:
    jsr bar_draw
    jsr status_row
    jsr haggle_body
    jmp menu_draw

HG_ROW   = 10            ; the slider's row
HG_STEPS = 5             ; its steps: the four offers and the ask

; ---- rows 3-12: the item, what the seller says, the slider ----
haggle_body:
    ldx #3
    ldy #13
    jsr clear_rows
    jsr menu_reset
    +say 3, 3, LGREY, txt_hg_item
    +ink WHITE
    ldx ui_item
    lda st_type,x
    jsr print_item
    +say 4, 3, LGREY, txt_hg_cond
    ldx ui_item
    ldy st_flags,x
    lda st_cond,x
    tax
    tya
    jsr print_cond
    ldx ui_item
    lda st_flags,x
    and #F_BOXED
    beq hs_asks
    +sayc CYAN, txt_boxed2
hs_asks:
    +say 5, 3, LGREY, txt_hg_asks
    +ink LGREEN
    jsr haggle_ask
    jsr print_vmoney
    ldx ui_item
    jsr stall_verdict
    jsr print_verdict
    +say 6, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr stall_band
    +say 7, 3, LGREY, txt_hg_round
    ldx ui_item          ; the round open now, or the last one played
    lda st_state,x
    cmp #2
    lda st_rounds,x
    bcs hs_round
    adc #1
    cmp #4               ; paid after the final price
    bcc hs_round
    lda #3
hs_round:
    jsr print_a
    +prc txt_of3
    +at 8, 3
    ldx ui_item
    lda st_state,x
    cmp #1
    bne hs_nodeal
    +sayc LGREEN, txt_hg_deal
    jmp hs_back
hs_nodeal:
    cmp #3
    bne hs_canbuy
    +sayc LRED, txt_hg_insult
    jmp hs_back
hs_canbuy:
    pha                  ; the state: 0 open, 2 the final price
    ldx ui_msg
    beq hs_nomsg
    dex
    beq hs_down
    +sayc LRED, txt_hg_cant
    jmp hs_buy
hs_nomsg:
    cmp #2
    bne hs_buy
hs_final:
    +sayc YELLOW, txt_hg_final
    jmp hs_buy
hs_down:
    cmp #2
    beq hs_final
    +sayc YELLOW, txt_hg_down
hs_buy:
    +ink LGREY
    pla
    beq hs_slider
    +opt HG_ROW, 3, haggle_pay, txt_hg_pay
    jmp hs_back
hs_slider:
    +opt HG_ROW, 3, haggle_say, txt_hg_offer
    lda #<haggle_adjust
    sta adjvec
    lda #>haggle_adjust
    sta adjvec+1
    jsr offer_draw
hs_back:
    +ink LGREY
    +optback HG_ROW + 1, 3, haggle_leave, txt_hg_walk
    rts
offer_pct:
    !byte 60, 70, 80, 90, 100

; ---- v = the ask ----
haggle_ask:
    ldx ui_item
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    rts

; ---- back to the stall, on the item looked at ----
haggle_leave:
    lda ui_slot
    asl
    adc ui_slot
    sta tmp1
    lda ui_item
    sec
    sbc tmp1
    pha
    jsr stall_screen
    pla
    sta menu_sel
    jsr menu_draw
    jmp stall_detail

; ---- left / right: the next step of the slider ----
haggle_adjust:
    clc
    adc ui_offer
    cmp #HG_STEPS
    bcs ha2_done         ; at its end ($ff below 0)
    sta ui_offer
    +sfx SFX_MOVE
    jsr bar_off
    jsr offer_draw
    jmp menu_draw
ha2_done:
    rts

; ---- "< $45    ..o.. 80% of it", the amount in its colour against the estimate ----
offer_draw:
    ldx ui_item
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr haggle_ask
    ldx ui_offer
    lda offer_pct,x
    jsr pct
    lda v_lo
    pha
    lda v_hi
    pha
    jsr estimate
    pla
    sta w_hi
    pla
    sta w_lo
    jsr verdict
    tay
    lda verdict_ink,y
    pha
    +at HG_ROW, 9
    +ink WHITE
    lda #$3c             ; '<'
    jsr print_ch
    lda #$20
    jsr print_ch
    pla
    sta pcolor
    lda w_lo
    sta v_lo
    lda w_hi
    sta v_hi
    jsr print_vmoney
od_pad:
    lda #$20
    jsr print_ch
    lda pcol
    cmp #17
    bcc od_pad
    lda #0
    sta ui_i
od_step:
    +ink DIM
    lda #$2e             ; '.'
    ldx ui_i
    cpx ui_offer
    bne od_put
    +ink YELLOW
    lda #BALL_MARK
od_put:
    jsr print_ch
    inc ui_i
    lda ui_i
    cmp #HG_STEPS
    bne od_step
    +ink WHITE
    lda #$20
    jsr print_ch
    lda #$3e             ; '>'
    jsr print_ch
    lda #$20
    jsr print_ch
    +ink LGREY
    ldx ui_offer
    cpx #HG_STEPS - 1
    beq od_full
    lda offer_pct,x
    jsr print_a
    lda #$25             ; '%'
    jsr print_ch
    lda #$20
    jsr print_ch
    +prc txt_hg_less
    rts
od_full:
    +prc txt_hg_full
    rts

haggle_say:
    ldx ui_offer
    cpx #HG_STEPS - 1
    beq haggle_pay
    lda offer_pct,x
    ldx ui_item
    jsr haggle
    ldy #0
    lda ret
    bmi ho_end
    beq ho_down
ho_bought:
    ldy ui_item
    ldx #DID_BUY
    lda st_type,y
    jsr diary_cash
    lda #0
    sta ui_msg
    +sfx SFX_CASH
    jmp haggle_again
ho_down:
    lda #1
    sta ui_msg
    +sfx SFX_MOVE
    jmp haggle_again
ho_end:                  ; insulted, the final price - or no money, room or consent
    ldx ui_item
    lda st_state,x
    bne ho_msg
ho_cant:
    ldy #2
ho_msg:
    sty ui_msg
    +sfx SFX_BAD
    jmp haggle_again

haggle_pay:
    ldx ui_item
    jsr buy_ask
    bcs ho_bought
    ldy #2
    bne ho_msg

; ---- the estimate band of stall item X: "40-60" ----
stall_band:
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr estimate
    ; fall through
; ---- print the band of the estimate v: 85+2rep% - 115-2rep% ----
print_band:
    lda v_lo
    sta x_lo
    lda v_hi
    sta x_hi
    lda g_rep
    asl
    adc #85
    jsr pct
    jsr print_vmoney
    lda #$2d
    jsr print_ch
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    lda g_rep
    asl
    sta tmp5
    lda #115
    sec
    sbc tmp5
    jsr pct
    jmp print_v

box_screen:
    +screen PLACE_MARKET, txt_t_box
    +setpic PIC_MARKET, 12
    +say 4, 3, WHITE, txt_box2
    +say 5, 3, LGREY, txt_box3
    +ink LGREY
    +opt 9, 3, box_buy, txt_box_buy
    +optback 10, 3, market_screen, txt_back
    jmp menu_start
box_buy:
    jsr box
    bcc bb_no
    ldx #DID_BOX
    jsr diary_cash
    +sfx SFX_OK
    jmp market_screen
bb_no:
    +sfx SFX_BAD
    rts

; ============================================================
; the expo's day
; ============================================================
EXPO_PIC_ROW = 12
expo_screen:
    +screen PLACE_EXPO, txt_t_exres
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_expo_lo, tx_expo_hi
    +say 5, 3, LGREY, txt_ex_tickets
    +ink LGREEN
    lda p_tickets
    sta v_lo
    lda p_tickets+1
    sta v_hi
    jsr print_vmoney
    +say 6, 3, LGREY, txt_ex_rep
    +ink YELLOW
    jsr print_rep
    lda g_lili
    cmp #2
    bne ex2_done
    +say 8, 3, LBLUE, txt_ex_lili
ex2_done:
    ldx #PHOTO_EXPO
    jsr photo_load
    bcs ex2_menu         ; no file: the words alone
    ldy #EXPO_PIC_ROW
    jsr pic_loaded
ex2_menu:
    jmp ok_menu

; ============================================================
; BidBox: won, the last minute, lost; a sale
; ============================================================
aucwon_screen:
    +window PLACE_BIDBOX, txt_t_auction, 2, 10
    +sfx SFX_CASH
    +say 3, 3, LGREEN, txt_au_won
    +at 5, 5
    +ink WHITE
    ldx p_item
    lda it_type,x
    jsr print_item
    +say 7, 3, LGREY, txt_au_price
    +ink LGREEN
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
    jsr print_vmoney
    +sayc LGREY, txt_au_fee
    jmp ok_menu

auclast_screen:
    +window PLACE_BIDBOX, txt_t_auction, 2, 16
    +at 3, 3
    +ink WHITE
    ldx pe_a
    lda li_type,x
    jsr print_item
    +say 5, 3, LGREY, txt_au_cur
    +ink LGREEN
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
    jsr print_vmoney
    +sayc LGREY, txt_au_by
    +ink YELLOW
    ldx pe_a
    lda li_bot,x
    tax
    +prtab tx_bidder_lo, tx_bidder_hi
    +say 6, 3, LGREY, txt_au_max
    +ink WHITE
    ldx pe_a
    lda li_bid_lo,x
    sta v_lo
    lda li_bid_hi,x
    sta v_hi
    jsr print_vmoney
    +say 8, 3, YELLOW, txt_au_last
    +at 9, 3
    +ink DIM
    ldx pe_a
    lda li_bot,x
    tax
    +prtab tx_bidderblurb_lo, tx_bidderblurb_hi
    +ink LGREY
    +opt 11, 3, raise0, txt_au_raise
    +ink LGREEN
    lda p_price
    clc
    adc raise_steps
    sta v_lo
    lda p_price+1
    adc #0
    sta v_hi
    jsr print_vmoney
    +ink LGREY
    +opt 12, 3, raise1, txt_au_raise
    +ink LGREEN
    lda p_price
    clc
    adc raise_steps+1
    sta v_lo
    lda p_price+1
    adc #0
    sta v_hi
    jsr print_vmoney
    +ink LGREY
    +opt 13, 3, raise_no, txt_au_letgo
    +say 15, 3, DIM, txt_au_feenote
    jmp menu_start
raise0:
    lda #0
    beq raise_go
raise1:
    lda #1
    bne raise_go
raise_no:
    lda #$ff
raise_go:
    jsr raise
    jmp show_pending

auclost_screen:
    +window PLACE_BIDBOX, txt_t_auction, 2, 7
    +sfx SFX_BAD
    +at 3, 3
    +ink LRED
    lda p_price+1
    and p_price
    cmp #$ff
    bne al_outbid
    +prc txt_au_fail
    +at 4, 3
    +prc txt_au_fail2
    jmp ok_menu
al_outbid:
    +prc txt_au_lost
    jmp ok_menu

sale_screen:
    +window PLACE_BIDBOX, txt_t_sale, 2, 11
    +at 3, 3
    +ink WHITE
    ldx p_item
    lda it_type,x
    jsr print_item
    +at 5, 3
    lda p_sold
    bne sa_sold
    +sayc YELLOW, txt_sa_unsold
    +ink LGREEN
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
    jsr print_vmoney
    +say 6, 3, LGREY, txt_sa_back
    jmp ok_menu
sa_sold:
    +sfx SFX_CASH
    +sayc LGREEN, txt_sa_sold
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
    jsr print_vmoney
    +sayc LGREY, txt_au_fee2
    lda p_refund
    beq sa_done
    +say 7, 3, LRED, txt_sa_refund
    +at 8, 3
    +prc txt_sa_refund2
sa_done:
    jmp ok_menu

; ============================================================
; the bench's result
; ============================================================
benchres_screen:
    +window PLACE_BENCH, txt_t_bench, 2, 14
    +at 3, 3
    +ink WHITE
    ldx p_item
    lda it_type,x
    jsr print_item
    +at 5, 3
    +ink LGREY
    ldx p_old
    +prtab tx_cond_lo, tx_cond_hi
    +prc txt_arrow
    +ink WHITE
    ldx p_new
    +prtab tx_cond_lo, tx_cond_hi
    lda p_new
    cmp p_old
    bcc br_worse
    beq br_same
    +sfx SFX_OK
    jmp br_value
br_worse:
    +sfx SFX_BAD
    +say 6, 3, LRED, txt_br_worse
    jmp br_value
br_same:
    +say 6, 3, LGREY, txt_br_same
br_value:
    +say 8, 3, LGREY, txt_br_now
    +ink LGREEN
    ldx p_item
    jsr estimate_item
    jsr print_vmoney
    lda p_fake
    beq br_done
    +say 10, 3, LRED, txt_br_fake
    +at 11, 3
    +prc txt_br_fake2
br_done:
    jmp ok_menu

; ============================================================
; a trade offer on the phone
; ============================================================
trade_screen:
    +window PLACE_PHONE, txt_t_trade, 2, 18
    +say 3, 2, LGREY, txt_tr_from
    +ink WHITE
    ldx p_coll
    +prtab tx_coll_lo, tx_coll_hi
    +at 4, 8
    +ink DIM
    ldx p_coll
    +prtab tx_collint_lo, tx_collint_hi
    +say 6, 2, LGREY, txt_tr_gives
    +ink WHITE
    lda p_histype
    jsr print_item
    lda #30
    sta pcol
    +ink LGREY
    ldx p_hiscond
    +prtab tx_cond_lo, tx_cond_hi
    lda p_tkind
    beq tr_swap2
    +say 8, 2, LGREY, txt_tr_youpay
    +ink LRED
    jsr diff_neg_to_v
    jsr print_vmoney
    lda p_tkind
    cmp #TRADE_GRAILOFFER
    beq lbr3_screens
    jmp tr_menu
lbr3_screens:
    +say 9, 2, YELLOW, txt_tr_grail
    jmp tr_menu
tr_swap2:
    +say 7, 2, LGREY, txt_tr_yougive
    +ink WHITE
    ldx p_item
    lda it_type,x
    jsr print_item
    lda #30
    sta pcol
    +ink LGREY
    ldx p_item
    lda it_cond,x
    tax
    +prtab tx_cond_lo, tx_cond_hi
    +at 9, 2
    lda p_cashdiff+1
    bmi tr_pay
    +sayc LGREY, txt_tr_plus
    +ink LGREEN
    lda p_cashdiff
    sta v_lo
    lda p_cashdiff+1
    sta v_hi
    jsr print_vmoney
    jmp tr_menu
tr_pay:
    +sayc LGREY, txt_tr_youpay
    +ink LRED
    jsr diff_neg_to_v
    jsr print_vmoney
tr_menu:
    +say 11, 2, LGREY, txt_hg_est
    +ink WHITE
    lda p_histype
    sta q_t
    lda p_hiscond
    sta q_c
    lda #0
    sta q_f
    jsr estimate
    jsr print_band
    lda ui_msg
    beq tr_opts
    +at 13, 2
    cmp #1
    bne tr_m2
    +sayc LGREEN, txt_tr_better
    jmp tr_opts
tr_m2:
    +sayc LRED, txt_tr_cant
tr_opts:
    +ink LGREY
    +opt 15, 3, trade_accept, txt_tr_accept
    lda p_countered
    bne tr_nocounter
    +opt 16, 3, trade_counter, txt_tr_counter
tr_nocounter:
    +opt 17, 3, trade_decline, txt_tr_decline
    jmp menu_start

trade_accept:
    jsr accept
    bcc ta_no
    ldx #DID_TRADE
    lda p_histype
    jsr diary_cash
    +sfx SFX_CASH
    lda #0
    sta ui_msg
    jmp answer_done
ta_no:
    +sfx SFX_BAD
    lda #2
    sta ui_msg
    jmp trade_screen
trade_counter:
    jsr counter
    bcc tc_no
    +sfx SFX_OK
    lda #1
    sta ui_msg
    jmp trade_screen
tc_no:
    +sfx SFX_BAD
    +window PLACE_PHONE, txt_t_trade, 2, 7
    +say 3, 3, LRED, txt_tr_hungup
    lda #0
    sta ui_msg
    jmp ok_menu
trade_decline:
    lda #0
    sta ui_msg
    jmp answer_done

; ============================================================
; family and work
; ============================================================
family_screen:
    +screen PLACE_HOME, txt_t_family
    +setpic PIC_FAMILY, 12
    +sfx SFX_FAMILY
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_fam_lo, tx_fam_hi
    +at 5, 3
    +ink LBLUE
    lda pe_a
    jsr print_famline
    +say 7, 3, LGREEN, txt_fa_there
    ldx pe_a
    lda fam_cost_lo,x
    ora fam_cost_hi,x
    beq fa_hist
    +say 8, 3, LGREY, txt_fa_spent
    ldx pe_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr print_vmoney
fa_hist:
    +say 10, 3, LGREY, txt_famlately
    jsr print_hist
    jmp ok_menu

famreq_screen:
    +screen PLACE_HOME, txt_t_family
    +setpic PIC_FAMILY, 12
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_fam_lo, tx_fam_hi
    +at 5, 3
    +ink LBLUE
    lda pe_a
    jsr print_famline
    +say 7, 3, LGREY, txt_fr_cost
    +ink LGREEN
    ldx pe_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr print_vmoney
    +say 9, 3, LGREY, txt_famlately
    jsr print_hist
    +ink LGREY
    +opt 21, 3, famreq_yes, txt_fr_yes
    +opt 22, 3, famreq_no, txt_fr_no
    jmp menu_start
famreq_yes:
    +sfx SFX_FAMILY
    lda #1
    jsr family_answer
    ldx #DID_HOME
    lda pe_a
    jsr diary_cash
    jmp answer_done
famreq_no:
    lda #0
    jsr family_answer
    ldx #DID_MISS
    lda pe_a
    jsr diary_free
    jmp answer_done

overtime_screen:
    +screen PLACE_OFFICE, txt_t_work
    +setpic PIC_WORK, 12
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_work_lo, tx_work_hi
    +at 5, 3
    +ink LBLUE
    lda pe_a
    jsr print_workline
    +say 7, 3, LGREY, txt_ot_note
    +ink LGREY
    +opt 21, 3, ot_yes, txt_ot_yes
    +opt 22, 3, ot_no, txt_ot_no
    jmp menu_start
ot_yes:
    +sfx SFX_CASH
    lda #1
    jsr overtime_answer
    ldx #DID_WORK
    lda pe_a
    jsr diary_cash
    jmp answer_done
ot_no:
    +sfx SFX_FAMILY
    lda #0
    jsr overtime_answer
    jmp answer_done

deadline_screen:
    +screen PLACE_OFFICE, txt_t_work
    +setpic PIC_WORK, 12
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_work_lo, tx_work_hi
    +at 5, 3
    +ink LBLUE
    lda pe_a
    jsr print_workline
    +say 7, 3, LGREY, txt_dl_done
    jmp ok_menu
