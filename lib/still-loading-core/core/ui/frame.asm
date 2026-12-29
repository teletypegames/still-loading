; -----------------------------------------------------------
; frame.asm - the frame of a screen: the title in row 0, a line,
; the top bar with the cash and the date, the status in row 24
; -----------------------------------------------------------

HLINE   = $40            ; the horizontal line character

; ---- +screen: place, title follow the jsr ----
scr_open:
    jsr inline_args
    ldy #1
    lda (inlptr),y
    sta ui_place
    iny
    lda (inlptr),y
    sta txtlo
    iny
    lda (inlptr),y
    sta txthi
    jsr inline_skip
    jsr text_of
    lda txtlo
    sta ptr4
    lda txthi
    sta ptr4+1
    lda #0
    sta scr_pic
    jsr win_off
    jsr text_mode
    jsr clear_screen
    jsr menu_reset
    ldx #1
    jsr line_row
    lda in_year
    bne so_year
    sta ui_cashflash     ; before and after a year: the title alone
    +at 0, 1
    +ink WHITE
    jmp so_title
so_year:
    jsr bar_draw
    jsr status_row
    lda #2
    sta ui_titleend
    ldy #0
    lda (ptr4),y
    beq so_done
    jsr title_more
    jsr so_title
title_close:             ; the space after the title
    lda pcol
    sta ui_titleend
    jsr print_blank
    lda win_top
    beq so_done
    jmp win_tint
so_title:
    lda ptr4
    ldx ptr4+1
    jmp print_z
so_done:
    rts

; ---- the cursor to the title's end, to add to it; title_close ends it ----
title_more:
    lda title_row
    sta prow
    lda ui_titleend
    sta pcol
    lda #YELLOW
    ldx win_top
    beq tmo_ink
    lda win_ink
tmo_ink:
    sta pcolor
    jmp print_blank

CASH_END    = 27         ; the cash's last column
CASH_WIDTH  = 8
FLASH_TIME  = 48         ; frames
DATE_COL    = 29         ; the longest date, "sat 14 mar", ends in column 38
DATE_END    = DATE_COL + 10

bar_draw:
    +ink WHITE
    ldx #0
    ldy #1
    jsr clear_rows
    +at 0, 1
    ldx ui_place
    +prtab tx_place_lo, tx_place_hi
    lda #DATE_COL
    sta pcol
    +ink LGREY
    jsr print_date
    lda pcol
    cmp #DATE_END
    beq bar_cash         ; a day of one digit: one column to the right
    +at 0, DATE_COL
    lda #$20
    jsr print_ch
    jsr print_date
bar_cash:
    sec                  ; more or less than the bar showed?
    lda g_cash
    sbc ui_cashseen
    sta tmp1
    lda g_cash+1
    sbc ui_cashseen+1
    sta tmp2
    lda g_cash+2
    sbc ui_cashseen+2
    tax
    ora tmp1
    ora tmp2
    beq bc_print
    lda #LGREEN
    cpx #$80
    bcc bc_ink
    lda #LRED
bc_ink:
    sta ui_cashink
    lda #FLASH_TIME
    sta ui_cashflash
    jsr cash_seen
bc_print:
    jsr cash_ink
    sta pcolor
    lda g_cash+2
    bmi bc_neg
    sta num+2
    lda g_cash+1
    sta num+1
    lda g_cash
    sta num
    jmp bc_digits
bc_neg:
    sec
    lda #0
    sbc g_cash
    sta num
    lda #0
    sbc g_cash+1
    sta num+1
    lda #0
    sbc g_cash+2
    sta num+2
bc_digits:
    jsr to_dec
    sta tmp3             ; the digits
    lda #0
    sta prow
    lda #CASH_END
    sec
    sbc tmp3
    sta pcol
    bit g_cash+2
    bpl bc_dollar
    dec pcol
    lda #$2d             ; '-'
    jsr print_ch
bc_dollar:
    lda #$24             ; '$'
    jsr print_ch
    ldx tmp3
    jmp print_digits

; ---- the bar knows the cash ----
cash_seen:
    lda g_cash
    sta ui_cashseen
    lda g_cash+1
    sta ui_cashseen+1
    lda g_cash+2
    sta ui_cashseen+2
    rts

; ---- A = the cash's colour at rest ----
cash_ink:
    lda #LGREEN
    bit g_cash+2
    bpl ci_done
    lda #LRED
ci_done:
    rts

; ---- a frame of the flash ----
bar_flash:
    lda ui_cashflash
    beq bf_done
    dec ui_cashflash
    beq bf_rest
    and #8
    beq bf_white
    lda ui_cashink
    bne bf_put
bf_white:
    lda #WHITE
    bne bf_put
bf_rest:
    jsr cash_ink
bf_put:
    ldy #CASH_WIDTH - 1
bf_loop:
    sta COLRAM + CASH_END + 1 - CASH_WIDTH,y
    dey
    bpl bf_loop
bf_done:
    rts

; ---- the text mode for the whole screen (the hub's split off) ----
text_mode:
    lda #0
    sta firehold         ; a press the old screen saw does not choose on the new one
    sta fire_now
    jsr pointer_hide
    jsr picture_off
    +text_mode_done

; ---- the bottom bar, row 24: space, reputation, grails ----
status_row:
    lda in_year
    beq sr_done
    ldx #23
    jsr line_row
    +ink LGREY
    ldx #24
    ldy #25
    jsr clear_rows
    +say 24, 1, LGREY, txt_space
    +ink WHITE
    jsr print_space
    +sayc LGREY, txt_rep
    +ink YELLOW
    jsr print_rep
    +sayc LGREY, txt_status_grails
    +ink WHITE
    jmp print_grails
sr_done:
    rts

; ---- a line on row X ----
line_row:
    lda #DIM
    sta pcolor
    lda #HLINE
    jmp hline
