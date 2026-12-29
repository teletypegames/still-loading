; -----------------------------------------------------------
; event.asm - the screen of a day with the family
; -----------------------------------------------------------

; ---- a quote line of the family (A) or work (A | $80) table at the cursor ----
print_famline:
    tax
    +prtab tx_famline_lo, tx_famline_hi
    rts

family_screen:
    +screen PLACE_HOME, txt_t_family
    +setpic PIC_FAMILY, 12
    +sfx SFX_FAMILY
    +at 3, 3
    +ink WHITE
    ldx pe_a
    +prtab tx_fam_lo, tx_fam_hi
    +at 5, 3
    +ink LBLUE
    lda pe_a
    jsr print_famline
    +say 7, 3, LGREEN, txt_fa_there
    ldx pe_a
    lda fam_cost_lo,x
    ora fam_cost_hi,x
    beq fa_hist
    +say 8, 3, LGREY, txt_fa_spent
    ldx pe_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr print_vmoney
fa_hist:
    +say 10, 3, LGREY, txt_famlately
    jsr print_hist
    jmp ok_menu
