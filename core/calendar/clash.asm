; -----------------------------------------------------------
; clash.asm - the window of two events on a day
; -----------------------------------------------------------

; ---- the pending event (pe_*) as the event to describe ----
pe_evt:
    lda pe_type
    sta e_type
    lda pe_a
    sta e_a
    lda pe_b
    sta e_b
    rts

clash_screen:
    +window PLACE_GARAGE, txt_t_clash, 3, 19
    +say 3, 2, WHITE, txt_cl_two
    +say 5, 2, YELLOW, txt_cl_a
    +ink WHITE
    jsr pe_evt
    jsr print_evt
    +at 6, 3
    +ink LBLUE
    jsr pe_quote
    +say 8, 2, YELLOW, txt_cl_b
    +ink WHITE
    jsr pe2_evt
    jsr print_evt
    +at 9, 3
    +ink LBLUE
    jsr pe2_evt
    jsr evt_quote
    ldx #11
    jsr line_row
    +say 12, 3, LGREY, txt_famlately
    jsr print_hist
    ldx #13
    jsr line_row
    +ink LGREY
    +opt 15, 3, clash_a, txt_cl_goa
    +opt 16, 3, clash_b, txt_cl_gob
    lda p_compromise
    beq cs_two
    +ink LGREY
    +opt 17, 3, clash_c, txt_cl_dawn
    +say 18, 5, DIM, txt_cl_dawn2
cs_two:
    jmp menu_start

pe2_evt:
    lda pe2_type
    sta e_type
    lda pe2_a
    sta e_a
    lda pe2_b
    sta e_b
    rts

pe_quote:
    jsr pe_evt

; ---- the quote of e_type / e_a (family and work); a market says what is known ----
evt_quote:
    lda e_type
    cmp #EV_FAMILY
    bne eq_work
    lda e_a
    jmp print_famline
eq_work:
    cmp #EV_WORK
    bne eq_market
    lda e_a
    jmp print_workline
eq_market:
    cmp #EV_MARKET
    bne eq_expo
    +prc txt_cl_market
    rts
eq_expo:
    +prc txt_cl_expo
    rts

clash_a:
    lda #0
    beq clash_go
clash_b:
    lda #1
    bne clash_go
clash_c:
    lda #2
clash_go:
    pha
    cmp #1               ; the day not gone to: is it the family's?
    beq clg_first
    bcs clg_choose       ; to both
    jsr pe2_evt
    jmp clg_missed
clg_first:
    jsr pe_evt
clg_missed:
    lda e_type
    cmp #EV_FAMILY
    bne clg_choose
    ldx #DID_MISS
    lda e_a
    jsr diary_free
clg_choose:
    pla
    jsr choose
    +sfx SFX_OK
    jmp show_pending
