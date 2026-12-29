; -----------------------------------------------------------
; defs.asm - the machine's memory, chips and own zero page; the
; game's constants and variables are in still-loading-core
; -----------------------------------------------------------

; ---- memory: the program $0801-$90ff, a language's texts $9700-$bfff (BASIC banked out), VIC bank 3 ----
TEXTS    = $9700         ; the language file's place (english/, magyar/)
TEXTS_SIZE = $2900
LOADBUF  = $9100         ; a saved year on its way in, until it is known to be whole; a picture from the disk
LOADBUF_SIZE = $600
CHARSET  = $d000         ; the ROM's characters, copied to the RAM under them (VIC bank 3 sees it)
CHARS_ROM = $d800        ; the ROM's lower and upper case set
SCREEN   = $c800         ; text screen; the picture's rows hold the hub bitmap's colours
COLRAM   = $d800
COLOFF   = (>COLRAM) - (>SCREEN)
BITMAP   = $e000         ; the hub's bitmap (RAM under the KERNAL)
D018_TEXT   = $24        ; screen $c800, characters $d000
D018_BITMAP = $28        ; screen $c800, bitmap $e000
VIC_BANK3   = $00        ; $dd00 bits 0-1
CLS_COLOR = LGREY
DIM       = DGREY        ; faint text
STATE     = $c000        ; the state of a year: $c000-$c77f
HUBSAVE   = $fcc0        ; 336: what the frame in the garage covers (RAM under the KERNAL, the bitmap's rows 23-24: no
                         ; picture reaches them while the hub shows)
HUBKEEP   = $f680         ; 1200: the colours of the garage's picture (the bitmap's rows 18-21, the same way)
CATSAVE   = $fb30         ; 48: the cat without its tail
TOPCODE   = $cc00        ; 1K of the program after the text screen
HIPICS    = $d800        ; 2K of packed pictures in the RAM under the I/O area
LOWPIC    = $0400        ; 1K: a packed picture in the KERNAL's screen, which the game does not use
CPU_PORT  = $01          ; what the CPU sees; BASIC is always out:
BANK_CHARS  = $31        ; the character ROM, no KERNAL
BANK_RAM    = $34        ; RAM everywhere
BANK_IO     = $35        ; the I/O, no KERNAL
BANK_KERNAL = $36        ; the KERNAL and the I/O: the game's normal state

SID_V1FL = $d400
SID_V1FH = $d401
SID_V1PL = $d402
SID_V1PH = $d403
SID_V1CR = $d404
SID_V1AD = $d405
SID_V1SR = $d406
CIA1_PA  = $dc00
CIA1_PB  = $dc01
CIA1_TALO = $dc04        ; timer A
CIA2_PA  = $dd00

JOY_UP    = $01
JOY_DOWN  = $02
JOY_LEFT  = $04
JOY_RIGHT = $08
JOY_FIRE  = $10

RAS_TOP  = 20            ; raster line of the top interrupt (in the border)

; ---- the machine's own zero page ----
jmask   = $31
d011v   = $3e
musptr  = $fb            ; the tracker's pattern pointer

!src "lib/still-loading-core/core/base/defs.asm"
