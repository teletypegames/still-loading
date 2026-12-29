; -----------------------------------------------------------
; hub.asm - the garage: the picture's points, NEXT, MENU, the
; joystick between them (what is known about a point is panel.asm)
; -----------------------------------------------------------

hub_init:
    lda g_goals          ; a small goal reached: its screen first
    cmp ui_goalsseen
    beq hi_grail
    jmp goal_screen
hi_grail:
    jsr grail_new        ; a grail, the same way
    bcc hi_karl
    jmp grail_screen
hi_karl:
    jsr hint_scan
    jsr karl_pick
    bcc hi_draw
    jmp karl_screen
hi_draw:
    jsr hand_check
    lda hub_drawn
    bne hi_back
    jsr hub_picture
    jmp hi_there
hi_back:
    jsr hub_restore
hi_there:
    lda #PLACE_GARAGE
    sta ui_place
    jsr bar_draw
    jsr hub_lamps
    jsr hub_point
    jsr hub_status
    +setupd hub_update
    rts

; ---- rows 18-24: the point, its panel, the bottom bar; rows 1 and 17 stay empty, the raster
; switches there ----
hub_status:
    jsr status_row
    +say MENU_ROW, NEXT_COL, LGREY, txt_menu
    +say NEXT_ROW, NEXT_COL, LGREY, txt_next
    jsr hub_label
    jsr hub_info
    jmp diary_news

; ---- the selected point's name on the line ----
hub_label:
    +ink DIM
    ldx #LABEL_ROW
    lda #HLINE
    jsr hline
    +at LABEL_ROW, 2
    +ink YELLOW
    jsr print_blank
    ldx ui_hot
    lda ui_hand
    bne hb_hand
    +prtab tx_hot_lo, tx_hot_hi
    jmp hb_end
hb_hand:
    +prtab tx_hand_lo, tx_hand_hi
hb_end:
    jsr print_blank
    jsr row_ptr_label    ; a yellow plate
    ldy pcol
hb_plate:
    dey
    lda (scrlo),y
    ora #REVERSED
    sta (scrlo),y
    cpy #2
    bne hb_plate
    rts
row_ptr_label:
    ldx #LABEL_ROW
    jmp row_ptr

; ---- the hand goes to the point ui_hot; NEXT and MENU light up instead ----
hub_point:
    lda #32              ; at their brightest
    sta ui_flash
    jsr pointer_show
    ; fall through

; ---- the colour of this moment in the word of NEXT or MENU ----
hub_pulse:
    ldx ui_hot
    cpx #HOT_NEXT
    bcc hp_done
    lda ui_flash
    lsr
    lsr
    lsr
    and #7
    tax
    lda pulse,x
    bne hub_words
hp_done:
    rts

; ---- the word of the point ui_hot in the colour A: reversed, but for its plain LGREY ----
hub_words:
    sta tmp4
    ldx #NEXT_ROW
    lda ui_hot
    cmp #HOT_NEXT
    beq hw_row
    ldx #MENU_ROW
hw_row:
    jsr row_ptr
    ldy #NEXT_COL + 5
hw_cell:
    lda tmp4
    sta (collo),y
    lda (scrlo),y
    and #$ff - REVERSED
    ldx tmp4
    cpx #LGREY
    beq hw_put
    ora #REVERSED
hw_put:
    sta (scrlo),y
    dey
    cpy #NEXT_COL
    bcs hw_cell
    rts

hub_update:
    inc ui_flash
    jsr pointer_move
    lda ui_flash
    and #7
    bne hu_input
    jsr hub_pulse
    jsr cat_move
hu_input:
    lda joyrep
    and #JOY_LEFT
    beq hu_r
    ldy #0
    beq hu_move
hu_r:
    lda joyrep
    and #JOY_RIGHT
    beq hu_u
    ldy #NUM_HOT
    bne hu_move
hu_u:
    lda joyrep
    and #JOY_UP
    beq hu_d
    ldy #NUM_HOT * 2
    bne hu_move
hu_d:
    lda joyrep
    and #JOY_DOWN
    beq hu_fire
    ldy #NUM_HOT * 3
hu_move:
    tya
    clc
    adc ui_hot
    tay
    lda hot_left,y
    jsr hub_goto
    +sfx SFX_MOVE
hu_fire:
    lda joynew
    and #JOY_FIRE
    beq hu_keys
hu_open:
    +sfx SFX_OK
    ldx ui_hot
    ldy ui_hand
    bne hu_hand
    lda hot_go_lo,x
    sta ptr4
    lda hot_go_hi,x
    sta ptr4+1
    jmp (ptr4)
hu_hand:
    dey
    sty ui_item
    lda hand_go_lo,x
    sta ptr4
    lda hand_go_hi,x
    sta ptr4+1
    jmp (ptr4)
hu_keys:
    lda key
    beq hu_done
    cmp #KEY_BACK
    bne hu_short
    lda ui_hand
    beq hub_menu
    jmp hand_down
hu_short:
    ldx #NUM_HOT-1
hu_kloop:
    cmp hot_key,x
    beq hu_kgo
    dex
    bpl hu_kloop
hu_done:
    rts
hu_kgo:
    txa
    jsr hub_goto
    jmp hu_open

; ---- the point A is the chosen one: the hand, the plate and the panel go to it ----
hub_goto:
    pha
    lda #LGREY           ; a word loses its colour (MENU has none to lose when the hand was out)
    jsr hub_words
    pla
    sta ui_hot
    jsr hub_point
    jsr hub_label
    jmp hub_info

; ---- the main menu; the year stays open ----
hub_menu:
    lda #0
    sta ui_hand
    jmp title_init
