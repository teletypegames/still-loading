; -----------------------------------------------------------
; year_choice.asm - the choice of the year. A year (edition) has
; its own words, things, prices and news: a language file each
; (core/gen/english87.asm ...), loaded when it is needed
; -----------------------------------------------------------

YR_COL    = 3
YR_ROW    = 3            ; a year takes YR_ROWS rows: its number, two lines about it, an empty one
YR_ROWS   = 4

ed_wanted: !byte 0       ; the edition the next language file is for (0: 2027)
ed_before: !byte 0       ; the one in memory until then

; ---- the years in the order of the screen: their editions, and back ----
yr_edition: !byte 1, 2, 0, 3
yr_place:   !byte 2, 0, 1, 3

edition_open:
    +screen PLACE_GARAGE, txt_t_years
    lda #0
    sta ui_i
edo_line:
    lda ui_i
    asl
    asl
    adc #YR_ROW + 1
    sta prow
    lda #YR_COL + 2
    sta pcol
    +ink DIM
    ldx ui_i
    +prtab tx_yearline_lo, tx_yearline_hi
    inc ui_i
    lda ui_i
    cmp #NUM_EDITIONS
    bne edo_line
    +ink WHITE
    +opt YR_ROW, YR_COL, edition_pick, txt_yr_1987
    +opt YR_ROW + YR_ROWS, YR_COL, edition_pick, txt_yr_1994
    +opt YR_ROW + 2 * YR_ROWS, YR_COL, edition_pick, txt_yr_2027
    +opt YR_ROW + 3 * YR_ROWS, YR_COL, edition_pick, txt_yr_2038
    +ink LGREY
    +optback YR_ROW + 4 * YR_ROWS + 1, YR_COL, title_init, txt_back
    ldx year_edition     ; the one in memory first
    lda yr_place,x
    sta menu_sel
    jmp menu_start

edition_pick:
    ldx menu_sel
    lda yr_edition,x
    jsr edition_need
    jmp year_start

; ---- the words and the numbers of edition A into memory. When its file cannot be read there are no
; words: on to the choice of the language, and not back to the caller ----
edition_need:
    cmp year_edition
    beq edn_there
    sta ed_wanted
    lda year_edition
    sta ed_before
    +ink LGREY
    ldx #TI_WORD_ROW
    ldy #TI_WORD_ROW + 1
    jsr clear_rows
    +say TI_WORD_ROW, 2, LGREY, txt_yr_wait
    jsr music_stop
    ldx la_language
    jsr language_load
    bcs edn_failed
edn_there:
    rts
edn_failed:
    pla
    pla
    lda ed_before        ; the choice of the language brings that one back
    sta ed_wanted
    jmp language_failed
