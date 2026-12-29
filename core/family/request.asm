; -----------------------------------------------------------
; request.asm - the screen of the family's request
; -----------------------------------------------------------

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
