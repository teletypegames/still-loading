; -----------------------------------------------------------
; rules.asm - the queue of events and the arithmetic of days
; -----------------------------------------------------------

; ---- insert n_* after every event of the same day or earlier ----
push:
    lda g_evcount
    bmi pu_done          ; 128 events: full
    lda n_day+1
    beq pu_ok
    cmp #>365
    bcc pu_ok
    bne pu_done
    lda n_day
    cmp #<365
    bcs pu_done
pu_ok:
    ldx g_evcount
pu_find:
    cpx #0
    beq pu_here
    lda n_day
    cmp ev_day_lo-1,x
    lda n_day+1
    sbc ev_day_hi-1,x
    bcs pu_here          ; new day >= the one before: insert here
    dex
    bne pu_find
pu_here:
    stx tmp2
    ldy g_evcount
pu_shift:
    cpy tmp2
    beq pu_put
    lda ev_day_lo-1,y
    sta ev_day_lo,y
    lda ev_day_hi-1,y
    sta ev_day_hi,y
    lda ev_type-1,y
    sta ev_type,y
    lda ev_a-1,y
    sta ev_a,y
    lda ev_b-1,y
    sta ev_b,y
    dey
    jmp pu_shift
pu_put:
    lda n_day
    sta ev_day_lo,y
    lda n_day+1
    sta ev_day_hi,y
    lda n_type
    sta ev_type,y
    lda n_a
    sta ev_a,y
    lda n_b
    sta ev_b,y
    inc g_evcount
pu_done:
    rts

; ---- c_* = the first event, removed ----
pop:
    lda ev_day_lo
    sta c_day
    lda ev_day_hi
    sta c_day+1
    lda ev_type
    sta c_type
    lda ev_a
    sta c_a
    lda ev_b
    sta c_b
    ldx #0
po_loop:
    inx
    cpx g_evcount
    bcs po_end
    lda ev_day_lo,x
    sta ev_day_lo-1,x
    lda ev_day_hi,x
    sta ev_day_hi-1,x
    lda ev_type,x
    sta ev_type-1,x
    lda ev_a,x
    sta ev_a-1,x
    lda ev_b,x
    sta ev_b-1,x
    jmp po_loop
po_end:
    dec g_evcount
    rts

; ---- n_day = the Saturday of week A (first_saturday + 7w, in the year) ----
saturday:
    ldx #7
    jsr mul8
    lda m_r
    clc
    adc first_saturday
    sta n_day
    lda m_r+1
    adc #0
    sta n_day+1
    beq sat_ok           ; < 256
    lda n_day
    cmp #<364
    bcc sat_ok
    sbc #7
    sta n_day
sat_ok:
    rts

; ---- n_day = the Monday of week A ----
monday:
    ldx #7
    jsr mul8
    lda m_r
    clc
    adc first_monday
    sta n_day
    lda m_r+1
    adc #0
    sta n_day+1
    rts

; ---- n_day = g_day + A ----
day_plus:
    clc
    adc g_day
    sta n_day
    lda g_day+1
    adc #0
    sta n_day+1
    rts

; ---- n_day += A ----
nday_add:
    clc
    adc n_day
    sta n_day
    bcc nda_ok
    inc n_day+1
nda_ok:
    rts

; ---- n_day = a Saturday: half the time one with a flea market ----
clash_day:
    lda #2
    jsr rnd_n
    bne cd_any
    ldx #0
    stx tmp5
cd_count:
    cpx g_evcount
    beq cd_counted
    lda ev_type,x
    cmp #EV_MARKET
    bne cd_c2
    inc tmp5
cd_c2:
    inx
    bne cd_count
cd_counted:
    lda tmp5
    beq cd_any
    jsr rnd_n
    sta tmp5
    ldx #0
cd_find:
    lda ev_type,x
    cmp #EV_MARKET
    bne cd_f2
    lda tmp5
    beq cd_found
    dec tmp5
cd_f2:
    inx
    bne cd_find
cd_found:
    lda ev_day_lo,x
    sta n_day
    lda ev_day_hi,x
    sta n_day+1
    rts
cd_any:
    lda #52
    jsr rnd_n
    jmp saturday

; ---- A = the month of g_day ----
month_of_day:
    ldx #0
md_loop:
    lda g_day
    cmp month_start_lo+1,x
    lda g_day+1
    sbc month_start_hi+1,x
    bcc md_done
    inx
    bne md_loop
md_done:
    txa
    rts
