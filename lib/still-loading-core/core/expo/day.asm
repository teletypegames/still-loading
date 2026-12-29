; -----------------------------------------------------------
; day.asm - the screen of the expo's day
; -----------------------------------------------------------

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
    lda g_mirabelle
    cmp #2
    bne ex2_done
    +say 8, 3, LBLUE, txt_ex_mirabelle
ex2_done:
    ldx #PHOTO_EXPO
    jsr photo_load
    bcs ex2_menu         ; no file: the words alone
    ldy #EXPO_PIC_ROW
    jsr pic_loaded
ex2_menu:
    jmp ok_menu
