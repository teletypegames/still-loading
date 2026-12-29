; -----------------------------------------------------------
; stall.asm - the screen of a stall: its items and their prices
; -----------------------------------------------------------

; ---- fire on a stall: menu_sel is the open stall's entry ----
stall_pick:
    ldx menu_sel
    stx ui_mode
    lda menu_row,x
    sec
    sbc #6
    sta ui_slot          ; the stall
    cmp #STALL_BOXLADY
    bne stall_screen
    jmp box_screen

stall_screen:
    +screen PLACE_MARKET, txt_t_stall
    +setpic PIC_MARKET, 14
    jsr title_more
    ldx ui_slot
    +prtab tx_stall_lo, tx_stall_hi
    jsr title_close
    +say 4, 3, LGREY, txt_st_head
    lda #0
    sta ui_j
ss_item:
    lda ui_slot
    asl
    adc ui_slot
    adc ui_j
    sta ui_i             ; stall item
    lda ui_j
    clc
    adc #5
    sta prow
    lda #3
    sta pcol
    +ink WHITE
    ldx ui_i
    lda st_type,x
    jsr print_item
    lda #21
    sta pcol
    +ink LGREY
    ldx ui_i
    lda st_cond,x
    pha
    lda st_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    ldx ui_i
    lda st_flags,x
    and #F_BOXED
    beq ss_ask
    +ink CYAN
    lda #$2b
    jsr print_ch
ss_ask:
    lda #27
    sta pcol
    ldx ui_i
    lda st_state,x
    cmp #1
    bne ss_price
    +sayc DIM, txt_bought
    jmp ss_add
ss_price:
    jsr stall_ink
    lda st_ask_lo,x
    sta v_lo
    lda st_ask_hi,x
    sta v_hi
    jsr print_vmoney
    ldx ui_i
    lda st_state,x
    cmp #2
    bne ss_ins
    +sayc YELLOW, txt_final
    jmp ss_add
ss_ins:
    cmp #3
    bne ss_add
    +sayc LRED, txt_insult
ss_add:
    lda #<haggle_pick
    sta tmp6
    lda ui_j
    clc
    adc #5
    ldx #3
    ldy #>haggle_pick
    jsr menu_add
    inc ui_j
    lda ui_j
    cmp #3
    beq ss_done
    jmp ss_item
ss_done:
    +ink LGREY
    +optback 9, 3, market_screen, txt_back
    lda #<stall_detail
    sta selvec
    lda #>stall_detail
    sta selvec+1
    jmp menu_start

; ---- row 11: the estimate of the item under the cursor ----
stall_detail:
    +ink LGREY
    ldx #11
    ldy #12
    jsr clear_rows
    lda menu_sel
    cmp #3
    bcs sd_done
    lda ui_slot
    asl
    adc ui_slot
    adc menu_sel
    sta ui_item
    +say 11, 3, LGREY, txt_hg_est
    +ink WHITE
    ldx ui_item
    jsr stall_band
    ldx ui_item
    jsr stall_verdict
    jmp print_verdict
sd_done:
    rts

; ---- A = the verdict on the ask of stall item X ----
stall_verdict:
    stx sv_x
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr estimate
    ldx sv_x
    lda st_ask_lo,x
    sta w_lo
    lda st_ask_hi,x
    sta w_hi
    jmp verdict

; ---- the ink of stall item ui_i's ask (X = ui_i after) ----
stall_ink:
    ldx ui_i
    jsr stall_verdict
    tay
    lda verdict_ink,y
    sta pcolor
    ldx ui_i
    rts
