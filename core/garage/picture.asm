; -----------------------------------------------------------
; picture.asm - the garage's picture: the year on the calendar, the
; lamps of the points with something to do, what the hand points at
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

; where the pointing hand's fingertip is: a column and a line of the picture
point_col:  !byte 4, 19, 33, 3, 15, 31, 8, 25, 11
point_line: !byte 26, 26, 26, 66, 58, 58, 92, 22, 20
; what is out when the point has nothing to do (the screen, the lamp, the headlight, the poster's sun, the family's heart):
; the cells, and the colour code in them that turns into another
NUM_LAMPS = 10
HUB_BLACK = 0
lamp_point: !byte HOT_POSTER, HOT_POSTER, HOT_POSTER, HOT_FAMILY, HOT_PC, HOT_PC, HOT_BENCH, HOT_CAR, HOT_PC, HOT_PC
lamp_row:   !byte 1, 2, 3, 0, 6, 6, 6, 12, 5, 7
lamp_c0:    !byte 2, 2, 2, 25, 15, 15, 35, 1, 15, 15
lamp_c1:    !byte 6, 6, 6, 26, 17, 17, 37, 2, 17, 17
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
    lda #1
    sta hub_drawn
    jsr cat_new
    lda #0
    !byte $2c

; ---- the picture as it was drawn, after a window or as the garage changed: no lamp is out, no hand ----
hub_restore:
    lda #1
    sta hub_way
    beq hrs_rows
    jsr win_whole
    jsr pointer_hide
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
