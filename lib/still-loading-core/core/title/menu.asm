; -----------------------------------------------------------
; menu.asm - the main menu, and the open year: back to it, on the
; disk, from the disk
; -----------------------------------------------------------

TI_MENU_ROW = 17
TI_MENU_ROWS = 5
TI_WORD_ROW = 23         ; what the disk answered
TITLE_PIC_ROW = 6

ti_sel: !byte 0          ; the entry to come back to

title_init:
    lda #0
    sta in_year
    jsr music_play       ; the title song (it rolls on if it plays)
    +screen PLACE_GARAGE, txt_t_none
    jsr title_logo
    +say 4, 10, LGREY, txt_tagline
    lda year_open
    beq ti_new
    +centeropt title_continue, txt_ti_continue
    lda #<title_continue
    sta backvec
    lda #>title_continue
    sta backvec+1
ti_new:
    +centeropt title_new, txt_ti_new
    +centeropt title_longer, txt_ti_length
    +centeropt title_load, txt_ti_load
    lda year_open
    beq ti_rest
    +centeropt title_save, txt_ti_save
ti_rest:
    +centeropt showcase_open, txt_ti_showcase
    +centeropt records_open, txt_ti_records
    +centeropt story_open, txt_ti_story
    +centeropt credits_open, txt_ti_credits
    +centeropt language_open, txt_ti_language
    lda ti_sel
    sta menu_sel
    jsr title_studio
    lda #0
    sta ui_flash
!ifndef AUTOPLAY {
    jsr title_picture
}
    lda #TI_MENU_ROW
    ldx #TI_MENU_ROWS
    jsr center_open
    +setupd title_update
    rts

title_update:
    inc ui_flash         ; how long the player waited: a part of the seed
    lda menu_sel
    sta ti_sel
    jmp menu_update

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

; ---- the studio's name in the middle of the last row ----
title_studio:
    +say 24, 13, DIM, txt_la_studio
    rts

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
    lda menu_sel
    sta cm_at
    jsr center_measure
    jmp center_rows

; ---- the value behind the text of menu entry X: the length has one ----
title_value:
    lda menu_lo,x
    cmp #<title_longer
    bne tv_none
    lda menu_hi,x
    cmp #>title_longer
    bne tv_none
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
tv_none:
    rts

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
    sta ui_hand          ; and the menu starts at its first entry the next time
    sta ti_sel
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
    jsr title_say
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
    lda #<txt_sv_wait
    ldx #>txt_sv_wait
    ldy #LGREY
title_say:
    pha
    lda #TI_WORD_ROW
    sta prow
    pla
    jmp center_say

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
