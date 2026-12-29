; -----------------------------------------------------------
; rules.asm - the rules of the family: there or not, the consent
; -----------------------------------------------------------

; ---- the family: A = members, X = 1 there / 0 not ----
family_result:
    sta tmp5
    stx tmp6
    lda g_hist
    asl
    and #7
    ora tmp6
    sta g_hist
    lda tmp5
    and #MEMBER_SUNSHINE
    beq fr_mirabelle
    lda tmp6
    eor #1
    sta g_sunshine
fr_mirabelle:
    lda tmp5
    and #MEMBER_MIRABELLE
    beq fr_done
    ldx g_mirabelle
    lda tmp6
    beq fr_miss
    lda mirabelle_there,x
    sta g_mirabelle
    rts
fr_miss:
    lda mirabelle_away,x
    sta g_mirabelle
fr_done:
    rts
mirabelle_there:
    !byte 1, 2, 2, 0     ; curious -> helps -> companion; bored -> curious
mirabelle_away:
    !byte 3, 3, 1, 3     ; curious, helps -> bored; companion -> helps

; ---- a family request: A = 1 yes ----
family_answer:
    sta tmp6
    beq fa_no
    ldx pe_a
    lda fam_cost_lo,x
    sta v_lo
    lda fam_cost_hi,x
    sta v_hi
    jsr spend
fa_no:
    ldx pe_a
    lda fam_member,x
    ldx tmp6
    jmp family_result

; ---- the consent: carry set when at least two of the last three family events were attended ----
consent:
    lda g_hist
    and #7
    tax
    lda bits3,x
    cmp #2
    rts
bits3:
    !byte 0, 1, 1, 2, 1, 2, 2, 3
