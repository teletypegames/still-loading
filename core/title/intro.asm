; -----------------------------------------------------------
; intro.asm - the TTG intro (acmelib)
; -----------------------------------------------------------

INTRO_LROW = 3
INTRO_TIME = 200
TTG_INTRO_INK      = LBLUE
TTG_INTRO_PRESENTS = LGREY
TTG_INTRO_WASH     = introwash
!macro ttg_intro_next {
    jmp language_open
}
!src "lib/acmelib/ttg/screens/intro.asm"
!src "gfx/glyph_t.asm"
!src "gfx/glyph_g.asm"
introwash:
    !byte BLUE, BLUE, LBLUE, LBLUE, CYAN, WHITE, WHITE, CYAN
    !byte LBLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE
txt_ttgname:  !scr "Teletype Games"
txt_presents: !scr "presents"
