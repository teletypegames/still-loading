; -----------------------------------------------------------
; Still Loading - a retro-business sim for the Commodore 64
; main.asm: start, the raster interrupt, the main loop
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"

* = $0801
    !word basic_end, 2027
    !byte $9e
    !text "2061"
    !byte 0
basic_end:
    !word 0

start:
    sei
    lda #$7f
    sta CIA1_ICR         ; no CIA timer interrupt: the raster one runs the KERNAL's
    lda CIA1_ICR
    lda #$36             ; BASIC out, KERNAL and I/O in
    sta $01
    cld
    ldx #$ff
    txs
!ifndef AUTOPLAY {
    jsr copy_hipics
}
    jsr copy_charset
    lda CIA2_PA
    and #$fc
    ora #VIC_BANK3
    sta CIA2_PA
    lda #BLACK
    sta VIC_BORDER
    sta VIC_BG
    lda #D018_TEXT
    sta VIC_MEM
    lda #CR2_HIRES
    sta VIC_CR2
    lda #CR1_ON
    sta d011v
    sta VIC_CR1
    lda #0
    sta band_r1
    sta frame
    sta fheld
    sta joyprev
    ldx #0               ; the year's state
    txa
clr_state:
!for i, 0, 7 {
    sta STATE + i*$100,x
}
    inx
    bne clr_state
    jsr sfx_init
    lda #<irq_top
    sta IRQVEC
    lda #>irq_top
    sta IRQVEC+1
    lda #RAS_TOP
    sta VIC_RASTER
    lda VIC_CR1
    and #$7f
    sta VIC_CR1
    lda #1
    sta VIC_IRQEN
    sta VIC_IRQ
    cli
!ifdef AUTOPLAY {
    jmp selftest_run
} else {
    lda $ba              ; the drive the game came from
    cmp #8
    bcs st_drive
    lda #8
st_drive:
    sta drive
    lda #1
    sta ui_len
    lda #0
    sta in_year
    jsr rec_load
    jsr music_init
    lda #0
    jsr music_play       ; the title song from the splash on
    jsr intro_init
}

; ---- the main loop: one pass a frame ----
main_loop:
    lda frame
ml_wait:
    cmp frame
    beq ml_wait
    jsr read_input
!ifndef AUTOPLAY {
    jsr read_key
    jsr read_repeat
}
    jsr sfx_update
!ifndef AUTOPLAY {
    jsr music_update
}
    jsr ml_update
    jmp main_loop
ml_update:
    jmp (updvec)

; ---- joystick 2 / WASD+space: joyb held, joynew pressed this frame ----
read_input:
    jsr read_joy
    tax
    eor joyprev
    and joyb
    sta joynew
    stx joyprev
    rts

; ---- the ROM's characters into the RAM under them, for VIC bank 3: with the character ROM
; in, a write to $d000-$dfff goes to the RAM ----
!ifndef AUTOPLAY {
; ---- the pictures loaded at $c000 go under the I/O area, to $d800 ----
copy_hipics:
    lda #$34             ; RAM everywhere
    sta $01
    ldx #0
chp_loop:
!for i, 0, 7 {
    lda STATE + i*$100,x
    sta HIPICS + i*$100,x
}
    inx
    bne chp_loop
    lda #$36
    sta $01
    rts
}

copy_charset:
    lda #$31             ; the character ROM in, no BASIC and no KERNAL
    sta $01
    ldx #0
cc_loop:
    !for p, 0, 7 {
    lda CHARSET + p * $100,x
    sta CHARSET + p * $100,x
    }
    inx
    bne cc_loop
    lda #$36
    sta $01
    rts

; ============================================================
; the raster interrupt: the top half bitmap, the rest text
; ============================================================
irq_top:
    lda band_r1
    beq it_text
    lda band_r0
    bne it_later
    jsr irq_bitmap       ; the band starts at the top
    lda band_off
    ldx #<irq_off
    ldy #>irq_off
    bne it_next
it_later:
    jsr irq_text
    lda band_on
    ldx #<irq_on
    ldy #>irq_on
it_next:
    sta VIC_RASTER
    stx IRQVEC
    sty IRQVEC+1
    jmp it_done
it_text:
    jsr irq_text
it_done:
    inc frame
    lda #1
    sta VIC_IRQ
    jmp IRQ_EXIT_FULL

irq_on:
    jsr irq_bitmap
    lda band_off
    sta VIC_RASTER
    lda #<irq_off
    sta IRQVEC
    lda #>irq_off
    sta IRQVEC+1
    lda #1
    sta VIC_IRQ
    jmp IRQ_EXIT_SHORT

irq_off:
    jsr irq_text
    lda #RAS_TOP
    sta VIC_RASTER
    lda #<irq_top
    sta IRQVEC
    lda #>irq_top
    sta IRQVEC+1
    lda #1
    sta VIC_IRQ
    jmp IRQ_EXIT_SHORT

irq_bitmap:
    lda #D018_BITMAP     ; the memory first: bitmap mode with the text's $d018 would show STATE
    sta VIC_MEM
    lda #$18             ; multicolor
    sta VIC_CR2
    lda #$3b             ; bitmap on
    sta VIC_CR1
    rts

irq_text:
    lda d011v
    sta VIC_CR1
    lda #CR2_HIRES
    sta VIC_CR2
    lda #D018_TEXT
    sta VIC_MEM
    rts

!ifdef AUTOPLAY {
selftest_run:
    jsr clear_screen
    +pr 1, 1, WHITE, txt_st_title
    jsr selftest
    lda ui_fail
    bne str_fail
    +pr 3, 1, LGREEN, txt_st_pass
    lda #GREEN
    sta VIC_BORDER
    jmp str_info
str_fail:
    +pr 3, 1, LRED, txt_st_fail
    lda #RED
    sta VIC_BORDER
str_info:
    +pr 4, 1, LGREY, txt_st_year
    lda ui_slot
    jsr print_a
    +pr 5, 1, LGREY, txt_st_steps
    lda ui_step+1
    jsr print_hex
    lda ui_step
    jsr print_hex
    +pr 6, 1, LGREY, txt_st_hash
    lda hash+1
    jsr print_hex
    lda hash
    jsr print_hex
    +pr 7, 1, LGREY, txt_st_score
    jsr score
    lda p_score
    sta num
    lda p_score+1
    sta num+1
    lda p_score+2
    sta num+2
    jsr print_num
    +pr 8, 1, LGREY, txt_st_day
    lda g_day+1
    jsr print_hex
    lda g_day
    jsr print_hex
    +pr 9, 1, LGREY, txt_st_cash
    lda g_cash+2
    jsr print_hex
    lda g_cash+1
    jsr print_hex
    lda g_cash
    jsr print_hex
    +pr 10, 1, LGREY, txt_st_rng
    lda rng+1
    jsr print_hex
    lda rng
    jsr print_hex
    +pr 11, 1, LGREY, txt_st_pk
    lda pk
    jsr print_a
str_halt:
    jmp str_halt

txt_st_title: !scr "still loading self-test", 0
txt_st_pass:  !scr "pass", 0
txt_st_fail:  !scr "fail", 0
txt_st_year:  !scr "year  ", 0
txt_st_steps: !scr "steps ", 0
txt_st_hash:  !scr "hash  ", 0
txt_st_score: !scr "score ", 0
txt_st_day:   !scr "day   ", 0
txt_st_cash:  !scr "cash  ", 0
txt_st_rng:   !scr "rng   ", 0
txt_st_pk:    !scr "pk    ", 0
}

; ============================================================
!src "lib/acmelib/core/common/mul40.asm"
!src "lib/acmelib/core/common/print.asm"
!src "lib/acmelib/core/common/row_ptr.asm"
!src "lib/acmelib/core/common/cls.asm"
!src "lib/acmelib/core/common/start_edge.asm"
!src "lib/acmelib/core/c64/joy_wasd.asm"
!src "lib/acmelib/core/c64/sfx1.asm"
!src "sound.asm"
!src "lib/acmelib/core/c64/sfx1_vars.asm"
!src "text.asm"
!src "math.asm"
!src "sim.asm"
!src "sim2.asm"
!src "sim3.asm"
!src "pic.asm"
!ifndef AUTOPLAY {
!src "ui.asm"
!src "hub.asm"
!src "help.asm"
!src "screens.asm"
!src "shop.asm"
!src "title.asm"
!src "music.asm"
!src "texts.asm"
}
!src "gen/data.asm"
!ifdef AUTOPLAY {
!src "gen/selftest.asm"
}
!src "gfx/hub.asm"
!ifndef AUTOPLAY {
!src "gfx/pic_title.asm"
!src "gfx/pic_family.asm"
!src "gfx/pic_work.asm"
!src "gfx/pic_bench.asm"
!src "gfx/pic_news.asm"
!src "gfx/pic_expo.asm"
!src "gfx/pic_phone.asm"
}
program_end:
!if program_end > STATE {
    !error "the program runs into the year's state at $c000"
}

; ---- pictures that live in the RAM under the I/O area: loaded over the year's state at $c000,
; moved to $d800 before the state is cleared ----
!ifndef AUTOPLAY {
* = STATE
!pseudopc HIPICS {
hipics:
!src "gfx/pic_auction.asm"
!src "gfx/pic_market.asm"
hipics_end:
}
!if hipics_end > HIPICS + $800 {
    !error "the pictures under the I/O area take more than 2K"
}
}
