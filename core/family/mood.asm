; -----------------------------------------------------------
; mood.asm - how things are at home: the last three days with the
; family, the consent
; -----------------------------------------------------------

; ---- the last three family events: "ok ok --" (oldest first) ----
print_hist:
    lda #4
    sta tmp3
ph2_loop:
    lda g_hist
    and tmp3
    beq ph2_miss
    +sayc LGREEN, txt_ok
    jmp ph2_next
ph2_miss:
    +sayc LRED, txt_miss
ph2_next:
    lsr tmp3
    bne ph2_loop
    +ink LGREY
    rts

; ---- consent: "yes" / "no" ----
print_consent:
    jsr consent
    bcc pcs_no
    +sayc LGREEN, txt_yes
    rts
pcs_no:
    +sayc LRED, txt_no
    rts
