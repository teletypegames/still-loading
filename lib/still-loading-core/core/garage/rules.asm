; -----------------------------------------------------------
; rules.asm - the rules of the reputation, the small goals and the
; garage's size
; -----------------------------------------------------------

; ---- a small goal reached (A its bit): the first time, a point of reputation ----
goal:
    bit g_goals
    bne go_had
    ora g_goals
    sta g_goals
    jmp rep_up
go_had:
    rts

rep_down:
    lda g_rep
    beq rd_done
    dec g_rep
rd_done:
    rts

; ---- the garage extension; carry set when built ----
extend_garage:
    lda g_cap
    cmp #SPACE_START
    bne eg_no
    +ldv GARAGE_COST
    jsr can_pay
    bcc eg_no
    jsr spend
    lda #SPACE_EXTENDED
    sta g_cap
    sec
    rts
eg_no:
    clc
    rts
