; -----------------------------------------------------------
; text.asm - printing: zero-terminated screen codes, numbers,
; money; the cursor is prow / pcol in pcolor
; -----------------------------------------------------------

; ---- scrlo/collo = the cursor's cell ----
cur_ptr:
    ldx prow
    lda mul40lo,x
    clc
    adc pcol
    sta scrlo
    sta collo
    lda mul40hi,x
    adc #>SCREEN
    sta scrhi
    clc
    adc #COLOFF
    sta colhi
    rts

; ---- print the zero-terminated text at A (lo) X (hi) ----
print_z:
    sta txtlo
    stx txthi
print_zt:
    jsr cur_ptr
    ldy #0
pz_loop:
    lda (txtlo),y
    beq pz_end
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    iny
    bne pz_loop
pz_end:
    tya
    clc
    adc pcol
    sta pcol
    rts

; ---- print the text whose address is entry X of the tables at ptr2 (lo) / ptr3 (hi) ----
print_tab:
    txa
    tay
    lda (ptr2),y
    pha
    lda (ptr3),y
    tax
    pla
    jmp print_z

; ---- print the screen code A ----
print_ch:
    pha
    jsr cur_ptr
    pla
    ldy #0
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    inc pcol
    rts

; ---- print A spaces ----
print_sp:
    sta tmp6
ps_loop:
    lda tmp6
    beq ps_done
    lda #$20
    jsr print_ch
    dec tmp6
    jmp ps_loop
ps_done:
    rts

; ---- the decimal digits of num (3 bytes, unsigned) into digits, A = how many ----
to_dec:
    ldx #0
td_loop:
    lda num
    sta m_r
    lda num+1
    sta m_r+1
    lda num+2
    sta m_r+2
    lda #10
    stx tmp5
    jsr div24
    ldx tmp5
    sta digits,x
    inx
    lda m_r
    sta num
    lda m_r+1
    sta num+1
    lda m_r+2
    sta num+2
    ora num+1
    ora num
    bne td_loop
    txa
    rts

; ---- print num (3 bytes, unsigned) ----
print_num:
    jsr to_dec
    tax
pn_loop:
    dex
    stx tmp4
    lda digits,x
    ora #$30
    jsr print_ch
    ldx tmp4
    bne pn_loop
    rts

; ---- print v (16 bits) ----
print_v:
    lda v_lo
    sta num
    lda v_hi
    sta num+1
    lda #0
    sta num+2
    jmp print_num

; ---- print v right-aligned in A columns ----
print_v_r:
    sta tmp3
    lda v_lo
    sta num
    lda v_hi
    sta num+1
    lda #0
    sta num+2
    jsr to_dec
    sta tmp2
    lda tmp3
    sec
    sbc tmp2
    bcc pvr_go
    jsr print_sp
pvr_go:
    lda v_lo
    sta num
    lda v_hi
    sta num+1
    lda #0
    sta num+2
    jmp print_num

; ---- print A (0-255) ----
print_a:
    sta num
    lda #0
    sta num+1
    sta num+2
    jmp print_num

; ---- print the 3-byte signed number at ptr1 as money: $123 or -$45 ----
print_money:
    ldy #2
    lda (ptr1),y
    bpl pm_pos
    lda #$2d             ; '-'
    jsr print_ch
    ldy #0
    lda #0
    sec
    sbc (ptr1),y
    sta num
    iny
    lda #0
    sbc (ptr1),y
    sta num+1
    iny
    lda #0
    sbc (ptr1),y
    sta num+2
    jmp pm_num
pm_pos:
    ldy #0
    lda (ptr1),y
    sta num
    iny
    lda (ptr1),y
    sta num+1
    iny
    lda (ptr1),y
    sta num+2
pm_num:
    lda #$24             ; '$'
    jsr print_ch
    jmp print_num

; ---- print v as money ----
print_vmoney:
    lda #$24
    jsr print_ch
    jmp print_v

; ---- print A as two hex digits ----
print_hex:
    pha
    lsr
    lsr
    lsr
    lsr
    jsr ph_digit
    pla
    and #15
ph_digit:
    cmp #10
    bcc ph_num
    sbc #9               ; a-f are screen codes 1-6
    jmp print_ch
ph_num:
    ora #$30
    jmp print_ch

; ---- clear rows X .. Y-1 to spaces in pcolor ----
clear_rows:
    sty tmp5
cr_row:
    cpx tmp5
    bcs cr_done
    stx tmp4
    jsr row_ptr
    ldy #39
cr_col:
    lda #$20
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    dey
    bpl cr_col
    ldx tmp4
    inx
    jmp cr_row
cr_done:
    rts

; ---- a line of A (screen code) on row X ----
hline:
    sta tmp4
    jsr row_ptr
    ldy #39
hl_loop:
    lda tmp4
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    dey
    bpl hl_loop
    rts

; ---- colour row X, columns ui_i .. ui_j, in A ----
color_span:
    sta tmp4
    jsr row_ptr
    ldy ui_i
csp_loop:
    lda tmp4
    sta (collo),y
    iny
    cpy ui_j
    bcc csp_loop
    beq csp_loop
    rts

; ---- the name of item type A ----
print_item:
    tax
    +prtab item_name_lo, item_name_hi
    rts

; ---- the date of g_day: "sat 14 mar" ----
print_date:
    lda g_day            ; weekday = (day + 4) mod 7
    clc
    adc #4
    sta m_r
    lda g_day+1
    adc #0
    sta m_r+1
    lda #0
    sta m_r+2
    lda #7
    jsr div24
    tax
    +prtab tx_day_lo, tx_day_hi
    lda #$20
    jsr print_ch
    jsr month_of_day
    sta ui_month
    tax
    lda g_day
    sec
    sbc month_start_lo,x
    sta num
    lda g_day+1
    sbc month_start_hi,x
    sta num+1
    lda #0
    sta num+2
    inc num
    jsr print_num
    lda #$20
    jsr print_ch
    ldx ui_month
    +prtab tx_month_lo, tx_month_hi
    rts
