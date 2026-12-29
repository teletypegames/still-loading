; -----------------------------------------------------------
; news.asm - the windows of the news and of a grail's rumour
; -----------------------------------------------------------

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
