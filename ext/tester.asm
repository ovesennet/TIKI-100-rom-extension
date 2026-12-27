; SPDX-License-Identifier: GPL-3.0-or-later
; Test menu: keyboard, sound, picture, memory and a game. T held at start-up. Runs in RAM
; (EXT_RAM) after the banner, in place of the monitor's own boot, with the ROMs off
; and interrupts on. Nothing is written to any disk.

CH_CURSOR_OFF   equ 0x01            ; control codes in texts
CH_PALETTE      equ 0x03
CH_GOTO         equ 0x11            ; row + 20h and column + 20h follow
CH_CLEAR        equ 0x19
print_text      equ 0xF2DC          ; monitor: print from HL up to CH_END
v_gfxread       equ 0xF03F
v_gfxwrite      equ 0xF042
v_gfxfill       equ 0xF045
con_colour_mask equ 0xE01A          ; text colour in all four dots
con_attr        equ 0xE40D          ; bit 0 = inverse
INT_TIMER_VEC   equ INT_VECTORS+0x16 ; interrupt vector of the 125 Hz timer

ext_tester:
    ld sp,STACK_TOP
    call print_inline
    defb CH_NORMAL, CH_CLEAR, CH_COLOUR, "TIKI-100 TESTER", CH_NORMAL, CH_CR, CH_LF, CH_LF
    defb "1  Tastatur", CH_CR, CH_LF
    defb "2  Lyd", CH_CR, CH_LF
    defb "3  Bilde", CH_CR, CH_LF
    defb "4  Minne. Maskinen starter p} nytt etterp}", CH_CR, CH_LF
    defb "5  Spill: ORMEN LANGE", CH_CR, CH_LF, CH_LF
    defb "RETUR  Start fra disk", CH_CR, CH_LF, CH_END
tester_key:
    call v_conin_safe
    cp '1'
    jr z,kt_start
    cp '2'
    jp z,st_start
    cp '3'
    jp z,pt_start
    cp '4'
    jr z,tester_memory
    cp '5'
    jp z,sg_start
    cp CH_CR
    jr nz,tester_key
    ld a,CH_CLEAR
    call v_conout_safe
    jp v_boot

tester_memory:
    di
    ld a,14                         ; no scroll: the memory test starts from that
    out (AY_REG),a
    xor a
    out (AY_DATA),a
    ld a,SYS_ROM
    ld (SYSREG),a
    out (SYSREG_PORT),a
    jp memtest

; Wait for a key, then back to the menu.
tester_wait:
    call print_inline
    defb CH_CR, CH_LF, "Trykk en tast", CH_END
    call v_conin_safe
    jp ext_tester

; ----------------------------------------------------------------------
; Keyboard. Reads the key matrix itself. The monitor's key handling is turned off
; meanwhile: SHIFT+BRYT would restart the machine, and CTRL+GRAFIKK would print.
;
; A key counts as tested when it is the only one down. That way two keys that are
; connected by a fault do not pass, and nor do the extra keys that can appear when three
; or more are down. Keys that are down from the start are shown as down, but not
; counted until they have been let go.

KT_VARS         equ 0xB000          ; six tables, one byte per column, 1 = yes
KT_PREV         equ 0               ; the last scan
KT_CUR          equ 12              ; this one
KT_DOWN         equ 24              ; shown as down
KT_DONE         equ 36              ; tested
KT_STUCK        equ 48              ; down since the test started
KT_ACTIVE       equ 60              ; down, and not stuck
KT_HELD         equ KT_VARS+72      ; word: how long the same keys have been down
KT_LEFT         equ KT_VARS+74      ; keys left
KT_KEYS         equ 91              ; in all; the two SHIFT keys are one
KT_HOLD_TIME    equ 280             ; 3 s

kt_start:
    ld hl,(INT_TIMER_VEC)
    push hl
    ld hl,kt_int
    ld (INT_TIMER_VEC),hl
    call print_inline
    defb CH_CLEAR, CH_CURSOR_OFF, CH_COLOUR, "TASTATURTEST", CH_COLOUR, CH_COLOUR
    defb "  Trykk alle tastene, en om gangen.", CH_CR, CH_LF
    defb "Hvit: ikke testet. Gul: nede. Uten ramme: virker. Hold en tast 3 s for } slutte", CH_END
    ld hl,KT_VARS
    ld de,KT_VARS+1
    ld bc,KT_LEFT-KT_VARS
    ld (hl),0
    ldir
    call kt_scan
    ld hl,KT_VARS+KT_CUR
    ld de,KT_VARS+KT_STUCK
    ld bc,12
    ldir
    ld ix,kt_table                  ; draw them all
kt_draw_all:
    ld a,(ix+0)
    inc a
    jr z,kt_loop_first
    dec a
    call kt_colour
    call kt_print
    jr kt_draw_all

kt_loop_first:
    call kt_show_left
kt_loop:
    call delay_10ms
    call kt_scan
    ld hl,KT_VARS+KT_CUR            ; the same twice in a row? Otherwise it may be contact bounce
    ld de,KT_VARS+KT_PREV
    ld bc,0x0C00                    ; C = differences
kt_same:
    ld a,(de)
    xor (hl)
    or c
    ld c,a
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    djnz kt_same
    ld a,c
    or a
    jr nz,kt_loop

    call kt_active                  ; C = keys down, Z = the same as last time
    ld hl,(KT_HELD)
    inc hl
    jr nz,kt_new_keys
    ld a,c
    or a
    jr nz,kt_keys_down
kt_new_keys:
    ld hl,0
kt_keys_down:
    ld (KT_HELD),hl
    ld de,KT_HOLD_TIME
    or a
    sbc hl,de
    jp nc,kt_end

    dec c                           ; one key down: it is tested
    jr nz,kt_changes
    ld ix,KT_VARS
    ld b,12
kt_mark:
    ld a,(ix+KT_ACTIVE)
    or a
    jr z,kt_mark_next
    ld c,a
    and (ix+KT_DONE)
    jr nz,kt_changes                ; already
    ld a,c
    or (ix+KT_DONE)
    ld (ix+KT_DONE),a
    ld a,12
    sub b                           ; A = column, C = bit
    push af
    call kt_show_left
    call print_inline
    defb "Sist: kolonne ", CH_END
    pop af
    call kt_decimal
    call print_inline
    defb ", bit ", CH_END
    ld a,0xFF
kt_bit:
    inc a
    rr c
    jr nc,kt_bit
    call kt_decimal
    ld a,' '
    call v_conout_safe
    jr kt_changes
kt_mark_next:
    inc ix
    djnz kt_mark

kt_changes:                         ; draw the keys that have been pressed or let go
    ld ix,KT_VARS
    ld de,0x0C00                    ; D = columns left, E = key number
kt_change_col:
    ld a,(ix+KT_CUR)
    ld c,a
    xor (ix+KT_DOWN)
    ld (ix+KT_DOWN),c
    ld b,8
kt_change_bit:
    rrca
    call c,kt_draw
    inc e
    djnz kt_change_bit
    inc ix
    dec d
    jr nz,kt_change_col

    ld a,(KT_LEFT)
    or a
    jp nz,kt_loop
    call kt_active                  ; all are tested: wait until the last one is let go
    ld a,c
    or a
    jp nz,kt_loop
    ld bc,0x1800
    call tester_goto
    call print_inline
    defb CH_COLOUR, "Alle tastene virker. Trykk en tast for } g} tilbake", CH_COLOUR, CH_COLOUR, CH_END
kt_wait_key:
    call kt_read
    jr z,kt_wait_key
kt_end:
    call kt_read                    ; and let it go, so that the menu does not take it
    jr nz,kt_end
    di
    xor a                           ; the monitor did not see the menu key being let go:
    ld (KBD_TIMER),a                ; stop repeating it
    ld (KBD_CHAR),a
    ld (KBQ),a
    ld hl,KT_VARS+KT_CUR            ; the keys that are down now
    ld de,KBD_MATRIX
    ld bc,12
    ldir
    pop hl
    ld (INT_TIMER_VEC),hl
    ei
    jp ext_tester

kt_int:                             ; in place of the timer interrupt
    ei
    reti

; Scan after 20 ms. C = keys down that are not stuck, Z = none.
kt_read:
    call delay_10ms
    call delay_10ms
    call kt_scan
    call kt_active
    ld a,c
    or a
    ret

; Read the matrix to KT_CUR.
kt_scan:
    ld hl,KT_VARS+KT_CUR
    ld de,kt_valid
    ld b,12
    xor a
    out (KBD),a                     ; back to column 0
kt_scan_col:
    in a,(KBD)
    cpl                             ; a pressed key reads 0
    ex de,hl
    and (hl)
    ex de,hl
    ld (hl),a
    inc hl
    inc de
    djnz kt_scan_col
    ret

; Work out KT_ACTIVE from KT_CUR. Out: C = its number of keys, Z = no change.
kt_active:
    ld ix,KT_VARS
    ld bc,0x0C00
    ld e,c                          ; E = changes
kt_active_col:
    ld a,(ix+KT_CUR)
    and (ix+KT_STUCK)
    ld (ix+KT_STUCK),a              ; let go once: no longer stuck
    xor (ix+KT_CUR)
    ld d,a
    xor (ix+KT_ACTIVE)
    or e
    ld e,a
    ld (ix+KT_ACTIVE),d
    call kt_count
    inc ix
    djnz kt_active_col
    ld a,e
    or a
    ret

; C = C + the number of 1 bits in D. D is lost.
kt_count:
    ld a,d
    or a
    ret z
    dec a
    and d                           ; takes away the lowest 1
    ld d,a
    inc c
    jr kt_count

; Show the number of keys left on the bottom line.
kt_show_left:
    push bc
    ld hl,KT_VARS+KT_DONE
    ld bc,0x0C00
kt_left_col:
    ld d,(hl)
    inc hl
    call kt_count
    djnz kt_left_col
    ld a,KT_KEYS
    sub c
    ld (KT_LEFT),a
    ld bc,0x1800
    call tester_goto
    call print_inline
    defb "Igjen: ", CH_END
    ld a,(KT_LEFT)
    call kt_decimal
    call print_inline
    defb "    ", CH_END
    pop bc
    ret

; Print A (0-99).
kt_decimal:
    ld l,'0'-1
kt_decimal_ten:
    inc l
    sub 10
    jr nc,kt_decimal_ten
    add a,10+'0'
    ld h,a
    ld a,l
    cp '0'
    call nz,v_conout_safe
    ld a,h
    jp v_conout_safe

; Draw key number E. All registers are kept.
kt_draw:
    push af
    push bc
    push de
    push ix
    ld ix,kt_table
kt_find:
    ld a,(ix+0)
    cp 0xFF
    jr z,kt_draw_end
    cp e
    jr nz,kt_skip
    call kt_colour
    call kt_print
    jr kt_find                      ; SHIFT is there twice
kt_skip:
    inc ix                          ; to the 0 after the name
    ld a,(ix+2)
    or a
    jr nz,kt_skip
    ld bc,3
    add ix,bc
    jr kt_find
kt_draw_end:
    pop ix
    pop de
    pop bc
    pop af
    ret

; Set the colour for key number A: yellow = down, white = not tested, and without a frame
; = tested.
kt_colour:
    push de
    ld c,a
    and 7
    ld b,a
    inc b
    ld a,0x80
kt_colour_bit:
    rlca
    djnz kt_colour_bit
    ld e,a                          ; E = its bit
    ld a,c
    rrca
    rrca
    rrca
    and 0x1F
    ld c,a                          ; BC = its column
    ld hl,KT_VARS+KT_CUR
    add hl,bc
    ld a,(hl)
    and e
    ld bc,0x01AA                    ; inverse, colour 2
    jr nz,kt_colour_set
    ld a,l
    add a,KT_DONE-KT_CUR
    ld l,a
    ld a,(hl)
    and e
    ld bc,0x01FF                    ; inverse, colour 3
    jr z,kt_colour_set
    ld bc,0x0055                    ; colour 1
kt_colour_set:
    ld a,b
    ld (con_attr),a
    ld a,c
    ld (con_colour_mask),a
    pop de
    ret

; Print the key at IX with a space on each side. Out: IX = the next one. Normal text after.
kt_print:
    ld b,(ix+1)
    ld c,(ix+2)
    call tester_goto
    ld a,' '
    call v_conout_safe
kt_print_name:
    ld a,(ix+3)
    inc ix
    or a
    jr z,kt_print_end
    call v_conout_safe
    jr kt_print_name
kt_print_end:
    ld a,' '
    call v_conout_safe
    ld bc,3
    add ix,bc
    xor a
    ld (con_attr),a
    dec a
    ld (con_colour_mask),a
    ret

; Cursor to row B, column C.
tester_goto:
    ld a,CH_GOTO
    call v_conout_safe
    ld a,b
    add a,0x20
    call v_conout_safe
    ld a,c
    add a,0x20
    jp v_conout_safe

; Bits that have a key, per column
kt_valid:
    defb 0x7F, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x7F, 0x1F

; Key number (column x 8 + bit), row, column, name, 0. The layout is that of the real
; keyboard, with the two right-hand groups below. [ \ ] are the Norwegian letters.
kt_table:
    defb 8, 3, 0, "GRAFIKK", 0             ; 1,0
    defb 9, 3, 10, "1", 0                  ; 1,1
    defb 16, 3, 14, "2", 0                 ; 2,0
    defb 20, 3, 18, "3", 0                 ; 2,4
    defb 24, 3, 22, "4", 0                 ; 3,0
    defb 28, 3, 26, "5", 0                 ; 3,4
    defb 32, 3, 30, "6", 0                 ; 4,0
    defb 36, 3, 34, "7", 0                 ; 4,4
    defb 40, 3, 38, "8", 0                 ; 5,0
    defb 44, 3, 42, "9", 0                 ; 5,4
    defb 48, 3, 46, "0", 0                 ; 6,0
    defb 52, 3, 50, 0x2B, 0                ; 6,4  +
    defb 56, 3, 54, 0x40, 0                ; 7,0  @
    defb 60, 3, 58, "UTVID", 0             ; 7,4
    defb 6, 3, 66, "SLETT", 0              ; 0,6
    defb 2, 5, 0, "BRYT", 0                ; 0,2
    defb 0, 5, 7, "CTRL", 0                ; 0,0
    defb 14, 5, 14, "Q", 0                 ; 1,6
    defb 17, 5, 18, "W", 0                 ; 2,1
    defb 21, 5, 22, "E", 0                 ; 2,5
    defb 25, 5, 26, "R", 0                 ; 3,1
    defb 29, 5, 30, "T", 0                 ; 3,5
    defb 33, 5, 34, "Y", 0                 ; 4,1
    defb 37, 5, 38, "U", 0                 ; 4,5
    defb 41, 5, 42, "I", 0                 ; 5,1
    defb 45, 5, 46, "O", 0                 ; 5,5
    defb 49, 5, 50, "P", 0                 ; 6,1
    defb 53, 5, 54, 0x5D, 0                ; 6,5  ]
    defb 57, 5, 58, 0x5E, 0                ; 7,1  ^
    defb 55, 5, 62, "HJELP", 0             ; 6,7
    defb 10, 7, 0, "ANGRE", 0              ; 1,2
    defb 15, 7, 8, "LOCK", 0               ; 1,7
    defb 11, 7, 15, "A", 0                 ; 1,3
    defb 18, 7, 19, "S", 0                 ; 2,2
    defb 22, 7, 23, "D", 0                 ; 2,6
    defb 26, 7, 27, "F", 0                 ; 3,2
    defb 30, 7, 31, "G", 0                 ; 3,6
    defb 34, 7, 35, "H", 0                 ; 4,2
    defb 38, 7, 39, "J", 0                 ; 4,6
    defb 42, 7, 43, "K", 0                 ; 5,2
    defb 46, 7, 47, "L", 0                 ; 5,6
    defb 50, 7, 51, 0x5C, 0                ; 6,2  \
    defb 54, 7, 55, 0x5B, 0                ; 6,6  [
    defb 58, 7, 59, 0x27, 0                ; 7,2  '
    defb 3, 7, 63, "RETUR", 0              ; 0,3
    defb 1, 9, 5, "SHIFT", 0               ; 0,1
    defb 12, 9, 13, 0x3C, 0                ; 1,4  <
    defb 13, 9, 17, "Z", 0                 ; 1,5
    defb 19, 9, 21, "X", 0                 ; 2,3
    defb 23, 9, 25, "C", 0                 ; 2,7
    defb 27, 9, 29, "V", 0                 ; 3,3
    defb 31, 9, 33, "B", 0                 ; 3,7
    defb 35, 9, 37, "N", 0                 ; 4,3
    defb 39, 9, 41, "M", 0                 ; 4,7
    defb 43, 9, 45, 0x2C, 0                ; 5,3  ,
    defb 47, 9, 49, 0x2E, 0                ; 5,7  .
    defb 51, 9, 53, 0x2D, 0                ; 6,3  -
    defb 1, 9, 57, "SHIFT", 0              ; 0,1
    defb 4, 11, 17, "           MELLOMROM           ", 0; 0,4
    defb 61, 14, 8, "   F1   ", 0          ; 7,5
    defb 64, 14, 19, "   F2   ", 0         ; 8,0
    defb 65, 14, 30, "   F3   ", 0         ; 8,1
    defb 62, 16, 8, "   F4   ", 0          ; 7,6
    defb 66, 16, 19, "   F5   ", 0         ; 8,2
    defb 67, 16, 30, "   F6   ", 0         ; 8,3
    defb 63, 18, 8, "SIDE OPP", 0          ; 7,7
    defb 68, 18, 19, "  OPP   ", 0         ; 8,4
    defb 69, 18, 30, "SIDE NED", 0         ; 8,5
    defb 59, 20, 8, "VENSTRE ", 0          ; 7,3
    defb 88, 20, 19, "  HJEM  ", 0         ; 11,0
    defb 89, 20, 30, " H", 0x5C, "YRE  ", 0; 11,1
    defb 70, 22, 8, " TAB V  ", 0          ; 8,6
    defb 71, 22, 19, "  NED   ", 0         ; 8,7
    defb 83, 22, 30, " TAB H  ", 0         ; 10,3
    defb 72, 14, 46, 0x2B, 0               ; 9,0  +
    defb 73, 14, 50, 0x2D, 0               ; 9,1  -
    defb 74, 14, 54, 0x2A, 0               ; 9,2  *
    defb 5, 14, 58, 0x2F, 0                ; 0,5  /
    defb 75, 16, 46, "7", 0                ; 9,3
    defb 76, 16, 50, "8", 0                ; 9,4
    defb 77, 16, 54, "9", 0                ; 9,5
    defb 78, 16, 58, 0x25, 0               ; 9,6  %
    defb 80, 18, 46, "4", 0                ; 10,0
    defb 81, 18, 50, "5", 0                ; 10,1
    defb 82, 18, 54, "6", 0                ; 10,2
    defb 79, 18, 58, 0x3D, 0               ; 9,7  =
    defb 84, 20, 46, "1", 0                ; 10,4
    defb 90, 20, 50, "2", 0                ; 11,2
    defb 91, 20, 54, "3", 0                ; 11,3
    defb 92, 20, 58, "ENTER", 0            ; 11,4
    defb 85, 22, 46, "  0  ", 0            ; 10,5
    defb 86, 22, 54, 0x2E, 0               ; 10,6  .
    defb 0xFF

; ----------------------------------------------------------------------
; Sound: each channel, noise, and all three channels.
st_start:
    call print_inline
    defb CH_CLEAR, CH_COLOUR, "LYDTEST", CH_NORMAL, CH_CR, CH_LF, CH_END
    ld hl,st_steps
st_step:
    ld a,(hl)
    or a
    jr z,st_end
    call print_text
st_regs:
    ld a,(hl)                       ; register and value, up to FF
    inc hl
    cp 0xFF
    jr z,st_play
    out (AY_REG),a
    ld a,(hl)
    inc hl
    out (AY_DATA),a
    jr st_regs
st_play:
    ld b,90
st_wait:
    call delay_10ms
    djnz st_wait
    call st_off
    ld b,20
st_pause:
    call delay_10ms
    djnz st_pause
    jr st_step
st_end:
    jp tester_wait

st_off:                             ; volume 0 on all, then the channels off. Port A stays an output
    ld a,8
st_off_next:
    out (AY_REG),a
    push af
    xor a
    out (AY_DATA),a
    pop af
    inc a
    cp 11
    jr nz,st_off_next
    ld a,7
    out (AY_REG),a
    ld a,0xFF
    out (AY_DATA),a
    ret

st_steps:                           ; text, registers. Tone = 2 MHz / 16 / period
    defb CH_CR, CH_LF, "Kanal A", CH_END
    defb 0, 0x1C, 1, 1, 7, 0xFE, 8, 15, 0xFF        ; 440 Hz
    defb CH_CR, CH_LF, "Kanal B", CH_END
    defb 2, 0xE1, 3, 0, 7, 0xFD, 9, 15, 0xFF        ; 554 Hz
    defb CH_CR, CH_LF, "Kanal C", CH_END
    defb 4, 0xBE, 5, 0, 7, 0xFB, 10, 15, 0xFF       ; 659 Hz
    defb CH_CR, CH_LF, "St|y", CH_END
    defb 6, 15, 7, 0xF7, 8, 13, 0xFF
    defb CH_CR, CH_LF, "Alle tre kanalene", CH_CR, CH_LF, CH_END
    defb 7, 0xF8, 8, 13, 9, 13, 10, 13, 0xFF
    defb 0

; ----------------------------------------------------------------------
; Picture: three palettes on the same 2 x 8 fields in 16 colours, and 1024 dots. Keys 1-4
; show a picture, from the list or from another picture. RETURN goes back one step.

PT_DRAWN        equ 0xB000          ; 1 = the fields are in graphics memory

pt_start:
    xor a
    ld (PT_DRAWN),a
    call print_inline
    defb CH_CLEAR, CH_COLOUR, "BILDETEST", CH_NORMAL, CH_CURSOR_OFF, CH_CR, CH_LF, CH_LF
    defb "Trykk 1-4 for } vise et bilde, ogs} n}r et annet vises. RETUR: tilbake", CH_CR, CH_LF, CH_LF
    defb "1  Svart, bl}, gr|nn, turkis, r|d, lilla, gul, hvit. Under: omtrent gr}", CH_CR, CH_LF
    defb "2  8 r|dtoner. Under: 8 gr|nntoner", CH_CR, CH_LF
    defb "3  4 bl}toner. Under: hvitt", CH_CR, CH_LF
    defb "4  1024 punkter: fint rutem|nster, linjer og ramme", CH_CR, CH_LF, CH_END
pt_list_key:
    call v_conin_safe
    cp CH_CR
    jp z,ext_tester
    call pt_choose
    jr pt_list_key

pt_picture_key:
    call v_conin_safe
    cp CH_CR
    jr z,pt_back
    call pt_choose
    jr pt_picture_key
pt_back:
    ld a,CH_PALETTE                 ; back to 4 colours and the console's palette
    call v_conout_safe
    jp pt_start

; Show the picture for key A. Returns only if it is not 1-4.
pt_choose:
    sub '1'
    cp 4
    ret nc
    pop hl                          ; the return address
    cp 3
    jr z,pt_fine_show
    ld l,a                          ; HL = its palette
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,pt_palettes
    add hl,de
    push hl
    ld a,(PT_DRAWN)
    or a
    call z,pt_fields
    pop hl
    ld a,0x30                       ; 16 colours, 256 dots
    call pt_palette
    jr pt_picture_key

; Draw the fields, 0-7 above 8-15.
pt_fields:
    inc a
    ld (PT_DRAWN),a
    ld hl,pt_black                  ; do not show the drawing
    ld a,0x30
    call pt_palette
    ld hl,0
    ld de,0x0000                    ; D = colour of the first field in the row
pt_line:
    ld c,8
pt_field:
    ld a,d
    ld b,16
    push bc
    push de
    call v_gfxfill
    pop de
    pop bc
    ld a,d
    add a,0x11
    ld d,a
    dec c
    jr nz,pt_field
    ld a,h                          ; fields 8-15 from line 128
    cp 0x40
    ld d,0
    jr c,pt_line
    ld d,0x88
    bit 7,h
    jr z,pt_line
    ret

pt_fine_show:
    xor a
    ld (PT_DRAWN),a
    ld hl,pt_black
    ld a,0x10                       ; 2 colours, 1024 dots
    call pt_palette
    ld hl,0
pt_fine_line:
    ld a,l                          ; left half: every other dot, shifted on every other line
    rla
    ld a,0x55
    jr nc,pt_fine_even
    cpl
pt_fine_even:
    ld b,64
    call v_gfxfill
    ld b,32                         ; right half: a line every 16 dots and every 16 lines
pt_fine_right:
    push bc
    ld a,h
    and 7
    ld c,a
    ld a,l
    and 0x80
    or c                            ; Z on every 16th line
    ld a,0xFF
    jr z,pt_fine_full
    ld a,0x01
pt_fine_full:
    ld c,a
    push bc
    call v_gfxwrite
    pop bc
    inc hl
    ld a,c
    cp 0x01
    jr nz,pt_fine_full2
    xor a
pt_fine_full2:
    call v_gfxwrite
    inc hl
    pop bc
    djnz pt_fine_right
    bit 7,h
    jr z,pt_fine_line
    ld a,0xFF                       ; the frame: top and bottom line, first and last dot
    ld b,128
    ld hl,0
    call v_gfxfill
    ld a,0xFF
    ld b,128
    ld hl,0x7F80
    call v_gfxfill
    ld hl,0x0080
pt_frame:
    ld c,0x01
    call pt_dot
    ld a,l
    or 0x7F
    ld l,a
    ld c,0x80
    call pt_dot
    inc hl
    ld a,h
    cp 0x7F
    jr nz,pt_frame
    bit 7,l
    jr z,pt_frame
    ld hl,pt_fine
    ld a,0x10
    call pt_palette
    jp pt_picture_key

; Turn on the bits in C at graphics address HL.
pt_dot:
    call v_gfxread
    or c
    jp v_gfxwrite

; Set 16 colours from HL in graphics mode A. HL ends after them.
pt_palette:
    ld c,a
    ld b,16
pt_palette_next:
    ld a,(hl)
    inc hl
    cpl                             ; the colour register is inverted
    out (GFX_COLOUR),a
    ld a,c
    or 0x80                         ; write this entry
    out (GFX_MODE),a
    push bc
    ld b,0x20                       ; for more than one scan line (64 us)
pt_palette_wait:
    djnz pt_palette_wait
    pop bc
    ld a,c
    out (GFX_MODE),a
    inc c
    djnz pt_palette_next
    ret

pt_palettes:                        ; RRRGGGBB
    defb 0x00, 0x03, 0x1C, 0x1F, 0xE0, 0xE3, 0xFC, 0xFF
    defb 0x00, 0x24, 0x49, 0x6D, 0x92, 0xB6, 0xDB, 0xFF
    defb 0x00, 0x20, 0x40, 0x60, 0x80, 0xA0, 0xC0, 0xE0
    defb 0x00, 0x04, 0x08, 0x0C, 0x10, 0x14, 0x18, 0x1C
    defb 0x00, 0x00, 0x01, 0x01, 0x02, 0x02, 0x03, 0x03
    defb 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF
pt_fine:                            ; the dot is bit 0 of the entry; the others are its neighbours
    defb 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF, 0x00, 0xFF
pt_black:
    defs 16, 0
