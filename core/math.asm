; -----------------------------------------------------------
; math.asm - the generator, multiply, divide, percent, the
; 24-bit cash (the same arithmetic as tools/sl/sim)
; -----------------------------------------------------------

; ---- xorshift16 (7, 9, 8): A = the new low byte ----
rng_next:
    lda rng+1
    lsr
    lda rng
    ror
    eor rng+1
    sta rng+1
    ror
    eor rng
    sta rng
    eor rng+1
    sta rng+1
    lda rng
    rts

; ---- A = 0..n-1 for n in A (1..255): (next * n) >> 8 ----
rnd_n:
    sta tmp1
    jsr rng_next
    ldx tmp1
    jsr mul8
    lda m_r+1
    rts

; ---- m_r (2 bytes) = A * X ----
mul8:
    sta m_t
    stx m_t+1
    lda #0
    sta m_r
    sta m_r+1
    ldx #8
m8_loop:
    asl m_r
    rol m_r+1
    asl m_t
    bcc m8_next
    lda m_r
    clc
    adc m_t+1
    sta m_r
    bcc m8_next
    inc m_r+1
m8_next:
    dex
    bne m8_loop
    rts

; ---- m_r (3 bytes) = v (16 bits) * A ----
mul16x8:
    sta m_t
    lda #0
    sta m_r
    sta m_r+1
    sta m_r+2
    lda v_lo
    sta m_a
    lda v_hi
    sta m_a+1
    lda #0
    sta m_a+2
m168_loop:
    lsr m_t
    bcc m168_shift
    lda m_r
    clc
    adc m_a
    sta m_r
    lda m_r+1
    adc m_a+1
    sta m_r+1
    lda m_r+2
    adc m_a+2
    sta m_r+2
m168_shift:
    asl m_a
    rol m_a+1
    rol m_a+2
    lda m_t
    bne m168_loop
    rts

; ---- m_r (3 bytes) /= A, A = the remainder ----
div24:
    sta m_t
    lda #0
    ldx #24
d24_loop:
    asl m_r
    rol m_r+1
    rol m_r+2
    rol
    bcs d24_sub          ; a 9th bit: surely bigger
    cmp m_t
    bcc d24_next
d24_sub:
    sbc m_t
    inc m_r              ; the bit shifted in was 0
d24_next:
    dex
    bne d24_loop
    rts

; ---- v = v * A / 100 (A = percent) ----
pct:
    jsr mul16x8
    lda #100
    jsr div24
    lda m_r
    sta v_lo
    lda m_r+1
    sta v_hi
    rts

; ---- v = v / A ----
div_v:
    pha
    lda v_lo
    sta m_r
    lda v_hi
    sta m_r+1
    lda #0
    sta m_r+2
    pla
    jsr div24
    lda m_r
    sta v_lo
    lda m_r+1
    sta v_hi
    rts

; ---- cash: earn v, spend v (also the month's sums) ----
earn:
    lda g_cash
    clc
    adc v_lo
    sta g_cash
    lda g_cash+1
    adc v_hi
    sta g_cash+1
    lda g_cash+2
    adc #0
    sta g_cash+2
    lda g_monthin
    clc
    adc v_lo
    sta g_monthin
    lda g_monthin+1
    adc v_hi
    sta g_monthin+1
    lda g_monthin+2
    adc #0
    sta g_monthin+2
    rts

spend:
    lda g_cash
    sec
    sbc v_lo
    sta g_cash
    lda g_cash+1
    sbc v_hi
    sta g_cash+1
    lda g_cash+2
    sbc #0
    sta g_cash+2
    lda g_monthout
    clc
    adc v_lo
    sta g_monthout
    lda g_monthout+1
    adc v_hi
    sta g_monthout+1
    lda g_monthout+2
    adc #0
    sta g_monthout+2
    rts

; ---- carry set when v <= cash (cash signed, v unsigned) ----
v_le_cash:
    lda g_cash+2
    bmi vlc_no
    bne vlc_yes
    lda g_cash
    cmp v_lo
    lda g_cash+1
    sbc v_hi
    rts                  ; C = cash >= v
vlc_yes:
    sec
    rts
vlc_no:
    clc
    rts

; ---- carry set when cash < 0 ----
cash_neg:
    lda g_cash+2
    asl
    rts

; ---- carry set when v >= w ----
v_ge_w:
    lda v_lo
    cmp w_lo
    lda v_hi
    sbc w_hi
    rts

; ---- v = v + A ----
v_add_a:
    clc
    adc v_lo
    sta v_lo
    bcc vaa_ok
    inc v_hi
vaa_ok:
    rts

; ---- the consent: carry set when at least two of the last three family events were attended ----
consent:
    lda g_hist
    and #7
    tax
    lda bits3,x
    cmp #2
    rts
bits3:
    !byte 0, 1, 1, 2, 1, 2, 2, 3

; ---- carry set when v can be paid: enough cash, and consent above the limit ----
can_pay:
    jsr v_le_cash
    bcc cp_no
    lda v_hi
    cmp #>CONSENT_LIMIT
    bcc cp_yes
    bne cp_big
    lda v_lo
    cmp #<(CONSENT_LIMIT+1)
    bcc cp_yes
cp_big:
    jmp consent
cp_yes:
    sec
cp_no:
    rts
