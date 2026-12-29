; -----------------------------------------------------------
; title.asm - the TTG intro, the title, a new year, the year's
; end, the records (SL.REC on the disk), the story, credits
; -----------------------------------------------------------

; ============================================================
; the TTG intro (acmelib)
; ============================================================
INTRO_LROW = 3
INTRO_TIME = 200
TTG_INTRO_INK      = LBLUE
TTG_INTRO_PRESENTS = LGREY
TTG_INTRO_WASH     = introwash
!macro ttg_intro_next {
    jmp language_open
}
!src "lib/acmelib/ttg/screens/intro.asm"
!src "gfx/glyph_t.asm"
!src "gfx/glyph_g.asm"
introwash:
    !byte BLUE, BLUE, LBLUE, LBLUE, CYAN, WHITE, WHITE, CYAN
    !byte LBLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE
txt_ttgname:  !scr "Teletype Games"
txt_presents: !scr "presents"

; ============================================================
; the title
; ============================================================
TI_LEFT  = 4             ; the menu's two columns
TI_RIGHT = 22
TI_WORD_ROW = 24         ; what the disk answered
TITLE_PIC_ROW = 6

title_init:
    lda #0
    sta in_year
    jsr music_play       ; the title song (it rolls on if it plays)
    +screen PLACE_GARAGE, txt_t_none
    jsr title_logo
    +say 4, 10, LGREY, txt_tagline
    +ink LGREY
    lda year_open
    beq ti_closed
    +optback 16, TI_LEFT, title_continue, txt_ti_continue
    +opt 17, TI_LEFT, title_new, txt_ti_new
    +opt 18, TI_LEFT, title_load, txt_ti_load
    +opt 19, TI_LEFT, title_save, txt_ti_save
    +opt 20, TI_LEFT, showcase_open, txt_ti_showcase
    jmp ti_right
ti_closed:
    +opt 16, TI_LEFT, title_new, txt_ti_new
    +opt 17, TI_LEFT, title_load, txt_ti_load
    +opt 18, TI_LEFT, showcase_open, txt_ti_showcase
ti_right:
    +opt 16, TI_RIGHT, title_longer, txt_ti_length
    +opt 17, TI_RIGHT, records_open, txt_ti_records
    +opt 18, TI_RIGHT, story_open, txt_ti_story
    +opt 19, TI_RIGHT, credits_open, txt_ti_credits
    +opt 20, TI_RIGHT, language_open, txt_ti_language
    jsr title_length
    lda #<title_side
    sta adjvec
    lda #>title_side
    sta adjvec+1
    +say 23, 2, DIM, txt_ti_copy
    lda #0
    sta ui_flash
!ifndef AUTOPLAY {
    jsr title_picture
}
    jsr menu_draw
    +setupd title_update
    rts

title_update:
    inc ui_flash
    lda ui_flash
    and #7
    bne tu_menu
    jsr title_bar
tu_menu:
    jmp menu_update

; ---- the loading bar that never finishes ----
title_bar:
    +at 22, 2
    +ink LGREY
    lda ui_flash
    and #64
    beq tb_a
    +prc txt_ti_still
    jmp tb_bar
tb_a:
    +prc txt_ti_loading
tb_bar:
    +at 22, 25
    lda ui_flash
    lsr
    lsr
    lsr
    and #15
    sta tmp3
    ldx #0
tb_loop:
    lda #$a0
    cpx tmp3
    bcc tb_put
    lda #$2e
tb_put:
    stx tmp4
    pha
    +ink LBLUE
    pla
    jsr print_ch
    ldx tmp4
    inx
    cpx #13
    bne tb_loop
    rts

; ---- the title's picture, unless it is there ----
title_picture:
    lda band_r1
    bne tpi_done
    ldx #PIC_TITLE
    ldy #TITLE_PIC_ROW
    jmp pic_at
tpi_done:
    rts

; ---- the logo in rows 2-3, without the frame of a screen ----
title_logo:
    +ink BLACK
    ldx #1
    ldy #2
    jsr clear_rows
    +say 2, 7, YELLOW, txt_la_logo
    +ink DIM
    ldx #3
    lda #$3d             ; '='
    jmp hline

; ---- left, right: the other column's entry in this row, or its last one above ----
title_side:
    ldx menu_sel
    lda menu_row,x
    sta tmp3
    lda menu_col,x
    sta tmp4
    ldx #0
    ldy menu_sel
ts_loop:
    lda menu_col,x
    cmp tmp4
    beq ts_next
    lda tmp3
    cmp menu_row,x
    bcc ts_next
    txa
    tay
ts_next:
    inx
    cpx menu_count
    bne ts_loop
    sty menu_sel
    +sfx SFX_MOVE
    jmp menu_draw

; ---- the next year length ----
title_longer:
    inc ui_len
    lda ui_len
    cmp #3
    bcc tl_set
    lda #0
    sta ui_len
tl_set:
    +sfx SFX_MOVE
    jsr title_length
    jmp menu_draw
title_length:
    jsr bar_off
    +say 16, TI_RIGHT, LGREY, txt_ti_length
    +ink WHITE
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    jsr print_blank
    jsr print_blank
    +at 21, 2
    +ink DIM
    ldx ui_len
    +prtab tx_lenhint_lo, tx_lenhint_hi
    rts

; ============================================================
; the open year: back to it, on the disk, from the disk
; ============================================================
title_continue:
    lda g_edition        ; the year's words may not be the ones in memory
    jsr edition_need
    lda g_len            ; the menu may have changed the length for the next year
    sta ui_len
    jsr cash_seen
    jsr music_stop
    lda #HOT_CALENDAR
    sta ui_hot
    lda #0
    sta ui_msg
    sta ui_hand
    lda #1
    sta in_year
    sta year_open
    +sfx SFX_OK
    jmp hub_init

title_save:
    jsr title_wait
    jsr year_save
    lda #<txt_sv_saved
    ldx #>txt_sv_saved
    ldy #LGREEN
    bcc title_word
    lda #<txt_sv_failed
    ldx #>txt_sv_failed
    ldy #LRED
; ---- the text at A (lo) X (hi) in ink Y on the message row, the song again ----
title_word:
    sta txtlo
    stx txthi
    sty pcolor
    ldx #TI_WORD_ROW
    ldy #TI_WORD_ROW + 1
    jsr clear_rows
    +at TI_WORD_ROW, 2
    jsr print_place
    jsr title_picture    ; the disk took it off
    lda #0
    jmp music_play

title_load:
    lda #<title_load_go
    ldx #>title_load_go
    jmp title_sure
title_load_go:
    jsr title_wait
    jsr year_load
    bcc title_continue
    pha
    lda year_open        ; from the question's screen: the menu is drawn anew
    beq tlg_word
    jsr title_init
tlg_word:
    pla
    tay
    lda load_word_lo,y
    ldx load_word_hi,y
    ldy #LRED
    jmp title_word
load_word_lo: !byte <txt_sv_none, <txt_sv_damaged, <txt_sv_nodisk
load_word_hi: !byte >txt_sv_none, >txt_sv_damaged, >txt_sv_nodisk

; ---- the disk is busy: the song stops, a word says so ----
title_wait:
    jsr music_stop
    +ink LGREY
    ldx #TI_WORD_ROW
    ldy #TI_WORD_ROW + 1
    jsr clear_rows
    +say TI_WORD_ROW, 2, LGREY, txt_sv_wait
    rts

; ---- on to A (lo) X (hi); with a year open a question first: it would be lost ----
title_sure:
    sta ptr4
    stx ptr4+1
    lda year_open
    bne tsu_ask
    jmp (ptr4)
tsu_ask:
    lda ptr4
    sta sure_go
    lda ptr4+1
    sta sure_go+1
    +screen PLACE_GARAGE, txt_t_lose
    +say 4, 3, WHITE, txt_lo_year
    +say 5, 3, LGREY, txt_lo_gone
    +ink LGREY
    +opt 8, 3, sure_yes, txt_lo_go
    +optback 9, 3, title_init, txt_back
    lda #1               ; "back" first
    sta menu_sel
    jmp menu_start
sure_yes:
    jmp (sure_go)
sure_go: !word 0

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
    sta dg_count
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

; ============================================================
; the year's end
; ============================================================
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

; ============================================================
; the records: five a length (name, score, grails)
; ============================================================

; ---- X = the record table's first entry for ui_len ----
rec_base:
    lda ui_len
    asl
    asl
    adc ui_len
    tax
    rts

; ---- ptr1 = the best score of this length (for print_money) ----
rec_best:
    jsr rec_base
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    rts

; ---- A = the place of p_score in this length's table (5: none) ----
rec_place:
    lda p_score+2
    bmi rp_none
    jsr rec_base
    ldy #0
rp_loop:
    lda rec_score_lo,x   ; p_score > record x ?
    cmp p_score
    lda rec_score_mi,x
    sbc p_score+1
    lda rec_score_hi,x
    sbc p_score+2
    bcc rp_found
    inx
    iny
    cpy #5
    bne rp_loop
rp_none:
    lda #5
    rts
rp_found:
    tya
    rts

; ---- put p_score, ui_name, the grails at place ui_slot ----
rec_insert:
    jsr rec_base
    stx tmp3
    txa
    clc
    adc ui_slot
    sta tmp4             ; the new entry
    lda tmp3
    clc
    adc #4
    tax                  ; from the last one down
ri_shift:
    cpx tmp4
    beq ri_put
    lda rec_score_lo-1,x
    sta rec_score_lo,x
    lda rec_score_mi-1,x
    sta rec_score_mi,x
    lda rec_score_hi-1,x
    sta rec_score_hi,x
    lda rec_grails-1,x
    sta rec_grails,x
    lda rec_edition-1,x
    sta rec_edition,x
    stx tmp5
    jsr ri_name3
    ldx tmp5
    dex
    jmp ri_shift
ri_put:
    lda p_score
    sta rec_score_lo,x
    lda p_score+1
    sta rec_score_mi,x
    lda p_score+2
    sta rec_score_hi,x
    jsr grails_owned
    ldx tmp4
    sta rec_grails,x
    lda g_edition
    sta rec_edition,x
    txa
    sta tmp5
    asl
    adc tmp5
    tay
    lda ui_name
    sta rec_name,y
    lda ui_name+1
    sta rec_name+1,y
    lda ui_name+2
    sta rec_name+2,y
    rts
; ---- copy the name of entry tmp5-1 to entry tmp5 ----
ri_name3:
    lda tmp5
    asl
    adc tmp5
    tay
    lda rec_name-3,y
    sta rec_name,y
    lda rec_name-2,y
    sta rec_name+1,y
    lda rec_name-1,y
    sta rec_name+2,y
    rts

RO_YEAR_COL = 35
ro_year_lo: !byte <txt_yr_2027, <txt_yr_1987, <txt_yr_1994, <txt_yr_2038
ro_year_hi: !byte >txt_yr_2027, >txt_yr_1987, >txt_yr_1994, >txt_yr_2038
records_open:
    +screen PLACE_GARAGE, txt_t_records
    lda ui_len
    pha
    lda #0
    sta ui_len
    lda #3
    sta ui_i             ; the row
ro_len:
    lda ui_i
    sta prow
    lda #2
    sta pcol
    +ink YELLOW
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    inc ui_i
    lda #0
    sta ui_j
ro_row:
    lda ui_i
    sta prow
    lda #4
    sta pcol
    jsr rec_base
    txa
    clc
    adc ui_j
    sta rec_x
    tax
    lda rec_score_lo,x
    ora rec_score_mi,x
    ora rec_score_hi,x
    bne ro_entry
    +sayc DIM, txt_ro_empty
    jmp ro_next
ro_entry:
    +ink WHITE
    lda ui_j
    clc
    adc #1
    jsr print_a
    lda #8
    sta pcol
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+1,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+2,y
    ora #FIRST_CAPITAL - 1
    jsr print_ch
    lda #14
    sta pcol
    +ink LGREEN
    ldx rec_x
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    jsr print_money
    lda #26
    sta pcol
    +ink YELLOW
    ldx rec_x
    lda rec_grails,x
    jsr print_a
    +sayc LGREY, txt_ro_grails
    lda #RO_YEAR_COL
    sta pcol
    ldx rec_x
    ldy rec_edition,x
    lda ro_year_lo,y
    sta txtlo
    lda ro_year_hi,y
    sta txthi
    jsr print_place
ro_next:
    inc ui_i
    inc ui_j
    lda ui_j
    cmp #5
    beq lbr2_title
    jmp ro_row
lbr2_title:
    inc ui_i
    inc ui_len
    lda ui_len
    cmp #3
    beq ro_done
    jmp ro_len
ro_done:
    pla
    sta ui_len
    +ink LGREY
    +optback 23, 3, title_init, txt_back
    jmp menu_start
