; -----------------------------------------------------------
; The rules on a bare 6502: core/ without a screen, a sound or a
; picture, run by selftest_test.go. Assembled from the repo's root:
;   acme -f cbm -DAUTOPLAY=1 -o test.prg test/main.asm
; -----------------------------------------------------------

; ---- what a game's machine part gives the rules ----
BLACK = 0
WHITE = 1
RED = 2
GREEN = 5
YELLOW = 7
LRED = 10
LGREEN = 13
LGREY = 15
DIM = 11
SCREEN = $0400
COLRAM = $d800
COLOFF = (>COLRAM) - (>SCREEN)
STATE  = $c000
TEXTS  = $9000            ; the test puts a language file there
TEXTS_SIZE = $2900
BORDER = $d020
!source "core/defs.asm"

* = $1000
row_ptr:                 ; the screen address of row X
    lda row_lo,x
    sta scrlo
    sta collo
    lda row_hi,x
    sta scrhi
    clc
    adc #COLOFF
    sta colhi
    rts
mul40lo:
    !for r, 0, 24 { !byte <(r * 40) }
mul40hi:
    !for r, 0, 24 { !byte >(r * 40) }
row_lo:
    !for r, 0, 24 { !byte <(SCREEN + r * 40) }
row_hi:
    !for r, 0, 24 { !byte >(SCREEN + r * 40) }

!source "core/text.asm"
!source "core/math.asm"
!source "core/sim.asm"
!source "core/sim2.asm"
!source "core/sim3.asm"
!source "core/gen/data.asm"
; the year of the self-test: -DEDITION=1987 ...
!ifndef EDITION { EDITION = 2027 }
year_tables:
!if EDITION = 1987 {
!source "core/gen/year_1987.asm"
!source "core/gen/selftest_1987.asm"
}
!if EDITION = 1994 {
!source "core/gen/year_1994.asm"
!source "core/gen/selftest_1994.asm"
}
!if EDITION = 2027 {
!source "core/gen/year_2027.asm"
!source "core/gen/selftest_2027.asm"
}
!if EDITION = 2038 {
!source "core/gen/year_2038.asm"
!source "core/gen/selftest_2038.asm"
}
!if * > TEXTS { !error "the test program runs into the texts" }
