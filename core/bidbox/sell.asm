; -----------------------------------------------------------
; sell.asm - the window of a sale on BidBox
; -----------------------------------------------------------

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
