; Runs at F000: resident monitor. Jump table, key tables, serial ports, boot,
; interrupts, floppy and hard disk.

; Jump table for programs. These addresses must never change.
v_cold:
    jp cold_start                   ; Cold start
v_boot:
    jp boot                         ; Boot from disk
v_const:
    jp vc_status                    ; Console input status
v_conin:
    jp vc_in                        ; Console input
v_conout:
    jp vc_out                       ; Console output of A
v_qput:
    jp queue_put                    ; Put A in a 16-byte queue
v_serb_st:
    jp serb_status                  ; Serial B: input status
v_serb_in:
    jp serb_in                      ; Serial B: input
v_serb_out:
    jp serb_out                     ; Serial B: output of A
v_select:
    jp disk_select                  ; Select drive C
v_home:
    jp disk_home                    ; Go to track 0
v_seek:
    jp disk_seek                    ; Go to track BC
v_read:
    jp disk_read                    ; Read sector C to HL
v_write:
    jp disk_write                   ; Write sector C from HL
v_keydown:
    jp key_down                     ; Is the key with code A down?
v_keymap:
    jp key_table                    ; Read or change a key table entry
v_format:
    jp disk_format                  ; Find the disk format of drive C
v_sera_st:
    jp sera_status                  ; Serial A: input status
v_sera_in:
    jp sera_in                      ; Serial A: input
v_sera_out:
    jp sera_out                     ; Serial A: output of A
v_conreset:
    jp vc_reset                     ; Reset the console and the screen
v_gfxread:
    jp vc_gfxread                   ; Read graphics memory at HL
v_gfxwrite:
    jp vc_gfxwrite                  ; Write A to graphics memory at HL
v_gfxfill:
    jp vc_gfxfill                   ; Fill part of a graphics line
v_scroll:
    jp vc_scroll                    ; Scroll by (IX+10) lines

; Filled in by init. What the ROM holds here is leftovers.
font_ptr:
    defw 0x13CA                     ; address of the font
gfx_mode:
    defb 0x2F                       ; copy of the graphics mode register
scr_width:
    defw 0x09FE                     ; width of the text area, in 256-dot units
scr_margin:
    defb 0xCA                       ; left margin, in 256-dot units

v_kbd_st:
    jp kbd_status                   ; Keyboard queue: status
v_kbd_get:
    jp kbd_get                      ; Keyboard queue: get
v_blink:
    jp vc_blink                     ; Cursor blink, from the timer interrupt
v_dump:
    jp vc_dump                      ; Print the screen
v_conin_safe:
    jp conin_safe                   ; Console input, registers kept
v_conout_safe:
    jp conout_safe                  ; Console output, registers kept
v_spare:
    jp read_spare_keys              ; Read the matrix positions with no key
v_ret:
    ret

; ----------------------------------------------------------------------
; Key tables: one line per matrix column, bit 0 first. { | } [ \ ] are the
; Norwegian letters. Codes 80 and up are functions, see kbd_function.
key_normal:
    defb 0x81, 0x82, 0x03, 0x0D, 0x20, '/', 0x7F, 0x80     ; 0: CTRL SHIFT BRYT CR space / SLETT -
    defb 0x84, '1', 0x1A, 'a', '<', 'z', 'q', 0x83         ; 1: GRAFIKK 1 ANGRE a < z q LOCK
    defb '2', 'w', 's', 'x', '3', 'e', 'd', 'c'            ; 2: 2 w s x 3 e d c
    defb '4', 'r', 'f', 'v', '5', 't', 'g', 'b'            ; 3: 4 r f v 5 t g b
    defb '6', 'y', 'h', 'n', '7', 'u', 'j', 'm'            ; 4: 6 y h n 7 u j m
    defb '8', 'i', 'k', ',', '9', 'o', 'l', '.'            ; 5: 8 i k , 9 o l .
    defb '0', 'p', '|', '-', '+', '}', '{', 0x0A           ; 6: 0 p | - + } { HJELP
    defb '@', '^', 0x27, 0x08, 0x05, 0x01, 0x07, 0x0C      ; 7: @ ^ ' left UTVID F1 F4 page up
    defb 0x02, 0x06, 0x0E, 0x0F, 0x1C, 0x17, 0x1F, 0x0B    ; 8: F2 F3 F5 F6 up page down tab left down
    defb '+', '-', '*', '7', '8', '9', '%', '='            ; 9: keypad + keypad - keypad * keypad 7 keypad 8 keypad 9 keypad % keypad =
    defb '4', '5', '6', 0x09, '1', '0', '.', 0x80          ; 10: keypad 4 keypad 5 keypad 6 tab right keypad 1 keypad 0 keypad . -
    defb 0x1D, 0x18, '2', '3', 0x0D, 0x80, 0x80, 0x80      ; 11: HOME right keypad 2 keypad 3 ENTER - - -
key_shift:
    defb 0x81, 0x82, 0x85, 0x0D, 0x20, '/', 0x7F, 0x80     ; 0: CTRL SHIFT BRYT CR space / SLETT -
    defb 0x84, '!', 0x1A, 'A', '>', 'Z', 'Q', 0x83         ; 1: GRAFIKK 1 ANGRE a < z q LOCK
    defb '"', 'W', 'S', 'X', '#', 'E', 'D', 'C'            ; 2: 2 w s x 3 e d c
    defb '$', 'R', 'F', 'V', '%', 'T', 'G', 'B'            ; 3: 4 r f v 5 t g b
    defb '&', 'Y', 'H', 'N', '/', 'U', 'J', 'M'            ; 4: 6 y h n 7 u j m
    defb '(', 'I', 'K', ';', ')', 'O', 'L', ':'            ; 5: 8 i k , 9 o l .
    defb '=', 'P', 0x5C, '_', '?', ']', '[', 0x0A          ; 6: 0 p | - + } { HJELP
    defb '`', '~', '*', 0x08, 0x05, 0x12, 0x16, 0x0C       ; 7: @ ^ ' left UTVID F1 F4 page up
    defb 0x14, 0x15, 0x19, 0x1B, 0x1C, 0x17, 0x1F, 0x0B    ; 8: F2 F3 F5 F6 up page down tab left down
    defb '+', '-', '*', '7', '8', '9', '%', '='            ; 9: keypad + keypad - keypad * keypad 7 keypad 8 keypad 9 keypad % keypad =
    defb '4', '5', '6', 0x09, '1', '0', '.', 0x80          ; 10: keypad 4 keypad 5 keypad 6 tab right keypad 1 keypad 0 keypad . -
    defb 0x1D, 0x18, '2', '3', 0x0D, 0x80, 0x80, 0x80      ; 11: HOME right keypad 2 keypad 3 ENTER - - -
key_ctrl:
    defb 0x81, 0x82, 0x80, 0x0D, 0x20, 0x8A, 0x7F, 0x80    ; 0: CTRL SHIFT BRYT CR space / SLETT -
    defb 0x86, 0x80, 0x80, 0x01, 0x80, 0x1A, 0x11, 0x83    ; 1: GRAFIKK 1 ANGRE a < z q LOCK
    defb 0x80, 0x17, 0x13, 0x18, 0x80, 0x05, 0x04, 0x03    ; 2: 2 w s x 3 e d c
    defb 0x80, 0x12, 0x06, 0x16, 0x80, 0x14, 0x07, 0x02    ; 3: 4 r f v 5 t g b
    defb 0x80, 0x19, 0x08, 0x0E, 0x80, 0x15, 0x0A, 0x0D    ; 4: 6 y h n 7 u j m
    defb 0x80, 0x09, 0x0B, 0x80, 0x80, 0x0F, 0x0C, 0x80    ; 5: 8 i k , 9 o l .
    defb 0x80, 0x10, 0x1C, 0x1F, 0x80, 0x1D, 0x1B, 0x80    ; 6: 0 p | - + } { HJELP
    defb 0x80, 0x1E, 0x80, 0x08, 0x05, 0x13, 0x04, 0x0C    ; 7: @ ^ ' left UTVID F1 F4 page up
    defb 0x11, 0x10, 0x1E, 0x80, 0x1C, 0x17, 0x1F, 0x0B    ; 8: F2 F3 F5 F6 up page down tab left down
    defb 0x87, 0x88, 0x89, 0x80, 0x80, 0x80, 0x80, 0x80    ; 9: keypad + keypad - keypad * keypad 7 keypad 8 keypad 9 keypad % keypad =
    defb 0x80, 0x80, 0x80, 0x09, 0x80, 0x80, 0x80, 0x80    ; 10: keypad 4 keypad 5 keypad 6 tab right keypad 1 keypad 0 keypad . -
    defb 0x1D, 0x18, 0x80, 0x80, 0x0D, 0x80, 0x80, 0x80    ; 11: HOME right keypad 2 keypad 3 ENTER - - -

; ----------------------------------------------------------------------
; cold_start (F187)
; v_cold: page the ROM in and start all over.
cold_start:
    ld sp,STACK_TOP
    call rom_on_di
    jp reset

; ----------------------------------------------------------------------
; boot (F190)
; v_boot: boot from disk.
boot:
    ld sp,STACK_TOP
    call rom_off_ei
    jr boot_disk

; ----------------------------------------------------------------------
; breakpoint (F198)
; RST 38: show the address, and ask whether to go on. J or Y returns to the
; program, anything else boots. The saved registers are at (BREAK_SP).
breakpoint:
    ld (BREAK_SP),sp
    push af
    push bc
    push de
    push hl
    call print_inline
    defb CH_CR, CH_LF, CH_BELL, CH_COLOUR, "AVBRUTT, adr: ", CH_END
    ld hl,(BREAK_SP)
    ld e,(hl)                       ; return address - 1 = address of the RST
    inc hl
    ld d,(hl)
    ex de,hl
    dec hl
    call print_hex4
    call print_inline
    defb " Fortsett (j/N)?", CH_NORMAL, CH_CR, CH_LF, CH_LF, CH_END
brk_flush:
    call v_const                    ; empty the keyboard queue first
    jr z,brk_ask
    call v_conin_safe
    jr brk_flush
brk_ask:
    call v_conin_safe
    and 0x5F                        ; to upper case
    cp 'J'
    jr z,brk_resume
    cp 'Y'
    jp nz,v_boot
brk_resume:
    pop hl
    pop de
    pop bc
    pop af
    ret

; ----------------------------------------------------------------------
; boot_disk (F1F6)
; Try floppy A and the hard disk (drive 4) in turn, 18 times in all.
; Sector 1 of track 0 is read to BOOTBUF, its first 128 bytes are also copied
; to 0080, and it is run at BOOTBUF.
; Fix 6: a sector where those 128 bytes are all the same (E5 on a data disk) is
; not run, but counts as a failed try. The bytes for the check come from fix 6a-6c;
; the routine starts and ends where it did, but boot_failed and boot_flush move.
boot_disk:
    ld bc,18*256+4                  ; B = tries, C = drive
boot_try:
    ld a,c
    xor 4                           ; 0 -> 4 -> 0 ...
    ld c,a
    push bc
    call v_format                   ; find the format
ifdef V203W
    ld a,0x80                       ; not used; fix 6a: left out
endif
    jr c,boot_failed
    pop bc
    push bc
    call v_select
    jr nz,boot_failed
    ld bc,0                         ; track 0
    call v_seek
    jr nz,boot_failed
    ld hl,BOOTBUF
    ld c,1                          ; sector 1
    call v_read
    jr nz,boot_failed
ifdef V203W
    pop bc
    ld hl,BOOTBUF
    ld de,0x0080
    ld bc,128
    ldir
    ld hl,(RAM_RESULT)              ; BUG 6: the sector is run without any check
    ld a,h
    or l
    jp z,BOOTBUF
else
    ld hl,BOOTBUF
    ld de,0x0080
    ld b,d                          ; BC = 128
    ld c,e
    ldir
    dec hl                          ; fix 6: compare byte 127 with bytes 126-0
    ld a,(hl)
boot_check:
    dec l                           ; BOOTBUF starts a page, so L is the byte number
    jp m,boot_failed                ; all the same: not a boot sector
    cp (hl)
    jr z,boot_check
    pop hl                          ; not BC: the sector still starts with BC = 0
    ld hl,(RAM_RESULT)
    ld a,h
    or l
    jr z,boot_run
endif
    call print_inline               ; after an error text: leave it on the screen
    defb CH_CR, CH_LF, CH_LF, CH_END
boot_run:
    jp BOOTBUF
boot_failed:
    pop bc
    dec b
    jr nz,boot_try
ifdef V203W
    push bc
endif
    call print_inline
    defb CH_CR, CH_LF, CH_COLOUR, "Sett inn en TIKI diskett og trykk B", CH_NORMAL, CH_END
    ld a,0xFF                       ; text on the screen now, see above
    ld (RAM_RESULT),a
boot_flush:                         ; read the keys typed so far, then wait for one more
ifdef V203W
    call v_const
    jr z,boot_flush_2
    call v_conin_safe
    jr boot_flush
boot_flush_2:
    call v_conin_safe
    pop bc
    ld a,6                          ; 6 tries from now on
    ld b,a
else
    call v_const                    ; fix 6b: the same in 3 bytes less
    push af
    call v_conin_safe
    pop af
    jr nz,boot_flush
    ld bc,6*256+4                   ; 6 tries from now on. Fix 6c: C is always 4 here, no push and pop
endif
    jp boot_try

; ----------------------------------------------------------------------
; sera_status (F285)
; v_sera_st: A = FF and NZ if serial A has received a byte, else 0 and Z.
sera_status:
    in a,(DART_A_CTL)
    and 1
    ret z
    ld a,0xFF
    ret

; ----------------------------------------------------------------------
; sera_in (F28D)
; v_sera_in: wait for a byte from serial A.
sera_in:
    call sera_status
    jr z,sera_in
    ld a,0x30                       ; clear receive errors
    out (DART_A_CTL),a
    in a,(DART_A_DATA)
    ret

; ----------------------------------------------------------------------
; sera_out (F299)
; v_sera_out: send A on serial A.
sera_out:
    push af
sera_out_2:
    in a,(DART_A_CTL)
    and 4                           ; transmit buffer empty?
    jr z,sera_out_2
    pop af
    out (DART_A_DATA),a
    ret

; ----------------------------------------------------------------------
; serb_status (F2A4)
; v_serb_st: the same for serial B.
serb_status:
    in a,(DART_B_CTL)
    and 1
    ret z
    ld a,0xFF
    ret

; ----------------------------------------------------------------------
; serb_in (F2AC)
; v_serb_in: wait for a byte from serial B.
serb_in:
    call serb_status
    jr z,serb_in
    ld a,0x30
    out (DART_B_CTL),a
    in a,(DART_B_DATA)
    ret

; ----------------------------------------------------------------------
; serb_out (F2B8)
; v_serb_out: send A on serial B.
serb_out:
    push af
serb_out_2:
    in a,(DART_B_CTL)
    and 4
    jr z,serb_out_2
    pop af
    out (DART_B_DATA),a
    ret

; ----------------------------------------------------------------------
; delay_10ms (F2C3)
; Wait 10 ms.
delay_10ms:
    push bc
    ld b,10
delay_10ms_2:
    call delay_1ms
    djnz delay_10ms_2
    pop bc
    ret

; ----------------------------------------------------------------------
; delay_1ms (F2CD)
; Wait 1 ms (79 x 51 cycles, wait states not counted).
delay_1ms:
    push bc
    ld b,0x4F
delay_1ms_2:
    ex (sp),hl
    ex (sp),hl
    djnz delay_1ms_2
    pop bc
    ret

; ----------------------------------------------------------------------
; print_inline (F2D6)
; Print the text after the CALL, up to CH_END, and go on after it.
print_inline:
    ex (sp),hl
    call print_text
    ex (sp),hl
    ret

; ----------------------------------------------------------------------
; print_text (F2DC)
; Print from HL up to CH_END. HL ends after it.
print_text:
    ld a,(hl)
    inc hl
    cp CH_END
    ret z
    call v_conout_safe
    jr print_text

; ----------------------------------------------------------------------
; print_hex4 (F2E6)
; Print HL as four hex digits and a space.
print_hex4:
    ld a,h
    call print_byte
    ld a,l

; ----------------------------------------------------------------------
; print_hex2 (F2EB)
; Print A as two hex digits and a space.
print_hex2:
    call print_byte
    ld a,0x20
    jp v_conout_safe
print_byte:
    push af
    rra
    rra
    rra
    rra
    call print_nibble
    pop af
print_nibble:
    and 15
    add a,0x90                      ; turns 0-15 into '0'-'9', 'A'-'F'
    daa
    adc a,0x40
    daa
    jp v_conout_safe

; ----------------------------------------------------------------------
; screen_dump (F307)
; Print the screen, from the keyboard code in ROM (CTRL+GRAFIKK).
screen_dump:
    call rom_off
    call v_dump
    jp rom_on

; ----------------------------------------------------------------------
; conin_safe (F310)
; v_conin_safe: console input, all registers but AF kept.
conin_safe:
    push bc
    push de
    push hl
    push ix
    push iy
    call v_conin
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    ret

; ----------------------------------------------------------------------
; conout_safe (F322)
; v_conout_safe: console output, all registers kept.
conout_safe:
    push af
    push bc
    push de
    push hl
    push ix
    push iy
    call v_conout
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    ret

; ----------------------------------------------------------------------
; read_spare_keys (F336)
; v_spare: read the matrix positions that have no key.
; Out: H bit 3 = column 10 bit 7, H bits 2-0 = column 11 bits 7-5,
; L = column 12 (outside the 12-column matrix), DE = 0203. 1 = pressed.
read_spare_keys:
    ld b,11                         ; to column 10
    xor a
    ld h,a
    di
    out (KBD),a
read_spare_keys_2:
    in a,(KBD)
    djnz read_spare_keys_2
    bit 7,a
    jr nz,read_spare_keys_3
    set 3,h
read_spare_keys_3:
    in a,(KBD)
    bit 7,a
    jr nz,read_spare_keys_4
    set 2,h
read_spare_keys_4:
    bit 6,a
    jr nz,read_spare_keys_5
    set 1,h
read_spare_keys_5:
    bit 5,a
    jr nz,read_spare_keys_6
    set 0,h
read_spare_keys_6:
    in a,(KBD)
    cpl
    ld l,a
    ld de,0x0203                    ; probably the monitor version, 2.03
    ei
    ret

; ----------------------------------------------------------------------
; key_down (F364)
; v_keydown: is the key with code A (from the normal table) held down?
; Out: NZ and A unchanged if it is, else Z and A = 0.
key_down:
    jr key_down_go
    defb 0xFF, 0xFF, 0xFF, 0xFF     ; room for a patch?
key_down_go:
    ld hl,key_normal
    ld bc,96
key_down_next:
    cpir
    jp po,key_down_no               ; not in the table (the last entry is never found)
    push af
    push bc
    push hl
    ld e,c                          ; C counts down: column = 11 - C/8, bit = 7 - C mod 8
    ld a,11
    srl c
    srl c
    srl c
    sub c
    ld hl,KBD_MATRIX
    add a,l
    ld l,a
    ld a,e
    and 7
    inc a
    ld b,a
    ld c,0x80
    jr key_down_shift
key_down_next_2:
    srl c
key_down_shift:
    djnz key_down_next_2
    ld a,c
    and (hl)
    jr nz,key_down_yes
    pop hl
    pop bc
    pop af
    jr key_down_next                ; held in another place with the same code?
key_down_yes:
    pop hl
    pop bc
    pop af
    or a
    ret
key_down_no:
    xor a
    ret

; ----------------------------------------------------------------------
; key_table (F3A4)
; v_keymap: read or change entry DE (0-287) in the key tables.
; In: A = new code, or 0 to read only. Out: A = old code, 0 if DE is too high.
key_table:
ifdef V203W
    push af
    or a
    ld hl,288
    sbc hl,de                       ; BUG 1: 288 is let through
    jr c,key_table_bad
    ld hl,key_normal
    add hl,de
    ld e,(hl)
    pop af
    or a
    jr z,key_table_2
    ld (hl),a
key_table_2:
    ld a,e
    ret
key_table_bad:
    xor a                           ; BUG 1: AF is still on the stack
    ret
else
    push af
    ld hl,-288                      ; fix 1: carry if DE is 288 or more
    add hl,de
    jr c,key_table_bad
    ld hl,key_normal
    add hl,de
    ld e,(hl)
    pop af
    or a
    jr z,key_table_2
    ld (hl),a
key_table_2:
    ld a,e
    ret
key_table_bad:
    pop af                          ; fix 1: AF off the stack
    xor a
    ret
    nop                             ; keeps rom_on_di at its address
endif

; ----------------------------------------------------------------------
; rom_on_di (F3BB)
; Page the ROM in at 0000-3FFF, with interrupts off.
rom_on_di:
    di
rom_on:
    push af
    ld a,(SYSREG)
    res 2,a                         ; bit 2: 0 = ROM on
    ld (SYSREG),a
    out (SYSREG_PORT),a
    pop af
    ret

; ----------------------------------------------------------------------
; rom_off_ei (F3C9)
; Page the ROM out and turn interrupts on.
rom_off_ei:
    call rom_off
    ei
    ret
rom_off:
    push af
    ld a,(SYSREG)
    set 2,a
    ld (SYSREG),a
    out (SYSREG_PORT),a
    pop af
    ret

; ----------------------------------------------------------------------
; kbd_status (F3DB)
; v_kbd_st: A = FF and NZ if a key is in the queue, else 0 and Z.
kbd_status:
    ld a,(KBQ)
    or a
    ret z
    ld a,0xFF
    ret

; ----------------------------------------------------------------------
; kbd_get (F3E3)
; v_kbd_get: wait for a key from the queue.
kbd_get:
    call kbd_status
    jr z,kbd_get
    push hl
    push de
    ld hl,KBQ
    ld de,KBQ_BUF
    call queue_get
    pop de
    pop hl
    ret

; ----------------------------------------------------------------------
; queue_put (F3F6)
; v_qput: put A in a 16-byte queue, which holds up to 15. Full: A is dropped.
; In: HL = count, in, out (3 bytes), DE = buffer (must not cross a page).
queue_put:
    ld c,a
    ld a,(hl)
    inc a
    cp 0x10
    ret nc
    ld (hl),a
    inc hl
    call queue_step
    ld a,c
    ld (de),a
    ret

; ----------------------------------------------------------------------
; queue_get (F404)
; Take a byte from a queue that is not empty. HL and DE as above. Out: A.
queue_get:
    dec (hl)
    inc hl
    inc hl
queue_step:
    ld a,(hl)                       ; the index is moved first, then used
    inc a
    and 15
    ld (hl),a
    add a,e
    ld e,a
    ld a,(de)
    ret

; ----------------------------------------------------------------------
; timer_tick (F410)
; 125 times a second: keyboard, clock, cursor and floppy motor.
timer_tick:
    call rom_on
    call kbd_tick
    call rom_off
    ld hl,(TICKS)
    inc hl
    ld (TICKS),hl
    ld a,h
    or l
    jr nz,timer_tick_2
    ld hl,(TICKS_HI)
    inc hl
    ld (TICKS_HI),hl
timer_tick_2:
    ld hl,DIV_25
    dec (hl)                        ; 25 ticks: 5 times a second
    ret nz
    ld a,0x19
    ld (hl),a
    call v_blink
    ld hl,DIV_5
    dec (hl)                        ; and once a second
    ret nz
    ld a,5
    ld (hl),a
    inc hl
    inc (hl)
    ld hl,FD_MOTOR
    xor a
    cp (hl)                         ; motor off already?
    ret z
    dec (hl)
    jr z,motor_off
    inc a
    cp (hl)                         ; one second left: select no drive from now on
    ret nz
    ld a,(SYSREG)
    ld (FD_SELECT),a
    and 0xBC                        ; clear motor and drive select in the copy only
    ld (SYSREG),a
    ret
motor_off:
    ld a,(SYSREG)
    and 0xBC
    ld (SYSREG),a
    out (SYSREG_PORT),a
    ret

; ----------------------------------------------------------------------
; int_timer (F463)
; Interrupt from CTC channel 3.
int_timer:
    ld (INT_SP),sp
    ld sp,INT_STACK
    push hl
    push de
    push bc
    push af
    call timer_tick
int_return:
    pop af
    pop bc
    pop de
    pop hl
    ld sp,(INT_SP)
int_ei_reti:
    ei
int_reti:
    reti

; ----------------------------------------------------------------------
; int_sera_rx (F47C)
; The four serial handlers are not in the vector table: a program that wants
; them must put them there itself.
; Serial A received a byte: put it in the queue.
int_sera_rx:
    ld (INT_SP),sp
    ld sp,INT_STACK
    push hl
    push de
    push bc
    push af
    in a,(DART_A_DATA)
    ld hl,SERA_Q
    ld de,SERA_BUF
    call queue_put
    jr int_return

; ----------------------------------------------------------------------
; int_sera_err (F494)
; Serial A receive error: clear it and drop the byte.
int_sera_err:
    ld (INT_SP),sp
    ld sp,INT_STACK
    push af
    ld a,0x30
    out (DART_A_CTL),a
    in a,(DART_A_DATA)
    pop af
    ld sp,(INT_SP)
    ei
    reti

; ----------------------------------------------------------------------
; int_serb_rx (F4AA)
; Serial B received a byte: put it in the queue.
int_serb_rx:
    ld (INT_SP),sp
    ld sp,INT_STACK
    push hl
    push de
    push bc
    push af
    in a,(DART_B_DATA)
    ld hl,SERB_Q
    ld de,SERB_BUF
    call queue_put
    jr int_return

; ----------------------------------------------------------------------
; int_serb_err (F4C2)
; Serial B receive error. BUG 2: this is a copy of the handler for A, with
; A's ports.
int_serb_err:
    ld (INT_SP),sp
    ld sp,INT_STACK
    push af
    ld a,0x30
ifdef V203W
    out (DART_A_CTL),a              ; BUG 2: should be DART_B_CTL
    in a,(DART_A_DATA)              ; BUG 2: should be DART_B_DATA
else
    out (DART_B_CTL),a              ; fix 2
    in a,(DART_B_DATA)              ; fix 2
endif
    pop af
    ld sp,(INT_SP)
    ei
    reti

; ----------------------------------------------------------------------
; int_undefined (F4D8)
; All other interrupts: say so, and boot.
int_undefined:
    call int_ei_reti                ; let the next interrupt through
    call print_inline
    defb CH_CR, CH_LF, CH_BELL, CH_COLOUR, "UDEFINERT INTERRUPT", CH_NORMAL, CH_CR, CH_LF, CH_LF, CH_END
    jp v_boot

; ----------------------------------------------------------------------
; fd_home (F4FD)
; Floppy: step to track 0. Out: Z if OK.
fd_home:
    call fd_ready
    ret nz
    xor a
    ld (FD_TRACK),a
fd_restore:
    ld b,8                          ; RESTORE
    call fd_step_cmd
    xor 4                           ; turn the "on track 0" bit round, so 0 = OK
    and 0x9C
    ret

; ----------------------------------------------------------------------
; fd_seek (F50F)
; Floppy: step to track C (0-79). Out: Z if OK, else A = status bits.
fd_seek:
    call fd_ready
    ret nz
    ld a,c
    cp 0x50
    jr nc,fd_seek_range
    ld (FD_TRACK),a
    out (FDC_DATA),a
    ld a,(FD_FORMAT)                ; bit 7: tracks as close as the drive's
    bit 7,a
    jr nz,fd_seek_verify
    in a,(FDC_TRACK)                ; 40-track disk in an 80-track drive: seek twice, for double steps
    push af
    ld b,0x1C                       ; SEEK
    res 2,b                         ; without verify the first time
    call fd_step_cmd
    pop af
    out (FDC_TRACK),a
    ld a,(FD_TRACK)
    out (FDC_DATA),a
fd_seek_verify:
    ld b,0x1C
    call fd_step_cmd
    and 0x98
    ret z
    call fd_restore                 ; failed: go to track 0 and try once more
    ret nz
    ld a,(FD_TRACK)
    out (FDC_DATA),a
    ld a,(FD_FORMAT)
    bit 7,a
    jr nz,fd_seek_verify2
    ld b,0x1C
    res 2,b
    call fd_step_cmd
    xor a
    out (FDC_TRACK),a
    ld a,(FD_TRACK)
    out (FDC_DATA),a
fd_seek_verify2:
    ld b,0x1C
    call fd_step_cmd
    and 0x98
    ret
fd_seek_range:
    ld a,0x10
    or a
    ret

; ----------------------------------------------------------------------
; fd_select (F569)
; Floppy: select drive C (0 or 1).
; Out: Z, A = 0, B = format, C = 128-byte records per sector, or NZ on error.
fd_select:
    inc c                           ; 0, 1 -> drive select bits 1, 2
    ld a,c
    cp 3
    jr nc,fd_select_bad
    di
    ld a,(SYSREG)
    ld (FD_OLD_SYSREG),a
fd_select_bits:                     ; the extension ROM changes these 3 bytes to swap A and B
    and 0xFC
    or c
    ld (FD_SELECT),a
    out (SYSREG_PORT),a
    ld (SYSREG),a
    call fd_ready
    jr z,fd_select_ok               ; ready
fd_select_undo:
    ld a,(FD_OLD_SYSREG)
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ei
fd_select_bad:
    ld a,0x80
    or a
    ret
fd_select_ok:
    ei
    ld hl,FD_DRIVE
    ld a,(hl)
    ld (FD_OLD_DRIVE),a             ; old drive
    ld (hl),c
    cp 0xFF
    jr z,fd_select_new              ; none yet
    call fd_track_entry             ; keep the old drive's track
    in a,(FDC_TRACK)
    ld (hl),a
fd_select_new:
    ld a,c
    call fd_track_entry
    ld a,(hl)
    cp 0xFF                         ; FF: this drive's track is not known
    jr nz,fd_select_track
    call v_home
    jr z,fd_select_done
    ld a,(FD_OLD_DRIVE)
    ld (FD_DRIVE),a
    ld (FD_CURRENT),a
    jr fd_select_undo
fd_select_track:
    out (FDC_TRACK),a
fd_select_done:
    ld a,(FD_DRIVE)
    ld (FD_CURRENT),a
    call fd_set_format
    ld a,(FD_FORMAT)
    res 7,a
    ld b,a
    ld a,(FD_RECORDS)
    ld c,a
    xor a
    ret

; ----------------------------------------------------------------------
; fd_write (F5D6)
; Floppy: write sector C (bit 7 = side 1) from HL. Out: Z if OK.
fd_write:
    call fd_side_ready
    ret nz
    bit 6,a                         ; write protected?
    ret nz
    ld b,0xA8                       ; WRITE SECTOR
    jr fd_transfer

; ----------------------------------------------------------------------
; fd_read (F5E1)
; Floppy: read sector C (bit 7 = side 1) to HL. Out: Z if OK.
fd_read:
    call fd_side_ready
    ret nz
    ld b,0x88                       ; READ SECTOR
fd_transfer:
    ld (FD_BUF),hl
    ld hl,FD_SECTOR
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ld (hl),8                       ; 8 tries
fd_try:
    di                              ; interrupts are off until the sector is done
    ld c,FDC_DATA
    ld hl,(FD_BUF)
    ld b,0x80                       ; 128 bytes for the first round, or
    ld a,(FD_RECORDS)
    bit 0,a
    jr nz,fd_try_go
    ld b,0                          ; 256
fd_try_go:
    ld a,(FD_SECTOR)
    out (FDC_SECTOR),a
    call fd_status
    bit 5,a                         ; if the drive has just started, add the settle delay (bit 2)
    ld a,(FD_CMD)
    jr nz,fd_try_cmd
    or 4
fd_try_cmd:
    ld e,a
    ld a,(FD_SIDE)                  ; side
    or e
    ld e,0x94                       ; error bits: not ready, record not found, lost data
    ld d,2                          ; DRQ
    push af
    ld a,(FD_RECORDS)               ; records per sector: 1 or 2 = one round, 4 = two, 8 = four
    cp 4
    jr z,fd_go_512
    cp 8
    jr z,fd_go_1024
    pop af
    call fd_command
    bit 5,a                         ; bit 5 of the command: write
    jp nz,fd_write_256
    jr fd_read_256
fd_go_512:
    pop af
    call fd_command
    bit 5,a
    jr nz,fd_write_512
    jr fd_read_512
fd_go_1024:
    pop af
    call fd_command
    bit 5,a
    jr nz,fd_write_1024
fd_read_1024:
    in a,(FDC_CMD)
    and e
    jr nz,fd_read_end
    in a,(FDC_CMD)
    and d
    jp z,fd_read_1024
    ini
    jp nz,fd_read_1024
fd_read_768:
    in a,(FDC_CMD)
    and e
    jr nz,fd_read_end
    in a,(FDC_CMD)
    and d
    jp z,fd_read_768
    ini
    jp nz,fd_read_768
fd_read_512:
    in a,(FDC_CMD)
    and e
    jr nz,fd_read_end
    in a,(FDC_CMD)
    and d
    jp z,fd_read_512
    ini
    jp nz,fd_read_512
fd_read_256:
    in a,(FDC_CMD)
    and e
    jr nz,fd_read_end
    in a,(FDC_CMD)
    and d
    jp z,fd_read_256
    ini
    jp nz,fd_read_256
fd_read_end:
    call fd_wait
    and 0x9C
    jr fd_check
fd_write_1024:
    in a,(FDC_CMD)
    and e
    jr nz,fd_write_end
    in a,(FDC_CMD)
    and d
    jp z,fd_write_1024
    outi
    jp nz,fd_write_1024
fd_write_768:
    in a,(FDC_CMD)
    and e
    jr nz,fd_write_end
    in a,(FDC_CMD)
    and d
    jp z,fd_write_768
    outi
    jp nz,fd_write_768
fd_write_512:
    in a,(FDC_CMD)
    and e
    jr nz,fd_write_end
    in a,(FDC_CMD)
    and d
    jp z,fd_write_512
    outi
    jp nz,fd_write_512
fd_write_256:
    in a,(FDC_CMD)
    and e
    jr nz,fd_write_end
    in a,(FDC_CMD)
    and d
    jp z,fd_write_256
    outi
    jp nz,fd_write_256
fd_write_end:
    call fd_wait
    and 0xBC
fd_check:
    ei
    ret z
    ld hl,FD_TRIES
    dec (hl)
    jr nz,fd_retry
    or a
    ret
fd_retry:
    ld hl,FD_TRACK
    ld c,(hl)
    call fd_seek                    ; seek again
    jp fd_try

; ----------------------------------------------------------------------
; fd_step_cmd (F6E7)
; Send the type I command in B with the step rate added, then wait.
fd_step_cmd:
    ld a,(FD_STEP)
    and 3
    or b
    call fd_command

; ----------------------------------------------------------------------
; fd_wait (F6F0)
; Wait until the controller is not busy, at most 2.5 seconds. Out: A = status.
fd_wait:
    in a,(FDC_CMD)
    bit 0,a
    ret z
    push bc
    ld b,0xFA
fd_wait_short:
    in a,(FDC_CMD)
    bit 0,a
    jr z,fd_wait_done
    djnz fd_wait_short
    ld b,0xFA                       ; 250 x 10 ms
fd_wait_long:
    call delay_10ms
    ld a,4                          ; keep the motor running
    ld (FD_MOTOR),a
    in a,(FDC_CMD)
    bit 0,a
    jr z,fd_wait_done
    djnz fd_wait_long
fd_wait_done:
    pop bc
    ret
fd_short_delay:
    push bc
    ld b,3
    jr fd_delay_loop

; ----------------------------------------------------------------------
; fd_command (F719)
; Send command A and wait a little before the status can be read.
fd_command:
    out (FDC_CMD),a
    push bc
    ld b,10
fd_delay_loop:
    djnz fd_delay_loop
    pop bc
    ret

; ----------------------------------------------------------------------
; fd_motor_on (F722)
; Start the motor, or keep it running for 4 more seconds.
fd_motor_on:
    ld a,4
    ld (FD_MOTOR),a
    call fd_short_delay
    ld a,(SYSREG)
    out (SYSREG_PORT),a
    bit 6,a
    ret nz                          ; running already
    push bc
    and 0xFC
    ld c,a
    ld a,(FD_SELECT)                ; drive select bits
    and 3
    or c
    set 6,a
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ld b,0x32                       ; up to 0.5 s for the drive to report ready
fd_motor_on_2:
    call delay_10ms
    call fd_status
    jr z,fd_spin_up
    djnz fd_motor_on_2
fd_spin_up:
    ld b,0x1E                       ; and 0.3 s more
fd_spin_up_2:
    call delay_10ms
    djnz fd_spin_up_2
    pop bc
    ret

; ----------------------------------------------------------------------
; fd_side_ready (F758)
; Take the side from bit 7 of C, then go on as fd_ready.
fd_side_ready:
    push hl
    ld hl,FD_SIDE
    res 1,(hl)                      ; bit 1 of the command goes to the side select output
    bit 7,c
    jr z,fd_side_ready_2
    set 1,(hl)
fd_side_ready_2:
    pop hl
    res 7,c

; ----------------------------------------------------------------------
; fd_ready (F767)
; Out: Z if the selected drive is ready, A = status.
fd_ready:
    call fd_motor_on
    call fd_status
    ret z
    di                              ; not ready: pretend that the motor is off, and start it again
    ld a,(SYSREG)
    res 6,a
    ld (SYSREG),a
    ei
    call fd_motor_on
fd_status:
    ld a,0xD0                       ; FORCE INTERRUPT, to get type I status
    call fd_command
    in a,(FDC_CMD)
    bit 7,a                         ; bit 7: not ready
    ret

; ----------------------------------------------------------------------
; fd_set_format (F785)
; Load the format found earlier for drive A (1 or 2).
fd_set_format:
    call fd_format_entry
    ld a,(hl)
    ld (FD_FORMAT),a
    jp fd_apply_format

; ----------------------------------------------------------------------
; fd_find_format (F78F)
; Floppy: work out the format of the disk in drive C.
; Out: HL = bytes per sector, A = 128-byte records per sector, B = size code,
; C = drive select bits. Carry set and A = 0 if it failed.
fd_find_format:
    inc c
    ld a,c
    cp 3
    jp nc,fd_ff_fail
    ld (FD_CURRENT),a
    call fd_try_select
    jp nz,fd_ff_fail
    ld a,(FD_CURRENT)
    call fd_format_entry
    ld a,(hl)
    ld (FD_FORMAT),a
    call fd_apply_format            ; start with the format it had last time
    ld a,6                          ; 6 tries, changing density each time
    ld (FD_FF_TRIES),a
fd_ff_try:
    call fd_status
    jr nz,fd_ff_next
    push bc
    call fd_home
    pop bc
    call fd_read_address            ; read any sector address
    jr z,fd_ff_density_ok
fd_ff_next:
    call fd_change_density
    jr c,fd_ff_fail
    jr fd_ff_try
fd_ff_density_ok:
    ld a,1
    ld (FD_NO_DOUBLE),a
    in a,(FDC_TRACK)
    ld (FD_OLD_TRACK),a
    ld b,0x48                       ; STEP IN twice, track register unchanged
    call fd_step_cmd
    ld b,0x48
    call fd_step_cmd
    and 0x98
    jr nz,fd_ff_next
    call fd_read_address            ; which track does the disk say this is?
    jr nz,fd_ff_next
    ld a,(FD_OLD_TRACK)
    ld b,a
    ld a,(FD_IDBUF)                 ; 2: tracks as close as the drive's. 1: 40-track disk in an 80-track drive
    dec a
    sub b
    ld (FD_NO_DOUBLE),a
    cp 2                            ; anything else is no good
    jr nc,fd_ff_fail
    ld b,0x68                       ; STEP OUT twice
    call fd_step_cmd
    ld b,0x68
    call fd_step_cmd
    and 0x98
    jr nz,fd_ff_next
    ld a,(FD_IDBUF+3)               ; size code: 0-3 = 128, 256, 512, 1024 bytes
    ld b,a
    ld a,(FD_NO_DOUBLE)
    or a
    jr z,fd_ff_store
    set 7,b
fd_ff_store:
    ld a,b
    ld (FD_FORMAT),a                ; bit 7 = no double steps, bits 0-1 = size code
    res 7,a
    ld hl,0x0080
    or a
    jr z,fd_ff_records
fd_ff_shift:
    add hl,hl
    dec a
    jr nz,fd_ff_shift
fd_ff_records:
    ld a,(FD_IDBUF+3)
    cp 3
    jr z,fd_ff_1024
    or a
    jr z,fd_ff_plus1
    add a,a
    jr fd_ff_done
fd_ff_fail:
    xor a
    scf
    ret
fd_ff_1024:
    ld a,7
fd_ff_plus1:
    inc a
fd_ff_done:
    ld (FD_RECORDS),a
    or a
    push hl
    push af
    ld a,(FD_CURRENT)
    ld c,a
    call fd_format_entry
    ld a,(FD_FORMAT)
    ld (hl),a
    res 7,a
    ld b,a
    pop af
    pop hl
    ret

; ----------------------------------------------------------------------
; fd_read_address (F848)
; Read the next sector address (6 bytes) to FD_IDBUF. Out: Z if OK.
fd_read_address:
    ld e,0x94
    ld d,2
    ld b,6
    ld c,FDC_DATA
    ld a,0xC4                       ; READ ADDRESS
    di
    call fd_command
    ld hl,FD_IDBUF
fd_ra_loop:
    in a,(FDC_CMD)
    and e
    jr nz,fd_ra_end
    in a,(FDC_CMD)
    and d
    jp z,fd_ra_loop
    ini
    jp nz,fd_ra_loop
fd_ra_end:
    call fd_wait
    and 0x9C
    ei
    ret

; ----------------------------------------------------------------------
; fd_track_entry (F870)
; HL = the saved track of drive A (1 or 2); 0 gives FD_DRIVE itself.
fd_track_entry:
    ld hl,FD_DRIVE
    add a,l
    ld l,a
    ret

; ----------------------------------------------------------------------
; fd_format_entry (F876)
; HL = the saved format of drive A (1 or 2).
fd_format_entry:
    ld hl,FD_SIDE
    add a,l
    ld l,a
    ret

; ----------------------------------------------------------------------
; fd_change_density (F87C)
; Switch between single and double density. Carry set when out of tries.
fd_change_density:
    ld a,(FD_FF_TRIES)
    or a
    scf
    ret z
    dec a
    ld (FD_FF_TRIES),a
    ld a,(FD_FORMAT)
    res 7,a
    or a
    jr z,fd_double
fd_single:
    di
    ld a,(SYSREG)
    or 0x10
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ei
fd_set_records:
    ld a,1
    ld (FD_RECORDS),a
    ret

; ----------------------------------------------------------------------
; fd_apply_format (F8A0)
; Set density, double steps and records per sector from FD_FORMAT.
fd_apply_format:
    ld a,(FD_FORMAT)
    bit 7,a
    ld a,0
    jr z,fd_apply_1
    inc a
fd_apply_1:
    ld (FD_NO_DOUBLE),a
    ld a,(FD_FORMAT)
    res 7,a
    or a
    jr z,fd_single
fd_double:
    di
    ld a,(SYSREG)
    and 0xEF
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ei
    ld a,(FD_FORMAT)
    res 7,a
    cp 3
    jr z,fd_apply_1024
    add a,a
    jr fd_apply_2
fd_apply_1024:
    ld a,8
fd_apply_2:
    ld (FD_RECORDS),a
    ret

; ----------------------------------------------------------------------
; fd_try_select (F8D3)
; Select drive C (1 or 2) for fd_find_format. Out: Z if ready.
fd_try_select:
    di
    ld a,(SYSREG)
    ld b,a
fd_try_bits:                        ; and these
    and 0xFC
    or c
    ld (FD_SELECT),a
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ld a,c
    call fd_track_entry
    xor a                           ; track register value is not known: call it 0
    ld (hl),a
    call fd_ready
    jr nz,fd_try_select_bad
    ei
    ret
fd_try_select_bad:
    ld a,b
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ei
    ld a,0x80
    or a
    ret

disk_drive:
    defb 0                          ; drive chosen with v_select or v_format
hd_need_home:
    defb 1                          ; not 0: the hard disk must be set up first

; ----------------------------------------------------------------------
; disk_select (F8FD)
; v_select: select drive C (0-1 floppy, 4 and up hard disk).
; Out: Z and A = 0 if OK.
disk_select:
    ld a,c
    ld (disk_drive),a
    cp 4
    jp c,fd_select
    call hd_format
    ld c,a
    inc a
    ret c
disk_fail:
    xor a
    scf
    ret

; ----------------------------------------------------------------------
; disk_format (F90F)
; v_format: find the format of drive C. Out: as fd_find_format; for the hard
; disk always 512 bytes per sector.
disk_format:
    ld a,c
    ld (disk_drive),a
    cp 4
    jp c,fd_find_format
hd_format:
    ld a,(hd_need_home)             ; not 0: first use, or an error last time
    or a
    call nz,hd_home
    jr nz,disk_fail
hd_format_ok:
    xor a
    ld (hd_need_home),a
    ld hl,0x0200
    ld a,3
    inc a
    ld b,2
    ret

; ----------------------------------------------------------------------
; disk_home (F92E)
; v_home: go to track 0.
disk_home:
    ld a,(disk_drive)
    cp 4
    jp c,fd_home

; ----------------------------------------------------------------------
; hd_home (F936)
; Hard disk: look for the controller, then RESTORE. Out: Z if OK.
hd_home:
    xor a
    ld b,a
hd_home_clear:
    out (HD_DATA),a                 ; fill the sector buffer: 512 writes
    out (HD_DATA),a
    djnz hd_home_clear
    in a,(HD_CMD)
    and 0x80
    ret nz                          ; BUSY: no controller (an empty bus reads FF)
    ld d,1                          ; write sector 1, and see if it reads back
    call hd_setup
    in a,(HD_SECTOR)
    dec a
    ret nz
    ld a,0x10                       ; RESTORE
    out (HD_CMD),a

; ----------------------------------------------------------------------
; hd_finish (F950)
; Wait for the result, and select no drive. Out: Z if OK.
hd_finish:
    call hd_wait
    push af
    xor a
    out (HD_SDH),a
    pop af
    ret

; ----------------------------------------------------------------------
; hd_wait (F959)
; Wait while BUSY, with no timeout. Out: A = ERROR bit, Z if OK.
hd_wait:
    in a,(HD_CMD)
    or a
    jp m,hd_wait
    in a,(HD_CMD)                   ; read again, in case the first was too early
    or a
    jp m,hd_wait
    and 1
    ret

; ----------------------------------------------------------------------
; disk_seek (F968)
; v_seek: go to track BC. The hard disk only stores the number.
disk_seek:
    ld a,(disk_drive)
    cp 4
    jp c,fd_seek
    ld a,c
    out (HD_CYL_LO),a
    ld a,b
    out (HD_CYL_HI),a
    xor a
    ret

; ----------------------------------------------------------------------
; disk_read (F978)
; v_read: read sector C (bit 7 = side 1) to HL. Out: Z if OK.
disk_read:
    ld a,(disk_drive)
    cp 4
    jp c,fd_read
    ld d,c
    ld e,10                         ; 10 tries
hd_read_try:
    call hd_setup
    ld a,0x20                       ; READ SECTOR
    out (HD_CMD),a
    call hd_wait
    push hl
    ld b,0
    ld c,HD_DATA
    inir                            ; 2 x 256 bytes
    inir
    pop hl
    call hd_finish
    ret z
    dec e
    jr nz,hd_read_try
    or a
    ret

; ----------------------------------------------------------------------
; disk_write (F9A0)
; v_write: write sector C (bit 7 = side 1) from HL. Out: Z if OK.
disk_write:
    ld a,(disk_drive)
    cp 4
    jp c,fd_write
    ld d,c
    ld e,10
hd_write_try:
    call hd_setup
    ld a,0x30                       ; WRITE SECTOR; the data follows with no check of DRQ
    out (HD_CMD),a
    push hl
    ld b,0
    ld c,HD_DATA
    otir
    otir
    pop hl
    call hd_finish
    ret z
    dec e
    jr nz,hd_write_try
    or a
    ret

; ----------------------------------------------------------------------
; hd_setup (F9C5)
; Set sector D (bit 7 = head), drive and head.
hd_setup:
    ld a,(disk_drive)
    and 3                           ; two heads per drive
    add a,a
    ld b,a
    ld a,d
    or a
    jp p,hd_setup_1
    and 0x7F
    inc b                           ; side 1
hd_setup_1:
    out (HD_SECTOR),a
    ld a,(disk_drive)
    and 0x18
    ld a,8                          ; drive select: 10h for drives 4-7, 08h from 8 up
    jr nz,hd_setup_2
    add a,a
hd_setup_2:
    or b
    or 0x20                         ; 512-byte sectors
    out (HD_SDH),a
    xor a
    out (HD_PRECOMP),a              ; no write precompensation
    ret
