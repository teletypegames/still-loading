; -----------------------------------------------------------
; grail_found.asm - the screen of a grail that is new in the garage
; -----------------------------------------------------------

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
