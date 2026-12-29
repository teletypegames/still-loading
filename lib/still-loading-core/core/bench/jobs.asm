; -----------------------------------------------------------
; jobs.asm - the bench's window: an item, a job for it
; -----------------------------------------------------------

bench_open:
    lda g_benchbusy
    beq bn_free
    +window PLACE_BENCH, txt_t_fix, 2, 7
    +at 3, 3
    jsr print_bench
    jsr menu_reset
    +ink LGREY
    +optback 6, 3, hub_init, txt_back
    jmp menu_start
bn_free:
    lda #LOC_SHELF
    jsr collect_items
    jsr list_add_back
    +window PLACE_BENCH, txt_t_fix, 2, 0
    +list 3, 0, item_or_back, bench_pick, hub_init
    jmp list_start
bench_pick:
    jsr list_item
    bne bk_go
    jmp hub_init
bk_go:
    stx ui_item
    ; fall through
job_screen:
    +window PLACE_BENCH, txt_t_fix, 2, 14
    +at 3, 3
    +ink WHITE
    ldx ui_item
    lda it_type,x
    jsr print_item
    +ink LGREY
    lda #$20
    jsr print_ch
    jsr print_item_cond
    +say 4, 3, DIM, txt_job_head
    lda #0
    sta ui_j
js_row:
    lda ui_j
    clc
    adc #5
    sta prow
    lda #3
    sta pcol
    ldx ui_item
    lda ui_j
    sta s_k
    lda #0
    sta s_j
    jsr job_ok
    lda #DIM
    bcc js_ink
    lda #WHITE
js_ink:
    sta pcolor
    ldx ui_j
    +prtab tx_job_lo, tx_job_hi
    lda #21
    sta pcol
    ldx ui_j
    lda job_cost,x
    sta v_lo
    lda #0
    sta v_hi
    lda #4
    jsr print_v_r
    lda #28
    sta pcol
    ldx ui_j
    lda job_days,x
    jsr print_a
    lda #31
    sta pcol
    ldx ui_j
    +prtab tx_jobnote_lo, tx_jobnote_hi
    lda #<job_pick
    sta tmp6
    lda ui_j
    clc
    adc #5
    ldx #3
    ldy #>job_pick
    jsr menu_add
    inc ui_j
    lda ui_j
    cmp #NUM_JOBS
    beq lbr1_shop
    jmp js_row
lbr1_shop:
    +ink LGREY
    +opt 9, 3, solder_start, txt_bn_solder
    +optback 10, 3, bench_back, txt_back
    lda #<job_detail
    sta selvec
    lda #>job_detail
    sta selvec+1
    jmp menu_start

; ---- row 12: what the job under the cursor does ----
job_detail:
    +ink LGREY
    ldx #12
    ldy #13
    jsr clear_rows
    +at 12, 3
    +ink LGREEN
    ldx menu_sel
    +prtab tx_jobinfo_lo, tx_jobinfo_hi
    rts

job_pick:
    lda menu_sel
    sta s_k
    lda #0
    sta s_j
    ldx ui_item
    jsr start_job
    bcc jp_no
    jsr diary_bench
    +sfx SFX_OK
    jmp hub_init
jp_no:
    lda #<txt_cant_job
    ldx #>txt_cant_job
    jmp say_no

; ---- ui_item went to the bench ----
diary_bench:
    ldy ui_item
    ldx #DID_BENCH
    lda it_type,y
    jmp diary_cash
