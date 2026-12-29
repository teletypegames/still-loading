; -----------------------------------------------------------
; overtime.asm - the screen of an overtime offer
; -----------------------------------------------------------

print_workline:
    tax
    +prtab tx_workline_lo, tx_workline_hi
    rts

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
