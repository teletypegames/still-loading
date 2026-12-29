; -----------------------------------------------------------
; defs.asm - what both machines share: constants, zero page
; $02-$90, the year's state (from STATE) and the helper macros
; (no bytes)
; -----------------------------------------------------------

HUB_ROW  = 2             ; the garage's picture: its first screen row, and its rows
HUB_ROWS = 15

; ---- the event types (tools/sl/sim/game.go) ----
EV_NONE     = 0
EV_MONTH    = 1
EV_MARKET   = 2
EV_EXPO     = 3
EV_AUCEND   = 4
EV_SALEEND  = 5
EV_BENCH    = 6
EV_TRADE    = 7
EV_NEWS     = 8
EV_FAMILY   = 9
EV_WORK     = 10
EV_GRAILAUC = 11
EV_END      = 12

; ---- pending screens (tools/sl/sim/events.go) ----
PK_NONE      = 0
PK_MONTH     = 1
PK_FORCED    = 2
PK_NEWS      = 3
PK_RUMOUR    = 4
PK_CLASH     = 5
PK_MARKET    = 6
PK_EXPO      = 7
PK_AUCWON    = 8
PK_AUCLAST   = 9
PK_AUCLOST   = 10
PK_SALE      = 11
PK_BENCH     = 12
PK_TRADE     = 13
PK_FAMILY    = 14
PK_FAMILYREQ = 15
PK_OVERTIME  = 16
PK_DEADLINE  = 17
PK_END       = 18

; item flags and places
F_BOXED     = 1
F_UNKNOWN   = 2
F_FAKE      = 4
F_KNOWNFAKE = 8
F_STAND     = 16
F_BARGAIN   = 32
LOC_NONE    = 0
LOC_SHELF   = 1
LOC_BENCH   = 2
LOC_LISTED  = 3
LOC_EXPO    = 4

CAT_MACHINE = 0
CAT_DRIVE   = 1
CAT_MONITOR = 2
CAT_SOFTWARE = 6
MEMBER_SUNSHINE = 1
MEMBER_MIRABELLE = 2
FAM_REQUEST = 1
WORK_DEADLINE = 1
NEWS_TREND  = 0
NEWS_FAKES  = 1
NEWS_MARKET = 2
NEWS_CASH   = 3
STALL_GRANDPA = 0
STALL_BOXLADY = 1
STALL_DEALER  = 2
STALL_CABLE   = 3
JOB_CLEAN = 0
JOB_RECAP = 1
JOB_RETRO = 2
JOB_CHIP  = 3
TRADE_SWAP  = 0
TRADE_SELL  = 1
TRADE_GRAILOFFER = 2

; ---- zero page: $31, $34, $35, $3e and $6d are left to the machine, as is $91 and up ----
ptr1    = $02            ; 2 bytes each
ptr2    = $04
ptr3    = $06
frame   = $08
plen    = $09
scrlo   = $0a
scrhi   = $0b
collo   = $0c
colhi   = $0d
updvec  = $0e
m_a     = $10            ; math: 3-byte operands and result
m_b     = $13
m_r     = $16
m_t     = $19
tmp1    = $1c
tmp2    = $1d
tmp3    = $1e
tmp4    = $1f
tmp5    = $20
tmp6    = $21
rng     = $22            ; the xorshift16 state (2 bytes)
v_lo    = $24            ; a 16-bit value in flight
v_hi    = $25
w_lo    = $26
w_hi    = $27
hash    = $28            ; the self-test's state hash (2 bytes)
prow    = $2a
pcol    = $2b
pcolor  = $2c
txtlo   = $2d            ; prow .. txthi lie in the order of print_say's bytes
txthi   = $2e
fheld   = $2f
joyb    = $30
joyprev = $32
joynew  = $33
adjvec  = $36            ; 2 bytes: left/right on a menu
backvec = $38            ; 2 bytes: the back key
it      = $3a            ; the item index in flight
k_i     = $3b
k_j     = $3c
inlptr  = $3f            ; 2: the bytes after a jsr (print_say, print_tab, menu_opt, list_set)
zt_from = $41            ; print_zt: the place in the text, on the row
zt_to   = $42
q_t     = $43            ; value(): the item's type, condition, flags, fake
q_c     = $44
q_f     = $45
q_fake  = $46
n_day   = $47            ; push(): the new event (day 2 bytes)
n_type  = $49
n_a     = $4a
n_b     = $4b
c_day   = $4c            ; pop(): the current event
c_type  = $4e
c_a     = $4f
c_b     = $50
s_i     = $51            ; loop counters of the rules
s_j     = $52
s_k     = $53
s_n     = $54
s_x     = $55
s_y     = $56
s_z     = $57
x_lo    = $58
x_hi    = $59
ret     = $5a
b_i     = $5b            ; the bot's own
b_j     = $5c
b_k     = $5d
b_pct   = $6e            ; the bot's haggling offer
ui_i    = $5e            ; the screens' own
ui_j    = $5f
seed    = $60            ; 2: the seed of the next year
num     = $62            ; 3: print_dec's number
digits  = $65            ; 8: its digits
key     = $6f            ; the key pressed this frame
joyrep  = $70            ; joynew plus the held directions' repeats
reptimer = $71
selvec  = $72            ; 2: called when a menu's cursor moves
amtvec  = $74            ; 2: called when the amount changes
amt_row = $76
amt_col = $77
amt_min = $78
ptr4    = $79            ; 2
listvec = $7b            ; 2: draws list entry A on row X
pickvec = $7d            ; 2: fire on list entry A
list_row0 = $7f
list_rows = $80
e_type  = $81            ; an event to describe
e_a     = $82
e_b     = $83
drive   = $84            ; the drive the game was loaded from
ecl_x   = $85            ; ev_clash's event
rec_x   = $87            ; the records screen's entry
rl_ptr  = $88            ; pic.asm's pointers
pd_src  = $8a
pd_dict = $8c
pd_dst  = $8e
in_year = $86            ; 1 while a year is played (the status row shows)

!if pcol != prow+1 or pcolor != prow+2 or txtlo != prow+3 or txthi != prow+4 { !error "print_say fills prow .. txthi in one go" }
!if pickvec != listvec+2 or list_row0 != listvec+4 or list_rows != listvec+5 { !error "list_set fills listvec .. list_rows in one go" }

; ---- the state of a year: STATE_END - STATE = $780 bytes, zeroed at the start ----
DIARY_SIZE = 14
UPCOMING_ALL    = 0
UPCOMING_FAMILY = 1
UPCOMING_OTHERS = 2      ; without the family's days
GOAL_SALE  = 1
GOAL_FIX   = 2
GOAL_STAND = 4
GOAL_EXPO  = 8
GOAL_TRADE = 16
NUM_GOALS  = 5
!addr {
g_day       = STATE + $00   ; 2
g_nextmon   = STATE + $02   ; 2
g_cash      = STATE + $04   ; 3, signed
g_rep       = STATE + $07
g_cap       = STATE + $08
g_fakeweeks = STATE + $09
g_hist      = STATE + $0a
g_sunshine      = STATE + $0b
g_mirabelle      = STATE + $0c
g_ngrails   = STATE + $0d
g_contacted = STATE + $0e
g_stand     = STATE + $0f
g_benchbusy = STATE + $10
g_over      = STATE + $11
g_bankrupt  = STATE + $12
g_len       = STATE + $13
g_monthin   = STATE + $14   ; 3
g_monthout  = STATE + $17   ; 3
g_expobooked = STATE + $1a  ; 3
g_evcount   = STATE + $1d
g_goals     = STATE + $1e   ; bit per small goal reached (GOAL_*)
ui_goalsseen = STATE + $1f  ; the goals the player has been told about
g_trend     = STATE + $20   ; 8
g_grails    = STATE + $28   ; 6: item type of each grail of the year
g_seed0     = STATE + $2e   ; 2: the year's seed (records, self-test)

; what a saved year needs beside its state (base/disk.asm)
sv_id       = STATE + $30   ; 2
sv_sum      = STATE + $32   ; 2
sv_rng      = STATE + $34   ; 2
sv_karl     = STATE + $36
sv_npick    = STATE + $37
sv_pick     = STATE + $38   ; 6
ui_grailseen = STATE + $3e  ; bit per grail of the year: the player has seen its screen

it_type     = STATE + $40   ; 40 each
it_cond     = STATE + $68
it_flags    = STATE + $90
it_loc      = STATE + $b8
it_paid_lo  = STATE + $e0
it_paid_hi  = STATE + $108

li_active   = STATE + $130  ; 5 each
li_type     = STATE + $135
li_cond     = STATE + $13a
li_flags    = STATE + $13f
li_start_lo = STATE + $144
li_start_hi = STATE + $149
li_end_lo   = STATE + $14e
li_end_hi   = STATE + $153
li_bid_lo   = STATE + $158
li_bid_hi   = STATE + $15d
li_bot      = STATE + $162
g_edition   = STATE + $167  ; the year's edition: 0 is 2027, as in the saved years of the first versions

ev_day_lo   = STATE + $180  ; 128 each
ev_day_hi   = STATE + $200
ev_type     = STATE + $280
ev_a        = STATE + $300
ev_b        = STATE + $380

; the pending screen
pk          = STATE + $400
pe_day      = STATE + $401  ; 2: the event (and the clash's second one)
pe_type     = STATE + $403
pe_a        = STATE + $404
pe_b        = STATE + $405
pe2_day     = STATE + $406
pe2_type    = STATE + $408
pe2_a       = STATE + $409
pe2_b       = STATE + $40a
p_compromise = STATE + $40b
p_open      = STATE + $40c
p_standsold = STATE + $40d
p_standcash = STATE + $40e  ; 2
p_standback = STATE + $410
p_boxresult = STATE + $411
p_item      = STATE + $412
p_price     = STATE + $413  ; 2
p_rival     = STATE + $415  ; 2
p_old       = STATE + $417
p_new       = STATE + $418
p_fake      = STATE + $419
p_sold      = STATE + $41a
p_refund    = STATE + $41b
p_coll      = STATE + $41c
p_tkind     = STATE + $41d
p_histype   = STATE + $41e
p_hiscond   = STATE + $41f
p_cashdiff  = STATE + $420  ; 2, signed
p_countered = STATE + $422
p_tickets   = STATE + $423  ; 2
p_late      = STATE + $425
p_monthin   = STATE + $426  ; 3
p_monthout  = STATE + $429  ; 3

; the market's stalls: 12 items (stall * 3 + j)
st_type     = STATE + $440
st_cond     = STATE + $44c
st_flags    = STATE + $458
st_ask_lo   = STATE + $464
st_ask_hi   = STATE + $470
st_min_lo   = STATE + $47c
st_min_hi   = STATE + $488
st_rounds   = STATE + $494
st_state    = STATE + $4a0

it_res_lo   = STATE + $4b0  ; 40: an item's reserve on BidBox
it_res_hi   = STATE + $4d8
; ---- a saved year of the first versions is all of the above: $500 bytes; the diary came later ----

; the screens' own
ui_list     = STATE + $500  ; 48: the item indexes a list shows
ui_count    = STATE + $530
ui_top      = STATE + $531
ui_sel      = STATE + $532
ui_amount   = STATE + $533  ; 2
ui_mode     = STATE + $535
ui_hot      = STATE + $536
ui_slot     = STATE + $537
ui_pick     = STATE + $538  ; 6: items picked for the expo
ui_npick    = STATE + $53e
ui_flash    = STATE + $53f
ui_len      = STATE + $540
ui_step     = STATE + $541  ; 2: the self-test's step
ui_fail     = STATE + $543
ui_job      = STATE + $544
ui_hits     = STATE + $545
ui_mg       = STATE + $546  ; minigame: 4 bytes
ui_msg      = STATE + $54a  ; 2: a message to show once
ui_month    = STATE + $54c
ui_hand     = STATE + $54d  ; the item in the player's hand + 1 (0: none)
ui_listof   = STATE + $54e  ; 2: the last list's pick handler: the same list opens where it was left
ui_listsel  = STATE + $550
ui_place    = STATE + $554  ; where the player is (PLACE_*), the top bar's left end
ui_titleend = STATE + $555  ; the column after the title in row 1
ui_cashseen = STATE + $556  ; 3: the cash the bar shows; a change flashes
ui_cashink  = STATE + $559  ; the flash's colour
ui_cashflash = STATE + $55a ; its frames left
year_open   = STATE + $55b  ; 1: a year is in the garage (in_year is 0 while the main menu shows)
dg_day_lo   = STATE + $55c  ; 14 each: the diary (garage/diary.asm), the newest first; it is in the saved year
dg_day_hi   = STATE + $56a
dg_deed     = STATE + $578
dg_about    = STATE + $586
dg_sum_lo   = STATE + $594
dg_sum_hi   = STATE + $5a2
dg_count    = STATE + $5b0
ui_upcoming = STATE + $5b1  ; which days print_upcoming shows (UPCOMING_*)
ui_offer    = STATE + $551  ; the haggling slider's step
firehold    = STATE + $552  ; frames the stick's fire is held; 0: up, or the hold is used up
fire_now    = STATE + $553  ; 1: fire counts when pressed, not when released (the solder game)
rec_score_lo = STATE + $640 ; 3 lengths x 5: the records (this session, or SL.REC)
rec_score_mi = STATE + $64f
rec_score_hi = STATE + $65e
rec_name    = STATE + $66d  ; 15 x 3 letters
rec_grails  = STATE + $6a0  ; 15
rec_showcase = STATE + $6af ; 2: bit per grail owned in any year; with the records on the disk
rec_edition = STATE + $6b1  ; 15: the edition of a record's year
ui_name     = STATE + $5d0  ; 3
num_rec     = STATE + $5d3  ; 3
ui_item     = STATE + $5d6
menu_count  = STATE + $5e0
menu_sel    = STATE + $5e1
menu_row    = STATE + $5f0  ; 16 each
menu_col    = STATE + $600
menu_lo     = STATE + $610
menu_hi     = STATE + $620
menu_on     = STATE + $630
ui_ink      = STATE + $6c0  ; 40: the colours under the bar of the selected row
STATE_END   = STATE + $780
}

; ---- helper macros ----
!macro setupd .addr {
    lda #<.addr
    sta updvec
    lda #>.addr
    sta updvec+1
}

!macro prtext .row, .col, .color, .txt, .len {
    lda #<.txt
    sta txtlo
    lda #>.txt
    sta txthi
    lda #.row
    sta prow
    lda #.col
    sta pcol
    lda #.color
    sta pcolor
    lda #.len
    sta plen
    jsr print_text
}

; print a text at row, col in a colour
!macro say .row, .col, .color, .txt {
    jsr print_say
    !byte .row, .col, .color
    !word .txt
}

; print a text at the cursor in a colour
!macro sayc .color, .txt {
    jsr print_sayc
    !byte .color
    !word .txt
}

; print a text at the cursor in pcolor
!macro prc .txt {
    jsr print_sayt
    !word .txt
}

!macro at .row, .col {
    lda #.row
    sta prow
    lda #.col
    sta pcol
}

!macro ink .color {
    lda #.color
    sta pcolor
}

; ---- the places of the top bar (tx_place) ----
PLACE_GARAGE = 0
PLACE_BIDBOX = 1
PLACE_BENCH  = 2
PLACE_PHONE  = 3
PLACE_MARKET = 4
PLACE_EXPO   = 5
PLACE_HOME   = 6
PLACE_OFFICE = 7

; ---- a new text screen: the place in the top bar, the title in the line under it ----
!macro screen .place, .title {
    jsr scr_open
    !byte .place
    !word .title
}

; ---- a window over the garage: its rows .first to .last are the ones its code prints to (.last 0: as many
; as the list in ui_count needs) ----
!macro window .place, .title, .first, .last {
    jsr win_open
    !byte .place
    !word .title
    !byte .first, .last
}

; a menu entry, printed in pcolor: fire runs the handler
!macro opt .row, .col, .handler, .txt {
    jsr menu_opt
    !byte .row, .col
    !word .handler, .txt
}

; the same, and "back" runs it too
!macro optback .row, .col, .handler, .txt {
    +opt .row, .col, .handler, .txt
    jsr menu_back
}

; load a 16-bit constant into v
!macro ldv .n {
    lda #<.n
    sta v_lo
    lda #>.n
    sta v_hi
}

; print entry X of a lo / hi text table (the hi part follows the lo part)
!macro prtab .lo, .hi {
    jsr print_tab
    !word .lo
    !byte .hi - .lo
}

; ---- a picture in a band of rows from .row on (the row above and the one below stay empty) ----
!macro setpic .id, .row {
    lda #.id + 1
    sta scr_pic
    lda #.row
    sta scr_prow
}

; print the 3-byte signed money at an address
!macro prmoney .addr {
    lda #<.addr
    sta ptr1
    lda #>.addr
    sta ptr1+1
    jsr print_money
}

; ---- the effects: the game has a table entry for each (sound.asm) ----
SFX_MOVE   = 0           ; the cursor moves
SFX_OK     = 1           ; a choice is taken
SFX_BAD    = 2           ; not possible
SFX_CASH   = 3           ; money in
SFX_NEXT   = 4           ; the calendar jumps
SFX_FAMILY = 5           ; a family moment

; ---- play effect A ----
!macro sfx .n {
    lda #.n
    jsr sfx_play
}

; ---- a character with this bit is drawn reversed ----
REVERSED = $80
