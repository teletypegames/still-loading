; -----------------------------------------------------------
; showcase.asm - the grails of every year so far: a new one's
; own screen, the showcase from the main menu. Each has a
; picture on the disk (grail1 .. grail8), loaded to LOADBUF: its
; rows, its colour (Plus/4), the packed picture; the game's
; pic_loaded draws it at row Y
; -----------------------------------------------------------

SC_NAME_ROW = 3
SC_TEXT_ROW = 5
SC_PIC_ROW  = 11
SC_LIST_ROW = 5

sc_grail:  !byte 0       ; the grail shown, 0 .. NUM_GRAILS - 1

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
    lda g_grails,x
    sbc #NUM_COMMON      ; carry set
    sec
    rts

; ---- the screen of new grail A: into the showcase, and that onto the disk ----
grail_screen:
    sta sc_grail
    +screen PLACE_GARAGE, txt_t_grail
    +sfx SFX_CASH
    jsr grail_show
    ldx sc_grail
    lda rec_showcase
    ora bitmask,x
    cmp rec_showcase
    beq gsc_menu         ; there since an earlier year
    sta rec_showcase
    jsr rec_save
gsc_menu:
    jmp ok_menu

; ---- the name, the story and the picture of sc_grail ----
grail_show:
    +at SC_NAME_ROW, 3
    +ink YELLOW
    lda sc_grail
    clc
    adc #NUM_COMMON
    jsr print_item
    +at SC_TEXT_ROW, 3
    +ink LGREY
    ldx sc_grail
    +prtab tx_grailstory_lo, tx_grailstory_hi
    ldx sc_grail
    jsr picture_load
    bcs gsh_done         ; no picture: the words alone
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
    tax
    sta ui_j
sco_count:
    lda rec_showcase
    and bitmask,x
    beq sco_next
    inc ui_j
sco_next:
    txa
    sta ui_list,x
    inx
    cpx #NUM_GRAILS
    bne sco_count
    stx ui_count
    jsr list_add_back
    +ink WHITE
    lda ui_j
    jsr print_a
    +prc txt_sc_of
    +list SC_LIST_ROW, NUM_GRAILS + 1, showcase_line, showcase_pick, title_init
    jmp list_start

showcase_line:
    jsr list_item
    bne scl_grail
    +prc txt_back
    rts
scl_grail:
    lda rec_showcase
    and bitmask,x
    beq scl_missing
    +ink WHITE
    txa
    clc
    adc #NUM_COMMON
    jmp print_item
scl_missing:
    +sayc DIM, txt_unknown
    rts

showcase_pick:
    jsr list_item
    bne scp_grail
    jmp title_init
scp_grail:
    lda rec_showcase
    and bitmask,x
    bne scp_show
    +sfx SFX_BAD
    rts
scp_show:
    stx sc_grail
    jsr music_stop       ; the drive is busy
    +screen PLACE_GARAGE, txt_t_showcase
    +sfx SFX_OK
    jsr grail_show
    +ink LGREY
    +optback 22, 3, showcase_open, txt_back
    jmp menu_start
