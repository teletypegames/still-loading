; -----------------------------------------------------------
; deadline.asm - the screen of a deadline at work
; -----------------------------------------------------------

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
