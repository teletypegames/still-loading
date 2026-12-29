; -----------------------------------------------------------
; text.asm - printing: packed texts (tools/sl/pack.go), numbers,
; money; the cursor is prow / pcol in pcolor
; -----------------------------------------------------------

; ---- scrlo/collo = the cursor's cell ----
cur_ptr:
    lda prow
    clc
    adc win_dy
    tax
    lda pcol
    clc
    adc win_left
    adc mul40lo,x
    sta scrlo
    sta collo
    lda mul40hi,x
    adc #>SCREEN
    sta scrhi
    clc
    adc #COLOFF
    sta colhi
    rts

; ---- where the rows and the columns of a screen lie: a window (ui/window.asm) is moved down and in ----
win_dy:    !byte 0
win_left:  !byte 0
win_right: !byte 39
win_row_ptr:             ; scrlo/collo = the start of its row X
    txa
    clc
    adc win_dy
    tax
    jmp row_ptr

; ---- inlptr = the bytes after the caller's jsr, less one (keeps X and Y) ----
inline_args:
    pla
    sta inl_ret+1
    pla
    sta inl_ret+2
    pla
    sta inlptr
    pla
    sta inlptr+1
    inc inl_ret+1
    bne inl_ret
    inc inl_ret+2
inl_ret:
    jmp $ffff            ; back to the routine

; ---- the caller goes on Y bytes after its jsr ----
inline_skip:
    pla
    sta inl_ret+1
    pla
    sta inl_ret+2
    tya
    clc
    adc inlptr
    tay
    lda inlptr+1
    adc #0
    pha
    tya
    pha
    inc inl_ret+1
    bne inl_ret
    inc inl_ret+2
    jmp inl_ret

; ---- +say, +sayc, +prc: the bytes after the jsr go to prow, pcol, pcolor, txtlo, txthi, from X on ----
print_sayt:
    ldx #3
    !byte $2c
print_sayc:
    ldx #2
    !byte $2c
print_say:
    ldx #0
    jsr inline_args
    ldy #1
psy_loop:
    lda (inlptr),y
    sta prow,x
    iny
    inx
    cpx #5
    bne psy_loop
    dey
    jsr inline_skip
    ; fall through

; ---- print the text whose address lies at txtlo: a place in the language file, or one of the program's own ----
print_place:
    jsr text_of
    jmp print_zt

; ---- txtlo = the address that lies at txtlo (keeps X) ----
text_of:
    ldy #0
    lda (txtlo),y
    pha
    iny
    lda (txtlo),y
    sta txthi
    pla
    sta txtlo
    rts

; ---- +prtab: print entry X of the table whose address and length follow the jsr ----
print_tab:
    jsr inline_args
    ldy #1
    lda (inlptr),y
    sta txtlo
    iny
    lda (inlptr),y
    sta txthi
    iny
    lda (inlptr),y
    sta zt_from
    jsr inline_skip
    txa
    tay
    lda (txtlo),y
    pha
    tya
    clc
    adc zt_from
    tay
    lda (txtlo),y
    tax
    pla
    ; fall through

; ---- print the text at A (lo) X (hi) ----
print_z:
    sta txtlo
    stx txthi
print_zt:
    jsr cur_ptr
    ldy #0
    sty zt_from
    sty zt_to
pz_loop:
    ldy zt_from
    inc zt_from
    lda (txtlo),y
    beq pz_end
    jsr pz_put
    jmp pz_loop
pz_end:
    lda zt_to
    clc
    adc pcol
    sta pcol
    rts

; ---- a code, a new row, or a token: the two bytes it stands for ----
pz_put:
    cmp #TEXT_TOKEN
    bcs pz_token
    ldy zt_to
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    inc zt_to
    rts
pz_token:
    cmp #$ff
    beq pz_row
    tax
    pha
    lda text_first - TEXT_TOKEN,x
    jsr pz_put
    pla
    tax
    lda text_second - TEXT_TOKEN,x
    jmp pz_put
pz_row:
    inc prow
    lda #0
    sta zt_to
    jmp cur_ptr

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
print_digits:            ; the X digits to_dec left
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
    jsr win_row_ptr
    ldy win_right
cr_col:
    lda #$20
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    dey
    bmi cr_next
    cpy win_left
    bcs cr_col
cr_next:
    ldx tmp4
    inx
    jmp cr_row
cr_done:
    rts

; ---- a line of A (screen code) on row X ----
hline:
    sta tmp4
    jsr win_row_ptr
    ldy win_right
hl_loop:
    lda tmp4
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    dey
    bmi hl_done
    cpy win_left
    bcs hl_loop
hl_done:
    rts

; ---- the name of item type A ----
print_item:
    tax
    +prtab item_name_lo, item_name_hi
    rts

; ---- the date of g_day: "sat 14 mar", or "mar 14 sat" (text_order) ----
print_date:
    jsr month_of_day
    sta ui_month
    lda text_order
    bne pd_month
    jsr print_weekday
    jsr print_blank
    jsr print_monthday
    jsr print_blank
    jmp print_month
pd_month:
    jsr print_month
    jsr print_blank
    jsr print_monthday
    jsr print_blank
    ; fall through

print_weekday:
    lda g_day            ; weekday = (day + 1 January's) mod 7
    clc
    adc first_weekday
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
    rts

; ---- the month ui_month, and the day of g_day in it ----
print_month:
    ldx ui_month
    +prtab tx_month_lo, tx_month_hi
    rts

print_monthday:
    ldx ui_month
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
    jmp print_num

print_blank:
    lda #$20
    jmp print_ch
