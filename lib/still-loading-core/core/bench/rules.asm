; -----------------------------------------------------------
; rules.asm - the rules of the bench: the jobs, their result
; -----------------------------------------------------------

bench_done:
    ldx c_a
    stx p_item
    lda #0
    sta g_benchbusy
    sta p_fake
    lda it_cond,x
    sta p_old
    sta s_y              ; the condition, signed while it changes
    lda c_b
    and #15
    sta s_k              ; the job
    lda c_b
    lsr
    lsr
    lsr
    lsr
    sta s_j              ; solder: 0 auto, 1+hits
    lda s_k
    bne bd_recap
    lda it_flags,x       ; clean & test
    and #F_FAKE
    beq bd_clean
    lda it_flags,x
    ora #F_KNOWNFAKE
    sta it_flags,x
    inc p_fake
bd_clean:
    lda s_y
    cmp #2
    bcs bd_set
    inc s_y
    jmp bd_set
bd_recap:
    cmp #JOB_RECAP
    bne bd_retro
    lda s_j
    beq bd_rauto
    tax
    lda s_y
    clc
    adc solder_add-1,x
    sta s_y
    jmp bd_set
bd_rauto:
    lda #100
    jsr rnd_n
    cmp #10
    bcs bd_rup
    dec s_y
    jmp bd_set
bd_rup:
    inc s_y
    lda #100
    jsr rnd_n
    cmp #40
    bcs bd_set
    inc s_y
    jmp bd_set
bd_retro:
    cmp #JOB_RETRO
    bne bd_chip
    jsr month_of_day
    cmp #5
    bcc bd_rtry
    cmp #9
    bcc bd_rplus
bd_rtry:
    lda #100
    jsr rnd_n
    cmp #30
    bcs bd_set
bd_rplus:
    inc s_y
    jmp bd_set
bd_chip:
    inc s_y
    inc s_y
bd_set:
    lda s_y
    bpl bd_pos
    lda #0
bd_pos:
    cmp #5
    bcc bd_ok
    lda #4
bd_ok:
    ldx p_item
    sta it_cond,x
    sta p_new
    lda it_flags,x
    and #$ff - F_UNKNOWN
    sta it_flags,x
    lda #LOC_SHELF
    sta it_loc,x
    lda #GOAL_FIX
    jsr goal
    lda #PK_BENCH
    sta pk
    sec
    rts
solder_add:
    !byte $ff, 0, 1, 2

; ---- v = the cost of job A with solder s_j (recap by hand costs 8) ----
jobcost:
    tax
    lda #0
    sta v_hi
    cpx #JOB_RECAP
    bne jc_table
    lda s_j
    beq jc_table
    lda #8
    sta v_lo
    rts
jc_table:
    lda job_cost,x
    sta v_lo
    rts

; ---- carry set when job s_k can start on item X (no solder: the listed price) ----
job_ok:
    stx s_x
    lda g_benchbusy
    bne jo_no
    lda it_loc,x
    cmp #LOC_SHELF
    bne jo_no
    ldy it_type,x
    lda item_cat,y
    tay
    lda bitmask,y
    ldy s_k
    and job_cats,y
    beq jo_no
    lda s_j
    pha
    lda #0
    sta s_j
    lda s_k
    jsr jobcost
    pla
    sta s_j
    jsr v_le_cash
    ldx s_x
    rts
jo_no:
    ldx s_x
    clc
    rts

; ---- start job s_k on item X, solder s_j (0 auto, 1+hits); carry set when started ----
start_job:
    jsr job_ok
    bcc sj_no
    lda s_k
    jsr jobcost
    jsr spend
    ldx s_x
    lda #LOC_BENCH
    sta it_loc,x
    lda it_flags,x
    and #$ff - F_STAND
    sta it_flags,x
    lda #1
    sta g_benchbusy
    stx n_a
    ldy s_k
    lda job_days,y
    jsr day_plus
    lda s_j
    asl
    asl
    asl
    asl
    ora s_k
    sta n_b
    lda #EV_BENCH
    sta n_type
    jsr push
    sec
sj_no:
    rts
