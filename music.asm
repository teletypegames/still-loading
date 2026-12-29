; -----------------------------------------------------------
; music.asm - the songs on acmelib's tracker: SID voice 2 the
; bass and the drum, voice 3 the melody; voice 1 stays the
; effects'
; -----------------------------------------------------------

INS_BASS = 0             ; a plucked pulse
INS_LEAD = 1             ; a narrow pulse with a little vibrato
INS_BELL = 2             ; a ringing triangle

DRUM_FH = $28            ; the drum's noise pitch
DRUM_AD = $05            ; and its short decay

!source "lib/acmelib/core/c64/tracker.asm"

ins_ctrl: !byte $41, $41, $11
ins_ad:   !byte $09, $28, $0a
ins_sr:   !byte $00, $a8, $00
ins_pw:   !byte $08, $03, $08
ins_vdep: !byte 0, 4, 0
ins_vdel: !byte 0, 12, 0

!src "lib/still-loading-core/core/base/songs.asm"

!source "lib/acmelib/core/c64/tracker_vars.asm"
