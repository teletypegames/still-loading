; -----------------------------------------------------------
; pic_stream.asm - the pictures: skipping in the run-length stream
; (the game gives rl_get), a row count times 40
; -----------------------------------------------------------

; ---- skip pc_n (16 bits) stream bytes ----
rl_skip:
    lda pc_n
    ora pc_n+1
    beq rs_done
    jsr rl_get
    lda pc_n
    bne rs_lo
    dec pc_n+1
rs_lo:
    dec pc_n
    jmp rl_skip
rs_done:
    rts

; ---- pc_n = A * 40 (A < 32) ----
times40:
    asl
    asl
    asl
    sta pc_n             ; A * 8
    sta tmp1
    lda #0
    sta pc_n+1
    asl pc_n             ; A * 32
    rol pc_n+1
    asl pc_n
    rol pc_n+1
    lda pc_n
    clc
    adc tmp1
    sta pc_n
    bcc t4_done
    inc pc_n+1
t4_done:
    rts
