; -----------------------------------------------------------
; goals.asm - the window of the small goals
; -----------------------------------------------------------

; ---- a goal reached since the player last saw the garage ----
goal_screen:
    lda g_goals
    eor ui_goalsseen
    sta gs_new           ; the new ones
    lda g_goals
    sta ui_goalsseen
    +window PLACE_GARAGE, txt_t_goals, 2, 15
    +sfx SFX_CASH
    +say 3, 3, YELLOW, txt_gl_head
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
    +sayc LGREEN, txt_gl_new
    jmp gs_name
gs_old:
    lda g_goals
    and bitmask,x
    beq gs_open
    +sayc WHITE, txt_gl_done
    jmp gs_name
gs_open:
    +sayc DIM, txt_gl_open
gs_name:
    ldx ui_i
    +prtab tx_goal_lo, tx_goal_hi
    inc ui_i
    lda ui_i
    cmp #NUM_GOALS
    bne gs_loop
    +say 11, 3, LGREY, txt_gl_note
    jmp ok_menu
gs_new: !byte 0
