; -----------------------------------------------------------
; records.asm - the records: five a length (name, score, grails);
; SL.REC on the disk
; -----------------------------------------------------------

; ---- X = the record table's first entry for ui_len ----
rec_base:
    lda ui_len
    asl
    asl
    adc ui_len
    tax
    rts

; ---- ptr1 = the best score of this length (for print_money) ----
rec_best:
    jsr rec_base
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    rts

; ---- A = the place of p_score in this length's table (5: none) ----
rec_place:
    lda p_score+2
    bmi rp_none
    jsr rec_base
    ldy #0
rp_loop:
    lda rec_score_lo,x   ; p_score > record x ?
    cmp p_score
    lda rec_score_mi,x
    sbc p_score+1
    lda rec_score_hi,x
    sbc p_score+2
    bcc rp_found
    inx
    iny
    cpy #5
    bne rp_loop
rp_none:
    lda #5
    rts
rp_found:
    tya
    rts

; ---- put p_score, ui_name, the grails at place ui_slot ----
rec_insert:
    jsr rec_base
    stx tmp3
    txa
    clc
    adc ui_slot
    sta tmp4             ; the new entry
    lda tmp3
    clc
    adc #4
    tax                  ; from the last one down
ri_shift:
    cpx tmp4
    beq ri_put
    lda rec_score_lo-1,x
    sta rec_score_lo,x
    lda rec_score_mi-1,x
    sta rec_score_mi,x
    lda rec_score_hi-1,x
    sta rec_score_hi,x
    lda rec_grails-1,x
    sta rec_grails,x
    lda rec_edition-1,x
    sta rec_edition,x
    stx tmp5
    jsr ri_name3
    ldx tmp5
    dex
    jmp ri_shift
ri_put:
    lda p_score
    sta rec_score_lo,x
    lda p_score+1
    sta rec_score_mi,x
    lda p_score+2
    sta rec_score_hi,x
    jsr grails_owned
    ldx tmp4
    sta rec_grails,x
    lda g_edition
    sta rec_edition,x
    txa
    sta tmp5
    asl
    adc tmp5
    tay
    lda ui_name
    sta rec_name,y
    lda ui_name+1
    sta rec_name+1,y
    lda ui_name+2
    sta rec_name+2,y
    rts

; ---- copy the name of entry tmp5-1 to entry tmp5 ----
ri_name3:
    lda tmp5
    asl
    adc tmp5
    tay
    lda rec_name-3,y
    sta rec_name,y
    lda rec_name-2,y
    sta rec_name+1,y
    lda rec_name-1,y
    sta rec_name+2,y
    rts

RO_YEAR_COL = 35
ro_year_lo: !byte <txt_yr_2027, <txt_yr_1987, <txt_yr_1994, <txt_yr_2038
ro_year_hi: !byte >txt_yr_2027, >txt_yr_1987, >txt_yr_1994, >txt_yr_2038
records_open:
    +screen PLACE_GARAGE, txt_t_records
    lda ui_len
    pha
    lda #0
    sta ui_len
    lda #3
    sta ui_i             ; the row
ro_len:
    lda ui_i
    sta prow
    lda #2
    sta pcol
    +ink YELLOW
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    inc ui_i
    lda #0
    sta ui_j
ro_row:
    lda ui_i
    sta prow
    lda #4
    sta pcol
    jsr rec_base
    txa
    clc
    adc ui_j
    sta rec_x
    tax
    lda rec_score_lo,x
    ora rec_score_mi,x
    ora rec_score_hi,x
    bne ro_entry
    +sayc DIM, txt_ro_empty
    jmp ro_next
ro_entry:
    +ink WHITE
    lda ui_j
    clc
    adc #1
    jsr print_a
    lda #8
    sta pcol
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+1,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+2,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda #14
    sta pcol
    +ink LGREEN
    ldx rec_x
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    jsr print_money
    lda #26
    sta pcol
    +ink YELLOW
    ldx rec_x
    lda rec_grails,x
    jsr print_a
    +sayc LGREY, txt_ro_grails
    lda #RO_YEAR_COL
    sta pcol
    ldx rec_x
    ldy rec_edition,x
    lda ro_year_lo,y
    sta txtlo
    lda ro_year_hi,y
    sta txthi
    jsr print_place
ro_next:
    inc ui_i
    inc ui_j
    lda ui_j
    cmp #5
    beq lbr2_title
    jmp ro_row
lbr2_title:
    inc ui_i
    inc ui_len
    lda ui_len
    cmp #3
    beq ro_done
    jmp ro_len
ro_done:
    pla
    sta ui_len
    +ink LGREY
    +optback 23, 3, title_init, txt_back
    jmp menu_start
