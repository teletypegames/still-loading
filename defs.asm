; -----------------------------------------------------------
; defs.asm - the machine's memory, chips and own zero page; the
; game's constants and variables are in still-loading-core
; -----------------------------------------------------------

; ---- memory: the program $0801-$bfff (BASIC banked out), VIC bank 3 ----
CHARSET  = $d000         ; the ROM's characters, copied to the RAM under them (VIC bank 3 sees it)
SCREEN   = $c800         ; text screen; rows 0-14 hold the hub bitmap's colours
COLRAM   = $d800
COLOFF   = (>COLRAM) - (>SCREEN)
BITMAP   = $e000         ; the hub's bitmap (RAM under the KERNAL)
D018_TEXT   = $24        ; screen $c800, characters $d000
D018_BITMAP = $28        ; screen $c800, bitmap $e000
VIC_BANK3   = $00        ; $dd00 bits 0-1
CLS_COLOR = LGREY
DIM       = DGREY        ; faint text
STATE     = $c000        ; the state of a year: $c000-$c77f
HUBSCR    = $cc00        ; the hub picture's screen colours (rows 0-14), for the flashing point
HIPICS    = $d800        ; 2K of packed pictures in the RAM under the I/O area

SID_V1FL = $d400
SID_V1FH = $d401
SID_V1PL = $d402
SID_V1PH = $d403
SID_V1CR = $d404
SID_V1AD = $d405
SID_V1SR = $d406
CIA1_PA  = $dc00
CIA1_PB  = $dc01
CIA2_PA  = $dd00

JOY_UP    = $01
JOY_DOWN  = $02
JOY_LEFT  = $04
JOY_RIGHT = $08
JOY_FIRE  = $10

RAS_TOP  = 20            ; raster line of the top interrupt (in the border)

; ---- the machine's own zero page ----
jmask   = $31
keyprev = $34
keynew  = $35
d011v   = $3e
irqa    = $6d
musptr  = $fb            ; the tracker's pattern pointer

!src "lib/still-loading-core/core/defs.asm"
