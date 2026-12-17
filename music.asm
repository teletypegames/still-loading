; -----------------------------------------------------------
; music.asm - the songs on acmelib's tracker: SID voice 2 the
; bass and the drum, voice 3 the melody; voice 1 stays the
; effects'. Both songs run a minor - f - c - g, four bars a
; pattern, 16 ticks a bar (2 ticks = an eighth).
;   0 the title song: an upbeat loading-screen tune
;   1 new year's eve: the same chords, slow, under the score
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

tune_speed:  !byte 6, 10
tune_ordalo: !byte <ord_tb, <ord_nb
tune_ordahi: !byte >ord_tb, >ord_nb
tune_ordblo: !byte <ord_tm, <ord_nm
tune_ordbhi: !byte >ord_tm, >ord_nm
tune_insa:   !byte INS_BASS, INS_BASS
tune_insb:   !byte INS_LEAD, INS_BELL

; ============================================================
; the title song
; ============================================================
ord_tb: !word pat_tb, 0
ord_tm: !word pat_tm1, pat_tm2, pat_tm1, pat_tm3, 0

; ---- a bar of eighths on a root, the drum on two and four ----
!macro bassbar .lo, .hi {
    !byte .lo, 2, .hi, 2, MDRUM, 2, .lo, 2, .lo, 2, .hi, 2, MDRUM, 2, .hi, 2
}
pat_tb:
    +bassbar O2+NA, O3+NA
    +bassbar O2+NF, O3+NF
    +bassbar O2+NC, O3+NC
    +bassbar O2+NG, O3+NG
    !byte MEND

pat_tm1:
    !byte O5+NE, 4, O5+NA, 2, O5+NG, 2, O5+NE, 4, O5+ND, 2, O5+NC, 2
    !byte O5+NC, 4, O5+ND, 2, O5+NE, 2, O4+NA, 8
    !byte O5+NG, 4, O5+NE, 2, O5+NG, 2, O6+NC, 4, O5+NB, 2, O5+NG, 2
    !byte O5+ND, 4, O4+NB, 2, O5+ND, 2, O5+NG, 8
    !byte MEND
pat_tm2:
    !byte O5+NA, 2, O5+NG, 2, O5+NE, 2, O5+NG, 2, O5+NA, 4, O6+NC, 4
    !byte O5+NA, 2, O5+NG, 2, O5+NF, 2, O5+NE, 2, O5+NC, 8
    !byte O5+NE, 2, O5+NG, 2, O6+NC, 4, O5+NB, 2, O5+NG, 2, O5+NE, 4
    !byte O5+ND, 4, O5+NE, 4, O4+NB, 8
    !byte MEND
pat_tm3:
    !byte O6+NC, 4, O5+NB, 4, O5+NA, 4, O5+NE, 4
    !byte O5+NF, 4, O5+NA, 4, O6+NC, 8
    !byte O5+NG, 2, O5+NE, 2, O5+NC, 2, O5+NE, 2, O5+NG, 4, O6+NC, 4
    !byte O5+NB, 4, O5+NG, 4, O5+ND, 4, MREST, 4
    !byte MEND

; ============================================================
; new year's eve
; ============================================================
ord_nb: !word pat_nb, 0
ord_nm: !word pat_nm, 0

pat_nb:
    !byte O2+NA, 12, O3+NE, 4, O2+NF, 12, O3+NC, 4
    !byte O2+NC, 12, O2+NG, 4, O2+NG, 12, O3+ND, 4
    !byte MEND
pat_nm:
    !byte O5+NE, 6, O5+ND, 2, O5+NC, 4, O5+ND, 4
    !byte O5+NC, 6, O4+NA, 2, O4+NA, 8
    !byte O4+NG, 4, O5+NC, 4, O5+NE, 4, O5+NG, 4
    !byte O5+NG, 6, O5+NF, 2, O5+ND, 8
    !byte MEND

opt_music: !byte 1       ; the songs play (there is no switch)

!source "lib/acmelib/core/c64/tracker_vars.asm"
