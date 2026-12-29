; -----------------------------------------------------------
; price.asm - prices on the screen: the band of an estimate, the
; trends, the mark of an ask (a good buy, fair, too dear), the worth
; of all the items owned
; -----------------------------------------------------------

; ---- the estimate band of stall item X: "40-60" ----
stall_band:
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr estimate
    ; fall through

; ---- print the band of the estimate v: 85+2rep% - 115-2rep% ----
print_band:
    lda v_lo
    sta x_lo
    lda v_hi
    sta x_hi
    lda g_rep
    asl
    adc #85
    jsr pct
    jsr print_vmoney
    lda #$2d
    jsr print_ch
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    lda g_rep
    asl
    sta tmp5
    lda #115
    sec
    sbc tmp5
    jsr pct
    jmp print_v

; ---- the hottest and the coldest category ----
print_trends:
    ldx #0
    stx ui_i             ; hottest
    stx ui_j             ; coldest
pt_find:
    lda g_trend,x
    ldy ui_i
    cmp g_trend,y
    bcc pt_cold
    stx ui_i
pt_cold:
    ldy ui_j
    cmp g_trend,y
    bcs pt_next
    stx ui_j
pt_next:
    inx
    cpx #NUM_CATS
    bne pt_find
    +sayc LGREY, txt_hot
    +ink LRED
    ldx ui_i
    +prtab tx_cat_lo, tx_cat_hi
    lda #$20
    jsr print_ch
    ldx ui_i
    lda g_trend,x
    jsr print_a
    lda #$25
    jsr print_ch
    lda #20
    sta pcol
    +sayc LGREY, txt_cold
    +ink LBLUE
    ldx ui_j
    +prtab tx_cat_lo, tx_cat_hi
    lda #$20
    jsr print_ch
    ldx ui_j
    lda g_trend,x
    jsr print_a
    lda #$25
    jmp print_ch

verdict_ink: !byte LGREEN, YELLOW, LRED
vd_a: !word 0
vd_b: !word 0

; ---- v the estimate, w the price: A = 0 a good buy (at most 3/4), 1 fair (at most the
; estimate), 2 too dear ----
verdict:
    lda v_lo
    sta vd_a
    lda v_hi
    sta vd_a+1
    asl vd_a
    rol vd_a+1
    lda vd_a
    clc
    adc v_lo
    sta vd_a
    lda vd_a+1
    adc v_hi
    sta vd_a+1           ; estimate * 3
    lda w_lo
    sta vd_b
    lda w_hi
    sta vd_b+1
    asl vd_b
    rol vd_b+1
    asl vd_b
    rol vd_b+1           ; price * 4
    lda vd_a+1
    cmp vd_b+1
    bcc vd_notgood
    bne vd_good
    lda vd_a
    cmp vd_b
    bcc vd_notgood
vd_good:
    lda #0
    rts
vd_notgood:
    lda v_hi
    cmp w_hi
    bcc vd_dear
    bne vd_fair
    lda v_lo
    cmp w_lo
    bcc vd_dear
vd_fair:
    lda #1
    rts
vd_dear:
    lda #2
    rts

; ---- "  a good buy" in its colour, for verdict A ----
print_verdict:
    tax
    lda verdict_ink,x
    sta pcolor
    stx sv_x
    lda #$20
    jsr print_ch
    ldx sv_x
    +prtab tx_verdict_lo, tx_verdict_hi
    rts
sv_x: !byte 0

; ---- row A: "worth $79-106  paid $60" of ui_item ----
print_worth:
    sta prow
    lda #1
    sta pcol
    +sayc LGREY, txt_worth
    +ink LGREEN
    ldx ui_item
    jsr estimate_item
    jsr print_band
    +sayc LGREY, txt_paid
    jmp print_paid

; ---- "trend monitors 112%" of ui_item at the cursor ----
print_item_trend:
    +sayc LGREY, txt_bb_trend
    ldx ui_item
    ldy it_type,x
    ldx item_cat,y

; ---- "monitors 112%", category X ----
print_cat_trend:
    stx ui_j
    +ink WHITE
    +prtab tx_cat_lo, tx_cat_hi
    jsr print_blank
    ldx ui_j
    lda g_trend,x
    jsr print_a
    lda #$25             ; '%'
    jmp print_ch

; ---- v = the estimate of everything owned (capped at 65535) ----
collection_value:
    lda #0
    sta x_lo
    sta x_hi
    sta s_i
cv_loop:
    ldx s_i
    lda it_loc,x
    beq cv_next
    jsr estimate_item
    lda v_lo
    clc
    adc x_lo
    sta x_lo
    lda v_hi
    adc x_hi
    sta x_hi
    bcc cv_next
    lda #$ff
    sta x_lo
    sta x_hi
cv_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne cv_loop
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    rts
