; -----------------------------------------------------------
; keys.asm - the keyboard: read_key for core/ui.asm
; -----------------------------------------------------------

KEY_BACK = $5f           ; the left arrow key
KEY_RETURN = $0d

; ---- the keyboard: key = the PETSCII of a key pressed this frame (0 none) ----
read_key:
    jsr GETIN
    sta key
    ldx #4
rk_loop:
    cmp key_codes,x
    beq rk_bit
    dex
    bpl rk_loop
    rts
rk_bit:
    lda joynew
    ora key_bits,x
    sta joynew
    rts
; return and the cursor keys act like the joystick
key_codes: !byte KEY_RETURN, $91, $11, $9d, $1d
key_bits:  !byte JOY_FIRE, JOY_UP, JOY_DOWN, JOY_LEFT, JOY_RIGHT
