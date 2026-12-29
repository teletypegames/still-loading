; -----------------------------------------------------------
; next.asm - NEXT: jump to the next event that needs the player,
; and the screen of each pending kind
; -----------------------------------------------------------

next_event:
    lda #0
    sta ui_hand
    +sfx SFX_NEXT
    jsr cash_seen
    jsr advance
    ; fall through

; ---- show the open pending screen, or the hub when nothing is open ----
show_pending:
    jsr diary_pending
    lda pk
    bne sp_go
    jmp hub_init
sp_go:
    cmp #PK_MARKET
    beq sp_drive
    cmp #PK_EXPO
    bne sp_open
sp_drive:                ; the car leaves first, when the garage is on the screen
    lda hub_drawn
    beq sp_open
    jsr hub_restore
    jsr hub_drive
sp_open:
    lda pk
    asl
    tax
    lda pk_screens,x
    sta ptr4
    lda pk_screens+1,x
    sta ptr4+1
    jmp (ptr4)

pk_screens:
    !word hub_init, month_screen, month_screen, news_screen, rumour_screen, clash_screen
    !word market_screen, expo_screen, aucwon_screen, auclast_screen, auclost_screen
    !word sale_screen, benchres_screen, trade_screen, family_screen, famreq_screen
    !word overtime_screen, deadline_screen, album_open

; ---- an answer is done: back to the hub ----
answer_done:
    lda #PK_NONE
    sta pk
    jmp hub_init
