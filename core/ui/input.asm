; -----------------------------------------------------------
; input.asm - the input of a frame: fire held is the back key, a
; direction held repeats
; -----------------------------------------------------------

HOLD_FRAMES = 20         ; fire held this long goes back

; ---- the stick's fire: it chooses when released; held, it is the back key instead
; (the return key chooses at once) ----
read_hold:
    lda fire_now
    bne rh_done
    lda joyb
    and #JOY_FIRE
    beq rh_up
    lda joynew
    and #JOY_FIRE
    bne rh_press
    lda firehold
    beq rh_done
    inc firehold
    cmp #HOLD_FRAMES
    bcc rh_done
    lda #0
    sta firehold
    lda #KEY_BACK
    sta key
    rts
rh_press:
    lda #1
    sta firehold
    lda joynew
    and #$ff - JOY_FIRE
    sta joynew
    rts
rh_up:
    lda firehold
    beq rh_done
    lda #0
    sta firehold
    lda joynew
    ora #JOY_FIRE
    sta joynew
rh_done:
    rts

; ---- the directions repeat while held: joyrep = joynew + the repeats ----
read_repeat:
    jsr bar_flash
    jsr read_hold
    lda joyb
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    bne rr_held
    lda #0
    sta reptimer
    lda joynew
    sta joyrep
    rts
rr_held:
    lda joynew
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    beq rr_wait
    lda #18              ; the first repeat after 18 frames
    sta reptimer
    lda joynew
    sta joyrep
    rts
rr_wait:
    dec reptimer
    bne rr_none
    lda #4
    sta reptimer
    lda joynew
    ora joyb
    and #JOY_UP | JOY_DOWN | JOY_LEFT | JOY_RIGHT
    sta joyrep
    lda joynew
    and #JOY_FIRE
    ora joyrep
    sta joyrep
    rts
rr_none:
    lda joynew
    sta joyrep
    rts
