; -----------------------------------------------------------
; grails.asm - the window of the year's grails and the garage's size
; -----------------------------------------------------------

; ---- the grails, the collection, the garage's size ----
grails_open:
    +window PLACE_GARAGE, txt_t_shelf, 2, 15
    lda #0
    sta ui_i
sh_g:
    lda ui_i
    cmp g_ngrails
    beq sh_menu
    clc
    adc #3
    sta prow
    lda #2
    sta pcol
    ldx ui_i
    lda g_grails,x
    jsr owns
    bcc sh_gno
    +sayc LGREEN, txt_have
    jmp sh_gname
sh_gno:
    +sayc DIM, txt_havenot
sh_gname:
    +ink WHITE
    ldx ui_i
    lda g_grails,x
    jsr print_item
    inc ui_i
    jmp sh_g
sh_menu:
    ldx #9
    jsr line_row
    +say 10, 1, LGREY, txt_m_coll
    +ink WHITE
    jsr collection_value
    jsr print_vmoney
    jsr menu_reset
    +ink LGREY
    lda g_cap
    cmp #SPACE_START
    bne sh_noext
    +opt 12, 3, shelf_extend, txt_sh_extend
sh_noext:
    +optback 13, 3, shelf_open, txt_back
    jmp menu_start

shelf_extend:
    jsr extend_garage
    bcc she_no
    ldx #DID_GARAGE
    jsr diary_cash
    +sfx SFX_CASH
    jmp grails_open
she_no:
    lda #<txt_cant_ext
    ldx #>txt_cant_ext
    jmp say_no

shelf_line:
    tax
    lda ui_list,x
    cmp #GRAILS_ENTRY
    bne shl_item
    +sayc CYAN, txt_sh_more
    rts
shl_item:
    txa
    pha
    jsr item_or_back
    pla
    tax
    lda ui_list,x
    cmp #$ff
    beq shl_done
    tax
    stx it
    lda it_loc,x
    cmp #LOC_SHELF
    beq shl_val
    lda #26
    sta pcol
    +ink LBLUE
    ldx it
    lda it_loc,x
    tax
    +prtab tx_loc_lo, tx_loc_hi
shl_val:
    lda #32
    sta pcol
    +ink LGREEN
    ldx it
    jsr estimate_item
    lda #6
    jmp print_v_r
shl_done:
    rts
