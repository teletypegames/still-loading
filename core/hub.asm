; -----------------------------------------------------------
; hub.asm - the garage: the picture's seven points, the
; status bar below it, NEXT
; -----------------------------------------------------------

HOT_POSTER   = 0
HOT_CALENDAR = 1
HOT_SHELF    = 2
HOT_PHONE    = 3
HOT_PC       = 4
HOT_BENCH    = 5
HOT_CAR      = 6
HOT_NEXT     = 7         ; not on the picture: the words at the end of row 24
NUM_HOT      = 8
NEXT_COL     = 25

; the points' cells on the picture (rows 0-14)
hot_r0:    !byte 0, 0, 0, 6, 5, 6, 10
hot_r1:    !byte 4, 4, 5, 9, 7, 8, 14
hot_c0:    !byte 1, 15, 28, 1, 13, 25, 1
hot_c1:    !byte 7, 23, 38, 5, 21, 39, 15
; the joystick between them
hot_left:  !byte 2, 0, 1, 5, 3, 4, 7, 6
hot_right: !byte 1, 2, 0, 4, 5, 3, 7, 6
hot_up:    !byte 6, 7, 7, 0, 1, 2, 3, 5
hot_down:  !byte 3, 4, 5, 6, 7, 7, 0, 1
hot_key:   !byte $45, $43, $53, $50, $41, $57, $4d, $4e
hot_name_lo: !byte <txt_hot0, <txt_hot1, <txt_hot2, <txt_hot3, <txt_hot4, <txt_hot5, <txt_hot6, <txt_hot7
hot_name_hi: !byte >txt_hot0, >txt_hot1, >txt_hot2, >txt_hot3, >txt_hot4, >txt_hot5, >txt_hot6, >txt_hot7
hot_go_lo: !byte <expo_open, <cal_open, <shelf_open, <phone_open, <bid_open, <bench_open, <car_open, <next_event
hot_go_hi: !byte >expo_open, >cal_open, >shelf_open, >phone_open, >bid_open, >bench_open, >car_open, >next_event
; the same points with an item in the hand
hand_name_lo: !byte <txt_hand0, <txt_hot1, <txt_hand2, <txt_hand3, <txt_hand4, <txt_hand5, <txt_hand6, <txt_hot7
hand_name_hi: !byte >txt_hand0, >txt_hot1, >txt_hand2, >txt_hand3, >txt_hand4, >txt_hand5, >txt_hand6, >txt_hot7
hand_go_lo: !byte <hand_expo, <cal_open, <hand_down, <call_item, <sell_item, <hand_bench, <hand_stand, <next_event
hand_go_hi: !byte >hand_expo, >cal_open, >hand_down, >call_item, >sell_item, >hand_bench, >hand_stand, >next_event

+hub_light_tables

hub_init:
    lda g_goals          ; a small goal reached: its screen first
    cmp ui_goalsseen
    beq hi_karl
    jmp goal_screen
hi_karl:
    jsr hint_scan
    jsr karl_pick
    bcc hi_draw
    jmp karl_screen
hi_draw:
    jsr hand_check
    jsr text_mode
    jsr clear_screen
    lda #0
    sta pic_row
    lda #HUB_ROWS
    sta pic_h
    +hub_draw
    jsr hub_status
    lda #0
    sta ui_flash
    +hub_shown           ; (A = 0)
    +setupd hub_update
    rts

; ---- the status bar, rows 16-24; row 15 stays empty, so the raster split
; never shows text in bitmap mode ----
hub_status:
    +ink BLACK
    ldx #15
    ldy #16
    jsr clear_rows
    +at 16, 1
    +ink WHITE
    jsr print_date
    lda #$20
    jsr print_ch
    +prc txt_2027
    +at 16, 28
    +ink LGREEN
    +prmoney g_cash
    +say 17, 1, LGREY, txt_space
    +ink WHITE
    jsr print_space
    +sayc LGREY, txt_rep
    +ink YELLOW
    jsr print_rep
    +say 17, 28, LGREY, txt_grails
    +ink WHITE
    jsr print_grails
    +at 18, 1
    jsr print_trends
    jsr hub_label
    lda ui_hand
    beq hs_empty
    jsr hand_status
    jmp hs_help
hs_empty:
    lda #2
    ldx #20
    jsr print_upcoming
    jsr hub_tip
hs_help:
    ldx #23
    jsr line_row
    +say 24, 1, DIM, txt_hub_help
    +say 24, NEXT_COL, LGREY, txt_next
    rts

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
    lda #21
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

; ---- row 19: the selected point's name on the line ----
hub_label:
    +ink DIM
    ldx #19
    lda #HLINE
    jsr hline
    +at 19, 2
    +ink YELLOW
    lda #$20
    jsr print_ch
    ldx ui_hot
    lda ui_hand
    bne hb_hand
    +prtab hot_name_lo, hot_name_hi
    jmp hb_end
hb_hand:
    +prtab hand_name_lo, hand_name_hi
hb_end:
    lda #$20
    jmp print_ch

; ---- the point ui_hot lit (A = 1) or as drawn (A = 0) ----
hub_light:
    ldx ui_hot
    stx hl_pt
; ---- the point hl_pt, the same ----
hub_light_pt:
    sta tmp3
    ldx hl_pt
    cpx #HOT_NEXT
    beq hl_next
    lda hot_r0,x
    sta ui_i
hl2_row:
    ldx ui_i
    +hub_light_row
    ldx hl_pt
    ldy hot_c0,x
hl2_col:
    +hub_light_get       ; the picture's colour byte as drawn
    ldx tmp3
    beq hl2_put
    +hub_lighter
hl2_put:
    sta (ptr1),y
    ldx hl_pt
    tya
    cmp hot_c1,x
    iny
    bcc hl2_col
    inc ui_i
    lda ui_i
    ldx hl_pt
    cmp hot_r1,x
    bcc hl2_row
    beq hl2_row
    rts

hl_next:
    lda #NEXT_COL
    sta ui_i
    lda #39
    sta ui_j
    lda #LGREY
    ldx tmp3
    beq hl_words
    lda #YELLOW
hl_words:
    ldx #24
    jmp color_span

hl_pt: !byte 0

hub_update:
    inc ui_flash
    lda ui_flash
    and #15
    bne hu_att
    lda ui_flash
    lsr
    lsr
    lsr
    lsr
    and #1
    jsr hub_light
    jmp hu_input
hu_att:
    cmp #8               ; the points with something to do, at half the pace
    bne hu_input
    lda ui_flash
    lsr
    lsr
    lsr
    lsr
    lsr
    and #1
    jsr hub_attention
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
    pha
    lda #0
    jsr hub_light
    pla
    sta ui_hot
    lda #1
    jsr hub_light
    lda #16
    sta ui_flash
    jsr hub_label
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
    beq hu_done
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

; ---- rows 20-22: what is in the hand ----
hand_status:
    +say 20, 1, LGREY, txt_hand
    +ink WHITE
    ldx ui_hand
    dex
    stx ui_item
    lda it_type,x
    jsr print_item
    lda #$20
    jsr print_ch
    +ink LGREY
    jsr print_item_cond
    +say 21, 1, LGREY, txt_paid
    jsr print_paid
    +sayc LGREY, txt_worth
    +ink LGREEN
    ldx ui_item
    jsr estimate_item
    jsr print_band
    +say 22, 1, YELLOW, txt_hand_help
    rts

; ---- back on the shelf ----
hand_down:
    lda #0
    sta ui_hand
    +sfx SFX_MOVE
    +ink LGREY
    ldx #16
    ldy #25
    jsr clear_rows
    jmp hub_status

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
    !word overtime_screen, deadline_screen, end_screen

; ---- an answer is done: back to the hub ----
answer_done:
    lda #PK_NONE
    sta pk
    jmp hub_init
