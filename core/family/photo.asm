; -----------------------------------------------------------
; photo.asm - the photo on the garage's wall: the family's
; coming days and how things are at home
; -----------------------------------------------------------

family_open:
    +window PLACE_HOME, txt_t_family, 2, 15
    lda #UPCOMING_FAMILY
    sta ui_upcoming
    lda #3
    ldx #3
    jsr print_upcoming
    lda ui_top
    cmp #3
    bne fmo_lately
    +say 3, 1, LGREY, txt_fm_none
fmo_lately:
    ldx #6
    jsr line_row
    +say 7, 1, LGREY, txt_famlately
    jsr print_hist
    +say 8, 1, LGREY, txt_consent
    jsr print_consent
    jsr family_moods
    +ink LGREY
    +optback 14, 3, hub_init, txt_back
    jmp menu_start

; ---- rows 10-11: what Sunshine and Mirabelle say these days ----
family_moods:
    +at 10, 1
    +ink LBLUE
    ldx g_sunshine
    +prtab tx_sunshineline_lo, tx_sunshineline_hi
    +at 11, 1
    ldx g_mirabelle
    +prtab tx_mirabelleline_lo, tx_mirabelleline_hi
    rts

; ---- the garage's panel: the next two days, how it went lately ----
info_family:
    lda #UPCOMING_FAMILY
    sta ui_upcoming
    lda #2
    ldx #INFO_ROW
    jsr print_upcoming
    +say INFO_ROW + 2, 1, LGREY, txt_famlately
    jmp print_hist
