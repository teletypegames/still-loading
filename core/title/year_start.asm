; -----------------------------------------------------------
; year_start.asm - a new year: its seed, its card with the grails
; -----------------------------------------------------------

; ---- a new year: the seed from a timer, the frame and the raster ----
title_new:
    lda #<edition_open
    ldx #>edition_open
    jmp title_sure
year_start:
    lda SEED_TIMER
    eor frame
    sta seed
    lda RASTER_LINE
    eor ui_flash
    sta seed+1
    jsr new_year
    jsr cash_seen
    jsr music_stop
    lda #0
    sta dg_count         ; and the menu starts at its first entry the next time
    sta ti_sel
    lda #1
    sta in_year
    sta year_open
!ifdef ENDTEST {        ; a test build: straight to the year's end
    jmp end_screen
}
    lda #HOT_CALENDAR
    sta ui_hot
    lda #0
    sta ui_npick
    sta ui_msg
    sta ui_hand
    +sfx SFX_OK
    ; fall through
year_card:
    +screen PLACE_GARAGE, txt_t_year
    +say 3, 2, WHITE, txt_yc1
    +say 4, 2, LGREY, txt_yc2
    +say 6, 2, YELLOW, txt_yc3
    lda #0
    sta ui_i
yc_g:
    lda ui_i
    cmp g_ngrails
    beq yc_more
    clc
    adc #7
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldx ui_i
    lda g_grails,x
    jsr print_item
    inc ui_i
    jmp yc_g
yc_more:
    +say 14, 2, LGREY, txt_yc4
    +at 15, 2
    +prc txt_yc5
    +say 17, 2, LBLUE, txt_yc6
    +at 18, 2
    +prc txt_yc7
    +ink LGREY
    +opt 21, 3, hub_init, txt_yc_go
    jmp menu_start
