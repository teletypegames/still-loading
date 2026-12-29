; -----------------------------------------------------------
; pointer.asm - the hand that points at things in the garage:
; two sprites, the white one over the black one. It glides from
; a point to the next
; -----------------------------------------------------------
POINTER_PTRS = SCREEN + $3f8
POINTER_LEFT = (24 + 2) / 2 ; the sprite's column * 2 where the fingertip is in the picture's first cell
POINTER_TOP  = 50 + HUB_ROW * 8
POINTER_ON   = %00000011

pt_shown: !byte 0        ; POINTER_ON when it is out
pt_x:     !byte 0        ; two dots each
pt_y:     !byte 0
pt_to_x:  !byte 0
pt_to_y:  !byte 0
pt_nod:   !byte 0, 1, 2, 1 ; it nods, a step each eight frames

; ---- to the point ui_hot; NEXT and MENU have none ----
pointer_show:
    ldx ui_hot
    cpx #HOT_NEXT
    bcs pointer_hide
    lda point_col,x
    asl
    asl
    adc #POINTER_LEFT
    sta pt_to_x
    lda point_line,x
    clc
    adc #POINTER_TOP
    sta pt_to_y
    lda pt_shown
    bne pt_done
    lda pt_to_x          ; it was away: it is there at once
    sta pt_x
    lda pt_to_y
    sta pt_y
    lda #WHITE
    sta VIC_SPRCOL
    lda #BLACK
    sta VIC_SPRCOL + 1
    sta VIC_SPRDW
    sta VIC_SPRDH
    sta VIC_SPRMC
    sta VIC_SPRPRI
    lda #(pointer0 & $3fff) / 64
    sta POINTER_PTRS
    lda #(pointer1 & $3fff) / 64
    sta POINTER_PTRS + 1
    lda #POINTER_ON
    sta pt_shown
    bne pt_place
pointer_hide:
    lda #0
    sta pt_shown
    sta VIC_SPREN
pt_done:
    rts

; ---- a frame: a quarter of the way that is left ----
pointer_move:
    lda pt_shown
    beq pt_done
    lda pt_x
    ldx pt_to_x
    jsr pt_step
    sta pt_x
    lda pt_y
    ldx pt_to_y
    jsr pt_step
    sta pt_y
pt_place:
    ldy #0
    lda pt_x
    asl
    sta VIC_SPRX
    sta VIC_SPRX + 2
    bcc pt_near
    ldy #POINTER_ON
pt_near:
    sty VIC_SPRXHI
    lda ui_flash
    lsr
    lsr
    lsr
    and #3
    tax
    lda pt_nod,x
    clc
    adc pt_y
    sta VIC_SPRY
    sta VIC_SPRY + 2
    lda pt_shown
    sta VIC_SPREN
    rts

; ---- A = A nearer to X ----
pt_step:
    sta tmp1
    stx tmp2
    sec
    sbc tmp2
    bcs pt_back
    eor #$ff             ; what is left, less one
    lsr
    lsr
    sec
    adc tmp1
    rts
pt_back:
    adc #2               ; (carry set) and three: rounded up
    lsr
    lsr
    eor #$ff
    sec
    adc tmp1
    rts
