; -----------------------------------------------------------
; rules.asm - the rules of the items: their value, the estimate, the
; space they take, the grails owned
; -----------------------------------------------------------

; ---- v = the value of q_t / q_c / q_f, divided by 10 when q_fake ----
value:
    ldx q_t
    lda item_base_lo,x
    sta v_lo
    lda item_base_hi,x
    sta v_hi
    ldx q_c
    lda cond_pct,x
    jsr pct
    lda q_f
    and #F_BOXED
    beq val_noboxed
    lda v_hi
    lsr
    sta w_hi
    lda v_lo
    ror
    clc
    adc v_lo
    sta v_lo
    lda v_hi
    adc w_hi
    sta v_hi
val_noboxed:
    ldx q_t
    lda item_cat,x
    tax
    lda g_trend,x
    jsr pct
    lda q_fake
    beq val_done
    lda #10
    jsr div_v
val_done:
    rts

; ---- set q_* from item X; q_fake from its fake flag (the true value) ----
q_item:
    lda it_type,x
    sta q_t
    lda it_cond,x
    sta q_c
    lda it_flags,x
    sta q_f
    and #F_FAKE
    sta q_fake
    rts

; ---- v = the true value of item X ----
value_item:
    jsr q_item
    jmp value

; ---- v = the value of item X as if genuine ----
value_item_nofake:
    jsr q_item
    lda #0
    sta q_fake
    jmp value

; ---- v = the estimate of q_t / q_c / q_f: unknown counts as fair, a fake once known ----
estimate:
    lda q_f
    and #F_UNKNOWN
    beq est_cond
    lda #2
    sta q_c
est_cond:
    lda q_f
    and #F_KNOWNFAKE
    sta q_fake
    jmp value

estimate_item:
    jsr q_item
    jmp estimate

; ---- A = the space every owned item takes ----
space_used:
    lda #0
    sta tmp2
    ldx #MAX_ITEMS-1
su_loop:
    lda it_loc,x
    beq su_next
    ldy it_type,x
    lda item_size,y
    clc
    adc tmp2
    sta tmp2
su_next:
    dex
    bpl su_loop
    lda tmp2
    rts

; ---- X = the first free item slot, carry set when none ----
free_slot:
    ldx #0
fs_loop:
    lda it_loc,x
    beq fs_found
    inx
    cpx #MAX_ITEMS
    bne fs_loop
    sec
    rts
fs_found:
    clc
    rts

; ---- carry set when type A fits: a free slot and room in the garage ----
fits:
    sta tmp3
    jsr free_slot
    bcs fits_no
    jsr space_used
    ldx tmp3
    clc
    adc item_size,x
    bcs fits_no
    cmp g_cap
    beq fits_yes
    bcs fits_no
fits_yes:
    sec
    rts
fits_no:
    clc
    rts

; ---- add an item: q_t, q_c, q_f, paid in v; X = its index (carry set when full) ----
add_item:
    jsr free_slot
    bcs ai_done
    lda q_t
    sta it_type,x
    lda q_c
    sta it_cond,x
    lda q_f
    and #$ff - (F_STAND | F_BARGAIN)
    sta it_flags,x
    lda #LOC_SHELF
    sta it_loc,x
    lda v_lo
    sta it_paid_lo,x
    lda v_hi
    sta it_paid_hi,x
    lda #0
    sta it_res_lo,x
    sta it_res_hi,x
    clc
ai_done:
    rts

; ---- carry set when an item of type A is owned ----
owns:
    ldx #MAX_ITEMS-1
ow_loop:
    ldy it_loc,x
    beq ow_next
    cmp it_type,x
    beq ow_yes
ow_next:
    dex
    bpl ow_loop
    clc
    rts
ow_yes:
    sec
    rts

rep_up:
    lda g_rep
    cmp #5
    bcs ru_done
    inc g_rep
ru_done:
    rts

; ---- A = 25 in a fake wave, else 10 ----
fake_chance:
    lda g_fakeweeks
    beq fc_calm
    lda #25
    rts
fc_calm:
    lda #10
    rts

; ---- A = a random common item type whose category is in the mask A ----
random_type:
    sta tmp4
rt_loop:
    lda #NUM_COMMON
    jsr rnd_n
    tax
    ldy item_cat,x
    lda tmp4
    and bitmask,y
    beq rt_loop
    txa
    rts
bitmask:
    !byte 1, 2, 4, 8, 16, 32, 64, 128

; ---- A = the year's grails owned ----
grails_owned:
    lda #0
    sta s_n
    sta s_i
go_loop:
    lda s_i
    cmp g_ngrails
    beq go_done
    tax
    lda g_grails,x
    jsr owns
    bcc go_next
    inc s_n
go_next:
    inc s_i
    jmp go_loop
go_done:
    lda s_n
    rts
