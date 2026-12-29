; -----------------------------------------------------------
; car.asm - the car's window: the coming flea markets, the stand
; -----------------------------------------------------------

car_open:
    +window PLACE_GARAGE, txt_t_car, 2, 17
    lda #3
    sta ui_i
    ldx #0
co_loop:
    cpx g_evcount
    bcs co_stand
    lda ui_i
    cmp #8
    bcs co_stand
    lda ev_type,x
    cmp #EV_MARKET
    bne co_next
    stx ui_j
    lda ui_i
    sta prow
    lda #3
    sta pcol
    +ink WHITE
    jsr print_evdate
    ldx ui_j
    jsr ev_clash
    bcc co_ok
    +sayc YELLOW, txt_car_clash
co_ok:
    inc ui_i
    ldx ui_j
co_next:
    inx
    bne co_loop
co_stand:
    ldx #8
    jsr line_row
    +at 9, 1
    jsr print_stand
    +at 10, 1
    jsr hand_info_car
    +at 11, 1
    +ink LBLUE
    ldx g_mirabelle
    +prtab tx_mirabellemkt_lo, tx_mirabellemkt_hi
    jsr menu_reset
    +ink LGREY
    +opt 13, 3, stand_choose, txt_car_choose
    lda g_stand
    bne co_back
    +opt 14, 3, stand_book, txt_car_book
co_back:
    +optback 15, 3, hub_init, txt_back
    jmp menu_start

stand_book:
    jsr book_stand
    bcc sb_no
    ldx #DID_STALL
    jsr diary_cash
    +sfx SFX_CASH
    jmp car_open
sb_no:
    lda #<txt_cant
    ldx #>txt_cant
    jmp say_no

stand_choose:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_GARAGE, txt_t_car, 2, 0
    +say 2, 1, DIM, txt_car_pick
    +list 3, 0, stand_line, stand_toggle, car_open
    jmp list_start
stand_line:
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq stl_done
    tax
    lda it_flags,x
    and #F_STAND
    beq stl_done
    lda #34
    sta pcol
    +sayc LGREEN, txt_mark
stl_done:
    rts
stand_toggle:
    jsr list_item
    bne stt_go
    jmp car_open
stt_go:
    jsr toggle_stand
    bcc stt_no
    +sfx SFX_OK
    jmp list_draw
stt_no:
    +sfx SFX_BAD
    rts
