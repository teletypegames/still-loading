; -----------------------------------------------------------
; story.asm - the title's story and credits screens
; -----------------------------------------------------------

story_open:
    lda #<txt_t_story
    ldx #>txt_t_story
    jsr scr_begin
    lda #<story_text
    sta ptr2
    lda #>story_text
    sta ptr2+1
    lda #3
    sta prow
so_line:
    ldy #0
    lda (ptr2),y
    cmp #$ff
    beq so_menu
    lda #2
    sta pcol
    +ink LGREY
    lda ptr2
    ldx ptr2+1
    jsr print_z
    ldy #0               ; past the line's zero
so_skip:
    lda (ptr2),y
    iny
    cmp #0
    bne so_skip
    tya
    clc
    adc ptr2
    sta ptr2
    bcc so_inc
    inc ptr2+1
so_inc:
    inc prow
    jmp so_line
so_menu:
    +ink LGREY
    +opt 23, 3, title_init, txt_back
    lda #<title_init
    sta backvec
    lda #>title_init
    sta backvec+1
    jmp menu_start

credits_open:
    lda #<txt_t_credits
    ldx #>txt_t_credits
    jsr scr_begin
    lda #<credits_text
    sta ptr2
    lda #>credits_text
    sta ptr2+1
    lda #3
    sta prow
    jmp so_line
