; -----------------------------------------------------------
; Still Loading - a retro-business sim for the Commodore 64
; main.asm: start, the raster interrupt, the main loop
; -----------------------------------------------------------

!src "lib/acmelib/core/c64/hw.asm"
!src "defs.asm"
!src "hooks.asm"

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
    lda #BANK_KERNAL             ; BASIC out, KERNAL and I/O in
    sta CPU_PORT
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

!ifndef AUTOPLAY {
; ---- the pictures loaded at $c000 go under the I/O area, to $d800; the one at $c800 to $0400 ----
copy_hipics:
    lda #BANK_RAM             ; RAM everywhere
    sta CPU_PORT
    ldx #0
chp_loop:
!for i, 0, 7 {
    lda STATE + i*$100,x
    sta HIPICS + i*$100,x
}
!for i, 0, 3 {
    lda SCREEN + i*$100,x
    sta LOWPIC + i*$100,x
}
    lda #$20             ; no picture data on the text screen while the records load
!for i, 0, 3 {
    sta SCREEN + i*$100,x
}
    inx
    bne chp_loop
    lda #BANK_KERNAL
    sta CPU_PORT
    rts
}

; ---- the ROM's characters into the RAM under them, for VIC bank 3: with the character ROM
; in, a write to $d000-$dfff goes to the RAM ----
copy_charset:
    lda #BANK_CHARS             ; the character ROM in, no BASIC and no KERNAL
    sta CPU_PORT
    ldx #0
cc_loop:
    !for p, 0, 7 {
    lda CHARS_ROM + p * $100,x
    sta CHARSET + p * $100,x
    }
    inx
    bne cc_loop
    ldx #accents_end - accents
cc_accents:              ; the Hungarian letters over graphics characters the game does not use
    lda accents - 1,x
    sta CHARSET + FIRST_ACCENT * 8 - 1,x
    eor #$ff             ; and reversed, for the bar over a selected row
    sta CHARSET + (FIRST_ACCENT + REVERSED) * 8 - 1,x
    dex
    bne cc_accents
    lda #BANK_KERNAL
    sta CPU_PORT
    rts
!src "gfx/accents.asm"
accents_end:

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

!src "lib/still-loading-core/core/selftest.asm"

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
!src "lib/still-loading-core/core/text.asm"
!src "lib/still-loading-core/core/math.asm"
!src "lib/still-loading-core/core/sim.asm"
!src "lib/still-loading-core/core/sim2.asm"
!src "lib/still-loading-core/core/sim3.asm"
!src "pic.asm"
!ifndef AUTOPLAY {
!src "keys.asm"
!src "lib/still-loading-core/core/ui.asm"
!src "lib/still-loading-core/core/window.asm"
!src "lib/still-loading-core/core/center.asm"
!src "lib/still-loading-core/core/hub.asm"
!src "lib/still-loading-core/core/life.asm"
!src "lib/still-loading-core/core/info.asm"
!src "lib/still-loading-core/core/help.asm"
!src "lib/still-loading-core/core/screens.asm"
!src "lib/still-loading-core/core/shop.asm"
!src "lib/still-loading-core/core/title.asm"
!src "lib/still-loading-core/core/disk.asm"
!src "lib/still-loading-core/core/language.asm"
!src "lib/still-loading-core/core/editions.asm"
!src "lib/still-loading-core/core/showcase.asm"
!src "lib/still-loading-core/core/album.asm"
!src "lib/still-loading-core/core/story.asm"
!src "music.asm"
!src "lib/still-loading-core/core/texts.asm"
}
!src "lib/still-loading-core/core/gen/data.asm"
!ifdef AUTOPLAY {
year_tables:            ; no language file is loaded for the self-test
!src "lib/still-loading-core/core/gen/year_2027.asm"
!src "lib/still-loading-core/core/gen/selftest_2027.asm"
}
!src "gfx/hub.asm"
!src "gfx/year_digits.asm"
!ifndef AUTOPLAY {
!src "gfx/cat.asm"
!src "gfx/pic_title.asm"
!src "gfx/pic_market.asm"
}
program_end:
!ifndef AUTOPLAY {
!if program_end > LOADBUF { !error "the program runs into the place of a loaded year" }
} else {
!if program_end > STATE { !error "the program runs into the year's state" }
}

; ---- pictures outside the program: one under the I/O area (loaded over the year's state at $c000,
; moved to $d800 before the state is cleared), one at $0400 (loaded over the text screen) ----
!ifndef AUTOPLAY {
* = STATE
!pseudopc HIPICS {
hipics:
!src "gfx/pic_family.asm"
hipics_end:
}
!if hipics_end > HIPICS + $800 {
    !error "the pictures under the I/O area take more than 2K"
}
* = SCREEN
!pseudopc LOWPIC {
!src "gfx/pic_work.asm"
lowpic_end:
}
!if lowpic_end > LOWPIC + $400 {
    !error "the picture at $0400 takes more than 1K"
}

; ---- the end of the program lies after the text screen, where it is loaded ----
* = TOPCODE
!src "lib/still-loading-core/core/family.asm"
!src "lib/still-loading-core/core/diary.asm"
!if * > TOPCODE + $400 {
    !error "the program after the text screen takes more than 1K"
}
}
