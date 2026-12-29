; -----------------------------------------------------------
; pieces.asm - small pieces of text: the condition, the reputation,
; the space, the grails, what an item cost
; -----------------------------------------------------------

; ---- the condition of flags A / cond X: "???" when unknown ----
print_cond:
    and #F_UNKNOWN
    beq pc_known
    +prc txt_unknown
    rts
pc_known:
    +prtab tx_cond_lo, tx_cond_hi
    rts

; ---- stars for the reputation ----
print_rep:
    ldx g_rep
    beq pr_none
pr_loop:
    stx tmp4
    lda #$2a             ; '*'
    jsr print_ch
    ldx tmp4
    dex
    bne pr_loop
    rts
pr_none:
    lda #$2d
    jmp print_ch

; ---- "18/24" ----
print_space:
    jsr space_used
    jsr print_a
    lda #$2f
    jsr print_ch
    lda g_cap
    jmp print_a

; ---- "2/5" ----
print_grails:
    jsr grails_owned
    jsr print_a
    lda #$2f
    jsr print_ch
    lda g_ngrails
    jmp print_a

; ---- the condition of ui_item ----
print_item_cond:
    ldx ui_item
    ldy it_flags,x
    lda it_cond,x
    tax
    tya
    jmp print_cond

; ---- what ui_item cost ----
print_paid:
    +ink WHITE
    ldx ui_item
    lda it_paid_lo,x
    sta v_lo
    lda it_paid_hi,x
    sta v_hi
    jmp print_vmoney
