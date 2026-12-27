; Runs at E000: console output, graphics and screen dump.

; Jump table. These addresses must never change. The variables between the
; entries can be read and set by programs.
vc_reset:
    jp con_reset
vc_gfxread:
    jp gfx_read
vc_gfxwrite:
    jp gfx_write
vc_gfxfill:
    jp gfx_fill
    ret                             ; E00C and E00F: entries not in use
con_width2:
    defw 0                          ; width of the text area in dots
    ret
con_margin2:
    defw 0                          ; left margin in dots
vc_scroll:
    jp con_scroll_ix
con_margin:
    defb 10                         ; left margin, in 256-dot units
con_width:
    defw 240                        ; width of the text area, in 256-dot units
con_font:
    defw font
con_colour_mask:
    defb 0                          ; text colour, repeated in all four dots
    defb 0, 0
con_saver:
    defb 0                          ; not 0: screen saver on
    defb 0
con_colour:
    defb 0                          ; text colour 0-3
    defb 0
con_ay7:
    defb 0                          ; copy of sound chip register 7
con_scroll_pos:
    defb 0                          ; copy of the scroll register
vc_status:
    jp con_status
vc_in:
    jp con_in
vc_out:
    jp con_out
vc_blink:
    jp con_blink
vc_dump:
    jp con_print_screen

    defb 0x82                       ; not used
con_palette_tab:                    ; RRRGGGBB. Repeated because the high bits are the next dots
    defb 0x00, 0x73, 0xFD, 0xFF
    defb 0x00, 0x73, 0xFD, 0xFF
    defb 0x00, 0x73, 0xFD, 0xFF
    defb 0x00, 0x73, 0xFD, 0xFF
con_x:
    defw 0                          ; cursor, dots from the left margin
con_y:
    defb 0                          ; cursor, scan line of the top of the cell
    defb 0                          ; saved and restored together with con_y

; ----------------------------------------------------------------------
; con_reset (E047)
; v_conreset: clear the screen memory, set the mode, silence the sound chip
; and write the scroll register again, unchanged.
con_reset:
    xor a
    ld (con_margin2),a              ; no margin while clearing
    call con_clear_down
    ld a,(con_margin)
    ld hl,(con_width)
    add a,a                         ; margin and width are stored in 256-dot units; double them
    add hl,hl
    ld (con_margin2),a
    ld (con_width2),hl
    call con_set_mode
    ld a,7                          ; sound chip register 7: all channels off, port A = output
    out (AY_REG),a
    ld a,0xFF
    out (AY_DATA),a
    ld (con_ay7),a
    xor a                           ; scroll by 0
    jr con_scroll

; ----------------------------------------------------------------------
; con_scroll_ix (E06D)
; v_scroll: scroll by the number of lines in (IX+10).
con_scroll_ix:
    ld a,(ix+10)

; ----------------------------------------------------------------------
; con_scroll (E070)
; Scroll by A lines. The hardware adds the scroll register to the line address
; for both the video and the CPU, so nothing has to be moved.
con_scroll:
    ld b,a
    ld a,14                         ; sound chip register 14 = port A
    out (AY_REG),a
    ld a,(con_scroll_pos)
    add a,b
    ld (con_scroll_pos),a
    out (AY_DATA),a
    ret

; ----------------------------------------------------------------------
; con_set_mode (E07F)
; 4 colours, 512 dots. Out: Z if that mode was already on.
con_set_mode:
    ld a,(gfx_mode)
    and 0x30
    cp 0x20
    ld a,0x20
    ld (gfx_mode),a
    out (GFX_MODE),a
    ret

; ----------------------------------------------------------------------
; con_palette (E08E)
; Control code 03: set the palette.
con_palette:
    ld hl,con_palette_tab
    jr con_palette_go

; ----------------------------------------------------------------------
; con_blank (E093)
; Control code 02: palette all black. The screen saver uses it too.
con_blank:
    ld h,0                          ; HL below 0100 means black
con_palette_go:
    ld c,0
con_palette_loop:
    ld a,h
    or a
    jr z,con_palette_out
    ld a,(hl)
    inc hl
con_palette_out:
    cpl                             ; the colour register is inverted
    out (GFX_COLOUR),a
    ld a,(gfx_mode)
    or c                            ; palette entry, and bit 7 = write
    or 0x80
    out (GFX_MODE),a
    ld b,0x13                       ; hold it for one scan line (64 us)
con_palette_wait:
    djnz con_palette_wait
    and 0x7F
    out (GFX_MODE),a
    inc c
    ld a,c
    cp 0x10
    jr c,con_palette_loop
    ld a,(gfx_mode)
    out (GFX_MODE),a
    ret

; ----------------------------------------------------------------------
; con_set_colour (E0BC)
; Set text colour A (0-3), repeated in all four dots of a byte.
con_set_colour:
    and 3
    ld (con_colour),a
    ld c,a
    add a,a
    add a,a
    or c
    add a,a
    add a,a
    or c
    add a,a
    add a,a
    or c
    ld (con_colour_mask),a
    ret

; ----------------------------------------------------------------------
; gfx_write (E0CF)
; v_gfxwrite: write A to graphics memory at HL (0000-7FFF).
gfx_write:
    ld b,a
    ld a,h
    or a
    ret m                           ; out of range
    di
    ld a,(SYSREG)
    or 8                            ; bit 3: graphics memory on
    out (SYSREG_PORT),a
    ld (hl),b
    and 0xF7
    out (SYSREG_PORT),a
    ei
    ret

; ----------------------------------------------------------------------
; gfx_fill (E0E2)
; v_gfxfill: fill B bytes with A, from graphics address HL and at most to the
; end of the line. Out: HL = address after the last byte.
gfx_fill:
ifdef V203W
    ld c,a
    add hl,hl                       ; now H = line, L = 2 x column
    ld e,l
    ld a,b
    add a,a
    jr c,gfx_fill_clip              ; more than 127 bytes, or
    add a,l
    ld l,a
    jr nc,gfx_fill_go               ; past the end of the line:
gfx_fill_clip:
    ld l,0                          ; stop at the start of the next line
    srl e
    ld a,0x80
    sub e
    ld b,a
    inc h
    jr nz,gfx_fill_go
    scf
gfx_fill_go:
    rr h                            ; HL = end address
    rr l
    push hl
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
    xor a
    ld a,b                          ; odd number of bytes: one the slow way
    rra
    jr nc,gfx_fill_pairs
    dec hl
    ld (hl),c
gfx_fill_pairs:
    or a
    jr z,gfx_fill_end
    ld de,0
    ex de,hl                        ; swap the stack pointer in, and push the rest
    add hl,sp
    ex de,hl
    ld sp,hl
    ld b,c
gfx_fill_push:
    push bc
    dec a
    jr nz,gfx_fill_push
    ex de,hl
    ld sp,hl
gfx_fill_end:
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    ei
    pop hl
    ret
else                                ; faster: four pushes per round, not one. Same length, same results
    ld c,a
    res 7,h                         ; addresses wrap at 8000
    ld a,l
    or 0x80
    neg                             ; bytes left on the line, 1-128
    cp b
    jr nc,gfx_fill_fits
    ld b,a
gfx_fill_fits:
    ld e,b
    ld d,0
    add hl,de                       ; HL = end address
    push hl
    di
    ld a,(SYSREG)
    or 8                            ; also clears the carry flag
    out (SYSREG_PORT),a
    ld a,b                          ; odd number of bytes: one the slow way
    rra
    jr nc,gfx_fill_pairs
    dec hl
    ld (hl),c
gfx_fill_pairs:
    ex de,hl                        ; swap the stack pointer in, and push the rest
    ld l,h                          ; H is 0
    add hl,sp
    ex de,hl
    ld sp,hl
    ld b,c
    rra                             ; A = pairs: first one, then two, then the rest in fours
    jr nc,gfx_fill_two
    push bc
gfx_fill_two:
    rra
    jr nc,gfx_fill_four
    push bc
    push bc
gfx_fill_four:
    and 0x1F
    jr z,gfx_fill_end
gfx_fill_push:
    push bc
    push bc
    push bc
    push bc
    dec a
    jr nz,gfx_fill_push
gfx_fill_end:
    ex de,hl
    ld sp,hl
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    ei
    pop hl
    ret
    defb 0                          ; not used
endif

; ----------------------------------------------------------------------
; gfx_read (E126)
; v_gfxread: read graphics memory at HL (0000-7FFF) to A.
gfx_read:
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
    ld b,(hl)
    and 0xF7
    out (SYSREG_PORT),a
    ei
    ld a,b
    ret

; ----------------------------------------------------------------------
; con_address (E136)
; Out: HL = graphics address of the cursor, A = mask for its first dot.
; A dot is two bits, and the leftmost dot is in bits 1-0.
con_address:
    ld hl,(con_x)
    ld de,(con_margin2)
    add hl,de
    ld a,(con_y)
    ld c,a
    ld a,3                          ; dot within the byte
    and l
    ld b,a
    srl h                           ; HL = line x 128 + dot / 4
    rr l
    ld h,c
    srl h
    rr l
    ld a,b
    or a
    ld a,3
    ret z
con_address_shift:
    rlca
    rlca
    djnz con_address_shift
    ret

; ----------------------------------------------------------------------
; con_clear_down (E159)
; Clear from the cursor line to the end of the screen memory.
con_clear_down:
    ld bc,0x0100

; ----------------------------------------------------------------------
; con_clear_lines (E15C)
; Clear BC scan lines from the cursor line, but not past the end of memory.
con_clear_lines:
    push bc
    call con_address
    ld a,l
    and 0x80
    ld l,a
    pop bc
con_clear_loop:
    ld a,b
    or c
    ret z
    push bc
    ld b,0x80                       ; 128 bytes
    xor a
    call gfx_fill
    pop bc
    ld a,h
    or a
    ret m                           ; past line 255
    dec bc
    jr con_clear_loop

; ----------------------------------------------------------------------
; con_clear_cell (E176)
; Clear the character cell (6 x 10 dots) at the cursor.
con_clear_cell:
    push bc
    call con_address
    cpl
    ld c,a
    ld d,10
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
con_cell_row:
    push hl
    ld e,c
    ld a,(hl)
    ld b,6                          ; 6 dots
con_cell_dot:
    and e
    rlc e
    rlc e
    jp c,con_cell_dot2
    ld (hl),a
    inc l
    ld a,(hl)
con_cell_dot2:
    djnz con_cell_dot
    ld (hl),a
    pop hl
    dec d
    jr z,con_cell_end
    ld a,0x80                       ; next line
    add a,l
    ld l,a
    jr nc,con_cell_row
    inc h
    jp p,con_cell_row
con_cell_end:
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    ei
    pop bc
    ret

; ----------------------------------------------------------------------
; con_draw_char (E1AF)
; Draw character A at the cursor, by XOR. See font.asm for the format.
con_draw_char:
    ld hl,(con_font)
    inc hl                          ; first character code
    inc hl
    sub (hl)
    ret c
    inc hl                          ; number of characters
    cp (hl)
    ret nc
    inc hl                          ; to the offset table
    inc hl
    inc hl
    ld e,a
    ld d,0
    add hl,de
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    push iy
    ld iy,(con_font)
    add iy,de
    ld a,(iy+1)                     ; height
    ld b,a
    or a
    jp z,con_draw_ret
    push bc
    call con_address
    pop bc
    ld c,a
    ld a,(con_colour_mask)          ; colour
    and c
    ld c,a
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
con_draw_row:
    push hl
    ld d,(iy+2)
    ld a,d
    cp 0x88                         ; short cut for the common pattern X...X
    jr z,con_draw_88
    ld a,c                          ; C = mask with colour for the first dot
con_draw_dot:
    sla d
    jp nc,con_draw_no_dot
    jr z,con_draw_last              ; last dot of the row
    ld e,a
    xor (hl)
    ld (hl),a
    ld a,e
    jp con_draw_next
con_draw_no_dot:
    jr z,con_draw_row_end           ; no more dots in this row
con_draw_next:
    rlca                            ; next dot; into the next byte if the mask went round
    jp nc,con_draw_next2
    rlca
    jr con_draw_byte
con_draw_next2:
    rlca
    jp nc,con_draw_dot
con_draw_byte:
    inc l
    jp con_draw_dot
con_draw_88:
    ld a,c                          ; the two dots are four apart: same mask, next byte
    xor (hl)
    ld (hl),a
    ld a,c
    inc l
con_draw_last:
    xor (hl)
    ld (hl),a
con_draw_row_end:
    pop hl
    dec b
    jr z,con_draw_end
    inc iy
    ld de,0x0080
    xor a
    adc hl,de
    jp p,con_draw_row
con_draw_end:
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    ei
con_draw_ret:
    pop iy
    ret

; ----------------------------------------------------------------------
; con_invert_line (E22F)
; Invert 6 dots at the cursor: underline and cursor. Returns with interrupts
; off.
con_invert_line:
    call con_address
    di
    cpl
    ld c,a
    ld e,6
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
con_invert_byte:
    ld a,(hl)
con_invert_dot:
    xor c
    dec e
    jr z,con_invert_end
    rlc c
    rlc c
    jr c,con_invert_dot
    ld (hl),a
    inc l
    jr con_invert_byte
con_invert_end:
    ld (hl),a
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    ret

; ----------------------------------------------------------------------
; con_print_screen (E254)
; v_dump: print the screen as Epson graphics, 32 strips of 8 lines.
; Interrupts are off, and the printer is reached through the BIOS.
con_print_screen:
    di
    push ix
    ld hl,0
    add hl,sp
    ld (dump_sp),hl
    ld hl,dump_stack                ; own stack
    ld sp,hl
    call dump_text
    defb CH_CR, CH_ESC, "A", 0x08, 0x00
    ld hl,5                         ; strip address; 5 bytes = 20 dots of margin
    ld b,0x20
dump_strip:
    push bc
    push hl
    ld b,0x78                       ; 120 bytes = 480 dots
    xor a
    ld (dump_count),a
    inc a
    ld (dump_col),a
    ld (dump_width),a
    ld ix,dump_measure              ; first round: find the last column that is not empty
    call dump_bytes
    call dump_text
    defb CH_ESC, "K", 0x00
    ld a,(dump_width)
    add a,a                         ; dots to print: 4 per byte
    add a,a
    push af
    call dump_char
    pop af
    ld a,0
    adc a,0
    call dump_char
    pop hl
    push hl
    ld a,(dump_width)
    ld b,a
    ld ix,dump_char                 ; second round: print them
    call dump_bytes
    call dump_text
    defb CH_CR, CH_LF, 0x00
    pop hl
    ld de,0x0400                    ; 8 lines down
    add hl,de
    pop bc
    djnz dump_strip
    call dump_text
    defb CH_ESC, "A", 0x0C, 0x00
dump_exit:
    ld hl,(dump_sp)                 ; also the way out when the printer fails
    ld sp,hl
    pop ix
    ret

; ----------------------------------------------------------------------
; dump_bytes (E2C5)
; Go through B bytes from HL. For each dot column, gather 8 lines in A and
; call IX.
dump_bytes:
    ld c,3
dump_dot:
    push hl
    push bc
    ld b,0x80                       ; top line in bit 7
    ld d,0
dump_line:
    push bc
    ld a,(SYSREG)
    ld c,a
    or 8
    out (SYSREG_PORT),a
    ld b,(hl)
    ld a,c
    out (SYSREG_PORT),a
    ld a,b
    ld bc,0x0080
    add hl,bc
    pop bc
    and c                           ; any colour but 0 counts
    jr z,dump_line2
    ld a,d
    or b
    ld d,a
dump_line2:
    rrc b
    jr nc,dump_line
    ld a,d
    ld de,dump_after
    push de
    jp (ix)
dump_after:
    pop bc
    pop hl
    rlc c
    rlc c
    jr nc,dump_dot
    inc hl
    djnz dump_bytes
    ret

; ----------------------------------------------------------------------
; dump_measure (E2FD)
; For the first round: note the last byte column with something in it.
dump_measure:
    or a
    jr z,dump_measure2
    ld a,(dump_col)
    ld (dump_width),a
dump_measure2:
    ld a,(dump_count)
    inc a
    ld (dump_count),a
    and 3
    ret nz
    ld a,(dump_col)
    inc a
    ld (dump_col),a
    ret

; ----------------------------------------------------------------------
; dump_text (E318)
; Print the text after the CALL, up to a 0.
dump_text:
    pop hl
    ld a,(hl)
    inc hl
    push hl
    or a
    ret z
    call dump_char
    jr dump_text

; ----------------------------------------------------------------------
; dump_char (E323)
; Send A to the printer, through LIST in the CP/M BIOS.
dump_char:
    ld c,a
    ld hl,(0x0001)                  ; address of WBOOT, the second entry in the BIOS table
    ld a,l                          ; no BIOS there: give up
    cp 3
    jr nz,dump_exit
    ld l,15                         ; LIST is the sixth entry, BIOS + 0F
    ld de,dump_char_ret
    push de
    jp (hl)
dump_char_ret:
    di
    ret nc                          ; carry: printer error
    jr dump_exit

dump_width:
    defb 1                          ; bytes to print, up to the last with something in it
dump_col:
    defb 1                          ; byte being looked at
dump_count:
    defb 0                          ; dots so far
dump_sp:
    defw 0
; Stack for the screen dump. What the ROM holds here is leftovers.
    defb 0x3C, 0xCD, 0x47, 0x2D, 0xC1, 0xD1, 0xE1, 0x01, 0xAC, 0x31, 0xC5, 0xD5, 0x3E, 0x0D, 0xC3
    defb 0x51, 0x04, 0xC1, 0x01, 0xA7, 0x31, 0xC5, 0xCD, 0x54, 0x0B, 0xFE, 0x3A, 0xCC, 0x54, 0x0B
dump_stack:

; ----------------------------------------------------------------------
; con_blink (E35A)
; v_blink: called 5 times a second from the timer interrupt.
con_blink:
    ld a,(con_cursor)
    and 3
    ret nz                          ; the cursor is off, or output is in progress
    jp con_toggle_cursor

; ----------------------------------------------------------------------
; con_status (E363)
; Console input status: A = FF and NZ if there is something to read.
con_status:
    ld a,(con_answer)
    cp con_answer % 256             ; end of the screen size answer: ask the keyboard
    jp z,v_kbd_st
    ld a,0xFF
    ret

; ----------------------------------------------------------------------
; con_in (E36E)
; Console input. The answer to code 1F comes first, then the keyboard.
con_in:
    xor a
    ld (con_out_count),a            ; let the cursor be drawn at once again
    ld hl,(con_answer)
    ld a,l
    cp con_answer % 256
    jp z,v_kbd_get
    ld a,(hl)
    inc hl
    ld (con_answer),hl
    ret

; ----------------------------------------------------------------------
; con_out (E381)
; Console output of A. FF rings the bell.
con_out:
    ld c,a
    inc a
    jp z,con_bell
    ld hl,0                         ; own stack
    add hl,sp
    ld (con_sp),hl
    ld sp,con_stack
    push bc
    di
    ld hl,(con_saver_time)
    ld a,h
    or l
    call z,con_palette
    ld hl,7200                      ; 7200 blinks = 24 minutes to the screen saver
    ld (con_saver_time),hl
    ld hl,con_cursor                ; bit 0: output in progress
    ld a,(hl)
    or 1
    ld (hl),a
    and 4                           ; cursor on the screen: take it away
    call nz,con_toggle_cursor
    ei
    pop bc
con_out_call:
    call con_first                  ; the first call goes to con_first; it then puts con_char here
    ld hl,con_cursor
    ld a,(hl)
    and 0xFE
    ld (hl),a
    and 2                           ; cursor turned off
    jr nz,con_out_end
    ld hl,con_out_count             ; draw the cursor again, but only for the first 3 characters since the last input
    inc (hl)
    ld a,(hl)
    cp 4
    call c,con_toggle_cursor
    ei
con_out_end:
    ld hl,(con_sp)
    ld sp,hl
    ret

con_sp:
    defw 0                          ; the caller's SP
    defs 50, 0x3F                   ; stack for console output
con_stack:
con_last_y:
    defb 0                          ; con_y on the last line
con_last_x:
    defw 0                          ; con_x in the last column
con_end_addr:
    defw 0                          ; graphics address of the last column, one scan line below the last text line
con_size_text:
    defb 0x1E                       ; answer to code 1F
con_size_rows:
    defb 0                          ; rows + 20h
con_size_cols:
    defb 0                          ; columns + 20h
con_answer:                         ; next byte of the answer; = con_answer when there is none
    defw con_answer
con_line_clear:
    defb 1                          ; not 0: the rest of the line is known to be empty
con_below_clear:
    defb 1                          ; not 0: so are the lines below
con_goto_state:
    defb 0                          ; 0, or 1/21 = row comes next, 2/22 = column comes next
con_attr:
    defb 0                          ; bit 0 inverse, bit 1 underline
con_alt:
    defb 0                          ; not 0: alternative characters
con_cursor:
    defb 1                          ; bit 0 output in progress, bit 1 cursor off, bit 2 cursor visible
con_saver_time:
    defw 7200                       ; blinks left to the screen saver
con_out_count:
    defb 0x63                       ; characters since the last input

; ----------------------------------------------------------------------
; con_first (E413)
; First output after start-up: work out the screen size, clear the screen.
con_first:
    push bc
    call con_reset
    ld hl,0x0100                    ; rows = 256 / 10
    ld de,-10
    ld b,0xFF
con_first_rows:
    inc b
    add hl,de
    jr c,con_first_rows
    ld a,b
    add a,0x20
    ld (con_size_rows),a
    call con_set_row
    ld (con_last_y),a
    ld hl,(con_width2)              ; columns = width / 6
    inc hl
    ld de,-6
    ld b,0xFF
con_first_cols:
    inc b
    add hl,de
    jr c,con_first_cols
    ld a,b
    add a,0x20
    ld (con_size_cols),a
    call con_set_col
    ld (con_last_x),hl
    call con_address
    ld de,0x0500                    ; end of the last text line
    add hl,de
    ld (con_end_addr),hl
    call con_normal
    call con_palette
    call con_clear
    ld hl,con_char
    ld (con_out_call+1),hl
    pop bc

; ----------------------------------------------------------------------
; con_char (E462)
; Handle character C.
con_char:
    ld hl,con_goto_state
    ld a,(hl)                       ; not 0: in the middle of a Go to
    or a
    jr z,con_char_normal
    rrca
    jr nc,con_goto_col
    ld a,c                          ; row, for code 11 with 20h added
    sub (hl)
    add a,2
    ld b,a
    inc (hl)

; ----------------------------------------------------------------------
; con_set_row (E472)
; Set the row to B - 1.
con_set_row:
    ld a,-10
con_row_loop:
    add a,10
    djnz con_row_loop
    ld (con_y),a
    ret
con_goto_col:
    ld a,c
    sub (hl)
    add a,3
    ld b,a
    ld (hl),0

; ----------------------------------------------------------------------
; con_set_col (E483)
; Set the column to B - 1.
con_set_col:
    ld hl,-6
    ld de,6
con_col_loop:
    add hl,de
    djnz con_col_loop
    ld (con_x),hl
    ret
con_char_normal:
    ld a,c
    cp 0x20
    jr c,con_control
    ld a,(con_alt)                  ; alternative characters on?
    or a
    ld a,c
    jr z,con_char_draw
    cp 0x5B                         ; 5B-5D -> 80-82, 7B-7E -> 83-86
    jr c,con_char_draw
    cp 0x5E
    jr c,con_alt_upper
    cp 0x7B
    jr c,con_char_draw
    cp 0x7F
    jr nc,con_char_draw
    add a,8
    jr con_char_draw
con_alt_upper:
    add a,0x25
con_char_draw:
    ld b,a
    ld a,(con_line_clear)
    or a                            ; clear the cell first, unless the line is known to be empty
    call z,con_clear_cell
    ld a,(con_attr)                 ; attributes: bit 0 = inverse, bit 1 = underline
    or a
    jr nz,con_char_attr
    ld a,b
    call con_draw_char
    jp con_right
con_char_attr:
    rrca
    jr c,con_char_inverse
    ld a,b
    call con_draw_char
    jr con_char_underline
con_char_inverse:
    push af
    ld hl,con_y                     ; inverse: the character one line down, then XOR with a solid block
    inc (hl)
    push hl
    ld a,b
    call con_draw_char
    pop hl
    dec (hl)
    ld a,0x7F                       ; block
    call con_draw_char
    pop af
    rrca
    jr nc,con_right
con_char_underline:
    ld a,(con_y)
    push af
    add a,8
    ld (con_y),a
    call con_invert_line
    ei
    pop af
    ld (con_y),a
    jr con_right

; ----------------------------------------------------------------------
; con_control (E4F8)
; Control codes 00-1F.
con_control:
    ld hl,con_control_tab
    rlc c
    ld b,0
    add hl,bc
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    jp (hl)
con_nothing:
    ret

; ----------------------------------------------------------------------
; con_right (E506)
; Code 18: cursor right, and on to the next line at the end.
con_right:
    ld hl,(con_x)
    ld de,6
    add hl,de
    ld (con_x),hl
    call con_at_end
    ret nc
    call con_cr
    jr con_lf

; ----------------------------------------------------------------------
; con_at_end (E519)
; Carry if the cursor is past the last column.
con_at_end:
    ld hl,(con_last_x)
    ld de,(con_x)
    xor a
    sbc hl,de
    ret

; ----------------------------------------------------------------------
; con_left (E524)
; Code 08: cursor left, from column 0 to the end of the line above.
con_left:
    call con_line_used
    ld hl,(con_x)
    ld de,6
    xor a
    sbc hl,de
    ld (con_x),hl
    ret nc
    ld hl,(con_last_x)
    ld (con_x),hl

; ----------------------------------------------------------------------
; con_up (E53A)
; Code 1C: cursor up.
con_up:
    call con_not_empty
    ld a,(con_y)
    or a
    ret z
    sub 10
    ld (con_y),a
    ret

; ----------------------------------------------------------------------
; con_down (E548)
; Code 0B: cursor down. Carry if it was on the last line.
con_down:
    ld a,(con_y)
    add a,10
    ret c
    ld b,a
    ld a,(con_last_y)
    cp b
    ret c
    ld a,b
    ld (con_y),a
    ld a,(con_below_clear)          ; the new line is empty if everything below was
    ld (con_line_clear),a
    ret

; ----------------------------------------------------------------------
; con_home_cursor (E55F)
; Code 1D: cursor to the top left.
con_home_cursor:
    xor a
    ld (con_y),a
    call con_cr
    jr con_not_empty

; ----------------------------------------------------------------------
; con_cr (E568)
; Code 0D: carriage return.
con_cr:
    ld hl,0
    ld (con_x),hl
    jr con_line_used

; ----------------------------------------------------------------------
; con_lf (E570)
; Code 0A: line feed, scrolls at the bottom.
con_lf:
    call con_down
    ret nc
    call con_scroll_up
    jr con_line_empty

; ----------------------------------------------------------------------
; con_scroll_up (E579)
; Code 0C: scroll up one line.
con_scroll_up:
    call con_save_cursor
    call con_home_cursor
    call con_clear_line
    ld a,10
    jr con_scroll_end

; ----------------------------------------------------------------------
; con_scroll_down (E586)
; Code 17: scroll down one line.
con_scroll_down:
    call con_save_cursor
    call con_clear_last
    ld a,-10
con_scroll_end:
    call con_restore_cursor
    call con_scroll

; ----------------------------------------------------------------------
; con_not_empty (E594)
; Forget that the screen below, or (con_line_used) this line, is empty.
con_not_empty:
    xor a
    ld (con_below_clear),a
con_line_used:
    xor a
    ld (con_line_clear),a
    ret

; ----------------------------------------------------------------------
; con_clear (E59D)
; Code 19: clear the screen.
con_clear:
    call con_home_cursor
con_clear_rest:
    call con_clear_down
    ld a,1
    ld (con_below_clear),a
    jr con_line_empty

; ----------------------------------------------------------------------
; con_clear_eos (E5AA)
; Code 1A: clear to the end of the screen.
con_clear_eos:
    call con_clear_eol
    call con_save_cursor
    call con_cr
    call con_down
    call nc,con_clear_rest
    call con_restore_cursor
    ret

; ----------------------------------------------------------------------
; con_clear_last (E5BD)
; Clear the last line.
con_clear_last:
    call con_down
    jr nc,con_clear_last

; ----------------------------------------------------------------------
; con_clear_line (E5C2)
; Code 04: clear the line, cursor to its start.
con_clear_line:
    call con_cr
    ld bc,10
con_clear_line2:
    call con_clear_lines
con_line_empty:
    ld a,1
    ld (con_line_clear),a
    ret

; ----------------------------------------------------------------------
; con_clear_eol (E5D1)
; Code 05: clear to the end of the line.
con_clear_eol:
    call con_save_cursor
con_eol_loop:
    call con_clear_cell
    ld hl,(con_x)
    ld de,6
    add hl,de
    ld (con_x),hl
    call con_at_end
    jr nc,con_eol_loop
    call con_restore_cursor
    jr con_line_empty

; ----------------------------------------------------------------------
; con_insert_line (E5EB)
; Code 14: insert a line.
con_insert_line:
    call con_save_cursor
    call con_line_address
    ex de,hl
    ld hl,(con_end_addr)            ; in the last column, one scan line below the last text line
ifdef V203W
    dec h                           ; BUG 7: 80h too much. The last scan line is not moved
else
    call con_line_start             ; fix 7: move whole scan lines, up to the end of the last one
    dec hl
endif
    push hl
    ld bc,-0x500                    ; 10 lines up
    add hl,bc
    push hl
    xor a
    sbc hl,de
    ex (sp),hl
    pop bc
    pop de
    jr c,con_insert_done            ; on the last line: nothing to move
ifdef V203W
    jr z,con_insert_done
else
    inc bc                          ; the first byte too. BC is now a multiple of 500h, so C = 0
endif
con_insert_page:
    push bc                         ; one page at a time, with interrupts let in between
    ld b,1
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
    lddr
    and 0xF7
    out (SYSREG_PORT),a
    ei
    pop bc
ifdef V203W
    ld c,0                          ; fix 7: not needed, C is 0 already
endif
    djnz con_insert_page
con_insert_done:
    call con_clear_line
    call con_restore_cursor
    jr con_line_empty

; ----------------------------------------------------------------------
; con_line_address (E625)
; HL = graphics address of the start of the cursor line.
con_line_address:
    call con_address
con_line_start:                     ; HL = start of the scan line HL is in
    ld a,l
    and 0x80
    ld l,a
    ret

; ----------------------------------------------------------------------
; con_delete_line (E62D)
; Code 1E: delete a line.
con_delete_line:
    call con_save_cursor
    call con_line_address
    ld d,h
    ld e,l
    ld bc,0x0500                    ; 10 lines down
    add hl,bc
    ld b,h
    ld c,l
    ld hl,(con_end_addr)
ifdef V203W
    xor a
    sbc hl,bc
    push bc
    ex (sp),hl
    pop bc
    jr c,con_delete_done
    jr z,con_delete_done            ; BUG 8: on the last line BC is less than 100h, not 0. B = 0 then
else                                ; gives 256 rounds below, over all memory
    sbc hl,bc                       ; the carry flag is clear after the ADD
    push bc
    ex (sp),hl
    pop bc
    dec b                           ; fix 8: on the last line there is nothing to move
    jp m,con_delete_done
    inc b
endif
con_delete_page:
    push bc
    ld b,1
    di
    ld a,(SYSREG)
    or 8
    out (SYSREG_PORT),a
    ldir
    and 0xF7
    out (SYSREG_PORT),a
    ei
    pop bc
    ld c,0
    djnz con_delete_page
con_delete_done:
    call con_clear_last
    call con_restore_cursor
    jp con_line_used

; ----------------------------------------------------------------------
; con_cursor_off (E668)
; Code 01: cursor off.
con_cursor_off:
    ld a,3
con_set_cursor:
    ld (con_cursor),a
    ret

; ----------------------------------------------------------------------
; con_alt_off (E66E)
; Code 16: alternative characters off.
con_alt_off:
    xor a
con_set_alt:
    ld (con_alt),a
    ret

; ----------------------------------------------------------------------
; con_alt_on (E673)
; Code 15: alternative characters on.
con_alt_on:
    ld a,1
    jr con_set_alt

; ----------------------------------------------------------------------
; con_underline (E677)
; Code 0E: underline.
con_underline:
    ld a,2
con_set_attr:
    ld hl,con_attr
    or (hl)
    ld (hl),a
    ret

; ----------------------------------------------------------------------
; con_inverse (E67F)
; Code 12: inverse.
con_inverse:
    ld a,1
    jr con_set_attr

; ----------------------------------------------------------------------
; con_normal (E683)
; Code 0F: normal text, colour and mode; cursor on.
con_normal:
    call con_set_mode
    call nz,con_palette
    ld a,0xFF
    call con_set_colour
    xor a
    ld (con_attr),a
    inc a
    jr con_set_cursor

; ----------------------------------------------------------------------
; con_next_colour (E695)
; Code 06: next text colour, 3 -> 2 -> 1 -> 3.
con_next_colour:
    ld a,(con_colour)
con_next_colour2:
    dec a
    jr z,con_next_colour2           ; 0 becomes FF, which con_set_colour turns into 3
    jp con_set_colour

; ----------------------------------------------------------------------
; con_goto_20 (E69E)
; Code 11: Go to; row and column follow, with 20h added.
con_goto_20:
    ld a,0x21
    jr con_goto_go

; ----------------------------------------------------------------------
; con_goto (E6A2)
; Code 10: Go to; row and column follow.
con_goto:
    ld a,1
con_goto_go:
    ld (con_goto_state),a
    jp con_not_empty

; ----------------------------------------------------------------------
; con_bell (E6AA)
; Code 07: bell.
con_bell:
    ld hl,con_bell_tab
con_bell_loop:
    ld a,(hl)
    or a
    ret z
    out (AY_REG),a
    inc hl
    ld a,(hl)
    out (AY_DATA),a
    inc hl
    jr con_bell_loop

con_bell_tab:                       ; sound chip register, value; 0 ends it
    defb 4, 0x64                    ; tone C
    defb 5, 0
    defb 10, 0x10                   ; volume C from the envelope
    defb 7, 0xFB                    ; tone C on
    defb 11, 0                      ; envelope period
    defb 12, 8
    defb 13, 9                      ; fade out once
    defb 0

; ----------------------------------------------------------------------
; con_send_size (E6C8)
; Code 1F: the screen size comes back as console input: 1E, rows + 20h,
; columns + 20h.
con_send_size:
    ld hl,con_size_text
    ld (con_answer),hl
    ret

; ----------------------------------------------------------------------
; con_toggle_cursor (E6CF)
; Show or remove the cursor, and count down to the screen saver.
; Returns with interrupts off.
con_toggle_cursor:
    di
    ld a,(con_saver)
    or a                            ; screen saver not in use
    jr z,con_toggle_go
    ld hl,(con_saver_time)
    ld a,h
    or l
    ret z                           ; the screen is black: leave it
    dec hl
    ld (con_saver_time),hl
    ld a,h
    or l
    call z,con_blank                ; time is up
con_toggle_go:
    ld hl,con_cursor
    ld a,(hl)
    xor 4
    ld (hl),a
    ld a,(con_y)
    push af
    add a,9                         ; bottom line of the cell
    ld (con_y),a
    call con_invert_line
    pop af
    ld (con_y),a
    ret

; ----------------------------------------------------------------------
; con_save_cursor (E6FD)
; Put the cursor position on the stack. con_restore_cursor takes it back.
con_save_cursor:
    pop de
    ld hl,(con_x)
    push hl
    ld hl,(con_y)
    push hl
    ex de,hl
    jp (hl)
con_restore_cursor:
    pop de
    pop hl
    ld (con_y),hl
    pop hl
    ld (con_x),hl
    ex de,hl
    jp (hl)

con_control_tab:                    ; handlers for control codes 00-1F
    defw con_nothing                ; 00
    defw con_cursor_off             ; 01
    defw con_blank                  ; 02
    defw con_palette                ; 03
    defw con_clear_line             ; 04
    defw con_clear_eol              ; 05
    defw con_next_colour            ; 06
    defw con_bell                   ; 07
    defw con_left                   ; 08
    defw con_nothing                ; 09
    defw con_lf                     ; 0A
    defw con_down                   ; 0B
    defw con_scroll_up              ; 0C
    defw con_cr                     ; 0D
    defw con_underline              ; 0E
    defw con_normal                 ; 0F
    defw con_goto                   ; 10
    defw con_goto_20                ; 11
    defw con_inverse                ; 12
    defw con_nothing                ; 13
    defw con_insert_line            ; 14
    defw con_alt_on                 ; 15
    defw con_alt_off                ; 16
    defw con_scroll_down            ; 17
    defw con_right                  ; 18
    defw con_clear                  ; 19
    defw con_clear_eos              ; 1A
    defw con_nothing                ; 1B
    defw con_up                     ; 1C
    defw con_home_cursor            ; 1D
    defw con_delete_line            ; 1E
    defw con_send_size              ; 1F
