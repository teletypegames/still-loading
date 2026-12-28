; -----------------------------------------------------------
; selftest.asm - the self-test build (-DAUTOPLAY=1): run the
; years of gen/selftest.asm and show the end state
; -----------------------------------------------------------

!ifdef AUTOPLAY {
selftest_run:
    jsr clear_screen
    +say 1, 1, WHITE, txt_st_title
    jsr selftest
    lda ui_fail
    bne str_fail
    +say 3, 1, LGREEN, txt_st_pass
    lda #GREEN
    sta BORDER
    jmp str_info
str_fail:
    +say 3, 1, LRED, txt_st_fail
    lda #RED
    sta BORDER
str_info:
    +say 4, 1, LGREY, txt_st_year
    lda ui_slot
    jsr print_a
    +say 5, 1, LGREY, txt_st_steps
    lda ui_step+1
    jsr print_hex
    lda ui_step
    jsr print_hex
    +say 6, 1, LGREY, txt_st_hash
    lda hash+1
    jsr print_hex
    lda hash
    jsr print_hex
    +say 7, 1, LGREY, txt_st_score
    jsr score
    lda p_score
    sta num
    lda p_score+1
    sta num+1
    lda p_score+2
    sta num+2
    jsr print_num
    +say 8, 1, LGREY, txt_st_day
    lda g_day+1
    jsr print_hex
    lda g_day
    jsr print_hex
    +say 9, 1, LGREY, txt_st_cash
    lda g_cash+2
    jsr print_hex
    lda g_cash+1
    jsr print_hex
    lda g_cash
    jsr print_hex
    +say 10, 1, LGREY, txt_st_rng
    lda rng+1
    jsr print_hex
    lda rng
    jsr print_hex
    +say 11, 1, LGREY, txt_st_pk
    lda pk
    jsr print_a
str_halt:
    jmp str_halt

txt_st_title: !scr "still loading self-test", 0
txt_st_pass:  !scr "pass", 0
txt_st_fail:  !scr "fail", 0
txt_st_year:  !scr "year  ", 0
txt_st_steps: !scr "steps ", 0
txt_st_hash:  !scr "hash  ", 0
txt_st_score: !scr "score ", 0
txt_st_day:   !scr "day   ", 0
txt_st_cash:  !scr "cash  ", 0
txt_st_rng:   !scr "rng   ", 0
txt_st_pk:    !scr "pk    ", 0
}
