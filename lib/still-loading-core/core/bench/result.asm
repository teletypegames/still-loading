; -----------------------------------------------------------
; result.asm - the window of the bench's result
; -----------------------------------------------------------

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
