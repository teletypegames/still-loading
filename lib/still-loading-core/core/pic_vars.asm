; -----------------------------------------------------------
; pic_vars.asm - the pictures' variables
; -----------------------------------------------------------

; ---- the variables (the pointers are in zero page: rl_ptr, pd_src, pd_dict, pd_dst) ----
rl_n:    !byte 0
rl_rep:  !byte 0
rl_val:  !byte 0
pc_n:    !word 0
pic_h:   !byte 0         ; pic_draw: rows, first screen row
pic_row: !byte 0
band_r0: !byte 0         ; the bitmap band's rows: band_r0 .. band_r1-1 (band_r1 = 0: none)
band_r1: !byte 0
band_on: !byte 0         ; its raster lines
band_off: !byte 0
