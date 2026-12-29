; -----------------------------------------------------------
; amount.asm - the amount field: ui_amount, shown at amt_row / amt_col
; -----------------------------------------------------------

amount_adjust:
    sta tmp5             ; +1 / -1
    jsr amount_step
    lda tmp5
    bmi aa_down
    lda ui_amount
    clc
    adc w_lo
    sta ui_amount
    lda ui_amount+1
    adc #0
    sta ui_amount+1
    cmp #>30000
    bcc aa_draw
    lda #<30000
    sta ui_amount
    lda #>30000
    sta ui_amount+1
    jmp aa_draw
aa_down:
    lda ui_amount
    sec
    sbc w_lo
    sta ui_amount
    lda ui_amount+1
    sbc #0
    sta ui_amount+1
    bcs aa_min
    lda #0
    sta ui_amount
    sta ui_amount+1
aa_min:
    lda ui_amount+1
    bne aa_draw
    lda ui_amount
    bne aa_draw
    lda amt_min
    sta ui_amount
aa_draw:
    +sfx SFX_MOVE
    jsr amount_draw
    lda amtvec+1
    beq aa_done
    jmp (amtvec)
aa_done:
    rts

; ---- w_lo = the step: 1 under 20, 5 under 200, 10 under 1000, else 50 ----
amount_step:
    lda ui_amount+1
    bne as_big
    lda ui_amount
    cmp #20
    bcs as_5
    lda #1
    bne as_set
as_5:
    cmp #200
    bcs as_10
    lda #5
    bne as_set
as_big:
    cmp #>1000
    bcc as_10
    bne as_50
    lda ui_amount
    cmp #<1000
    bcc as_10
as_50:
    lda #50
    bne as_set
as_10:
    lda #10
as_set:
    sta w_lo
    rts

amount_draw:
    lda amt_row
    sta prow
    lda amt_col
    sta pcol
    +ink WHITE
    lda #$1b             ; '['
    jsr print_ch
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    lda #6
    jsr print_v_r
    lda #$20
    jsr print_ch
    lda #$1d             ; ']'
    jmp print_ch

; ---- an amount field at row A, col X, starting at v, at least amt_min ----
amount_open:
    sta amt_row
    stx amt_col
    lda v_lo
    sta ui_amount
    lda v_hi
    sta ui_amount+1
    lda #<amount_adjust
    sta adjvec
    lda #>amount_adjust
    sta adjvec+1
    lda #0
    sta amtvec+1
    jmp amount_draw
