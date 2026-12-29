; -----------------------------------------------------------
; hand.asm - an item in the hand: taken from the shelf (shelf_pick),
; used at a point
; -----------------------------------------------------------

; ---- the hand is empty when its item has left the shelf (sold, on the bench, in the expo) ----
hand_check:
    ldx ui_hand
    beq hc_done
    lda it_loc-1,x
    cmp #LOC_SHELF
    beq hc_done
    lda #0
    sta ui_hand
hc_done:
    rts

; ---- back on the shelf ----
hand_down:
    lda #0
    sta ui_hand
    +sfx SFX_MOVE
    jsr hub_label
    jmp hub_info

; ---- "back" of a screen the hand's item opened: the garage; else the list the item came from ----
sell_back:
    lda ui_hand
    bne hand_hub
    jmp sell_open
bench_back:
    lda ui_hand
    bne hand_hub
    jmp bench_open
hand_hub:
    jmp hub_init

hand_bench:
    lda g_benchbusy
    bne hbn_busy
    jmp job_screen
hbn_busy:
    jmp bench_open

; ---- onto the flea market stand (it stays on the shelf until the day) ----
hand_stand:
    ldx ui_item
    lda it_flags,x
    and #F_STAND
    bne hst_done
    jsr toggle_stand
    bcs hst_done
    lda #<txt_stand_full
    ldx #>txt_stand_full
    jmp say_no
hst_done:
    lda #0
    sta ui_hand
    jmp car_open

; ---- onto the expo's table ----
hand_expo:
    jsr next_expo
    cmp #$ff
    beq hex_open         ; the screen says why not
    tax
    lda g_expobooked,x
    bne hex_open
    jsr expo_prune
    lda ui_item
    jsr in_pick
    bcs hex_done
    ldy ui_npick
    cpy #MAX_EXPO
    bcs hex_full
    sta ui_pick,y
    inc ui_npick
hex_done:
    lda #0
    sta ui_hand
hex_open:
    jmp expo_open
hex_full:
    lda #<txt_table_full
    ldx #>txt_table_full
    jmp say_no
