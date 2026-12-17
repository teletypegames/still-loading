; -----------------------------------------------------------
; title.asm - the TTG intro, the title, a new year, the year's
; end, the records (SL.REC on the disk), the story, credits
; -----------------------------------------------------------

; ============================================================
; the TTG intro (acmelib)
; ============================================================
INTRO_LROW = 3
INTRO_TIME = 200
TTG_INTRO_INK      = LBLUE
TTG_INTRO_PRESENTS = LGREY
TTG_INTRO_WASH     = introwash
!macro ttg_intro_next {
    jmp title_init
}
!src "lib/acmelib/ttg/screens/intro.asm"
!src "gfx/glyph_t.asm"
!src "gfx/glyph_g.asm"
introwash:
    !byte BLUE, BLUE, LBLUE, LBLUE, CYAN, WHITE, WHITE, CYAN
    !byte LBLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE
txt_ttgname:  !scr "teletype games"
txt_presents: !scr "presents"

; ============================================================
; the title
; ============================================================
title_init:
    lda #0
    sta in_year
    jsr music_play       ; the title song (it rolls on if it plays)
    lda #<txt_t_none
    ldx #>txt_t_none
    jsr scr_begin
    +ink BLACK
    ldx #1
    ldy #2
    jsr clear_rows
    ldx #24
    ldy #25
    jsr clear_rows
    +at 2, 7
    +ink YELLOW
    +prc txt_logo
    +ink DGREY
    ldx #3
    lda #$3d
    jsr hline
    +at 4, 10
    +ink LGREY
    +prc txt_tagline
    +ink LGREY
    +opt 16, 12, title_new, txt_ti_new
    +opt 17, 12, records_open, txt_ti_records
    +opt 18, 12, story_open, txt_ti_story
    +opt 19, 12, credits_open, txt_ti_credits
    +at 20, 6
    +ink LGREY
    +prc txt_ti_length
    jsr title_length
    lda #<title_adjust
    sta adjvec
    lda #>title_adjust
    sta adjvec+1
    +at 23, 2
    +ink DGREY
    +prc txt_ti_copy
    lda #0
    sta ui_flash
!ifndef AUTOPLAY {
    ldx #PIC_TITLE
    ldy #6
    jsr pic_at
}
    jsr menu_draw
    +setupd title_update
    rts

title_update:
    inc ui_flash
    lda ui_flash
    and #7
    bne tu_menu
    jsr title_bar
tu_menu:
    jmp menu_update

; ---- the loading bar that never finishes ----
title_bar:
    +at 22, 2
    +ink LGREY
    lda ui_flash
    and #64
    beq tb_a
    +prc txt_ti_still
    jmp tb_bar
tb_a:
    +prc txt_ti_loading
tb_bar:
    +at 22, 25
    lda ui_flash
    lsr
    lsr
    lsr
    and #15
    sta tmp3
    ldx #0
tb_loop:
    lda #$a0
    cpx tmp3
    bcc tb_put
    lda #$2e
tb_put:
    stx tmp4
    pha
    +ink LBLUE
    pla
    jsr print_ch
    ldx tmp4
    inx
    cpx #13
    bne tb_loop
    rts

title_adjust:
    clc
    adc ui_len
    bpl ta_low
    lda #2
ta_low:
    cmp #3
    bcc ta_set
    lda #0
ta_set:
    sta ui_len
    +sfx SFX_MOVE
title_length:
    +at 20, 20
    +ink WHITE
    lda #$3c
    jsr print_ch
    lda #$20
    jsr print_ch
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    lda #$20
    jsr print_ch
    lda #$3e
    jsr print_ch
    lda #$20
    jsr print_ch
    lda #$20
    jsr print_ch
    +at 21, 7
    +ink DGREY
    ldx ui_len
    +prtab tx_lenhint_lo, tx_lenhint_hi
    rts

; ---- a new year: the seed from the clock, the frame and the raster ----
title_new:
    lda CIA1_TALO
    eor frame
    sta seed
    lda VIC_RASTER
    eor ui_flash
    sta seed+1
    jsr new_year
    jsr music_stop
    lda #1
    sta in_year
!ifdef ENDTEST {        ; a test build: straight to the year's end
    jmp end_screen
}
    lda #HOT_CALENDAR
    sta ui_hot
    lda #0
    sta ui_npick
    sta ui_msg
    +sfx SFX_OK
    ; fall through
year_card:
    lda #<txt_t_year
    ldx #>txt_t_year
    jsr scr_begin
    +at 3, 2
    +ink WHITE
    +prc txt_yc1
    +at 4, 2
    +ink LGREY
    +prc txt_yc2
    +at 6, 2
    +ink YELLOW
    +prc txt_yc3
    lda #0
    sta ui_i
yc_g:
    lda ui_i
    cmp g_ngrails
    beq yc_more
    clc
    adc #7
    sta prow
    lda #5
    sta pcol
    +ink WHITE
    ldx ui_i
    lda g_grails,x
    jsr print_item
    inc ui_i
    jmp yc_g
yc_more:
    +at 14, 2
    +ink LGREY
    +prc txt_yc4
    +at 15, 2
    +prc txt_yc5
    +at 17, 2
    +ink LBLUE
    +prc txt_yc6
    +at 18, 2
    +prc txt_yc7
    +ink LGREY
    +opt 21, 3, hub_init, txt_yc_go
    jmp menu_start

; ============================================================
; the year's end
; ============================================================
end_screen:
    lda #1
    jsr music_play       ; new year's eve
    lda #0
    sta in_year
    lda #<txt_t_end
    ldx #>txt_t_end
    jsr scr_begin
    lda #1
    sta g_over
    jsr score
    lda g_bankrupt
    beq es_over
    +at 2, 2
    +ink LRED
    +prc txt_es_broke
    jmp es_lines
es_over:
    +at 2, 2
    +ink WHITE
    +prc txt_es_over
es_lines:
    +at 4, 2
    +ink LGREY
    +prc txt_m_cash
    +at 4, 28
    +ink WHITE
    +prmoney g_cash
    +at 5, 2
    +ink LGREY
    +prc txt_es_coll
    +at 5, 28
    +ink WHITE
    jsr es_collection
    +at 6, 2
    +ink LGREY
    +prc txt_grails
    jsr print_grails
    +prc txt_es_x500
    +at 7, 2
    jsr grails_owned
    cmp g_ngrails
    bne es_total
    +ink YELLOW
    +prc txt_es_all
es_total:
    ldx #8
    jsr line_row
    +at 9, 2
    +ink WHITE
    +prc txt_es_score
    +at 9, 28
    +ink YELLOW
    +prmoney p_score
    +at 10, 2
    +ink LGREY
    +prc txt_es_record
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    +at 10, 28
    jsr rec_best
    +ink LGREY
    jsr print_money
    ; the epilogue
    +at 12, 2
    +ink LGREY
    +prc txt_es_home
    +at 14, 2
    +ink LBLUE
    ldx g_lili
    +prtab tx_epil_lo, tx_epil_hi
    +at 15, 2
    ldx g_lili
    +prtab tx_epil2_lo, tx_epil2_hi
    +at 17, 2
    ldx g_alex
    +prtab tx_epia_lo, tx_epia_hi
    +at 18, 2
    ldx g_alex
    +prtab tx_epia2_lo, tx_epia2_hi
    jsr rec_place
    sta ui_slot
    cmp #5
    bcs es_norec
    +at 20, 2
    +ink YELLOW
    +prc txt_es_new
    lda #$01             ; "aaa"
    sta ui_name
    sta ui_name+1
    sta ui_name+2
    lda #0
    sta ui_j
    jsr name_draw
    +setupd name_update
    rts
es_norec:
    jsr menu_reset
    +ink LGREY
    +opt 22, 3, title_init, txt_continue
    jmp menu_start

; ---- the collection's value at the year's end (the true value, fakes too) ----
es_collection:
    lda #0
    sta x_lo
    sta x_hi
    sta s_i
esc_loop:
    ldx s_i
    lda it_loc,x
    beq esc_next
    jsr value_item
    lda v_lo
    clc
    adc x_lo
    sta x_lo
    lda v_hi
    adc x_hi
    sta x_hi
esc_next:
    inc s_i
    lda s_i
    cmp #MAX_ITEMS
    bne esc_loop
    lda x_lo
    sta v_lo
    lda x_hi
    sta v_hi
    jmp print_vmoney

; ---- the name: three letters, up/down change, left/right move, fire done ----
name_draw:
    +at 20, 30
    lda #0
    sta ui_i
nd_loop:
    ldx ui_i
    lda #WHITE
    cpx ui_j
    bne nd_ink
    lda #YELLOW
nd_ink:
    sta pcolor
    lda ui_name,x
    jsr print_ch
    inc ui_i
    lda ui_i
    cmp #3
    bne nd_loop
    rts

name_update:
    ldx ui_j
    lda joyrep
    and #JOY_UP
    beq nu_down
    inc ui_name,x
    lda ui_name,x
    cmp #27
    bcc nu_draw
    lda #1
    sta ui_name,x
    bne nu_draw
nu_down:
    lda joyrep
    and #JOY_DOWN
    beq nu_lr
    dec ui_name,x
    bne nu_draw
    lda #26
    sta ui_name,x
    bne nu_draw
nu_lr:
    lda joyrep
    and #JOY_LEFT
    beq nu_r
    lda ui_j
    beq nu_fire
    dec ui_j
    jmp nu_draw
nu_r:
    lda joyrep
    and #JOY_RIGHT
    beq nu_key
    lda ui_j
    cmp #2
    bcs nu_fire
    inc ui_j
    jmp nu_draw
nu_key:
    lda key              ; a letter key types it
    cmp #$41
    bcc nu_fire
    cmp #$5b
    bcs nu_fire
    sec
    sbc #$40
    sta ui_name,x
    lda ui_j
    cmp #2
    bcs nu_draw
    inc ui_j
nu_draw:
    +sfx SFX_MOVE
    jmp name_draw
nu_fire:
    lda joynew
    and #JOY_FIRE
    beq nu_done
    jsr rec_insert
    jsr rec_save
    +sfx SFX_CASH
    jmp records_open
nu_done:
    rts

; ============================================================
; the records: five a length (name, score, grails)
; ============================================================

; ---- X = the record table's first entry for ui_len ----
rec_base:
    lda ui_len
    asl
    asl
    adc ui_len
    tax
    rts

; ---- ptr1 = the best score of this length (for print_money) ----
rec_best:
    jsr rec_base
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    rts

; ---- A = the place of p_score in this length's table (5: none) ----
rec_place:
    lda p_score+2
    bmi rp_none
    jsr rec_base
    ldy #0
rp_loop:
    lda rec_score_lo,x   ; p_score > record x ?
    cmp p_score
    lda rec_score_mi,x
    sbc p_score+1
    lda rec_score_hi,x
    sbc p_score+2
    bcc rp_found
    inx
    iny
    cpy #5
    bne rp_loop
rp_none:
    lda #5
    rts
rp_found:
    tya
    rts

; ---- put p_score, ui_name, the grails at place ui_slot ----
rec_insert:
    jsr rec_base
    stx tmp3
    txa
    clc
    adc ui_slot
    sta tmp4             ; the new entry
    lda tmp3
    clc
    adc #4
    tax                  ; from the last one down
ri_shift:
    cpx tmp4
    beq ri_put
    lda rec_score_lo-1,x
    sta rec_score_lo,x
    lda rec_score_mi-1,x
    sta rec_score_mi,x
    lda rec_score_hi-1,x
    sta rec_score_hi,x
    lda rec_grails-1,x
    sta rec_grails,x
    stx tmp5
    jsr ri_name3
    ldx tmp5
    dex
    jmp ri_shift
ri_put:
    lda p_score
    sta rec_score_lo,x
    lda p_score+1
    sta rec_score_mi,x
    lda p_score+2
    sta rec_score_hi,x
    jsr grails_owned
    ldx tmp4
    sta rec_grails,x
    txa
    sta tmp5
    asl
    adc tmp5
    tay
    lda ui_name
    sta rec_name,y
    lda ui_name+1
    sta rec_name+1,y
    lda ui_name+2
    sta rec_name+2,y
    rts
; ---- copy the name of entry tmp5-1 to entry tmp5 ----
ri_name3:
    lda tmp5
    asl
    adc tmp5
    tay
    lda rec_name-3,y
    sta rec_name,y
    lda rec_name-2,y
    sta rec_name+1,y
    lda rec_name-1,y
    sta rec_name+2,y
    rts

records_open:
    lda #<txt_t_records
    ldx #>txt_t_records
    jsr scr_begin
    lda ui_len
    pha
    lda #0
    sta ui_len
    lda #3
    sta ui_i             ; the row
ro_len:
    lda ui_i
    sta prow
    lda #2
    sta pcol
    +ink YELLOW
    ldx ui_len
    +prtab tx_len_lo, tx_len_hi
    inc ui_i
    lda #0
    sta ui_j
ro_row:
    lda ui_i
    sta prow
    lda #4
    sta pcol
    jsr rec_base
    txa
    clc
    adc ui_j
    sta rec_x
    tax
    lda rec_score_lo,x
    ora rec_score_mi,x
    ora rec_score_hi,x
    bne ro_entry
    +ink DGREY
    +prc txt_ro_empty
    jmp ro_next
ro_entry:
    +ink WHITE
    lda ui_j
    clc
    adc #1
    jsr print_a
    lda #8
    sta pcol
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name,y
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+1,y
    jsr print_ch
    lda rec_x
    asl
    adc rec_x
    tay
    lda rec_name+2,y
    jsr print_ch
    lda #14
    sta pcol
    +ink LGREEN
    ldx rec_x
    lda rec_score_lo,x
    sta num_rec
    lda rec_score_mi,x
    sta num_rec+1
    lda rec_score_hi,x
    sta num_rec+2
    lda #<num_rec
    sta ptr1
    lda #>num_rec
    sta ptr1+1
    jsr print_money
    lda #26
    sta pcol
    +ink YELLOW
    ldx rec_x
    lda rec_grails,x
    jsr print_a
    +ink LGREY
    +prc txt_ro_grails
ro_next:
    inc ui_i
    inc ui_j
    lda ui_j
    cmp #5
    beq lbr2_title
    jmp ro_row
lbr2_title:
    inc ui_i
    inc ui_len
    lda ui_len
    cmp #3
    beq ro_done
    jmp ro_len
ro_done:
    pla
    sta ui_len
    +ink LGREY
    +opt 23, 3, title_init, txt_back
    lda #<title_init
    sta backvec
    lda #>title_init
    sta backvec+1
    jmp menu_start

; ---- the records on the disk: SL.REC (the drive the game came from) ----
REC_START = rec_score_lo
REC_END   = rec_grails + 15

rec_load:
    lda #rec_namel
    ldx #<rec_fname
    ldy #>rec_fname
    jsr SETNAM
    lda #1
    ldx drive
    ldy #0               ; load to the address given
    jsr SETLFS
    lda #0
    ldx #<REC_START
    ldy #>REC_START
    jsr LOAD
    bcc rl_ok
    jsr rec_clear
rl_ok:
    rts

rec_clear:
    ldx #REC_END - REC_START - 1
    lda #0
rc_loop:
    sta REC_START,x
    dex
    bpl rc_loop
    rts

rec_save:
    lda #rec_scrl        ; scratch the old file first
    ldx #<rec_scratch
    ldy #>rec_scratch
    jsr SETNAM
    lda #15
    ldx drive
    ldy #15
    jsr SETLFS
    jsr OPEN
    lda #15
    jsr CLOSE
    lda #rec_namel
    ldx #<rec_fname
    ldy #>rec_fname
    jsr SETNAM
    lda #1
    ldx drive
    ldy #0
    jsr SETLFS
    lda #<REC_START
    sta ptr1
    lda #>REC_START
    sta ptr1+1
    lda #ptr1
    ldx #<REC_END
    ldy #>REC_END
    jmp SAVE

rec_fname: !text "SL.REC"
rec_namel = * - rec_fname
rec_scratch: !text "S0:SL.REC"
rec_scrl = * - rec_scratch

; ============================================================
; the story, credits
; ============================================================
story_open:
    lda #<txt_t_story
    ldx #>txt_t_story
    jsr scr_begin
    lda #<story_text
    sta ptr2
    lda #>story_text
    sta ptr2+1
    lda #3
    sta prow
so_line:
    ldy #0
    lda (ptr2),y
    cmp #$ff
    beq so_menu
    lda #2
    sta pcol
    +ink LGREY
    lda ptr2
    ldx ptr2+1
    jsr print_z
    ldy #0               ; past the line's zero
so_skip:
    lda (ptr2),y
    iny
    cmp #0
    bne so_skip
    tya
    clc
    adc ptr2
    sta ptr2
    bcc so_inc
    inc ptr2+1
so_inc:
    inc prow
    jmp so_line
so_menu:
    +ink LGREY
    +opt 23, 3, title_init, txt_back
    lda #<title_init
    sta backvec
    lda #>title_init
    sta backvec+1
    jmp menu_start

credits_open:
    lda #<txt_t_credits
    ldx #>txt_t_credits
    jsr scr_begin
    lda #<credits_text
    sta ptr2
    lda #>credits_text
    sta ptr2+1
    lda #3
    sta prow
    jmp so_line
