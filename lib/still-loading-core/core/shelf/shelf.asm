; -----------------------------------------------------------
; shelf.asm - the shelf's window: the items
; -----------------------------------------------------------

GRAILS_ENTRY = $fe       ; the shelf list's entry to the grails' screen
shelf_open:
    +window PLACE_GARAGE, txt_t_shelf, 2, 18
    +say 2, 1, DIM, txt_shelf_head
    lda #$ff
    jsr collect_items
    lda #GRAILS_ENTRY
    sta ui_list,y        ; Y = ui_count
    inc ui_count
    jsr list_add_back
    +list 3, 12, shelf_line, shelf_pick, hub_init
    lda #<shelf_detail
    sta selvec
    lda #>shelf_detail
    sta selvec+1
    ldx #15
    jsr line_row
    jmp list_start

; ---- rows 16-17: the item under the cursor ----
shelf_detail:
    +ink LGREY
    ldx #16
    ldy #18
    jsr clear_rows
    ldx ui_sel
    lda ui_list,x
    cmp #GRAILS_ENTRY
    bcs shd_done
    sta ui_item
    lda #16
    jsr print_worth
    +at 17, 1
    jmp print_item_trend
shd_done:
    rts

shelf_pick:
    jsr list_item
    bne shp_go
    jmp hub_init
shp_go:
    cmp #GRAILS_ENTRY
    bne shp_item
    jmp grails_open
shp_item:
    lda it_loc,x
    cmp #LOC_SHELF
    beq shp_take
    +sfx SFX_BAD
    rts
shp_take:                ; into the hand, and to the point it most likely goes to
    ldy #HOT_BENCH
    lda g_benchbusy
    bne shp_pc
    lda it_flags,x
    and #F_UNKNOWN
    bne shp_hot
    lda it_cond,x
    cmp #3
    bcc shp_hot
shp_pc:
    ldy #HOT_PC
shp_hot:
    sty ui_hot
    inx
    stx ui_hand
    +sfx SFX_OK
    jmp hub_init
