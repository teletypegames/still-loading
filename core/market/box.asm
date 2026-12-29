; -----------------------------------------------------------
; box.asm - the screen of the mystery box
; -----------------------------------------------------------

box_screen:
    +screen PLACE_MARKET, txt_t_box
    +setpic PIC_MARKET, 12
    +say 4, 3, WHITE, txt_box2
    +say 5, 3, LGREY, txt_box3
    +ink LGREY
    +opt 9, 3, box_buy, txt_box_buy
    +optback 10, 3, market_screen, txt_back
    jmp menu_start
box_buy:
    jsr box
    bcc bb_no
    ldx #DID_BOX
    jsr diary_cash
    +sfx SFX_OK
    jmp market_screen
bb_no:
    +sfx SFX_BAD
    rts
