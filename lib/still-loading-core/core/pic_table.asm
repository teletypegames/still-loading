; -----------------------------------------------------------
; pic_table.asm - the pictures by number, and the one a screen
; asked for (the game gives pic_at)
; -----------------------------------------------------------

; ---- the pictures: their packed data and their height in rows (the self-test build leaves them out) ----
PIC_TITLE   = 0
PIC_FAMILY  = 1
PIC_WORK    = 2
PIC_AUCTION = 3
PIC_BENCH   = 4
PIC_NEWS    = 5
PIC_MARKET  = 6
PIC_PHONE   = 7
PHOTO_EXPO  = 6          ; the expo's picture is on the disk, after the album's photos (photo7)

; ---- the picture a screen asked for (+setpic), drawn when its menu starts ----
pic_pending:
!ifndef AUTOPLAY {
    lda scr_pic
    beq pp_none
    tax
    dex
    lda #0
    sta scr_pic
    ldy scr_prow
    jmp pic_at
}
pp_none:
    rts

scr_pic:  !byte 0        ; the screen's picture + 1 (0: none) and its first row
scr_prow: !byte 0

!ifndef AUTOPLAY {
pic_lo:   !byte <pic_title, <pic_family, <pic_work, <pic_auction, <pic_bench, <pic_news, <pic_market, <pic_phone
pic_hi:   !byte >pic_title, >pic_family, >pic_work, >pic_auction, >pic_bench, >pic_news, >pic_market, >pic_phone
pic_rows: !byte 9, 8, 8, 8, 8, 8, 8, 8
}
