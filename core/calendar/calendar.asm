; -----------------------------------------------------------
; calendar.asm - the calendar's window: a month, the coming events, NEXT
; -----------------------------------------------------------

cal_open:
    lda #0
    sta ui_mode          ; months ahead of today's
    ; fall through
cal_screen:
    +window PLACE_GARAGE, txt_t_cal, 2, 18
    jsr month_of_day
    clc
    adc ui_mode
    cmp #12
    bcc cs2_m
    lda #11
cs2_m:
    sta ui_month
    sta ui_slot
    jsr title_more
    ldx ui_slot
    +prtab tx_monthname_lo, tx_monthname_hi
    jsr title_close
    +say 2, 1, DIM, txt_cal_head
    ; the first day's weekday
    ldx ui_slot
    lda month_start_lo,x
    clc
    adc first_weekday
    sta m_r
    lda month_start_hi,x
    adc #0
    sta m_r+1
    lda #0
    sta m_r+2
    lda #7
    jsr div24
    sta ui_j             ; the column of day 1
    lda #3
    sta ui_i             ; the row
    ldx ui_slot
    lda month_start_lo,x
    sta x_lo
    lda month_start_hi,x
    sta x_hi             ; the day in the year
    lda #1
    sta ui_flash         ; the day of the month
cs2_day:
    ldx ui_slot
    lda x_lo
    cmp month_start_lo+1,x
    lda x_hi
    sbc month_start_hi+1,x
    bcc cs2_draw
    jmp cs2_list
cs2_draw:
    lda ui_i
    sta prow
    lda ui_j
    asl
    asl
    clc
    adc ui_j
    adc #1
    sta pcol
    lda x_lo             ; today white, the past grey, the rest light grey
    cmp g_day
    bne cs2_notday
    lda x_hi
    cmp g_day+1
    bne cs2_notday
    +ink WHITE
    jmp cs2_num
cs2_notday:
    lda x_lo
    cmp g_day
    lda x_hi
    sbc g_day+1
    lda #DIM
    bcc cs2_ink
    lda #LGREY
cs2_ink:
    sta pcolor
cs2_num:
    lda ui_flash
    cmp #10
    bcs cs2_two
    lda #$20
    jsr print_ch
cs2_two:
    lda ui_flash
    jsr print_a
    jsr cal_mark
    inc ui_flash
    inc x_lo
    bne cs2_col
    inc x_hi
cs2_col:
    inc ui_j
    lda ui_j
    cmp #7
    bcc cs2_day
    lda #0
    sta ui_j
    inc ui_i
    jmp cs2_day
cs2_list:
    ldx #9
    jsr line_row
    lda #UPCOMING_OTHERS
    sta ui_upcoming
    lda #5
    ldx #10
    jsr print_upcoming
    jsr menu_reset
    +ink LGREY
    +opt 16, 3, next_event, txt_cal_next
    +opt 17, 3, cal_more, txt_cal_month
    +optback 18, 3, hub_init, txt_back
    jmp menu_start

cal_more:
    inc ui_mode
    lda ui_mode
    cmp #3
    bcc cm_ok
    lda #0
    sta ui_mode
cm_ok:
    jsr cal_screen
    lda #1
    sta menu_sel
    jmp menu_draw

; ---- the letter of the first known event on day x, '!' when two need you ----
cal_mark:
    ldx #0
cmk_loop:
    cpx g_evcount
    bcs cmk_done
    lda ev_day_lo,x
    cmp x_lo
    bne cmk_next
    lda ev_day_hi,x
    cmp x_hi
    bne cmk_next
    jsr ev_visible
    bcc cmk_next
    stx tmp4
    ldy ev_type,x
    lda #YELLOW
    sta pcolor
    lda ev_letter,y
    jsr print_ch
    ldx tmp4
    jsr ev_clash
    bcc cmk_done
    lda #LRED
    sta pcolor
    lda #$21
    jmp print_ch
cmk_next:
    inx
    bne cmk_loop
cmk_done:
    rts
;              none month market expo auc sale bench trade news family work grail end
ev_letter: !scr " ", " ", "M", "E", "A", "S", "W", " ", " ", "F", "J", " ", "X"
