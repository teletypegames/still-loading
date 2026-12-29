; -----------------------------------------------------------
; disk.asm - the files on the drive the game came from: the
; languages, the pictures, the records and the
; showcase (SL.REC), the saved year (SL.SAV).
; The machine gives +disk_in and +disk_out around the KERNAL's
; calls, and +disk_peek: A = the RAM's byte at (ptr1),y
; -----------------------------------------------------------

; ---- the files: their number is the index of file_name ----
FILE_REC      = 0
FILE_SAV      = 1
FILE_ENGLISH  = 2
FILE_HUNGARIAN = 3
FILE_GRAIL    = 4        ; name_grail ends in the grail's number
FILE_PHOTO    = 5        ; name_photo in the photo's

file_name_lo: !byte <name_rec, <name_sav, <name_english, <name_hungarian, <name_grail, <name_photo
file_name_hi: !byte >name_rec, >name_sav, >name_english, >name_hungarian, >name_grail, >name_photo
file_name_len: !byte name_sav - name_rec, name_english - name_sav, name_hungarian - name_english, name_grail - name_hungarian, name_photo - name_grail, names_end - name_photo
name_rec:       !text "SL.REC"
name_sav:       !text "SL.SAV"
name_english:   !text "ENGLISH", "00" ; the edition's digits; 2027's name has none
name_hungarian: !text "MAGYAR", "00"
name_grail:     !text "GRAIL01"
name_photo:     !text "PHOTO1"
names_end:

; ---- the commands of a saved file, by its number: scratch the old one, the new one takes its name ----
cmd_scratch_lo: !byte <cmd_scratch_rec, <cmd_scratch_sav
cmd_scratch_hi: !byte >cmd_scratch_rec, >cmd_scratch_sav
cmd_rename_lo:  !byte <cmd_rename_rec, <cmd_rename_sav
cmd_rename_hi:  !byte >cmd_rename_rec, >cmd_rename_sav
cmd_scratch_rec: !text "S0:SL.REC", KEY_RETURN, 0
cmd_scratch_sav: !text "S0:SL.SAV", KEY_RETURN, 0
cmd_rename_rec:  !text "R0:SL.REC=SL.NEW", KEY_RETURN, 0
cmd_rename_sav:  !text "R0:SL.SAV=SL.NEW", KEY_RETURN, 0
cmd_scratch_new: !text "S0:SL.NEW"
cmd_scratch_new_len = * - cmd_scratch_new
name_new:        !text "SL.NEW,P,W"
name_new_len = * - name_new

CMD_FILE  = 15           ; the drive's command channel
DATA_FILE = 2
LOAD_MISSING = 4         ; LOAD's error: no such file

dk_file:  !byte 0
dk_error: !byte 0
dk_end:   !word 0        ; the byte after the loaded file
dk_failed: !byte 0
dk_left:  !word 0        ; bytes to write
dk_code:  !byte 0

; ---- load file X to w: carry set on an error (A = the KERNAL's number), else dk_end is set ----
disk_load:
    stx dk_file
    jsr picture_off
    +disk_in
    ldy dk_file
    lda file_name_lo,y
    tax
    lda file_name_len,y
    pha
    lda file_name_hi,y
    tay
    pla
    jsr SETNAM
    lda #1
    ldx drive
    ldy #0               ; load to the address given
    jsr SETLFS
    lda #0
    ldx w_lo
    ldy w_hi
    jsr LOAD
    sta dk_error
    stx dk_end
    sty dk_end+1
    lda #0
    rol
    sta dk_failed
    +disk_out
    lda dk_failed
    lsr
    lda dk_error
    rts

; ---- write w bytes from ptr1 on as file X (FILE_REC, FILE_SAV): carry set on an error. The old
; file goes when the new one, SL.NEW, is on the disk ----
disk_save:
    stx dk_file
    lda #1
    sta dk_failed
    jsr picture_off
    +disk_in
    lda #cmd_scratch_new_len
    ldx #<cmd_scratch_new
    ldy #>cmd_scratch_new
    jsr SETNAM
    lda #CMD_FILE
    ldx drive
    ldy #CMD_FILE
    jsr SETLFS
    jsr OPEN
    bcs dsv_close
    jsr disk_status
    bcs dsv_close
    lda #name_new_len
    ldx #<name_new
    ldy #>name_new
    jsr SETNAM
    lda #DATA_FILE
    ldx drive
    ldy #DATA_FILE
    jsr SETLFS
    jsr OPEN
    bcs dsv_data
    jsr disk_status
    bcs dsv_data
    jsr disk_write
    lda #DATA_FILE
    jsr CLOSE
    jsr disk_status
    bcs dsv_close
    ldx dk_file
    lda cmd_scratch_hi,x
    tay
    lda cmd_scratch_lo,x
    jsr disk_command
    bcs dsv_close
    ldx dk_file
    lda cmd_rename_hi,x
    tay
    lda cmd_rename_lo,x
    jsr disk_command
    bcs dsv_close
    dec dk_failed        ; 0: all is well
    beq dsv_close
dsv_data:
    lda #DATA_FILE
    jsr CLOSE
dsv_close:
    lda #CMD_FILE
    jsr CLOSE
    +disk_out
    lda dk_failed
    lsr
    rts

; ---- the load address, then w bytes from ptr1 on, into DATA_FILE ----
disk_write:
    lda w_lo
    sta dk_left
    lda w_hi
    sta dk_left+1
    ldx #DATA_FILE
    jsr CHKOUT
    bcs dwr_done
    lda ptr1
    jsr CHROUT
    lda ptr1+1
    jsr CHROUT
dwr_loop:
    ldy #0
    +disk_peek
    jsr CHROUT
    jsr READST
    bne dwr_done         ; the drive takes no more: its status tells why
    inc ptr1
    bne dwr_count
    inc ptr1+1
dwr_count:
    lda dk_left
    bne dwr_low
    dec dk_left+1
dwr_low:
    dec dk_left
    lda dk_left
    ora dk_left+1
    bne dwr_loop
dwr_done:
    jmp CLRCHN

; ---- send the command at A (lo) Y (hi), then its status ----
disk_command:
    sta ptr2
    sty ptr2+1
    ldx #CMD_FILE
    jsr CHKOUT
    bcs dcm_failed
    ldy #0
dcm_loop:
    lda (ptr2),y
    beq dcm_sent
    sty dk_code
    jsr CHROUT
    ldy dk_code
    iny
    bne dcm_loop
dcm_sent:
    jsr CLRCHN
    ; fall through

; ---- the drive's status: carry set when it is an error (its number is 20 or more) or none comes ----
disk_status:
    ldx #CMD_FILE
    jsr CHKIN
    bcs dcm_failed
    jsr CHRIN
    sta dk_code          ; the number's first digit
    ldy #40              ; the rest of the line, at most this long
dst_loop:
    tya
    pha
    jsr READST
    bne dst_end
    jsr CHRIN
    cmp #KEY_RETURN
    beq dst_end
    pla
    tay
    dey
    bne dst_loop
    tya
    pha
dst_end:
    pla
    jsr CLRCHN
    lda dk_code
    cmp #$30             ; "0"
    bne dcm_bad
    clc
    rts
dcm_failed:
    jsr CLRCHN
dcm_bad:
    sec
    rts

; ============================================================
; the records
; ============================================================
REC_START = rec_score_lo
REC_END   = rec_edition + 15

rec_load:
    lda #<REC_START
    sta w_lo
    lda #>REC_START
    sta w_hi
    ldx #FILE_REC
    jsr disk_load
    bcc rl_done
    ldx #REC_END - REC_START - 1 ; no file, no records
    lda #0
rl_clear:
    sta REC_START,x
    dex
    bpl rl_clear
rl_done:
    rts

rec_save:
    lda #<REC_START
    sta ptr1
    lda #>REC_START
    sta ptr1+1
    lda #REC_END - REC_START
    sta w_lo
    lda #0
    sta w_hi
    ldx #FILE_REC
    jmp disk_save

; ============================================================
; a picture
; ============================================================

; ---- photo X (0 the first of the album, or PHOTO_EXPO) to LOADBUF: carry set when it is not there ----
photo_load:
    txa
    clc
    adc #$31             ; "1"
    sta name_photo + 5
    ldx #FILE_PHOTO
    bne pcl_load

; ---- the picture and the story of grail X (0 the first) to LOADBUF: carry set when they are not there ----
picture_load:
    inx
    txa
    ldy #$30             ; "0"
    cmp #10
    bcc pcl_digits
    sbc #10
    iny
pcl_digits:
    sty name_grail + 5
    ora #$30
    sta name_grail + 6
    ldx #FILE_GRAIL
pcl_load:
    lda #<LOADBUF
    sta w_lo
    lda #>LOADBUF
    sta w_hi
    jmp disk_load

; ============================================================
; a language's file
; ============================================================

; ---- the digits of an edition's file ----
ed_tens: !text "0893"
ed_ones: !text "0748"
EDITION_DIGITS = 2
language_name_len: !byte name_hungarian - name_english, name_grail - name_hungarian

; ---- load language X (0 English, 1 Hungarian) of the edition ed_wanted to TEXTS: carry set when it is not
; there or not whole ----
language_load:
    ldy ed_wanted
    lda ed_tens,y
    sta name_hungarian - EDITION_DIGITS
    sta name_grail - EDITION_DIGITS
    lda ed_ones,y
    sta name_hungarian - EDITION_DIGITS + 1
    sta name_grail - EDITION_DIGITS + 1
    lda language_name_len,x
    cpy #0
    bne lgl_named
    sec
    sbc #EDITION_DIGITS
lgl_named:
    sta file_name_len + FILE_ENGLISH,x
    lda #0
    sta text_id
    sta text_id+1
    lda #<TEXTS
    sta w_lo
    lda #>TEXTS
    sta w_hi
    inx
    inx                  ; FILE_ENGLISH, FILE_HUNGARIAN
    jsr disk_load
    bcs lgl_bad
    lda text_id
    cmp #<TEXT_ID
    bne lgl_bad
    lda text_id+1
    cmp #>TEXT_ID
    bne lgl_bad
    lda text_end
    cmp dk_end
    bne lgl_bad
    lda text_end+1
    cmp dk_end+1
    bne lgl_bad
    lda year_edition
    cmp ed_wanted
    bne lgl_bad
    clc
    rts
lgl_bad:
    lda #0               ; the words in memory are of no use
    sta text_id
    sta text_id+1
    sec
    rts

; ============================================================
; a saved year: the SAVE_PAGES pages of STATE
; ============================================================
SAVE_PAGES = 6           ; the first versions saved one less, without the diary
SAVE_PICKS = 6           ; the items chosen for a stand or the expo (ui_pick)
SAVE_ID    = $5302       ; "s" and the format's version: a new one when the year's state changes
SAVE_ID_FIRST = SAVE_ID - 1 ; with SAVE_PAGES - 1 pages

sv_pages:  !byte 0       ; the pages of the year in hand

; ---- carry set when the year could not be written ----
year_save:
    lda rng
    sta sv_rng
    lda rng+1
    sta sv_rng+1
    lda karl_seen
    sta sv_karl
    ldx #SAVE_PICKS - 1
ysv_pick:
    lda ui_pick,x
    sta sv_pick,x
    dex
    bpl ysv_pick
    lda ui_npick
    sta sv_npick
    lda #<SAVE_ID
    sta sv_id
    lda #>SAVE_ID
    sta sv_id+1
    lda #SAVE_PAGES
    sta sv_pages
    lda #>STATE
    jsr year_sum
    lda v_lo
    sta sv_sum
    lda v_hi
    sta sv_sum+1
    lda #<STATE
    sta ptr1
    sta w_lo
    lda #>STATE
    sta ptr1+1
    lda #SAVE_PAGES
    sta w_hi
    ldx #FILE_SAV
    jmp disk_save

; ---- the saved year into STATE: carry clear, or carry set and A = 0 no such file, 1 it is damaged,
; 2 the disk does not answer; the year in STATE stays then ----
YEAR_NONE    = 0
YEAR_DAMAGED = 1
YEAR_NODISK  = 2
year_load:
    lda #<LOADBUF
    sta w_lo
    lda #>LOADBUF
    sta w_hi
    ldx #FILE_SAV
    jsr disk_load
    bcc yld_there
    ldx #YEAR_NONE
    cmp #LOAD_MISSING
    beq yld_failed
    ldx #YEAR_NODISK
yld_failed:
    txa
    sec
    rts
yld_there:
    ldx #YEAR_DAMAGED
    lda dk_end
    bne yld_failed
    lda dk_end+1
    sec
    sbc #>LOADBUF
    sta sv_pages
    sec
    sbc #SAVE_PAGES - (SAVE_ID - $5300)
    cmp LOADBUF + sv_id - STATE ; the format goes with the length
    bne yld_failed
    cmp #<SAVE_ID_FIRST
    beq yld_format
    cmp #<SAVE_ID
    bne yld_failed
yld_format:
    lda LOADBUF + sv_id - STATE + 1
    cmp #>SAVE_ID
    bne yld_failed
    lda #>LOADBUF
    jsr year_sum
    ldx #YEAR_DAMAGED
    lda LOADBUF + sv_sum - STATE
    cmp v_lo
    bne yld_failed
    lda LOADBUF + sv_sum - STATE + 1
    cmp v_hi
    bne yld_failed
    ldx #0
yld_copy:
!for page, 0, SAVE_PAGES - 1 {
    lda LOADBUF + page * $100,x
    sta STATE + page * $100,x
}
    inx
    bne yld_copy
    lda sv_pages
    cmp #SAVE_PAGES
    beq yld_diary
    stx dg_count         ; (X = 0) none in that format
yld_diary:
    lda sv_rng
    sta rng
    lda sv_rng+1
    sta rng+1
    lda sv_karl          ; what Karl has said in either
    ora karl_seen
    sta karl_seen
    ldx #SAVE_PICKS - 1
yld_pick:
    lda sv_pick,x
    sta ui_pick,x
    dex
    bpl yld_pick
    lda sv_npick
    sta ui_npick
    clc
    rts

; ---- v = the checksum of the saved pages at page A, without sv_sum itself ----
year_sum:
    sta ptr1+1
    lda #<STATE
    sta ptr1
    sta v_lo
    sta v_hi
    ldx sv_pages
    ldy #0
ysm_loop:
    cpx sv_pages         ; sv_sum lies on the first page
    bne ysm_add
    cpy #<sv_sum
    beq ysm_next
    cpy #<(sv_sum + 1)
    beq ysm_next
ysm_add:
    lda (ptr1),y
    clc
    adc v_lo
    sta v_lo
    adc v_hi             ; the order counts too
    sta v_hi
ysm_next:
    iny
    bne ysm_loop
    inc ptr1+1
    dex
    bne ysm_loop
    rts
!if (<STATE) != 0 or (<LOADBUF) != 0 { !error "the saved year is copied page by page" }
