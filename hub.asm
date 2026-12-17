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
NUM_HOT      = 7

; the points' cells on the picture (rows 0-14)
hot_r0:    !byte 0, 0, 0, 6, 5, 7, 11
hot_r1:    !byte 4, 4, 6, 10, 9, 10, 14
hot_c0:    !byte 1, 15, 28, 1, 11, 25, 1
hot_c1:    !byte 7, 23, 38, 5, 22, 39, 14
; the joystick between them
hot_left:  !byte 2, 0, 1, 5, 3, 4, 6
hot_right: !byte 1, 2, 0, 4, 5, 3, 6
hot_up:    !byte 6, 6, 6, 0, 1, 2, 3
hot_down:  !byte 3, 4, 5, 6, 6, 6, 0
hot_key:   !byte $45, $43, $53, $50, $41, $57, $4d
hot_name_lo: !byte <txt_hot0, <txt_hot1, <txt_hot2, <txt_hot3, <txt_hot4, <txt_hot5, <txt_hot6
hot_name_hi: !byte >txt_hot0, >txt_hot1, >txt_hot2, >txt_hot3, >txt_hot4, >txt_hot5, >txt_hot6
hot_go_lo: !byte <expo_open, <cal_open, <shelf_open, <phone_open, <bid_open, <bench_open, <car_open
hot_go_hi: !byte >expo_open, >cal_open, >shelf_open, >phone_open, >bid_open, >bench_open, >car_open

; a lighter colour for each, for the flashing point
lighter:   !byte 11, 1, 10, 1, 14, 13, 14, 1, 10, 8, 7, 12, 15, 1, 3, 1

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
    jsr text_mode
    jsr clear_screen
    lda #0
    sta pic_row
    lda #HUB_ROWS
    sta pic_h
    lda #<hub
    ldx #>hub
    jsr pic_draw
    ldx #0               ; the picture's screen colours, for the flashing point
hi_copy:
    !for p, 0, 2 {
    lda SCREEN + p * 200,x
    sta HUBSCR + p * 200,x
    }
    inx
    cpx #200
    bne hi_copy
    jsr hub_status
    lda #0
    sta ui_flash
    ldx #HUB_ROWS
    jsr band_set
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
    +at 17, 1
    +ink LGREY
    +prc txt_space
    +ink WHITE
    jsr print_space
    +ink LGREY
    +prc txt_rep
    +ink YELLOW
    jsr print_rep
    +at 17, 28
    +ink LGREY
    +prc txt_grails
    +ink WHITE
    jsr print_grails
    +at 18, 1
    jsr print_trends
    jsr hub_label
    lda #2
    ldx #20
    jsr print_upcoming
    jsr hub_tip
    ldx #23
    jsr line_row
    +at 24, 1
    +ink DGREY
    +prc txt_hub_help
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
    +ink LGREY
    +prc txt_hot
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
    +ink LGREY
    +prc txt_cold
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
    +ink DGREY
    ldx #19
    lda #HLINE
    jsr hline
    +at 19, 2
    +ink YELLOW
    lda #$20
    jsr print_ch
    ldx ui_hot
    +prtab hot_name_lo, hot_name_hi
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
    lda hot_r0,x
    sta ui_i
hl2_row:
    ldx ui_i
    lda mul40lo,x
    sta ptr1
    sta ptr2
    sta ptr3
    lda mul40hi,x
    clc
    adc #>SCREEN
    sta ptr1+1
    lda mul40hi,x
    clc
    adc #>COLRAM
    sta ptr2+1
    lda mul40hi,x        ; ptr3: the picture's screen colours of the row
    sta ptr3+1
    lda ptr3
    clc
    adc #<HUBSCR
    sta ptr3
    lda ptr3+1
    adc #>HUBSCR
    sta ptr3+1
    ldx hl_pt
    ldy hot_c0,x
hl2_col:
    lda (ptr3),y         ; the screen colour byte: two nibbles
    ldx tmp3
    beq hl2_put
    pha
    and #15
    tax
    lda lighter,x
    sta tmp4
    pla
    lsr
    lsr
    lsr
    lsr
    tax
    lda lighter,x
    asl
    asl
    asl
    asl
    ora tmp4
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
    lda hot_go_lo,x
    sta ptr4
    lda hot_go_hi,x
    sta ptr4+1
    jmp (ptr4)
hu_keys:
    lda key
    beq hu_done
    cmp #$4e             ; N: the next event
    bne hu_short
    jmp next_event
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
; NEXT: jump to the next event that needs the player
; ============================================================
next_event:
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
