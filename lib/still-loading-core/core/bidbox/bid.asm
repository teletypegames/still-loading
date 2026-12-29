; -----------------------------------------------------------
; bid.asm - the window of a bid on a listing
; -----------------------------------------------------------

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

; ---- row 14: a bid that needs Sunshine ----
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
