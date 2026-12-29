; -----------------------------------------------------------
; solder.asm - the solder minigame: three joints, fire while the iron
; is on the pad
; -----------------------------------------------------------

; ---- the solder minigame: three joints, fire while the iron is on the pad ----
SOLDER_ROW = 6
SOLDER_LAST = 37         ; the iron's last column
solder_start:
    ldx ui_item
    lda #JOB_RECAP
    sta s_k
    lda #1
    sta s_j
    jsr job_ok
    bcs ss2_go
    lda #<txt_cant_job
    ldx #>txt_cant_job
    jmp say_no
ss2_go:
    +window PLACE_BENCH, txt_t_solder, 2, 10
    +say 3, 3, WHITE, txt_so1
    lda #0
    sta ui_hits
    sta ui_mg            ; joint 0-2
    sta ui_mg+1          ; the iron's column
    lda #1
    sta ui_mg+2          ; direction
    lda #0
    sta ui_mg+3          ; frame divider
    lda #1
    sta fire_now
    jsr solder_draw
    +setupd solder_update
    rts

solder_draw:
    +ink DIM
    ldx #SOLDER_ROW
    lda #$2e             ; '.'
    jsr hline
    lda #SOLDER_ROW
    sta prow
    ldx ui_mg
    lda solder_pad,x
    sta pcol
    +ink YELLOW
    lda #BALL_MARK       ; the pad
    jsr print_ch
    lda #SOLDER_ROW
    sta prow
    lda ui_mg+1
    sta pcol
    +ink LRED
    lda #IRON_MARK
    jsr print_ch
    +say 9, 3, LGREY, txt_so_joint
    lda ui_mg
    clc
    adc #1
    jsr print_a
    +prc txt_of3
    +prc txt_so_hits
    lda ui_hits
    jmp print_a
solder_pad:
    !byte 19, 31, 8

solder_update:
    inc ui_mg+3
    lda ui_mg+3
    and #1
    bne su2_fire
    lda ui_mg+1          ; the iron sweeps faster each joint
    clc
    adc ui_mg+2
    sta ui_mg+1
    beq su2_turn
    cmp #SOLDER_LAST - 1
    bcc su2_draw
su2_turn:
    lda #0
    sec
    sbc ui_mg+2
    sta ui_mg+2
su2_draw:
    jsr solder_draw
su2_fire:
    lda joynew
    and #JOY_FIRE
    beq su2_done
    ldx ui_mg
    lda ui_mg+1
    sec
    sbc solder_pad,x
    bcs su2_abs
    eor #$ff
    adc #1
su2_abs:
    cmp #2
    bcs su2_miss
    inc ui_hits
    +sfx SFX_OK
    jmp su2_next
su2_miss:
    +sfx SFX_BAD
su2_next:
    inc ui_mg
    lda ui_mg
    cmp #3
    bcs su2_end
    lda ui_mg+2          ; faster: two steps a move
    bpl su2_pos
    lda #$fe
    sta ui_mg+2
    jmp su2_redraw
su2_pos:
    lda #2
    sta ui_mg+2
su2_redraw:
    lda ui_mg+1
    and #$fe
    sta ui_mg+1
    jsr solder_draw
su2_done:
    rts
su2_end:
    lda #JOB_RECAP
    sta s_k
    lda ui_hits
    clc
    adc #1
    sta s_j
    ldx ui_item
    jsr start_job
    bcs su2_ok
    jmp hub_init
su2_ok:
    jsr diary_bench
    +window PLACE_BENCH, txt_t_solder, 2, 10
    +say 3, 3, WHITE, txt_so_done
    lda ui_hits
    jsr print_a
    +prc txt_of3
    +at 5, 3
    +ink LGREY
    ldx ui_hits
    +prtab tx_solder_lo, tx_solder_hi
    jsr menu_reset
    +ink LGREY
    +optback 8, 3, hub_init, txt_continue
    jmp menu_start
