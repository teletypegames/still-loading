; -----------------------------------------------------------
; center.asm - a menu of one column in the middle of the screen:
; the main menu, the choice of the language. With more entries
; than rows it scrolls, an arrow above and below shows that
; there are more
; -----------------------------------------------------------

CM_LEFT  = 10            ; the bar's columns
CM_RIGHT = 29
CM_ARROW = 19

cm_rows: !byte 0         ; the entries it shows at once; 0: the menu is not of this kind
cm_row0: !byte 0         ; its first row; the arrows' rows are the one above it and the one below its last
cm_top:  !byte 0         ; the entry in the first row
cm_at:   !byte 0         ; the entry being drawn
cm_ink:  !byte 0
cm_text: !word 0
cm_col:  !fill 16, 0     ; the column each entry's text starts in

; ---- an entry; its text's place lies where the other menus keep the row and the column ----
!macro centeropt .handler, .txt {
    jsr center_opt
    !word .handler, .txt
}
center_opt:
    jsr inline_args
    ldx menu_count
    ldy #1
    lda (inlptr),y
    sta menu_lo,x
    iny
    lda (inlptr),y
    sta menu_hi,x
    iny
    lda (inlptr),y
    sta menu_row,x
    iny
    lda (inlptr),y
    sta menu_col,x
    inc menu_count
    jsr inline_skip
    rts

; ---- the whole menu, after its entries: A = its first row, X = its rows, menu_sel is set ----
center_open:
    sta cm_row0
    stx cm_rows
    ldx #0
cop_entry:
    stx cm_at
    jsr center_measure
    ldx cm_at
    inx
    cpx menu_count
    bne cop_entry
    lda #0
    sta cm_top
    jsr center_scroll
    jmp center_rows

; ---- cm_col of entry cm_at: printed once unseen, two rows below the menu ----
center_measure:
    jsr cm_unseen
    adc cm_rows          ; carry clear
    adc #1
    sta prow
    jsr center_text
    jsr center_column
    ldx cm_at
    sta cm_col,x
    rts
cm_unseen:
    +ink BLACK
    lda #0
    sta pcol
    lda cm_row0
    clc
    rts

; ---- A = the column that puts what stands in row prow up to pcol in the middle; the row is cleared ----
center_column:
    lda #40
    sec
    sbc pcol
    lsr
    pha
    ldx prow
    ldy prow
    iny
    jsr clear_rows
    pla
    rts

; ---- the text at A (lo) X (hi) in ink Y in the middle of row prow, over what stands there ----
center_say:
    sta cm_text
    stx cm_text+1
    sty cm_ink
    jsr cm_unseen
    jsr cs_print
    jsr center_column
    sta pcol
    lda cm_ink
    sta pcolor
cs_print:
    lda cm_text
    sta txtlo
    lda cm_text+1
    sta txthi
    jmp print_place

; ---- the selected entry has moved (menu_draw comes here): the bar alone, or all rows anew ----
center_draw:
    jsr center_scroll
    bcs center_rows
    jsr bar_off
    jmp center_bar

; ---- cm_top for menu_sel: carry set when it changed ----
center_scroll:
    lda menu_sel
    cmp cm_top
    bcc csc_top          ; above the first row
    sec
    sbc cm_rows
    bcc csc_done
    adc #0               ; carry set: + 1, the first entry that leaves it in the last row
    cmp cm_top
    beq csc_same
    bcc csc_done
csc_top:
    sta cm_top
    sec
    rts
csc_same:
    clc
csc_done:
    rts

; ---- the rows over what stands in them, the arrows, the bar ----
center_rows:
    jsr bar_forget       ; its row is drawn anew
    lda cm_top
    sta cm_at
crw_entry:
    lda cm_at
    cmp menu_count
    bcs crw_arrows
    sec
    sbc cm_top
    cmp cm_rows
    bcs crw_arrows
    adc cm_row0
    sta prow
    +ink LGREY
    lda #CM_LEFT
    sta pcol
    ldx cm_at
    lda cm_col,x
    jsr center_blank
    jsr center_text
    lda #CM_RIGHT + 1
    jsr center_blank
    inc cm_at
    bne crw_entry
crw_arrows:
    +ink YELLOW
    lda cm_top
    beq crw_above        ; A = 0: none
    lda #ARROW_UP
crw_above:
    ldx cm_row0
    dex
    jsr center_arrow
    lda cm_top
    clc
    adc cm_rows
    cmp menu_count
    lda #0
    bcs crw_below
    lda #ARROW_DOWN
crw_below:
    pha
    lda cm_row0
    clc
    adc cm_rows
    tax
    pla
    jsr center_arrow
center_bar:
    lda menu_sel
    sec
    sbc cm_top
    clc
    adc cm_row0
    ldx #CM_LEFT
    ldy #CM_RIGHT
    jmp bar_on

; ---- spaces from pcol up to column A ----
center_blank:
    sta cm_ink
cbl_loop:
    lda pcol
    cmp cm_ink
    bcs cbl_done
    lda #$20
    jsr print_ch
    jmp cbl_loop
cbl_done:
    rts

; ---- the arrow A, of two characters, on row X; A = 0: spaces in its place ----
center_arrow:
    stx prow
    ldx #CM_ARROW
    stx pcol
    cmp #0
    bne car_draw
    lda #CM_ARROW + 2
    bne center_blank
car_draw:
    pha
    jsr print_ch
    pla
    clc
    adc #1
    jmp print_ch

; ---- the text of entry cm_at at the cursor; the year's length has its word behind it ----
center_text:
    ldx cm_at
    lda menu_row,x
    sta txtlo
    lda menu_col,x
    sta txthi
    jsr print_place
    ldx cm_at
    lda menu_lo,x
    cmp #<title_longer
    bne ct_done
    lda menu_hi,x
    cmp #>title_longer
    bne ct_done
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
ct_done:
    rts
