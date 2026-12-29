; -----------------------------------------------------------
; ui.asm - the screens' frame: menus, lists, the amount field,
; the title and status rows, and the input of a frame
; -----------------------------------------------------------

HLINE   = $40            ; the horizontal line character

HOLD_FRAMES = 20         ; fire held this long goes back

; ---- the stick's fire: it chooses when released; held, it is the back key instead
; (the return key chooses at once) ----
read_hold:
    lda fire_now
    bne rh_done
    lda joyb
    and #JOY_FIRE
    beq rh_up
    lda joynew
    and #JOY_FIRE
    bne rh_press
    lda firehold
    beq rh_done
    inc firehold
    cmp #HOLD_FRAMES
    bcc rh_done
    lda #0
    sta firehold
    lda #KEY_BACK
    sta key
    rts
rh_press:
    lda #1
    sta firehold
    lda joynew
    and #$ff - JOY_FIRE
    sta joynew
    rts
rh_up:
    lda firehold
    beq rh_done
    lda #0
    sta firehold
    lda joynew
    ora #JOY_FIRE
    sta joynew
rh_done:
    rts

; ---- the directions repeat while held: joyrep = joynew + the repeats ----
read_repeat:
    jsr bar_flash
    jsr read_hold
    lda joyb
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    bne rr_held
    lda #0
    sta reptimer
    lda joynew
    sta joyrep
    rts
rr_held:
    lda joynew
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    beq rr_wait
    lda #18              ; the first repeat after 18 frames
    sta reptimer
    lda joynew
    sta joyrep
    rts
rr_wait:
    dec reptimer
    bne rr_none
    lda #4
    sta reptimer
    lda joynew
    ora joyb
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    sta joyrep
    lda joynew
    and #JOY_FIRE
    ora joyrep
    sta joyrep
    rts
rr_none:
    lda joynew
    sta joyrep
    rts

; ============================================================
; the frame of a screen: title row 0, a line on row 1, status row 24
; ============================================================

; ---- +screen: place, title follow the jsr ----
scr_open:
    jsr inline_args
    ldy #1
    lda (inlptr),y
    sta ui_place
    iny
    lda (inlptr),y
    sta txtlo
    iny
    lda (inlptr),y
    sta txthi
    jsr inline_skip
    jsr text_of
    lda txtlo
    sta ptr4
    lda txthi
    sta ptr4+1
    lda #0
    sta scr_pic
    jsr win_off
    jsr text_mode
    jsr clear_screen
    jsr menu_reset
    ldx #1
    jsr line_row
    lda in_year
    bne so_year
    sta ui_cashflash     ; before and after a year: the title alone
    +at 0, 1
    +ink WHITE
    jmp so_title
so_year:
    jsr bar_draw
    jsr status_row
    lda #2
    sta ui_titleend
    ldy #0
    lda (ptr4),y
    beq so_done
    jsr title_more
    jsr so_title
title_close:             ; the space after the title
    lda pcol
    sta ui_titleend
    jsr print_blank
    lda win_top
    beq so_done
    jmp win_tint
so_title:
    lda ptr4
    ldx ptr4+1
    jmp print_z
so_done:
    rts

; ---- the cursor to the title's end, to add to it; title_close ends it ----
title_more:
    lda title_row
    sta prow
    lda ui_titleend
    sta pcol
    lda #YELLOW
    ldx win_top
    beq tmo_ink
    lda win_ink
tmo_ink:
    sta pcolor
    jmp print_blank

; ============================================================
; the top bar, row 0: the place, the cash, the date
; ============================================================
CASH_END    = 27         ; the cash's last column
CASH_WIDTH  = 8
FLASH_TIME  = 48         ; frames
DATE_COL    = 29         ; the longest date, "sat 14 mar", ends in column 38
DATE_END    = DATE_COL + 10

bar_draw:
    +ink WHITE
    ldx #0
    ldy #1
    jsr clear_rows
    +at 0, 1
    ldx ui_place
    +prtab tx_place_lo, tx_place_hi
    lda #DATE_COL
    sta pcol
    +ink LGREY
    jsr print_date
    lda pcol
    cmp #DATE_END
    beq bar_cash         ; a day of one digit: one column to the right
    +at 0, DATE_COL
    lda #$20
    jsr print_ch
    jsr print_date
bar_cash:
    sec                  ; more or less than the bar showed?
    lda g_cash
    sbc ui_cashseen
    sta tmp1
    lda g_cash+1
    sbc ui_cashseen+1
    sta tmp2
    lda g_cash+2
    sbc ui_cashseen+2
    tax
    ora tmp1
    ora tmp2
    beq bc_print
    lda #LGREEN
    cpx #$80
    bcc bc_ink
    lda #LRED
bc_ink:
    sta ui_cashink
    lda #FLASH_TIME
    sta ui_cashflash
    jsr cash_seen
bc_print:
    jsr cash_ink
    sta pcolor
    lda g_cash+2
    bmi bc_neg
    sta num+2
    lda g_cash+1
    sta num+1
    lda g_cash
    sta num
    jmp bc_digits
bc_neg:
    sec
    lda #0
    sbc g_cash
    sta num
    lda #0
    sbc g_cash+1
    sta num+1
    lda #0
    sbc g_cash+2
    sta num+2
bc_digits:
    jsr to_dec
    sta tmp3             ; the digits
    lda #0
    sta prow
    lda #CASH_END
    sec
    sbc tmp3
    sta pcol
    bit g_cash+2
    bpl bc_dollar
    dec pcol
    lda #$2d             ; '-'
    jsr print_ch
bc_dollar:
    lda #$24             ; '$'
    jsr print_ch
    ldx tmp3
    jmp print_digits

; ---- the bar knows the cash ----
cash_seen:
    lda g_cash
    sta ui_cashseen
    lda g_cash+1
    sta ui_cashseen+1
    lda g_cash+2
    sta ui_cashseen+2
    rts

; ---- A = the cash's colour at rest ----
cash_ink:
    lda #LGREEN
    bit g_cash+2
    bpl ci_done
    lda #LRED
ci_done:
    rts

; ---- a frame of the flash ----
bar_flash:
    lda ui_cashflash
    beq bf_done
    dec ui_cashflash
    beq bf_rest
    and #8
    beq bf_white
    lda ui_cashink
    bne bf_put
bf_white:
    lda #WHITE
    bne bf_put
bf_rest:
    jsr cash_ink
bf_put:
    ldy #CASH_WIDTH - 1
bf_loop:
    sta COLRAM + CASH_END + 1 - CASH_WIDTH,y
    dey
    bpl bf_loop
bf_done:
    rts

; ---- the text mode for the whole screen (the hub's split off) ----
text_mode:
    lda #0
    sta firehold         ; a press the old screen saw does not choose on the new one
    sta fire_now
    jsr picture_off
    +text_mode_done

; ---- the bottom bar, row 24: space, reputation, grails ----
status_row:
    lda in_year
    beq sr_done
    ldx #23
    jsr line_row
    +ink LGREY
    ldx #24
    ldy #25
    jsr clear_rows
    +say 24, 1, LGREY, txt_space
    +ink WHITE
    jsr print_space
    +sayc LGREY, txt_rep
    +ink YELLOW
    jsr print_rep
    +sayc LGREY, txt_status_grails
    +ink WHITE
    jmp print_grails
sr_done:
    rts

; ---- a line on row X ----
line_row:
    lda #DIM
    sta pcolor
    lda #HLINE
    jmp hline

; ============================================================
; menus: entries at row, col; the cursor sits two columns left
; ============================================================
menu_reset:
    lda #0
    sta menu_count
    sta menu_sel
    sta adjvec+1
    sta backvec+1
    sta selvec+1
    sta cm_rows
    jmp bar_forget

; ---- add an entry: A = row, X = col, tmp6 = handler lo, Y = handler hi ----
menu_add:
    stx tmp5
    ldx menu_count
    sta menu_row,x
    lda tmp5
    sta menu_col,x
    lda tmp6
    sta menu_lo,x
    tya
    sta menu_hi,x
    inc menu_count
    rts

; ---- +opt: row, col, handler, text follow the jsr ----
menu_opt:
    jsr inline_args
    ldy #1
    ldx menu_count
    lda (inlptr),y
    sta menu_row,x
    sta prow
    iny
    lda (inlptr),y
    sta menu_col,x
    sta pcol
    iny
    lda (inlptr),y
    sta menu_lo,x
    iny
    lda (inlptr),y
    sta menu_hi,x
    iny
    lda (inlptr),y
    sta txtlo
    iny
    lda (inlptr),y
    sta txthi
    inc menu_count
    jsr inline_skip
    jmp print_place

; ---- "back" does what the entry added last does ----
menu_back:
    ldx menu_count
    lda menu_lo-1,x
    sta backvec
    lda menu_hi-1,x
    sta backvec+1
    rts

; ---- the bar over the selected entry, up to the next one in its row ----
menu_draw:
    lda cm_rows
    beq md2_rows
    jmp center_draw
md2_rows:
    jsr bar_off
    ldx menu_sel
    cpx menu_count
    bcs md2_done
    lda menu_row,x
    sta tmp3
    ldy #BAR_END
    ldx menu_count
    dex
md2_find:
    lda menu_row,x
    cmp tmp3
    bne md2_fnext
    stx tmp4
    lda menu_col,x
    ldx menu_sel
    cmp menu_col,x
    beq md2_fback
    bcc md2_fback
    sbc #3
    tay
    bne md2_bar
md2_fback:
    ldx tmp4
md2_fnext:
    dex
    bpl md2_find
md2_bar:
    ldx menu_sel
    lda menu_col,x
    tax
    dex
    lda tmp3
    jmp bar_on
md2_done:
    rts

; ---- a menu's frame: move, adjust, choose, go back ----
menu_update:
    lda menu_count
    beq mu_keys
    lda joyrep
    and #JOY_UP
    bne mu_prev
    lda joyrep
    and #JOY_DOWN
    bne mu_next
    lda adjvec+1
    bne mu_adjust
    lda joyrep
    and #JOY_LEFT
    bne mu_prev
    lda joyrep
    and #JOY_RIGHT
    bne mu_next
    jmp mu_fire
mu_adjust:
    lda joyrep
    and #JOY_LEFT
    beq mu_right
    lda #$ff
    jmp mu_adj
mu_right:
    lda joyrep
    and #JOY_RIGHT
    beq mu_fire
    lda #1
mu_adj:
    jsr mu_calladj
    jmp mu_fire
mu_prev:
    lda menu_sel
    bne mu_dec
    lda menu_count
    sta menu_sel
mu_dec:
    dec menu_sel
    jmp mu_moved
mu_next:
    inc menu_sel
    lda menu_sel
    cmp menu_count
    bcc mu_moved
    lda #0
    sta menu_sel
mu_moved:
    +sfx SFX_MOVE
    jsr menu_draw
    lda selvec+1
    beq mu_fire
    jsr mu_callsel
mu_fire:
    lda joynew
    and #JOY_FIRE
    beq mu_keys
    ldx menu_sel
    lda menu_lo,x
    sta ptr4
    lda menu_hi,x
    sta ptr4+1
    jmp (ptr4)
mu_keys:
    lda key
    cmp #KEY_BACK
    bne mu_done
    lda backvec+1
    beq mu_done
    jmp (backvec)
mu_done:
    rts
mu_calladj:
    jmp (adjvec)
mu_callsel:
    jmp (selvec)

; ---- start a menu screen: draw the cursor, run the menu each frame ----
menu_start:
    jsr pic_pending
    jsr menu_draw
    lda selvec+1
    beq ms_go
    jsr mu_callsel
ms_go:
    +setupd menu_update
    rts

; ============================================================
; the amount field: ui_amount, shown at amt_row / amt_col
; ============================================================
amount_adjust:
    sta tmp5             ; +1 / -1
    jsr amount_step
    lda tmp5
    bmi aa_down
    lda ui_amount
    clc
    adc w_lo
    sta ui_amount
    lda ui_amount+1
    adc #0
    sta ui_amount+1
    cmp #>30000
    bcc aa_draw
    lda #<30000
    sta ui_amount
    lda #>30000
    sta ui_amount+1
    jmp aa_draw
aa_down:
    lda ui_amount
    sec
    sbc w_lo
    sta ui_amount
    lda ui_amount+1
    sbc #0
    sta ui_amount+1
    bcs aa_min
    lda #0
    sta ui_amount
    sta ui_amount+1
aa_min:
    lda ui_amount+1
    bne aa_draw
    lda ui_amount
    bne aa_draw
    lda amt_min
    sta ui_amount
aa_draw:
    +sfx SFX_MOVE
    jsr amount_draw
    lda amtvec+1
    beq aa_done
    jmp (amtvec)
aa_done:
    rts

; ---- w_lo = the step: 1 under 20, 5 under 200, 10 under 1000, else 50 ----
amount_step:
    lda ui_amount+1
    bne as_big
    lda ui_amount
    cmp #20
    bcs as_5
    lda #1
    bne as_set
as_5:
    cmp #200
    bcs as_10
    lda #5
    bne as_set
as_big:
    cmp #>1000
    bcc as_10
    bne as_50
    lda ui_amount
    cmp #<1000
    bcc as_10
as_50:
    lda #50
    bne as_set
as_10:
    lda #10
as_set:
    sta w_lo
    rts

amount_draw:
    lda amt_row
    sta prow
    lda amt_col
    sta pcol
    +ink WHITE
    lda #$1b             ; '['
    jsr print_ch
    lda ui_amount
    sta v_lo
    lda ui_amount+1
    sta v_hi
    lda #6
    jsr print_v_r
    lda #$20
    jsr print_ch
    lda #$1d             ; ']'
    jmp print_ch

; ---- an amount field at row A, col X, starting at v, at least amt_min ----
amount_open:
    sta amt_row
    stx amt_col
    lda v_lo
    sta ui_amount
    lda v_hi
    sta ui_amount+1
    lda #<amount_adjust
    sta adjvec
    lda #>amount_adjust
    sta adjvec+1
    lda #0
    sta amtvec+1
    jmp amount_draw

; ============================================================
; item lines and small pieces of text
; ============================================================

; ---- the condition of flags A / cond X: "???" when unknown ----
print_cond:
    and #F_UNKNOWN
    beq pc_known
    +prc txt_unknown
    rts
pc_known:
    +prtab tx_cond_lo, tx_cond_hi
    rts

; ---- stars for the reputation ----
print_rep:
    ldx g_rep
    beq pr_none
pr_loop:
    stx tmp4
    lda #$2a             ; '*'
    jsr print_ch
    ldx tmp4
    dex
    bne pr_loop
    rts
pr_none:
    lda #$2d
    jmp print_ch

; ---- "18/24" ----
print_space:
    jsr space_used
    jsr print_a
    lda #$2f
    jsr print_ch
    lda g_cap
    jmp print_a

; ---- "2/5" ----
print_grails:
    jsr grails_owned
    jsr print_a
    lda #$2f
    jsr print_ch
    lda g_ngrails
    jmp print_a

; ---- the last three family events: "ok ok --" (oldest first) ----
print_hist:
    lda #4
    sta tmp3
ph2_loop:
    lda g_hist
    and tmp3
    beq ph2_miss
    +sayc LGREEN, txt_ok
    jmp ph2_next
ph2_miss:
    +sayc LRED, txt_miss
ph2_next:
    lsr tmp3
    bne ph2_loop
    +ink LGREY
    rts

; ---- consent: "yes" / "no" ----
print_consent:
    jsr consent
    bcc pcs_no
    +sayc LGREEN, txt_yes
    rts
pcs_no:
    +sayc LRED, txt_no
    rts

; ---- the day of event X of the queue into g_day's place for print_date (keeps g_day) ----
print_evdate:
    lda g_day
    pha
    lda g_day+1
    pha
    lda ev_day_lo,x
    sta g_day
    lda ev_day_hi,x
    sta g_day+1
    jsr print_date
    pla
    sta g_day+1
    pla
    sta g_day
    rts

; ---- carry set when queue event X is one the player knows about ----
ev_visible:
    lda ev_type,x
    cmp #EV_TRADE
    beq evv_no
    cmp #EV_NEWS
    beq evv_no
    cmp #EV_GRAILAUC
    beq evv_no
    cmp #EV_EXPO
    beq evv_yes
    cmp #EV_MONTH
    beq evv_no
evv_yes:
    sec
    rts
evv_no:
    clc
    rts

; ---- the text of queue event X ----
print_event:
    lda ev_type,x
    sta e_type
    lda ev_a,x
    sta e_a
    lda ev_b,x
    sta e_b
; ---- the text of the event e_type / e_a / e_b ----
print_evt:
    lda e_type
    asl
    tay
    lda evtext,y
    sta txtlo
    lda evtext+1,y
    sta txthi
    jsr print_place
    lda e_type
    cmp #EV_MARKET
    bne pev_expo
    lda e_b
    beq pev_done
    +prc txt_rumour
    rts
pev_expo:
    cmp #EV_EXPO
    bne pev_item
    ldx e_a
    +prtab tx_expo_lo, tx_expo_hi
    rts
pev_item:
    cmp #EV_AUCEND
    bne pev_sale
    ldy e_a
    lda li_type,y
    jmp print_item
pev_sale:
    cmp #EV_SALEEND
    beq pev_own
    cmp #EV_BENCH
    bne pev_fam
pev_own:
    ldy e_a
    lda it_type,y
    jmp print_item
pev_fam:
    cmp #EV_FAMILY
    bne pev_work
    ldx e_a
    +prtab tx_fam_lo, tx_fam_hi
    rts
pev_work:
    cmp #EV_WORK
    bne pev_done
    ldx e_a
    +prtab tx_work_lo, tx_work_hi
pev_done:
    rts

evtext:
    !word txt_ev_none, txt_ev_month, txt_ev_market, txt_ev_expo, txt_ev_auc, txt_ev_sale
    !word txt_ev_bench, txt_ev_none, txt_ev_none, txt_ev_none, txt_ev_none, txt_ev_none
    !word txt_ev_end

; ---- carry set when queue event X clashes with the one after it ----
ev_clash:
    stx ecl_x
    lda ev_type,x
    pha
    lda ev_a,x
    tax
    pla
    jsr is_presence
    bcc ecl_no
    ldx ecl_x
    inx
    cpx g_evcount
    bcs ecl_no
    lda ev_day_lo,x
    ldy ecl_x
    cmp ev_day_lo,y
    bne ecl_no
    lda ev_day_hi,x
    cmp ev_day_hi,y
    bne ecl_no
    lda ev_type,x
    pha
    lda ev_a,x
    tax
    pla
    jsr is_presence
    ldx ecl_x
    rts
ecl_no:
    ldx ecl_x
    clc
    rts

; ---- the next A visible events from row X on: "sat 19 jun  flea market" ----
print_upcoming:
    sta ui_count
    stx ui_top
    ldx #0
pu2_loop:
    cpx g_evcount
    bcs pu2_done
    lda ui_count
    beq pu2_done
    jsr ev_visible
    bcc pu2_next
    lda ui_upcoming
    beq pu2_take
    lda ev_type,x
    eor #EV_FAMILY
    beq pu2_family
    lda #UPCOMING_FAMILY XOR UPCOMING_OTHERS
pu2_family:              ; 0 a day of the family, else another
    eor ui_upcoming
    cmp #UPCOMING_FAMILY
    bne pu2_next
pu2_take:
    stx ui_sel
    lda ui_top
    sta prow
    lda #1
    sta pcol
    +ink LGREY
    jsr print_evdate
    lda #12
    sta pcol
    +ink WHITE
    ldx ui_sel
    jsr ev_clash
    bcc pu2_text
    +ink YELLOW
    lda #$21             ; '!'
    jsr print_ch
    lda #$20
    jsr print_ch
pu2_text:
    ldx ui_sel
    jsr print_event
    inc ui_top
    dec ui_count
    ldx ui_sel
pu2_next:
    inx
    bne pu2_loop
pu2_done:
    rts

; ============================================================
; lists: ui_count entries of ui_list, list_rows of them shown
; from row list_row0, the bar over one of them
; ============================================================

; ---- the shelf items (loc A, or all owned when A = $ff) into ui_list ----
collect_items:
    sta tmp3
    ldx #0
    ldy #0
ci_loop:
    lda it_loc,x
    beq ci_next
    lda tmp3
    cmp #$ff
    beq ci_take
    cmp it_loc,x
    bne ci_next
ci_take:
    txa
    sta ui_list,y
    iny
ci_next:
    inx
    cpx #MAX_ITEMS
    bne ci_loop
    sty ui_count
    rts

; ---- start a list: listvec, pickvec, backvec set; list_row0 / list_rows ----
list_start:
    ldy #0
    lda pickvec
    cmp ui_listof
    bne ls_new
    lda pickvec+1
    cmp ui_listof+1
    bne ls_new
    ldy ui_listsel       ; the same list again: where it was left
    cpy ui_count
    bcc ls_new
    ldy ui_count
    beq ls_new
    dey
ls_new:
    lda list_rows
    bne ls_sized
    lda win_last         ; all of the window but its last row
    sec
    sbc list_row0
    sta list_rows
ls_sized:
    sty ui_sel
    sty ui_listsel
    lda pickvec
    sta ui_listof
    lda pickvec+1
    sta ui_listof+1
    ldx #0
    tya                  ; the last row at most
    sec
    sbc list_rows
    bcc ls_top
    tax
    inx
ls_top:
    stx ui_top
    jsr list_draw
    lda selvec+1
    beq ls_go
    jsr mu_callsel
ls_go:
    +setupd list_update
    rts

list_draw:
    jsr bar_forget       ; its row is drawn anew
    ldx list_row0
    lda list_row0
    clc
    adc list_rows
    tay
    +ink LGREY
    jsr clear_rows
    lda ui_count
    bne ld_some
    lda list_row0
    sta prow
    lda #2
    sta pcol
    +sayc DIM, txt_nothing
    rts
ld_some:
    lda #0
    sta ui_i
ld_loop:
    lda ui_top
    clc
    adc ui_i
    cmp ui_count
    bcs ld_end
    sta ui_j
    lda list_row0
    clc
    adc ui_i
    tax
    lda ui_j
    jsr ld_call
    inc ui_i
    lda ui_i
    cmp list_rows
    bne ld_loop
ld_end:
    lda list_row0        ; the wall at the last row, or "more"
    clc
    adc list_rows
    sec
    sbc #1
    sta prow
    lda #38
    sta pcol
    +ink YELLOW
    lda ui_count
    sec
    sbc ui_top
    cmp list_rows
    beq ld_wall
    bcc ld_wall
    lda #$2b             ; '+'
    bne ld_mark
ld_wall:
    lda win_ink
    sta pcolor
    lda #$20
    ldx win_top
    beq ld_mark
    lda #WALL_RIGHT
ld_mark:
    jsr print_ch
    lda ui_sel
    sec
    sbc ui_top
    clc
    adc list_row0
    ldx #1
    ldy #BAR_END
    jmp bar_on
ld_call:
    sta tmp1
    stx prow
    lda #2
    sta pcol
    +ink LGREY
    lda tmp1
    jmp (listvec)

list_update:
    lda ui_count
    bne lu_some
    lda joynew
    and #JOY_FIRE
    bne lu_goback
    beq lu_keys
lu_some:
    lda joyrep
    and #JOY_UP | JOY_LEFT
    beq lu_down
    lda ui_sel
    beq lu_fire
    dec ui_sel
    lda ui_sel
    cmp ui_top
    bcs lu_moved
    sta ui_top
    jmp lu_moved
lu_down:
    lda joyrep
    and #JOY_DOWN | JOY_RIGHT
    beq lu_fire
    lda ui_sel
    clc
    adc #1
    cmp ui_count
    bcs lu_fire
    sta ui_sel
    sec
    sbc ui_top
    cmp list_rows
    bcc lu_moved
    inc ui_top
lu_moved:
    +sfx SFX_MOVE
    jsr list_draw
    lda selvec+1
    beq lu_fire
    jsr mu_callsel
lu_fire:
    lda joynew
    and #JOY_FIRE
    beq lu_keys
    lda ui_sel
    sta ui_listsel
    jmp (pickvec)
lu_keys:
    lda key
    cmp #KEY_BACK
    bne lu_done
lu_goback:
    jmp (backvec)
lu_done:
    rts

; ---- a standard item line: name (col 2), cond (col 21), A = list index ----
item_line:
    tax
    lda ui_list,x
    sta it
    tax
    lda it_type,x
    jsr print_item
    lda #20
    sta pcol
    ldx it
    lda it_cond,x
    pha
    lda it_flags,x
    tay
    pla
    tax
    tya
    jsr print_cond
    ldx it
    lda it_flags,x
    and #F_KNOWNFAKE
    beq il_box
    +ink LRED
    lda #26
    sta pcol
    +prc txt_fake
    rts
il_box:
    lda it_flags,x
    and #F_BOXED
    beq il_done
    lda #26
    sta pcol
    +sayc CYAN, txt_boxed
il_done:
    rts
