; -----------------------------------------------------------
; disk.asm - the records on the disk: SL.REC, on the drive the
; game came from
; -----------------------------------------------------------

REC_START = rec_score_lo
REC_END   = rec_grails + 15

rec_load:
    lda #rec_namel
    ldx #<rec_fname
    ldy #>rec_fname
    jsr SETNAM
    lda #1
    ldx drive
    ldy #0               ; load to the address given
    jsr SETLFS
    lda #0
    ldx #<REC_START
    ldy #>REC_START
    jsr LOAD
    bcc rl_ok
    jsr rec_clear
rl_ok:
    rts

rec_clear:
    ldx #REC_END - REC_START - 1
    lda #0
rc_loop:
    sta REC_START,x
    dex
    bpl rc_loop
    rts

rec_save:
    lda #rec_scrl        ; scratch the old file first
    ldx #<rec_scratch
    ldy #>rec_scratch
    jsr SETNAM
    lda #15
    ldx drive
    ldy #15
    jsr SETLFS
    jsr OPEN
    lda #15
    jsr CLOSE
    lda #rec_namel
    ldx #<rec_fname
    ldy #>rec_fname
    jsr SETNAM
    lda #1
    ldx drive
    ldy #0
    jsr SETLFS
    lda #<REC_START
    sta ptr1
    lda #>REC_START
    sta ptr1+1
    lda #ptr1
    ldx #<REC_END
    ldy #>REC_END
    jmp SAVE

rec_fname: !text "SL.REC"
rec_namel = * - rec_fname
rec_scratch: !text "S0:SL.REC"
rec_scrl = * - rec_scratch
