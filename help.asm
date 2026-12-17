; -----------------------------------------------------------
; help.asm - help for a player who does not know what to do:
; the hints (the tip line and the flashing points of the
; garage), grandpa Karl's calls, the small goals' screen, and
; the price marks (a good buy, fair, too dear)
; -----------------------------------------------------------

; ---- the hints, in priority order: one bit each in hint_mask ----
HINT_FAMILY = 1          ; a family day within a week
HINT_WRECK  = 2          ; a machine on the shelf needs the bench (and the bench is free)
HINT_EXPO   = 4          ; an expo within three weeks, no booth yet
HINT_MARKET = 8          ; a flea market within a week, no stand, something good to put on it
HINT_SELL   = 16         ; a good machine on the shelf
HINT_BUY    = 32         ; little on the shelf
NUM_HINTS   = 6

; the garage point each hint lights
hint_point: !byte HOT_CALENDAR, HOT_BENCH, HOT_POSTER, HOT_CAR, HOT_PC, HOT_PC
hint_lo:    !byte <txt_tip0, <txt_tip1, <txt_tip2, <txt_tip3, <txt_tip4, <txt_tip5
hint_hi:    !byte >txt_tip0, >txt_tip1, >txt_tip2, >txt_tip3, >txt_tip4, >txt_tip5

hint_mask:  !byte 0
hint_hot:   !byte 0      ; bit per garage point with something to do
hs_count:   !byte 0      ; items on the shelf
hs_seen:    !byte 0      ; 1 a machine to fix, 2 a good one, 4 a flea market soon
hs_d:       !byte 0

; ---- hint_mask and hint_hot from the state ----
hint_scan:
    lda #0
    sta hint_mask
    sta hint_hot
    sta hs_count
    sta hs_seen
    ldx #MAX_ITEMS-1
hs_item:
    lda it_loc,x
    cmp #LOC_SHELF
    bne hs_inext
    inc hs_count
    lda it_flags,x
    and #F_UNKNOWN
    bne hs_wreck
    lda it_cond,x
    cmp #3
    bcc hs_wreck
    lda it_type,x        ; good: not a grail, not a known fake
    cmp #NUM_COMMON
    bcs hs_inext
    lda it_flags,x
    and #F_KNOWNFAKE
    bne hs_inext
    lda #2
    bne hs_mark
hs_wreck:
    lda #1
hs_mark:
    ora hs_seen
    sta hs_seen
hs_inext:
    dex
    bpl hs_item
    ldx #0               ; the calendar: three weeks ahead
hs_ev:
    cpx g_evcount
    bcs hs_evdone
    lda ev_day_lo,x
    sec
    sbc g_day
    sta hs_d
    lda ev_day_hi,x
    sbc g_day+1
    bne hs_evdone
    lda hs_d
    cmp #22
    bcs hs_evdone
    lda ev_type,x
    cmp #EV_EXPO
    bne hs_e1
    ldy ev_a,x
    lda g_expobooked,y
    bne hs_enext
    lda hs_count
    beq hs_enext
    lda #HINT_EXPO
    bne hs_eset
hs_e1:
    ldy hs_d
    cpy #8
    bcs hs_enext
    cmp #EV_MARKET
    bne hs_e2
    lda #4
    ora hs_seen
    sta hs_seen
    bne hs_enext
hs_e2:
    cmp #EV_FAMILY
    bne hs_enext
    ldy ev_a,x
    lda fam_kind,y
    bne hs_enext         ; only the days to be there
    lda #HINT_FAMILY
hs_eset:
    ora hint_mask
    sta hint_mask
hs_enext:
    inx
    bne hs_ev
hs_evdone:
    lda hs_seen
    and #1
    beq hs_nowreck
    lda g_benchbusy
    bne hs_nowreck
    lda #HINT_WRECK
    jsr hs_or
hs_nowreck:
    lda hs_seen
    and #6
    cmp #6
    bne hs_nomarket
    lda g_stand
    bne hs_nomarket
    lda #HINT_MARKET
    jsr hs_or
hs_nomarket:
    lda hs_seen
    and #2
    beq hs_nosell
    lda #HINT_SELL
    jsr hs_or
hs_nosell:
    lda hs_count
    cmp #2
    bcs hs_points
    lda #HINT_BUY
    jsr hs_or
hs_points:
    ldx #NUM_HINTS-1
hs_pt:
    lda hint_mask
    and bitmask,x
    beq hs_ptnext
    ldy hint_point,x
    lda bitmask,y
    ora hint_hot
    sta hint_hot
hs_ptnext:
    dex
    bpl hs_pt
    rts
hs_or:
    ora hint_mask
    sta hint_mask
    rts

; ---- the tip line, row 22: the first hint, else the next small goal ----
hub_tip:
    +at 22, 1
    +ink YELLOW
    lda #$3e
    jsr print_ch
    lda #$20
    jsr print_ch
    +ink LGREEN
    ldx #0
ht_hint:
    lda hint_mask
    and bitmask,x
    bne ht_print
    inx
    cpx #NUM_HINTS
    bne ht_hint
    ldx #0
ht_goal:
    lda g_goals
    and bitmask,x
    beq ht_goalprint
    inx
    cpx #NUM_GOALS
    bne ht_goal
    +prc txt_tip_next
    rts
ht_goalprint:
    stx ui_i
    +prc txt_tip_goal
    ldx ui_i
    +prtab goal_lo, goal_hi
    rts
ht_print:
    +prtab hint_lo, hint_hi
    rts

; ---- the points with something to do, lit (A = 1) or as drawn (A = 0); not the selected one ----
hub_attention:
    sta tmp5
    ldx #NUM_HOT-1
ha_loop:
    cpx ui_hot
    beq ha_next
    lda hint_hot
    and bitmask,x
    beq ha_next
    stx hl_pt
    stx tmp6
    lda tmp5
    jsr hub_light_pt
    ldx tmp6
ha_next:
    dex
    bpl ha_loop
    rts

; ============================================================
; grandpa Karl calls: a word of advice the first time it fits
; (once a session each, at most one a day)
; ============================================================
NUM_KARL = 5
; the hint each call waits for (0: the first visit of the garage)
karl_when:  !byte 0, HINT_WRECK, HINT_SELL, HINT_FAMILY, HINT_EXPO
karl_lo:    !byte <txt_karl0, <txt_karl1, <txt_karl2, <txt_karl3, <txt_karl4
karl_hi:    !byte >txt_karl0, >txt_karl1, >txt_karl2, >txt_karl3, >txt_karl4
karl_seen:  !byte 0
karl_day:   !word $ffff

; ---- carry set and X the call when Karl has something to say ----
karl_pick:
    lda g_day
    cmp karl_day
    bne kp_go
    lda g_day+1
    cmp karl_day+1
    beq kp_no
kp_go:
    ldx #0
kp_loop:
    lda karl_seen
    and bitmask,x
    bne kp_next
    lda karl_when,x
    beq kp_yes
    and hint_mask
    bne kp_yes
kp_next:
    inx
    cpx #NUM_KARL
    bne kp_loop
kp_no:
    clc
    rts
kp_yes:
    lda karl_seen
    ora bitmask,x
    sta karl_seen
    lda g_day
    sta karl_day
    lda g_day+1
    sta karl_day+1
    sec
    rts

karl_screen:
    stx ui_i
    lda #<txt_t_karl
    ldx #>txt_t_karl
    jsr scr_begin
    +setpic PIC_PHONE, 12
    +sfx SFX_FAMILY
    +at 3, 3
    +ink WHITE
    +prc txt_karl_calls
    +at 5, 3
    +ink LBLUE
    ldx ui_i
    lda karl_lo,x
    pha
    lda karl_hi,x
    tax
    pla
    jsr print_para
    jmp ok_menu

; ---- print A/X: $ff starts the next row at the same column ----
print_para:
    sta txtlo
    stx txthi
    lda pcol
    sta pp_col
    ldy #0
pp_loop:
    lda (txtlo),y
    beq pp_done
    cmp #$ff
    bne pp_ch
    inc prow
    lda pp_col
    sta pcol
    jmp pp_next
pp_ch:
    sty pp_y
    jsr print_ch
    ldy pp_y
pp_next:
    iny
    bne pp_loop
pp_done:
    rts
pp_col: !byte 0
pp_y:   !byte 0

; ============================================================
; the small goals
; ============================================================
goal_lo: !byte <txt_goal0, <txt_goal1, <txt_goal2, <txt_goal3, <txt_goal4
goal_hi: !byte >txt_goal0, >txt_goal1, >txt_goal2, >txt_goal3, >txt_goal4

; ---- a goal reached since the player last saw the garage ----
goal_screen:
    lda g_goals
    eor ui_goalsseen
    sta gs_new           ; the new ones
    lda g_goals
    sta ui_goalsseen
    lda #<txt_t_goals
    ldx #>txt_t_goals
    jsr scr_begin
    +sfx SFX_CASH
    +at 3, 3
    +ink YELLOW
    +prc txt_gl_head
    lda #0
    sta ui_i
gs_loop:
    lda ui_i
    clc
    adc #5
    sta prow
    lda #3
    sta pcol
    ldx ui_i
    lda gs_new
    and bitmask,x
    beq gs_old
    +ink LGREEN
    +prc txt_gl_new
    jmp gs_name
gs_old:
    lda g_goals
    and bitmask,x
    beq gs_open
    +ink WHITE
    +prc txt_gl_done
    jmp gs_name
gs_open:
    +ink DGREY
    +prc txt_gl_open
gs_name:
    ldx ui_i
    +prtab goal_lo, goal_hi
    inc ui_i
    lda ui_i
    cmp #NUM_GOALS
    bne gs_loop
    +at 11, 3
    +ink LGREY
    lda #<txt_gl_note
    ldx #>txt_gl_note
    jsr print_para
    jmp ok_menu
gs_new: !byte 0

; ============================================================
; the price marks: an ask against the estimate
; ============================================================
verdict_ink: !byte LGREEN, YELLOW, LRED
verdict_lo:  !byte <txt_vd_good, <txt_vd_fair, <txt_vd_dear
verdict_hi:  !byte >txt_vd_good, >txt_vd_fair, >txt_vd_dear
vd_a: !word 0
vd_b: !word 0

; ---- v the estimate, w the price: A = 0 a good buy (at most 3/4), 1 fair (at most the
; estimate), 2 too dear ----
verdict:
    lda v_lo
    sta vd_a
    lda v_hi
    sta vd_a+1
    asl vd_a
    rol vd_a+1
    lda vd_a
    clc
    adc v_lo
    sta vd_a
    lda vd_a+1
    adc v_hi
    sta vd_a+1           ; estimate * 3
    lda w_lo
    sta vd_b
    lda w_hi
    sta vd_b+1
    asl vd_b
    rol vd_b+1
    asl vd_b
    rol vd_b+1           ; price * 4
    lda vd_a+1
    cmp vd_b+1
    bcc vd_notgood
    bne vd_good
    lda vd_a
    cmp vd_b
    bcc vd_notgood
vd_good:
    lda #0
    rts
vd_notgood:
    lda v_hi
    cmp w_hi
    bcc vd_dear
    bne vd_fair
    lda v_lo
    cmp w_lo
    bcc vd_dear
vd_fair:
    lda #1
    rts
vd_dear:
    lda #2
    rts

; ---- A = the verdict on the ask of stall item X ----
stall_verdict:
    stx sv_x
    lda st_type,x
    sta q_t
    lda st_cond,x
    sta q_c
    lda st_flags,x
    sta q_f
    jsr estimate
    ldx sv_x
    lda st_ask_lo,x
    sta w_lo
    lda st_ask_hi,x
    sta w_hi
    jmp verdict

; ---- the ink of stall item ui_i's ask (X = ui_i after) ----
stall_ink:
    ldx ui_i
    jsr stall_verdict
    tay
    lda verdict_ink,y
    sta pcolor
    ldx ui_i
    rts

; ---- A = the verdict on listing menu_sel's start price ----
listing_verdict:
    ldx menu_sel
    jsr q_listing
    jsr estimate
    ldx menu_sel
    lda li_start_lo,x
    sta w_lo
    lda li_start_hi,x
    sta w_hi
    jmp verdict

; ---- "  a good buy" in its colour, for verdict A ----
print_verdict:
    tax
    lda verdict_ink,x
    sta pcolor
    stx sv_x
    lda #$20
    jsr print_ch
    ldx sv_x
    +prtab verdict_lo, verdict_hi
    rts
sv_x: !byte 0
