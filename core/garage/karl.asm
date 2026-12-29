; -----------------------------------------------------------
; karl.asm - grandpa Karl calls: a word of advice the first time it
; fits (once a session each, at most one a day)
; -----------------------------------------------------------

NUM_KARL = 5
; the hint each call waits for (0: the first visit of the garage)
karl_when:  !byte 0, HINT_WRECK, HINT_SELL, HINT_FAMILY, HINT_EXPO
karl_seen:  !byte 0
karl_day:   !word $ffff

; ---- carry set and X the call when Karl has something to say ----
karl_pick:
    lda g_day
    cmp karl_day
    bne kp_go
    lda g_day+1
    cmp karl_day+1
    beq kp_no
kp_go:
    ldx #0
kp_loop:
    lda karl_seen
    and bitmask,x
    bne kp_next
    lda karl_when,x
    beq kp_yes
    and hint_mask
    bne kp_yes
kp_next:
    inx
    cpx #NUM_KARL
    bne kp_loop
kp_no:
    clc
    rts
kp_yes:
    lda karl_seen
    ora bitmask,x
    sta karl_seen
    lda g_day
    sta karl_day
    lda g_day+1
    sta karl_day+1
    sec
    rts

karl_screen:
    stx ui_i
    +window PLACE_PHONE, txt_t_karl, 3, 12
    +sfx SFX_FAMILY
    +at 4, 3
    +ink LBLUE
    ldx ui_i
    +prtab tx_karl_lo, tx_karl_hi
    jmp ok_menu
