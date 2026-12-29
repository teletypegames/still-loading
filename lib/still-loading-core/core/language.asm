; -----------------------------------------------------------
; language.asm - the choice of the language: at the start and
; from the main menu. Its words are the program's own (txt_la_*)
; -----------------------------------------------------------

LA_ASK_ROW  = 16
LA_MENU_ROW = 18
LA_WORD_ROW = 21

la_language: !byte 0     ; 0 English, 1 Hungarian

language_open:
    lda #0
    sta in_year
    +screen PLACE_GARAGE, txt_la_none
    jsr title_logo
    jsr title_picture
    jsr title_studio
    +say LA_ASK_ROW, 12, WHITE, txt_la_ask
    +centeropt language_english, txt_la_english
    +centeropt language_hungarian, txt_la_hungarian
    lda la_language
    sta menu_sel
    lda text_id          ; words in memory: back to the title with them
    ora text_id+1
    beq lgo_menu
    lda #<title_init
    sta backvec
    lda #>title_init
    sta backvec+1
lgo_menu:
    lda #LA_MENU_ROW
    ldx #2
    jsr center_open
    +setupd menu_update
    rts

language_english:
    lda #0
    beq language_set
language_hungarian:
    lda #1
language_set:
    sta la_language
    +sfx SFX_OK
    +ink LGREY
    ldx #LA_WORD_ROW
    ldy #LA_WORD_ROW + 2
    jsr clear_rows
    +say LA_WORD_ROW, 15, LGREY, txt_la_loading
    jsr music_stop
    ldx la_language
    jsr language_load
    bcs language_failed
    jmp title_init
language_failed:         ; the words are gone
    jsr language_open
    lda #0               ; no way back without the words
    sta backvec+1
    +sfx SFX_BAD
    +say LA_WORD_ROW, 2, LRED, txt_la_failed
    +at LA_WORD_ROW + 1, 2
    +prc txt_la_failed2
    rts
