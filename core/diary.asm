; -----------------------------------------------------------
; diary.asm - the slate on the garage's wall: what the player
; did, day by day, the newest first. It is saved with the year
; -----------------------------------------------------------

; ---- what can be on it: the number of its words in tx_did ----
DID_BUY    = 0
DID_BID    = 1
DID_WIN    = 2
DID_LOSE   = 3
DID_LIST   = 4
DID_SELL   = 5
DID_UNSOLD = 6
DID_BENCH  = 7
DID_FIXED  = 8
DID_TRADE  = 9
DID_CALL   = 10
DID_HOME   = 11
DID_MISS   = 12
DID_WORK   = 13
DID_EXPO   = 14
DID_BOOTH  = 15
DID_STALL  = 16          ; from here on the words are all
DID_BOX    = 17
DID_STAND  = 18
DID_GARAGE = 19
DID_MARKET = 20

DIARY_ROW  = 3
DIARY_LAST = 18          ; the last row of its window

; ---- the names a deed is about: which table, by its number ----
did_about: !byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3, 3, 4, 4, 4, 4, 4

dg_new:    !byte 0       ; 1: the garage has not shown the newest one yet

; ---- deed X about A, for v ----
diary_add:
    pha
    txa
    pha
    ldx #DIARY_SIZE - 2  ; the older ones a place down
dga_shift:
!for table, 0, 5 {
    lda dg_day_lo + table * DIARY_SIZE,x
    sta dg_day_lo + table * DIARY_SIZE + 1,x
}
    dex
    bpl dga_shift
    pla
    sta dg_deed
    pla
    sta dg_about
    lda g_day
    sta dg_day_lo
    lda g_day+1
    sta dg_day_hi
    lda v_lo
    sta dg_sum_lo
    lda v_hi
    sta dg_sum_hi
    lda #1
    sta dg_new
    lda dg_count
    cmp #DIARY_SIZE
    bcs dga_done
    inc dg_count
dga_done:
    rts

; ---- the same, for what the cash changed by since the bar was drawn ----
diary_cash:
    pha
    lda g_cash
    sec
    sbc ui_cashseen
    sta v_lo
    lda g_cash+1
    sbc ui_cashseen+1
    sta v_hi
    bpl dgc_add
    lda #0
    sec
    sbc v_lo
    sta v_lo
    lda #0
    sbc v_hi
    sta v_hi
dgc_add:
    pla
    jmp diary_add

; ---- the same, without a sum ----
diary_free:
    ldy #0
    sty v_lo
    sty v_hi
    jmp diary_add

; ---- deed X about item p_item, for p_price ----
diary_price:
    lda p_price
    sta v_lo
    lda p_price+1
    sta v_hi
diary_item:
    ldy p_item
    lda it_type,y
    jmp diary_add

; ---- what the calendar brought: the pending screen's deed ----
diary_pending:
    lda pk
    ldx #DID_WIN
    cmp #PK_AUCWON
    beq diary_price
    cmp #PK_AUCLOST
    beq dgp_lost
    cmp #PK_SALE
    beq dgp_sale
    ldx #DID_FIXED
    cmp #PK_BENCH
    beq dgp_fixed
    cmp #PK_MARKET
    beq dgp_market
    cmp #PK_EXPO
    beq dgp_expo
    ldx #DID_HOME
    cmp #PK_FAMILY
    beq dgp_event
    ldx #DID_WORK
    cmp #PK_DEADLINE
    bne dgp_done
dgp_event:
    lda pe_a
    jmp diary_free
dgp_done:
    rts
dgp_fixed:
    lda #0
    sta v_lo
    sta v_hi
    beq diary_item
dgp_lost:
    ldx #DID_LOSE
    ldy pe_a
    lda li_type,y
    jmp diary_free
dgp_sale:
    ldx #DID_SELL
    lda p_sold
    bne diary_price
    ldx #DID_UNSOLD
    bne dgp_fixed
dgp_expo:
    lda p_tickets
    sta v_lo
    lda p_tickets+1
    sta v_hi
    ldx #DID_EXPO
    lda pe_a
    jmp diary_add
dgp_market:
    ldx #DID_MARKET
    jsr diary_free
    lda p_standsold
    beq dgp_done
    lda p_standcash
    sta v_lo
    lda p_standcash+1
    sta v_hi
    ldx #DID_STAND
    jmp diary_add

; ---- the words of entry X at the cursor, its sum at the row's end ----
diary_line:
    stx ui_j
    lda dg_deed,x
    tax
    +prtab tx_did_lo, tx_did_hi
    ldx ui_j
    ldy dg_deed,x
    lda did_about,y
    cmp #4
    beq dgl_sum
    pha
    jsr print_blank
    pla
    ldx ui_j
    ldy dg_about,x
    cmp #1
    bcc dgl_item
    beq dgl_family
    cmp #2
    beq dgl_work
    tya
    tax
    +prtab tx_expo_lo, tx_expo_hi
    jmp dgl_sum
dgl_item:
    tya
    jsr print_item
    jmp dgl_sum
dgl_family:
    tya
    tax
    +prtab tx_fam_lo, tx_fam_hi
    jmp dgl_sum
dgl_work:
    tya
    tax
    +prtab tx_work_lo, tx_work_hi
dgl_sum:
    ldx ui_j
    lda dg_sum_lo,x
    sta v_lo
    ora dg_sum_hi,x
    beq dgl_done
    lda dg_sum_hi,x
    sta v_hi
    jsr print_blank
    jmp print_vmoney
dgl_done:
    rts

; ---- the newest one on the garage's panel, once ----
diary_news:
    lda dg_new
    beq dgl_done
    lda #0
    sta dg_new
    +at DIARY_NEWS_ROW, 1
    +ink LGREEN
    ldx #0
    jmp diary_line
DIARY_NEWS_ROW = 22

; ---- the window: a day in yellow, what was done on it below ----
diary_open:
    +window PLACE_GARAGE, txt_t_diary, 2, DIARY_LAST
    lda #DIARY_ROW
    sta prow
    lda #0
    sta ui_i
    sta dg_new
    lda dg_count
    bne dgo_entry
    lda #1
    sta pcol
    +sayc LGREY, txt_dg_empty
dgo_entry:
    ldx ui_i
    cpx dg_count
    beq dgo_menu
    lda dg_day_lo,x
    cpx #0
    beq dgo_day
    cmp dg_day_lo-1,x
    bne dgo_day
    lda dg_day_hi,x
    cmp dg_day_hi-1,x
    beq dgo_deed
dgo_day:
    lda prow
    cmp #DIARY_LAST - 3  ; a day needs a deed below it
    bcs dgo_menu
    lda dg_day_lo,x
    sta v_lo
    lda dg_day_hi,x
    sta v_hi
    lda #1
    sta pcol
    +ink YELLOW
    jsr print_day_v
    inc prow
dgo_deed:
    lda prow
    cmp #DIARY_LAST - 2
    bcs dgo_menu
    lda #3
    sta pcol
    +ink LGREY
    ldx ui_i
    lda dg_day_lo,x
    cmp g_day
    bne dgo_ink
    +ink WHITE           ; today
dgo_ink:
    ldx ui_i
    jsr diary_line
    inc prow
    inc ui_i
    bne dgo_entry
dgo_menu:
    +ink LGREY
    +optback DIARY_LAST - 1, 3, hub_init, txt_back
    jmp menu_start
