; -----------------------------------------------------------
; showcase.asm - the grails of every year so far: a new one's
; own screen, the showcase from the main menu. Each has a file
; on the disk (grail01 ...), loaded to LOADBUF: its picture and
; its story in both languages. The game's pic_loaded draws the
; picture at row Y
; -----------------------------------------------------------

SC_NAME_ROW = 3
SC_TEXT_ROW = 5
SC_PIC_ROW  = 11
SC_LIST_ROW = 5

; ---- the file of a picture: rows, colour (Plus/4), the picture's address; a grail's goes on ----
PF_ROWS    = LOADBUF
PF_INK     = LOADBUF + 1
PF_PICTURE = LOADBUF + 2 ; 2
PF_STORIES = LOADBUF + 4 ; 2 each: the story in English, in Hungarian

sc_grail:  !byte 0       ; the grail shown, 0 .. NUM_ALL_GRAILS - 1

; ---- is grail A in the showcase? A = 0: no; X its byte of rec_showcase, tmp1 its bit there ----
showcase_has:
    pha
    and #7
    tax
    lda bitmask,x
    sta tmp1
    pla
    lsr
    lsr
    lsr
    tax
    lda rec_showcase,x
    and tmp1
    rts

; ---- grail A into the showcase: Z clear when it was there already ----
showcase_add:
    jsr showcase_has
    bne sca_done
    lda rec_showcase,x
    ora tmp1
    sta rec_showcase,x
    lda #0
sca_done:
    rts

; ---- a grail of the year the player has not seen the screen of: carry set, A its number ----
grail_new:
    lda #0
    sta ui_i
gnw_loop:
    ldx ui_i
    cpx g_ngrails
    beq gnw_none
    lda ui_grailseen
    and bitmask,x
    bne gnw_next
    lda g_grails,x
    jsr owns
    bcs gnw_found
gnw_next:
    inc ui_i
    bne gnw_loop
gnw_none:
    clc
    rts
gnw_found:
    ldx ui_i
    lda ui_grailseen
    ora bitmask,x
    sta ui_grailseen
    ldy g_grails,x
    lda grail_number - NUM_COMMON,y
    sec
    rts

; ---- the screen of new grail A: into the showcase, and that onto the disk ----
grail_screen:
    sta sc_grail
    +screen PLACE_GARAGE, txt_t_grail
    lda sc_grail
    jsr showcase_add
    bne gsc_show         ; there since an earlier year
    jsr rec_save         ; before the picture: the disk takes it off
gsc_show:
    +sfx SFX_CASH
    jsr grail_show
    jmp ok_menu

; ---- the name, the story and the picture of sc_grail ----
grail_show:
    +at SC_NAME_ROW, 3
    +ink YELLOW
    ldx sc_grail
    +prtab tx_grail_lo, tx_grail_hi
    ldx sc_grail
    jsr picture_load
    bcs gsh_done         ; no file: the name alone
    +at SC_TEXT_ROW, 3
    +ink LGREY
    lda la_language
    asl
    tay
    lda PF_STORIES,y
    ldx PF_STORIES + 1,y
    jsr print_z
    ldy #SC_PIC_ROW
    jsr pic_loaded
gsh_done:
    rts

; ============================================================
; the showcase, from the main menu
; ============================================================
showcase_open:
    +screen PLACE_GARAGE, txt_t_showcase
    +say SC_NAME_ROW, 2, LGREY, txt_sc_found
    lda #0
    sta ui_i
    sta ui_j
sco_count:
    lda ui_i
    tax
    sta ui_list,x
    jsr showcase_has
    beq sco_next
    inc ui_j
sco_next:
    inc ui_i
    lda ui_i
    cmp #NUM_ALL_GRAILS
    bne sco_count
    sta ui_count
    jsr list_add_back
    +ink WHITE
    lda ui_j
    jsr print_a
    +prc txt_sc_of
    +list SC_LIST_ROW, NUM_ALL_GRAILS + 1, showcase_line, showcase_pick, title_init
    jmp list_start

showcase_line:
    jsr list_item
    bne scl_grail
    +prc txt_back
    rts
scl_grail:
    sta sc_grail
    jsr showcase_has
    beq scl_missing
    +ink WHITE
    ldx sc_grail
    +prtab tx_grail_lo, tx_grail_hi
    rts
scl_missing:
    +sayc DIM, txt_unknown
    rts

showcase_pick:
    jsr list_item
    bne scp_grail
    jmp title_init
scp_grail:
    sta sc_grail
    jsr showcase_has
    bne scp_show
    +sfx SFX_BAD
    rts
scp_show:
    jsr music_stop       ; the drive is busy
    +screen PLACE_GARAGE, txt_t_showcase
    +sfx SFX_OK
    jsr grail_show
    +ink LGREY
    +optback 22, 3, showcase_open, txt_back
    jmp menu_start
