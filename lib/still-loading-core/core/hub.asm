; -----------------------------------------------------------
; hub.asm - the garage: the picture's seven points, NEXT, MENU,
; the item in the hand (the panel below is info.asm)
; -----------------------------------------------------------

HOT_POSTER   = 0
HOT_CALENDAR = 1
HOT_SHELF    = 2
HOT_PHONE    = 3
HOT_PC       = 4
HOT_BENCH    = 5
HOT_CAR      = 6
HOT_FAMILY   = 7         ; the photo
HOT_DIARY    = 8         ; the slate
HOT_NEXT     = 9         ; not on the picture: the words at the end of row 24
HOT_MENU     = 10        ; the same, above NEXT
NUM_HOT      = 11
NEXT_COL     = 33
NEXT_ROW     = 24
MENU_ROW     = 23
LABEL_ROW    = 18

; the frame around each point: its first and last row and column on the picture
frame_r0:  !byte 0, 0, 0, 6, 5, 5, 9, 0, 0
frame_r1:  !byte 4, 4, 4, 9, 8, 8, 14, 4, 3
frame_c0:  !byte 0, 14, 27, 0, 12, 25, 0, 24, 9
frame_c1:  !byte 8, 24, 39, 6, 22, 39, 16, 27, 13
; what is out when the point has nothing to do (the screen, the lamp, the headlight, the poster's sun, the family's heart):
; the cells, and the colour code in them that turns into another
NUM_LAMPS = 10
HUB_BLACK = 0
lamp_point: !byte HOT_POSTER, HOT_POSTER, HOT_POSTER, HOT_FAMILY, HOT_PC, HOT_PC, HOT_BENCH, HOT_CAR, HOT_PC, HOT_PC
lamp_row:   !byte 1, 2, 3, 0, 6, 6, 6, 12, 5, 7
lamp_c0:    !byte 2, 2, 2, 25, 15, 15, 35, 14, 15, 15
lamp_c1:    !byte 6, 6, 6, 26, 17, 17, 37, 15, 17, 17
lamp_on:    !byte HUB_YELLOW * 17, HUB_YELLOW * 17, HUB_YELLOW * 17, HUB_DAY * 17, HUB_YELLOW * 17, HUB_BLUE * 17, HUB_YELLOW * 17, HUB_YELLOW * 17, HUB_BLUE * 17, HUB_BLUE * 17
lamp_turn:  !byte (HUB_YELLOW XOR HUB_OFF) * 17, (HUB_YELLOW XOR HUB_OFF) * 17, (HUB_YELLOW XOR HUB_OFF) * 17, (HUB_DAY XOR HUB_DAY_OFF) * 17, (HUB_YELLOW XOR HUB_BLACK) * 17, (HUB_BLUE XOR HUB_BLACK) * 17, (HUB_YELLOW XOR HUB_OFF) * 17, (HUB_YELLOW XOR HUB_OFF) * 17, (HUB_BLUE XOR HUB_BLACK) * 17, (HUB_BLUE XOR HUB_BLACK) * 17
; the joystick between them
hot_left:  !byte 2, 8, 7, 5, 3, 4, 9, 1, 0, 6, 6
hot_right: !byte 8, 7, 0, 4, 5, 3, 9, 2, 1, 6, 6
hot_up:    !byte 6, 9, 9, 0, 1, 2, 3, 9, 6, 10, 5
hot_down:  !byte 3, 4, 5, 6, 9, 10, 0, 5, 4, 1, 9
hot_key:   !byte $45, $43, $53, $50, $41, $57, $4d, $46, $44, $4e, $54
hot_go_lo: !byte <expo_open, <cal_open, <shelf_open, <phone_open, <bid_open, <bench_open, <car_open, <family_open, <diary_open, <next_event, <hub_menu
hot_go_hi: !byte >expo_open, >cal_open, >shelf_open, >phone_open, >bid_open, >bench_open, >car_open, >family_open, >diary_open, >next_event, >hub_menu
; the same points with an item in the hand
hand_go_lo: !byte <hand_expo, <cal_open, <hand_down, <call_item, <sell_item, <hand_bench, <hand_stand, <family_open, <diary_open, <next_event, <hub_menu
hand_go_hi: !byte >hand_expo, >cal_open, >hand_down, >call_item, >sell_item, >hand_bench, >hand_stand, >family_open, >diary_open, >next_event, >hub_menu

+hub_tables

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
    jsr hub_frame_new
    jsr hub_status
    +setupd hub_update
    rts

; ---- the whole picture, drawn on an empty screen; its colours are kept for hub_restore ----
hub_picture:
    jsr win_off
    jsr text_mode
    jsr clear_screen
    lda #HUB_ROW
    sta pic_row
    lda #HUB_ROWS
    sta pic_h
    +hub_draw
    lda #HOT_NEXT        ; no frame in it
    sta hub_framed
    sta hub_drawn
    jsr cat_new
    lda #0
    !byte $2c
; ---- the picture as it was drawn, after a window or as the garage changed: no lamp is out, no frame ----
hub_restore:
    lda #1
    sta hub_way
    beq hrs_rows
    jsr win_whole
    jsr hub_unframe
    ldx win_top
    beq hrs_rows
    dex                  ; the window's rows black, then the picture's band over them
    lda #HUB_ROW + HUB_ROWS
    sta win_from
    jsr win_black
    lda #0
    sta win_top
    +ink LGREY
    ldx #HUB_ROW + HUB_ROWS + 1
    ldy #24
    jsr clear_rows
    ldx #HUB_ROW + HUB_ROWS
    jsr win_band_to
hrs_rows:
    lda #<HUBKEEP
    sta ptr2
    lda #>HUBKEEP
    sta ptr2+1
    lda #0
    sta ui_i
hrs_row:
    ldx ui_i
    +hub_row
    jsr hub_colours
    lda ptr4
    sta ptr1
    lda ptr4+1
    sta ptr1+1
    jsr hub_colours
    inc ui_i
    lda ui_i
    cmp #HUB_ROWS
    bne hrs_row
    rts

; ---- the frame's dots off the picture ----
hub_unframe:
    ldx hub_framed
    lda ui_hot
    pha
    stx ui_hot
    lda #FRAME_OFF
    jsr hub_frame
    pla
    sta ui_hot
    lda #HOT_NEXT
    sta hub_framed
    rts

; ---- 40 colours between the screen (ptr1) and HUBKEEP (ptr2, which moves on) ----
hub_colours:
    ldy #39
hcl_cell:
    lda hub_way
    bne hcl_back
    lda (ptr1),y
    sta (ptr2),y
    jmp hcl_next
hcl_back:
    +hub_peek_saved
    sta (ptr1),y
hcl_next:
    dey
    bpl hcl_cell
    lda ptr2
    clc
    adc #40
    sta ptr2
    bcc hcl_done
    inc ptr2+1
hcl_done:
    rts

hub_drawn:  !byte 0      ; 1: the garage's picture is in the bitmap, whole or under a window
hub_framed: !byte HOT_NEXT ; the point with the frame in it (HOT_NEXT: none)
hub_way:    !byte 0      ; 0: the colours are kept, 1: they come back

; ---- the year on the wall's calendar: the picture shows 2027, each digit a cell of the bitmap. A cell's
; first byte is the paper, its third one starts with a dot of the digit; year_digits.asm has the shapes ----
HUB_YEAR_COL = 18
HUB_YEAR = BITMAP + HUB_ROW * 320 + HUB_YEAR_COL * 8
hub_year:
    lda #<HUB_YEAR
    sta ptr3
    lda #>HUB_YEAR
    sta ptr3+1
    lda g_edition
    asl
    asl
    sta ui_i
hy_cell:
    ldy #0
    +hub_peek
    sta tmp1             ; the paper
    ldy #2
    +hub_peek
    and #%11000000       ; the ink: the same colour in all four dots
    sta tmp2
    lsr
    lsr
    ora tmp2
    sta tmp2
    lsr
    lsr
    lsr
    lsr
    ora tmp2
    eor tmp1
    sta tmp2             ; what turns paper into ink
    ldx ui_i
    lda hy_digits,x
    tax                  ; the digit * 8
    ldy #0
hy_line:
    lda year_digits,x
    and tmp2
    eor tmp1
    sta (ptr3),y
    inx
    iny
    cpy #8
    bne hy_line
    lda ptr3
    clc
    adc #8
    sta ptr3
    bcc hy_next
    inc ptr3+1
hy_next:
    inc ui_i
    lda ui_i
    and #3
    bne hy_cell
    rts
hy_digits:               ; 2027, 1987, 1994, 2038
    !byte 2 * 8, 0 * 8, 2 * 8, 7 * 8, 1 * 8, 9 * 8, 8 * 8, 7 * 8
    !byte 1 * 8, 9 * 8, 9 * 8, 4 * 8, 2 * 8, 0 * 8, 3 * 8, 8 * 8

; ---- rows 18-24: the point, its panel, the bottom bar; rows 1 and 17 stay empty, the raster
; switches there ----
hub_status:
    jsr status_row
    +say MENU_ROW, NEXT_COL, LGREY, txt_menu
    +say NEXT_ROW, NEXT_COL, LGREY, txt_next
    jsr hub_label
    jsr hub_info
    jmp diary_news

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

; ---- put out what has nothing to do ----
hub_lamps:
    lda #NUM_LAMPS-1
    sta ui_i
hla_part:
    ldx ui_i
    ldy lamp_point,x
    lda bitmask,y
    and hint_hot
    bne hla_next
    lda lamp_on,x
    sta tmp3
    lda lamp_turn,x
    sta tmp4
    lda lamp_c1,x
    sta ui_j
    ldy lamp_c0,x
    lda lamp_row,x
    tax
    +hub_row
hla_cell:
    +hub_recolour
    iny
    cpy ui_j
    bcc hla_cell
    beq hla_cell
hla_next:
    dec ui_i
    bpl hla_part
    rts

; ---- the frame around the point ui_hot: draw it (the dots under it go to HUBSAVE), take it off, or its colour.
; The picture has no %11 in the cells of a frame: that bit pair is the frame's ----
FRAME_DRAW = 0
FRAME_OFF  = 1
FRAME_INK  = 2
hub_frame_new:
    lda #32              ; at its brightest
    sta ui_flash
    jsr hub_pulse
    lda ui_hot
    sta hub_framed
    lda #FRAME_DRAW
hub_frame:
    sta tmp3
    ldx ui_hot
    cpx #HOT_NEXT
    bcc hf_point
    rts
hf_point:
    lda #<HUBSAVE
    sta ptr2
    lda #>HUBSAVE
    sta ptr2+1
    lda frame_r0,x
    sta ui_i
hf_row:
    ldx ui_i
    +hub_row
    lda ui_i
    clc
    adc #HUB_ROW
    jsr bm_row_ptr
    ldx ui_hot
    ldy #0               ; the three bytes of the cell that are a line, a bit each
    lda ui_i
    cmp frame_r0,x
    bne hf_notop
    ldy #%00000111
hf_notop:
    cmp frame_r1,x
    bne hf_nobottom
    ldy #%11100000
hf_nobottom:
    sty tmp4
    lda frame_c0,x
    sta ui_j
    asl                  ; the bitmap's cell: column * 8 (no frame starts after column 31)
    asl
    asl
    adc pd_dst
    sta ptr3
    lda pd_dst+1
    adc #0
    sta ptr3+1
hf_cell:
    ldx ui_hot
    ldy #0               ; the dots of its sides
    lda ui_j
    cmp frame_c0,x
    bne hf_noleft
    ldy #%11110000
hf_noleft:
    cmp frame_c1,x
    bne hf_noright
    ldy #%00001111
hf_noright:
    sty tmp5
    tya
    ora tmp4
    beq hf_next          ; inside
    jsr hub_frame_cell
hf_next:
    lda ptr3
    clc
    adc #8
    sta ptr3
    bcc hf_c
    inc ptr3+1
hf_c:
    ldx ui_hot
    lda ui_j
    inc ui_j
    cmp frame_c1,x
    bcc hf_cell
    lda ui_i
    inc ui_i
    cmp frame_r1,x
    bcs hf_done
    jmp hf_row
hf_done:
    rts

; ---- a cell of it: column ui_j of the row, its bitmap at ptr3 ----
hub_frame_cell:
    +hub_frame_ink
    lda tmp4
    pha
    ldy #7
hfc_line:
    lda tmp3
    bne hfc_off
    +hub_peek
    sta (ptr2),y
    ora tmp5
    asl tmp4             ; from byte 7 on
    bcc hfc_put
    lda #$ff
    bne hfc_put
hfc_off:
    +hub_peek_saved
hfc_put:
    sta (ptr3),y
    dey
    bpl hfc_line
    pla
    sta tmp4
    lda ptr2
    clc
    adc #8
    sta ptr2
    bcc hfc_done
    inc ptr2+1
hfc_done:
    rts

; ---- the frame's colour of this moment; NEXT and MENU have it in their words ----
hub_pulse:
    lda ui_flash
    lsr
    lsr
    lsr
    and #7
    tax
    lda pulse,x
    ldx ui_hot
    cpx #HOT_NEXT
    bcs hub_words
    +hub_pulse_frame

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

; ---- the point A is the chosen one: the frame, the plate and the panel go to it ----
hub_goto:
    pha
    lda #FRAME_OFF
    jsr hub_frame
    lda #LGREY           ; a word loses its colour (MENU has none to lose when a point had the frame)
    jsr hub_words
    pla
    sta ui_hot
    jsr hub_frame_new
    jsr hub_label
    jmp hub_info

; ---- the main menu; the year stays open ----
hub_menu:
    lda #0
    sta ui_hand
    jmp title_init

; ============================================================
; an item in the hand: taken from the shelf (shelf_pick), used at a point
; ============================================================

; ---- the hand is empty when its item has left the shelf (sold, on the bench, in the expo) ----
hand_check:
    ldx ui_hand
    beq hc_done
    lda it_loc-1,x
    cmp #LOC_SHELF
    beq hc_done
    lda #0
    sta ui_hand
hc_done:
    rts

; ---- back on the shelf ----
hand_down:
    lda #0
    sta ui_hand
    +sfx SFX_MOVE
    jsr hub_label
    jmp hub_info

; ---- "back" of a screen the hand's item opened: the garage; else the list the item came from ----
sell_back:
    lda ui_hand
    bne hand_hub
    jmp sell_open
bench_back:
    lda ui_hand
    bne hand_hub
    jmp bench_open
hand_hub:
    jmp hub_init

hand_bench:
    lda g_benchbusy
    bne hbn_busy
    jmp job_screen
hbn_busy:
    jmp bench_open

; ---- onto the flea market stand (it stays on the shelf until the day) ----
hand_stand:
    ldx ui_item
    lda it_flags,x
    and #F_STAND
    bne hst_done
    jsr toggle_stand
    bcs hst_done
    lda #<txt_stand_full
    ldx #>txt_stand_full
    jmp say_no
hst_done:
    lda #0
    sta ui_hand
    jmp car_open

; ---- onto the expo's table ----
hand_expo:
    jsr next_expo
    cmp #$ff
    beq hex_open         ; the screen says why not
    tax
    lda g_expobooked,x
    bne hex_open
    jsr expo_prune
    lda ui_item
    jsr in_pick
    bcs hex_done
    ldy ui_npick
    cpy #MAX_EXPO
    bcs hex_full
    sta ui_pick,y
    inc ui_npick
hex_done:
    lda #0
    sta ui_hand
hex_open:
    jmp expo_open
hex_full:
    lda #<txt_table_full
    ldx #>txt_table_full
    jmp say_no

; ============================================================
; NEXT: jump to the next event that needs the player
; ============================================================
next_event:
    lda #0
    sta ui_hand
    +sfx SFX_NEXT
    jsr cash_seen
    jsr advance
    ; fall through

; ---- show the open pending screen, or the hub when nothing is open ----
show_pending:
    jsr diary_pending
    lda pk
    bne sp_go
    jmp hub_init
sp_go:
    cmp #PK_MARKET
    beq sp_drive
    cmp #PK_EXPO
    bne sp_open
sp_drive:                ; the car leaves first, when the garage is on the screen
    lda hub_drawn
    beq sp_open
    jsr hub_restore
    jsr hub_drive
sp_open:
    lda pk
    asl
    tax
    lda pk_screens,x
    sta ptr4
    lda pk_screens+1,x
    sta ptr4+1
    jmp (ptr4)

pk_screens:
    !word hub_init, month_screen, month_screen, news_screen, rumour_screen, clash_screen
    !word market_screen, expo_screen, aucwon_screen, auclast_screen, auclost_screen
    !word sale_screen, benchres_screen, trade_screen, family_screen, famreq_screen
    !word overtime_screen, deadline_screen, album_open

; ---- an answer is done: back to the hub ----
answer_done:
    lda #PK_NONE
    sta pk
    jmp hub_init
