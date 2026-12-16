; -----------------------------------------------------------
; sound.asm - the effects (acmelib sfx1: SID voice 1)
; -----------------------------------------------------------

SFX_MOVE   = 0           ; the cursor moves
SFX_OK     = 1           ; a choice is taken
SFX_BAD    = 2           ; not possible
SFX_CASH   = 3           ; money in
SFX_NEXT   = 4           ; the calendar jumps
SFX_FAMILY = 5           ; a family moment

;           move  ok    bad   cash  next  family
sfxfreq:  !byte $30, $28, $08, $40, $10, $1c
sfxslide: !byte $00, $02, $ff, $04, $01, $01
sfxctrl:  !byte $11, $11, $21, $11, $81, $11
sfxad:    !byte $08, $09, $0a, $08, $0a, $0c
sfxdur:   !byte 3, 8, 12, 10, 12, 24

; ---- play effect A ----
!macro sfx .n {
    lda #.n
    jsr sfx_play
}

; ---- fire held (start_edge) ----
start_pressed:
    lda joyb
    and #JOY_FIRE
    rts
