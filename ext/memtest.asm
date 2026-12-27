; SPDX-License-Identifier: GPL-3.0-or-later
; Memory test: 64K main RAM and 32K graphics RAM.
;
; It uses registers only, so it also works, and shows its result, when RAM is bad:
; no stack, no variables, and none of the monitor's code in RAM. The one exception
; is the test of 0000-3FFF. That RAM is behind the ROMs, so the test must run from
; RAM. It is copied to a page in C000-FFFF that holds it without errors.
;
; Everything in memory is lost, so the machine restarts at 0000 afterwards.
;
; SP does not point to a stack but to a list in ROM (memtest_list): each RET goes
; to the next routine in the list, and the routines POP their parameters from it.
; Interrupts must be off, and nothing may PUSH or CALL.
;
; Results, in the alternate registers (bad bits = 1):
;   B' main RAM 4000-FFFF    C' graphics RAM, even addresses (U130 bits 0-3, U131 bits 4-7)
;   E' main RAM 0000-3FFF    D' graphics RAM, odd addresses  (U132 bits 0-3, U133 bits 4-7)
;   HL' first bad address in 4000-FFFF
;   IY  1 = 0000-3FFF was not tested, no RAM to run from

; Screen address of a text line and column, 64 columns. The first 128 scan lines
; are at 8000-BFFF, so there is room for 12 lines.
macro AT line, column
    defw 0x8000+(line)*1280+(column)*2
endm

; ----------------------------------------------------------------------
; The test: a March C- with 00 and FF, which finds bits stuck at 0 or 1 and address
; faults, then 55, 33 and 0F and their opposites, which find data bits that affect
; each other.
; Each pass reads the old value and writes the next one, all the way up or down.
;
;   up:   write 00
;   up:   read 00 write FF,  read FF write 00
;   down: read 00 write FF,  read FF write 00
;   up:   read 00 write 55,  read 55 write AA,  read AA write 33,  read 33 write CC,
;         read CC write 0F,  read 0F write F0,  read F0 write 00
;
; D = value to read, E = value to write, HL = address, C = pages left, B = bytes left
; in the page (0 = 256). Jumps are relative, so that it can run at any address.

; A = bad bits at HL. Note them, and go on at "back".
; where: 0 = main RAM 4000-FFFF, 1 = graphics RAM, 2 = main RAM 0000-3FFF
macro BADBITS where, back
    local known, odd
  if where == 0
    ex af,af'
    exx
    ld a,b
    or a
    exx
    jr nz,known
    ld a,h                          ; the first one: keep the address
    exx
    ld h,a
    exx
    ld a,l
    exx
    ld l,a
    exx
known:
    ex af,af'
    exx
    or b
    ld b,a
    exx
    jr back
  endif
  if where == 1
    bit 0,l
    exx
    jr nz,odd
    or c
    ld c,a
    exx
    jr back
odd:
    or d
    ld d,a
    exx
    jr back
  endif
  if where == 2
    exx
    or e
    ld e,a
    exx
    jr back
  endif
endm

macro MARCH first, pages, where
    local fill, up, up_loop, up_ok, up_bad, up_next, down, down_loop, down_ok, down_bad, down_next
    local mix, mix_loop, mix_ok, mix_bad, mix_next, mix_end
    ld hl,(first)*256
    ld bc,pages
    xor a
fill:
    ld (hl),a
    inc l
    djnz fill
    inc h
    dec c
    jr nz,fill
    ld de,0x00FF
up:
    ld hl,(first)*256
    ld c,pages
up_loop:
    ld a,(hl)
    xor d
    jr nz,up_bad
up_ok:
    ld (hl),e
    inc l
    djnz up_loop
    inc h
    dec c
    jr nz,up_loop
    jr up_next
up_bad:
    BADBITS where, up_ok
up_next:
    ld a,d                          ; swap: 00 FF, then FF 00
    ld d,e
    ld e,a
    or a
    jr z,up
down:
    ld hl,((first)+(pages)-1)*256+255
    ld c,pages
down_loop:
    ld a,(hl)
    xor d
    jr nz,down_bad
down_ok:
    ld (hl),e
    dec l
    djnz down_loop
    dec h
    dec c
    jr nz,down_loop
    jr down_next
down_bad:
    BADBITS where, down_ok
down_next:
    ld a,d
    ld d,e
    ld e,a
    or a
    jr z,down
    ld e,0x55
mix:
    ld hl,(first)*256
    ld c,pages
mix_loop:
    ld a,(hl)
    xor d
    jr nz,mix_bad
mix_ok:
    ld (hl),e
    inc l
    djnz mix_loop
    inc h
    dec c
    jr nz,mix_loop
    jr mix_next
mix_bad:
    BADBITS where, mix_ok
mix_next:
    ld a,e                          ; was 00 written? Then this is the end
    or a
    jr z,mix_end
    ld d,e
    cpl                             ; 55, 33 and 0F: the opposite is next
    ld e,a
    bit 7,d
    jr z,mix
    ld e,0x33                       ; after AA
    cp 0x55
    jr z,mix
    ld e,0x0F                       ; after CC
    cp 0x33
    jr z,mix
    ld e,0                          ; after F0
    jr mix
mix_end:
endm

; ----------------------------------------------------------------------
memtest:
    di
    ld sp,memtest_list
    ret

memtest_list:
    defw mt_init
    defw mt_test_gfx
    defw mt_text
    AT 0,1
    defw txt_title
    defw mt_text
    AT 2,1
    defw txt_testing
    defw mt_test_main
    defw mt_clear

    defw mt_text
    AT 0,1
    defw txt_title
    defw mt_text
    AT 2,1
    defw txt_gfx
    defw mt_if_gfx_ok, list_gfx_ok
    defw mt_more, txt_bad_in
    defw mt_if_even, 0x0F, txt_u130
    defw mt_if_even, 0xF0, txt_u131
    defw mt_if_odd, 0x0F, txt_u132
    defw mt_if_odd, 0xF0, txt_u133
    defw mt_goto, list_main
list_gfx_ok:
    defw mt_more, txt_ok

list_main:
    defw mt_text
    AT 3,1
    defw txt_main
    defw mt_if_main_ok, list_main_ok
    defw mt_more, txt_first
    defw mt_hex1, mt_hex2, mt_hex3, mt_hex4
    defw mt_goto, list_low
list_main_ok:
    defw mt_more, txt_ok

list_low:
    defw mt_text
    AT 4,1
    defw txt_low
    defw mt_test_low                ; last, so that the other results are on the screen
    defw mt_gfx_on
    defw mt_at
    AT 4,24
    defw mt_if_untested, list_untested
    defw mt_if_low_ok, list_low_ok
    defw mt_more, txt_bad
    defw mt_goto, list_bits
list_untested:
    defw mt_more, txt_untested
    defw mt_goto, list_bits
list_low_ok:
    defw mt_more, txt_ok

; A bad graphics chip takes away half of each letter's left or right side. Show the
; line again half a letter further to the right, so that the other half is missing.
list_bits:
    defw mt_if_gfx_ok, list_bits_2
    defw mt_text
    defw 0x8000+10*1280+3
    defw txt_gfx
    defw mt_more, txt_bad_in
    defw mt_if_even, 0x0F, txt_u130
    defw mt_if_even, 0xF0, txt_u131
    defw mt_if_odd, 0x0F, txt_u132
    defw mt_if_odd, 0xF0, txt_u133
list_bits_2:
    defw mt_if_ram_ok, list_end
    defw mt_text
    AT 6,1
    defw txt_bits
    defw mt_if_bit, 0x01, txt_bit0
    defw mt_if_bit, 0x02, txt_bit1
    defw mt_if_bit, 0x04, txt_bit2
    defw mt_if_bit, 0x08, txt_bit3
    defw mt_if_bit, 0x10, txt_bit4
    defw mt_if_bit, 0x20, txt_bit5
    defw mt_if_bit, 0x40, txt_bit6
    defw mt_if_bit, 0x80, txt_bit7
    defw mt_text
    AT 7,1
    defw txt_pins
    defw mt_if_bit, 0x01, txt_pin0
    defw mt_if_bit, 0x02, txt_pin1
    defw mt_if_bit, 0x04, txt_pin2
    defw mt_if_bit, 0x08, txt_pin3
    defw mt_if_bit, 0x10, txt_pin4
    defw mt_if_bit, 0x20, txt_pin5
    defw mt_if_bit, 0x40, txt_pin6
    defw mt_if_bit, 0x80, txt_pin7
    defw mt_if_not_all, list_end
    defw mt_text
    AT 9,1
    defw txt_all
list_end:
    defw mt_text
    AT 11,1
    defw txt_key
    defw mt_lamps
    defw mt_key

; Letters: | = o with stroke, } = a with ring.
txt_title:      defb "TIKI-100 MINNETEST", 0
txt_testing:    defb "Tester hovedminnet ...", 0
txt_gfx:        defb "Grafikkminne:          ", 0
txt_main:       defb "Hovedminne 4000-FFFF:  ", 0
txt_low:        defb "Hovedminne 0000-3FFF:  ", 0
txt_ok:         defb "OK", 0
txt_bad:        defb "FEIL", 0
txt_bad_in:     defb "FEIL i ", 0
txt_first:      defb "FEIL, f|rst i ", 0
txt_untested:   defb "ikke testet", 0
txt_u130:       defb "U130 ", 0
txt_u131:       defb "U131 ", 0
txt_u132:       defb "U132 ", 0
txt_u133:       defb "U133 ", 0
txt_bits:       defb "Feil i databit (en RAM-krets hver):    ", 0
txt_pins:       defb "Kretsens pin 14 g}r til U11 pin:       ", 0
txt_bit0:       defb "0  ", 0
txt_bit1:       defb "1  ", 0
txt_bit2:       defb "2  ", 0
txt_bit3:       defb "3  ", 0
txt_bit4:       defb "4  ", 0
txt_bit5:       defb "5  ", 0
txt_bit6:       defb "6  ", 0
txt_bit7:       defb "7  ", 0
txt_pin0:       defb "2  ", 0       ; inputs of the RAM's output buffer U11, 74LS244
txt_pin1:       defb "4  ", 0
txt_pin2:       defb "6  ", 0
txt_pin3:       defb "8  ", 0
txt_pin4:       defb "17 ", 0
txt_pin5:       defb "15 ", 0
txt_pin6:       defb "13 ", 0
txt_pin7:       defb "11 ", 0
txt_all:        defb "Alle bit har feil: sjekk f|rst U5 og U6 (adresser) og U11.", 0
txt_key:        defb "M = ny test, annen tast = start", 0
txt_none:       defb 0

; ----------------------------------------------------------------------
; Clear the results. Set 4 colours, black and white palette and no scroll.
mt_init:
    exx
    ld bc,0
    ld de,0
    ld hl,0
    exx
    ld iy,0
    ld a,7                          ; sound chip register 7: all off, port A = output
    out (AY_REG),a
    ld a,0xFF
    out (AY_DATA),a
    ld a,14                         ; port A = scroll
    out (AY_REG),a
    xor a
    out (AY_DATA),a
    ld c,a
mt_palette:
    ld a,c                          ; the two high bits are the next dot
    and 3
    ld a,0xFF                       ; black; the colour register is inverted
    jr z,mt_palette_out
    xor a                           ; white
mt_palette_out:
    out (GFX_COLOUR),a
    ld a,c
    or 0xA0                         ; 4 colours, bit 7 = write
    out (GFX_MODE),a
    ld b,0x13                       ; hold it for one scan line, as the monitor does
mt_palette_wait:
    djnz mt_palette_wait
    and 0x7F
    out (GFX_MODE),a
    inc c
    bit 4,c
    jr z,mt_palette
    ret

mt_test_gfx:
    ld a,SYS_ROM_GFX
    out (SYSREG_PORT),a
    MARCH 0x40, 0x80, 1             ; it also leaves the screen clear
    ret

mt_test_main:
    ld a,SYS_ROM
    out (SYSREG_PORT),a
    MARCH 0x40, 0xC0, 0
    ret

; ----------------------------------------------------------------------
; Copy low_test to a page that holds it without errors, and run it. Only C000-FFFF
; is used: if a chip has address line A14 or A15 stuck, the test of 0000-3FFF also
; writes to 4000-7FFF or 8000-BFFF, and would destroy its own code there.
mt_test_low:
    ld d,0xC0
low_copy:
    ld e,0
    ld hl,low_test
    ld bc,low_test_end-low_test
    ldir
    ld e,0
    ld hl,low_test
    ld bc,low_test_end-low_test
low_check:
    ld a,(de)
    cpi
    jr nz,low_next
    inc de
    jp pe,low_check
    ld h,d
    ld l,0
    jp (hl)
low_next:
    inc d
    jr nz,low_copy
    ld iy,1                         ; no page is good enough
low_done:
    ret

low_test:
    ld a,SYS_RAM
    out (SYSREG_PORT),a
    MARCH 0x00, 0x40, 2
    ld a,SYS_ROM
    out (SYSREG_PORT),a
    jp low_done
low_test_end:
    assert low_test_end-low_test < 256, "low_test does not fit in a page"

; ----------------------------------------------------------------------
; Clear the screen, and leave graphics memory on.
mt_clear:
    ld a,SYS_ROM_GFX
    out (SYSREG_PORT),a
    ld hl,0x4000
    ld bc,0x0080
    xor a
mt_clear_loop:
    ld (hl),a
    inc l
    djnz mt_clear_loop
    inc h
    dec c
    jr nz,mt_clear_loop
    ret

mt_gfx_on:
    ld a,SYS_ROM_GFX
    out (SYSREG_PORT),a
    ret

; ----------------------------------------------------------------------
; Text. DE = screen address, moves with the text. IX = the text, ended by 0.
; mt_text: address, text. mt_more: text, goes on where the last one ended.
; mt_at: address only.
mt_at:
    pop de
    ret
mt_text:
    pop de
mt_more:
    pop ix
mt_next:
    ld a,(ix+0)
    inc ix
    or a
    ret z

; Four dots from the top of C to a byte in A: two bits per dot, first dot lowest.
macro HALF_ROW
  rept 4
    rlc c
    rra
    sra a
  endr
endm

; Draw character A, then the text at IX. A cell is 8 x 10 dots, 2 bytes wide.
; Uses A, BC, HL and I (the monitor sets I at start-up).
mt_draw:
    sub 0x20
    ld l,a
    ld h,0
    add hl,hl
    ld bc,FONT_ROM+6                ; offset table
    add hl,bc
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld hl,FONT_ROM+1                ; width, rows, data
    add hl,bc
    ld b,(hl)
    ld a,b
    ld i,a
mt_draw_row:
    inc hl
    ld c,(hl)
    HALF_ROW
    ld (de),a
    inc e
    HALF_ROW
    ld (de),a
    dec e
    ld a,e                          ; next scan line
    add a,0x80
    ld e,a
    jr nc,mt_draw_same
    inc d
mt_draw_same:
    djnz mt_draw_row
    ld a,i                          ; back up again: rows x 128
    ld h,a
    ld l,0
    srl h
    rr l
    ex de,hl
    or a
    sbc hl,de
    inc hl                          ; and on to the next cell
    inc hl
    ex de,hl
    jp mt_next

; First bad address, one hex digit each.
mt_hex1:
    exx
    ld a,h
    exx
    jr mt_hex_high
mt_hex2:
    exx
    ld a,h
    exx
    jr mt_hex_low
mt_hex3:
    exx
    ld a,l
    exx
mt_hex_high:
    rrca
    rrca
    rrca
    rrca
    jr mt_hex_low
mt_hex4:
    exx
    ld a,l
    exx
mt_hex_low:
    and 0x0F
    add a,'0'
    cp '9'+1
    jr c,mt_hex_out
    add a,'A'-'9'-1
mt_hex_out:
    ld ix,txt_none
    jp mt_draw

; ----------------------------------------------------------------------
; Conditions. Parameters: bits, text to print if one of them is bad.
mt_if_even:
    exx
    ld a,c
    jr mt_if_bits
mt_if_odd:
    exx
    ld a,d
    jr mt_if_bits
mt_if_bit:
    exx
    ld a,b
    or e
mt_if_bits:
    exx
    pop bc
    pop ix
    and c
    ret z
    jp mt_next

; Parameter: where the list goes on if the condition is true.
mt_if_gfx_ok:
    exx
    ld a,c
    or d
    jr mt_if_zero
mt_if_main_ok:
    exx
    ld a,b
    or a
    jr mt_if_zero
mt_if_low_ok:
    exx
    ld a,e
    or a
    jr mt_if_zero
mt_if_ram_ok:
    exx
    ld a,b
    or e
mt_if_zero:
    exx
    pop hl
    ret nz
    ld sp,hl
    ret
mt_if_not_all:
    exx
    ld a,b
    or e
    exx
    pop hl
    inc a
    ret z
    ld sp,hl
    ret
mt_if_untested:
    pop hl
    ld bc,0xFFFF
    add iy,bc                       ; carry unless IY was 0
    ret nc
    ld sp,hl
    ret
mt_goto:
    pop hl
    ld sp,hl
    ret

; ----------------------------------------------------------------------
; Graphics memory off. Light both lamps if anything is wrong.
mt_lamps:
    exx
    ld a,b
    or c
    or d
    or e
    exx
    ld a,SYS_ROM
    jr z,mt_lamps_out
    ld a,SYS_ROM_LAMPS
mt_lamps_out:
    out (SYSREG_PORT),a
    ret

; ----------------------------------------------------------------------
; Wait for a key. M: test again. Other keys: restart the machine.
mt_key:
    ld ix,mt_key_up
    jr mt_release
mt_key_up:
    ld ix,mt_key_scanned
mt_key_wait:
    jr mt_scan
mt_key_scanned:
    jr z,mt_key_wait
    ld ix,mt_key_down               ; let the contacts settle
    jr mt_pause
mt_key_down:
    xor a
    out (KBD),a
    ld b,KEY_M_COL+1
mt_key_col:
    in a,(KBD)
    djnz mt_key_col
    bit KEY_M_BIT,a
    jp z,memtest
    ld ix,mt_restart                ; or the monitor would see the key
    jr mt_release
mt_restart:
    exx
    ld hl,SKIP_HL
    ld de,SKIP_DE
    exx
    ld a,SYS_ROM
    out (SYSREG_PORT),a
    jp 0

; Wait until no key is down, at most about 3 seconds. Then to IX.
mt_release:
    ld hl,20000
mt_release_scan:
    xor a
    out (KBD),a
    ld de,0x0CFF                    ; 12 columns
mt_release_col:
    in a,(KBD)
    and e
    ld e,a
    dec d
    jr nz,mt_release_col
    inc a                           ; FF = no key
    jr z,mt_pause
    dec hl
    ld a,h
    or l
    jr nz,mt_release_scan

; Wait about 20 ms. Then to IX.
mt_pause:
    ld hl,3000
mt_pause_loop:
    dec hl
    ld a,h
    or l
    jr nz,mt_pause_loop
    jp (ix)

; Read the keyboard. NZ if a key is down. Then to IX.
mt_scan:
    xor a
    out (KBD),a
    ld de,0x0CFF
mt_scan_col:
    in a,(KBD)
    and e
    ld e,a
    dec d
    jr nz,mt_scan_col
    inc a
    jp (ix)
