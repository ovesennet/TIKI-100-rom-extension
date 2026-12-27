; Runs at C000: one-time start-up, banner and error texts.

; ----------------------------------------------------------------------
; init (C000)
; Start-up code that is needed only once. It runs at C000, ROM paged in and
; interrupts off, and may be overwritten afterwards.
init:
    ld sp,STACK_TOP
    ld hl,INT_VECTORS               ; clear FF00-FFFB; FFFE and FFFF hold the test results
    ld (hl),0
    ld de,INT_VECTORS+1
    ld bc,0xFB
    ldir
    ld a,INT_VECTORS/256            ; interrupt vectors at FF00
    ld i,a
    im 2
    ld hl,init_tab                  ; first the RAM table: count, address, data; FF ends it
init_ram:
    ld b,0
    ld c,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ldir
    bit 7,(hl)                      ; count with bit 7 set: end
    jr z,init_ram
    inc hl
init_ports:
    ld b,(hl)                       ; then the port table: count, port, data; FF ends it
    inc hl
    ld c,(hl)
    inc hl
    otir
    bit 7,(hl)
    jr z,init_ports
    ld hl,(con_font)                ; publish font, width and margin in the F000 block
    ld (font_ptr),hl
    ld hl,(con_width)
    ld (scr_width),hl
    ld a,(con_margin)
    ld (scr_margin),a
    ld a,(ROM_U9)                   ; extension hook: does socket U9 hold a JP at 2000?
    cp 0xC3
    call z,ROM_U9
    ld a,0xB5                       ; ROM off, single density, lamps off, drive 0
    out (SYSREG_PORT),a
    ld (SYSREG),a
    ld (FD_SELECT),a
    ld a,0xC3                       ; RST 38 goes to the breakpoint routine
    ld hl,breakpoint
    ld (0x0038),a
    ld (0x0039),hl
    ld sp,STACK_TOP
    ei
    call print_inline
    defb CH_CR, CH_LF, CH_COLOUR, "=== TIKI 100 ===", CH_NORMAL, CH_CR, CH_LF, CH_LF
ifdef V203W
    defb "Monitor - ver 2.03 W "
else
    defb "Monitor - ver 2.04ar "        ; same length
endif
    defb CH_CR, CH_LF, CH_END
    ld a,(RAM_RESULT)
    or a
    jr z,init_ports_2
    push af
    call print_inline
    defb CH_LF, CH_COLOUR, "RAM FEIL: ", CH_END
    pop af
    call print_hex2                 ; show the bad bits
    call print_inline
    defb CH_NORMAL, CH_END
init_ports_2:
    ld a,(ROM_RESULT)
    or a
    jr z,init_boot
    push af
    call print_inline
    defb CH_LF, CH_COLOUR, "ROM FEIL: ", CH_END
    pop af
    call print_hex2
    call print_inline
    defb CH_NORMAL, CH_END
init_ask:
    call v_conin_safe               ; wait for a key
    cp 7                            ; only Ctrl-G is accepted
ifdef V203W
init_wrong_key:
    jr nz,init_wrong_key            ; BUG 5: jumps to itself, so any other key locks the machine
else
    jr nz,init_ask                  ; fix 5: ask again
endif
init_boot:
    jp v_boot

; ----------------------------------------------------------------------
; RAM table: count, address, data
init_tab:
    defb 22*2
    defw INT_VECTORS
    defw int_undefined, int_undefined, int_undefined, int_undefined ; 00-07
    defw int_undefined, int_undefined, int_undefined, int_undefined ; 08-0F
    defw int_undefined, int_undefined, int_undefined ; 10-15: CTC channels 0-2
    defw int_timer                  ; 16: CTC channel 3
    defw int_undefined, int_undefined, int_undefined, int_undefined ; 18-1F
    defw int_undefined, int_undefined, int_undefined, int_undefined ; 20-27
    defw int_undefined, int_undefined ; 28-2B
    defb 1
    defw SYSREG
    defb 0xB1                       ; ROM on, single density, lamps off, drive 0
    defb 8
    defw FD_DRIVE
    defb 0xFF, 0xFF, 0xFF, 0xFF, 0xFF ; no drive in use, no tracks known
    defb 0                          ; FD_STEP
    defb 0
    defb 10                         ; FD_MOTOR
    defb 2
    defw DIV_25
    defb 25, 5
    defb 2
    defw FREE_PTR
    defw monitor_end
    defb 0xFF                       ; end

; Port table: count, port, data
    defb 1, SYSREG_PORT, 0xB1
    defb 3, DART_B_CTL, 0x18, 0x18, 0x18 ; channel reset
    defb 3, DART_A_CTL, 0x18, 0x18, 0x18
    defb 1, CTC_0, 0x10             ; interrupt vectors 10-17
    defb 2, CTC_0, 0x47, 13         ; serial A clock: divide by 13
    defb 2, CTC_1, 0x47, 13         ; serial B clock: the same
    defb 2, CTC_2, 0x47, 13
    defb 2, CTC_3, 0xA7, 125        ; timer interrupt: 4 MHz / 256 / 125 = 125 Hz
    defb 10, DART_B_CTL
    defb 0x02, 0x00                 ; vector 0
    defb 0x14, 0x44                 ; x16 clock, 1 stop bit, no parity
    defb 0x03, 0xC1                 ; receive 8 bits, on
    defb 0x05, 0xEA                 ; DTR, RTS, send 8 bits, on
    defb 0x11, 0x00                 ; no interrupts
    defb 8, DART_A_CTL
    defb 0x14, 0x44
    defb 0x03, 0xC1
    defb 0x05, 0xEA
    defb 0x11, 0x00
    defb 0xFF                       ; end
