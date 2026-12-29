; -----------------------------------------------------------
; auctions.asm - BidBox's window: the listings
; -----------------------------------------------------------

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

; ---- A = the verdict on listing menu_sel's start price ----
listing_verdict:
    ldx menu_sel
    jsr q_listing
    jsr estimate
    ldx menu_sel
    lda li_start_lo,x
    sta w_lo
    lda li_start_hi,x
    sta w_hi
    jmp verdict
