; -----------------------------------------------------------
; rules.asm - the rules of the overtime
; -----------------------------------------------------------

; ---- overtime: A = 1 yes (paid, the evening gone) ----
overtime_answer:
    sta tmp6
    beq oa_home
    +ldv OVERTIME_PAY
    jsr earn
oa_home:
    lda tmp6
    eor #1
    tax
    lda #MEMBER_SUNSHINE
    jmp family_result
