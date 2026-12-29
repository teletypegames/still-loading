; -----------------------------------------------------------
; album.asm - new year's eve: the family's photos of the year,
; before the score. A picture each on the disk (photo1 ...):
; one of Mirabelle, one of Sunshine, by how the year went at home, and
; the dearest grail of the year
; -----------------------------------------------------------

AL_PIC_ROW  = 3
AL_TEXT_ROW = 16
AL_GRAIL_ROW = 5
AL_PAGES    = 3
AL_SUNSHINE     = 4          ; the photos before it are Mirabelle's, by g_mirabelle

al_page:   !byte 0
al_shown:  !byte 0       ; the photo; on the last page the grail's item type
al_price:  !byte 0       ; its price's high byte

album_open:
    lda #0
    sta al_page
    jsr grail_new        ; found on the last days: the garage had no time to show it
    bcc album_page
al_new:
    jsr showcase_add
    jsr grail_new
    bcs al_new
    jsr rec_save
album_page:
    lda #0
    sta in_year
    sta year_open
    +screen PLACE_GARAGE, txt_t_album
    +at AL_TEXT_ROW, 2
    +ink LBLUE
    lda g_mirabelle
    ldx al_page
    beq al_photo
    lda g_sunshine
    clc
    adc #AL_SUNSHINE
    dex
    beq al_photo
    ldx g_ngrails        ; the last page: the year's dearest grail in the garage
    lda #0
    sta al_shown
    sta al_price
al_find:
    dex
    bmi al_found
    stx ui_i
    lda g_grails,x
    jsr owns
    ldx ui_i
    bcc al_find
    ldy g_grails,x
    lda item_base_hi,y
    cmp al_price
    bcc al_find
    sta al_price
    sty al_shown
    bcs al_find
al_found:
    ldx al_shown
    bne al_grail
    jmp end_screen       ; none: no such page
al_grail:
    +prc txt_al_find
    +ink WHITE
    lda al_shown
    jsr print_item
    ldy al_shown
    ldx grail_number - NUM_COMMON,y
    jsr picture_load
    ldy #AL_GRAIL_ROW
    bne al_draw
al_photo:
    sta al_shown
    tax
    +prtab tx_album_lo, tx_album_hi
    ldx al_shown
    jsr photo_load
    ldy #AL_PIC_ROW
al_draw:
    bcs al_menu          ; no file: the words alone
    jsr pic_loaded
al_menu:
    +ink LGREY
    +opt 21, 3, album_next, txt_continue
    jmp menu_start

album_next:
    inc al_page
    lda al_page
    cmp #AL_PAGES
    beq al_score
    jmp album_page
al_score:
    jmp end_screen
