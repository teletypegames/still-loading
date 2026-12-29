; -----------------------------------------------------------
; results.asm - the windows of an auction: won, the last minute, lost;
; a sale
; -----------------------------------------------------------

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
