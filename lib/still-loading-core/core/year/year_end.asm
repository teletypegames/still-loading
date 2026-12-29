; -----------------------------------------------------------
; year_end.asm - the screen of the year's end: the score, a record's name
; -----------------------------------------------------------

ES_NAME_ROW = 13
end_screen:
    lda #1
    jsr music_play       ; new year's eve
    lda #0
    sta in_year
    sta year_open
    +screen PLACE_GARAGE, txt_t_end
    lda #1
    sta g_over
    jsr score
    lda g_bankrupt
    beq es_over
    +say 2, 2, LRED, txt_es_broke
    jmp es_lines
es_over:
    +say 2, 2, WHITE, txt_es_over
es_lines:
    +say 4, 2, LGREY, txt_m_cash
    +at 4, 28
    +ink WHITE
    +prmoney g_cash
    +say 5, 2, LGREY, txt_es_coll
    +at 5, 28
    +ink WHITE
    jsr es_collection
    +say 6, 2, LGREY, txt_grails
    jsr print_grails
    +prc txt_es_x500
    +at 7, 2
    jsr grails_owned
    cmp g_ngrails
    bne es_total
    +sayc YELLOW, txt_es_all
es_total:
    ldx #8
    jsr line_row
    +say 9, 2, WHITE, txt_es_score
    +at 9, 28
    +ink YELLOW
    +prmoney p_score
    +say 10, 2, LGREY, txt_es_record
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    +at 10, 28
    jsr rec_best
    +ink LGREY
    jsr print_money
    jsr rec_place
    sta ui_slot
    cmp #5
    bcs es_norec
    +say ES_NAME_ROW, 2, YELLOW, txt_es_new
    lda #$01             ; "aaa"
    sta ui_name
    sta ui_name+1
    sta ui_name+2
    lda #0
    sta ui_j
    jsr name_draw
    +setupd name_update
    rts
es_norec:
    jsr menu_reset
    +ink LGREY
    +optback 22, 3, title_init, txt_continue
    jmp menu_start

; ---- the collection's value at the year's end (the true value, fakes too) ----
es_collection:
    lda #0
    sta x_lo
    sta x_hi
    sta s_i
esc_loop:
    ldx s_i
    lda it_loc,x
    beq esc_next
    jsr value_item
    lda v_lo
    clc
    adc x_lo
    sta x_lo
    lda v_hi
    adc x_hi
    sta x_hi
esc_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne esc_loop
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    jmp print_vmoney

; ---- the name: three letters, up/down change, left/right move, fire done ----
name_draw:
    +at ES_NAME_ROW, 30
    lda #0
    sta ui_i
nd_loop:
    ldx ui_i
    lda #WHITE
    cpx ui_j
    bne nd_ink
    lda #YELLOW
nd_ink:
    sta pcolor
    lda ui_name,x
    ora #FIRST_CAPITAL - 1  ; a name is kept as 1-26
    jsr print_ch
    inc ui_i
    lda ui_i
    cmp #3
    bne nd_loop
    rts

name_update:
    ldx ui_j
    lda joyrep
    and #JOY_UP
    beq nu_down
    inc ui_name,x
    lda ui_name,x
    cmp #27
    bcc nu_draw
    lda #1
    sta ui_name,x
    bne nu_draw
nu_down:
    lda joyrep
    and #JOY_DOWN
    beq nu_lr
    dec ui_name,x
    bne nu_draw
    lda #26
    sta ui_name,x
    bne nu_draw
nu_lr:
    lda joyrep
    and #JOY_LEFT
    beq nu_r
    lda ui_j
    beq nu_fire
    dec ui_j
    jmp nu_draw
nu_r:
    lda joyrep
    and #JOY_RIGHT
    beq nu_key
    lda ui_j
    cmp #2
    bcs nu_fire
    inc ui_j
    jmp nu_draw
nu_key:
    lda key              ; a letter key types it
    cmp #$41
    bcc nu_fire
    cmp #$5b
    bcs nu_fire
    sec
    sbc #$40
    sta ui_name,x
    lda ui_j
    cmp #2
    bcs nu_draw
    inc ui_j
nu_draw:
    +sfx SFX_MOVE
    jmp name_draw
nu_fire:
    lda joynew
    and #JOY_FIRE
    beq nu_done
    jsr rec_insert
    jsr rec_save
    +sfx SFX_CASH
    jmp records_open
nu_done:
    rts
