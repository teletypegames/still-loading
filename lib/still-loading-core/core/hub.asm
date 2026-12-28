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
HOT_NEXT     = 7         ; not on the picture: the words at the end of row 24
HOT_MENU     = 8         ; the same, above NEXT
NUM_HOT      = 9
NEXT_COL     = 33
NEXT_ROW     = 24
MENU_ROW     = 23
LABEL_ROW    = 18

; the points' cells on the picture: the first row, the first of its spans, a span (first and last column) a row
span_row:   !byte 0, 0, 0, 6, 5, 5, 10
span_first: !byte 0, 5, 10, 16, 20, 24, 28, 33
span_c0:    !byte 1, 1, 1, 1, 1, 15, 15, 15, 15, 15, 28, 28, 28, 28, 28, 28, 1, 1, 1, 1, 13, 13, 13, 11, 33, 32, 26, 25, 4, 1, 1, 0, 1
span_c1:    !byte 7, 7, 7, 7, 7, 23, 23, 23, 23, 23, 38, 38, 38, 38, 38, 38, 5, 5, 5, 5, 18, 21, 21, 22, 38, 38, 38, 39, 12, 14, 15, 15, 15
; the parts that glow in the dark when the point has something to do (the screen, the lamp...)
NUM_GLOWS = 11
glow_point: !byte HOT_POSTER, HOT_POSTER, HOT_POSTER, HOT_POSTER, HOT_CALENDAR, HOT_CALENDAR, HOT_CALENDAR, HOT_PC, HOT_BENCH, HOT_BENCH, HOT_CAR
glow_row:   !byte 0, 1, 2, 3, 0, 2, 4, 6, 6, 7, 12
glow_c0:    !byte 2, 2, 2, 2, 15, 20, 22, 14, 35, 26, 14
glow_c1:    !byte 6, 6, 6, 6, 23, 20, 22, 17, 37, 31, 15
; the joystick between them
hot_left:  !byte 2, 0, 1, 5, 3, 4, 7, 6, 6
hot_right: !byte 1, 2, 0, 4, 5, 3, 7, 6, 6
hot_up:    !byte 6, 7, 7, 0, 1, 2, 3, 8, 5
hot_down:  !byte 3, 4, 5, 6, 7, 7, 0, 1, 7
hot_key:   !byte $45, $43, $53, $50, $41, $57, $4d, $4e, $54
hot_go_lo: !byte <expo_open, <cal_open, <shelf_open, <phone_open, <bid_open, <bench_open, <car_open, <next_event, <hub_menu
hot_go_hi: !byte >expo_open, >cal_open, >shelf_open, >phone_open, >bid_open, >bench_open, >car_open, >next_event, >hub_menu
; the same points with an item in the hand
hand_go_lo: !byte <hand_expo, <cal_open, <hand_down, <call_item, <sell_item, <hand_bench, <hand_stand, <next_event, <hub_menu
hand_go_hi: !byte >hand_expo, >cal_open, >hand_down, >call_item, >sell_item, >hand_bench, >hand_stand, >next_event, >hub_menu

+hub_light_tables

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
    lda #PLACE_GARAGE
    sta ui_place
    jsr text_mode
    jsr clear_screen
    jsr bar_draw
    lda #HUB_ROW
    sta pic_row
    lda #HUB_ROWS
    sta pic_h
    +hub_draw
    jsr hub_lights
    jsr hub_status
    +setupd hub_update
    rts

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
    +hub_light_get
    sta tmp1             ; the paper
    ldy #2
    +hub_light_get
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
    jmp hub_info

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
    lda #$20
    jsr print_ch
    ldx ui_hot
    lda ui_hand
    bne hb_hand
    +prtab tx_hot_lo, tx_hot_hi
    jmp hb_end
hb_hand:
    +prtab tx_hand_lo, tx_hand_hi
hb_end:
    lda #$20
    jmp print_ch

; ---- the garage in the dark, but for the selected point and what glows ----
hub_lights:
    lda #0
    sta tmp3
    lda #HUB_ROWS-1
    sta ui_i
hls_row:
    ldy #0
    lda #39
    jsr hub_cells
    dec ui_i
    bpl hls_row
    lda #1
    ; fall through

; ---- the point ui_hot in the light (A = 1) or in the dark (A = 0) ----
hub_light:
    sta tmp3
    +hub_light_ink
    ldx ui_hot
    cpx #HOT_NEXT
    bcc hl_point
    jmp hl_words
hl_point:
    lda span_row,x
    sta ui_i
    lda span_first,x
    sta tmp6
hl_span:
    ldx tmp6
    ldy span_c0,x
    lda span_c1,x
    jsr hub_cells
    inc ui_i
    inc tmp6
    lda tmp6
    ldx ui_hot
    cmp span_first+1,x
    bne hl_span
    ; fall through

; ---- what glows ----
hub_glows:
    lda #NUM_GLOWS-1
    sta tmp6
hg_part:
    ldx tmp6
    lda glow_row,x
    sta ui_i
    ldy glow_point,x
    lda bitmask,y
    and hint_hot
    beq hg_next
    sta tmp3
    ldy glow_c0,x
    lda glow_c1,x
    jsr hub_cells
hg_next:
    dec tmp6
    bpl hg_part
    rts

; ---- the picture's row ui_i, columns Y..A, in the light (tmp3 not 0) or in the dark ----
hub_cells:
    sta ui_j
    ldx ui_i
    +hub_light_row
hc_cell:
    +hub_light_cell
    cpy ui_j
    iny
    bcs hc_end
    jmp hc_cell
hc_end:
    rts

hl_words:
    lda #NEXT_COL
    sta ui_i
    lda #38
    sta ui_j
    lda #LGREY
    ldx tmp3
    beq hl_ink
    lda #YELLOW
hl_ink:
    ldy #NEXT_ROW
    ldx ui_hot
    cpx #HOT_NEXT
    beq hl_row
    ldy #MENU_ROW
hl_row:
    pha
    tya
    tax
    pla
    jmp color_span

hub_update:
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
    pha
    lda #0
    jsr hub_light
    pla
    sta ui_hot
    lda #1
    jsr hub_light
    jsr hub_label
    jsr hub_info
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
    stx ui_hot
    jmp hu_open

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
    jsr advance
    ; fall through

; ---- show the open pending screen, or the hub when nothing is open ----
show_pending:
    lda pk
    bne sp_go
    jmp hub_init
sp_go:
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
