; SPDX-License-Identifier: GPL-3.0-or-later
; Machine code monitor. Runs in ROM (U9), so all of RAM stays free for the program.
;
; It starts when K is held at start-up, and at RST 38 (byte FF): the monitor ROM's own
; break routine at F198 is replaced by mc_ram below, which takes less room.
;
; RAM it uses: F198-F1F5 (the old break routine) and EF00-EFFF. TIKO does not use
; EF00-EFFF; the monitor only copies 256 bytes too many there at start-up. Some games do
; (Choplifter, Flappy), so no code is kept there, and it is written only while the
; machine code monitor is in use. The program finds that page changed after a stop.
;
; Interrupts must be off while the ROMs are on, because the timer interrupt turns them
; off. Everything that needs RAM at 0000-3FFF, or the console, goes through mc_call.

BREAKPOINT      equ 0xF198          ; the monitor's break routine, up to F1F5
BREAKPOINT_END  equ 0xF1F6
v_const         equ 0xF006
v_conout_safe   equ 0xF060
gfx_mode        equ 0xF04D          ; copy of the graphics mode register
con_width       equ 0xE016          ; width of the text area, in 256-dot units
rom_on_di       equ 0xF3BB
rom_off_ei      equ 0xF3C9
rom_off         equ 0xF3CE

MODE_TEXT       equ 0x20            ; 4 colours, 512 dots

MC_LINE         equ 0xEF00          ; the line typed, ended by 0
MC_LINE_MAX     equ 60
MC_VARS         equ 0xEF40
MC_PC           equ MC_VARS+0       ; the program's PC and SP
MC_SP           equ MC_VARS+2
MC_ADDR         equ MC_VARS+4       ; next address for D
MC_EDIT         equ MC_VARS+6       ; next address for E
MC_ERROR        equ MC_VARS+8       ; where to go on after an error
MC_GFX          equ MC_VARS+10      ; the program's bit 3 of the system register
MC_MODE         equ MC_VARS+11      ; and its graphics mode
MC_WIDTH        equ MC_VARS+12      ; bytes per line for D
MC_REG_HL2      equ 0xEFEA          ; the program's registers, as they are pushed
MC_REG_DE2      equ 0xEFEC
MC_REG_BC2      equ 0xEFEE
MC_REG_AF2      equ 0xEFF0
MC_REG_IY       equ 0xEFF2
MC_REG_IX       equ 0xEFF4
MC_REG_HL       equ 0xEFF6
MC_REG_DE       equ 0xEFF8
MC_REG_BC       equ 0xEFFA
MC_REG_IFF      equ 0xEFFC          ; F after LD A,I: bit 2 = interrupts on
MC_REG_AF       equ 0xEFFE
MC_REG_TOP      equ 0xF000
MC_STACK        equ MC_REG_HL2      ; the machine code monitor's own stack, down from here

; ----------------------------------------------------------------------
; Copied to F198 at every start.
mc_ram_rom:
    phase BREAKPOINT
mc_break:                           ; RST 38 ends up here
    ld (BREAK_SP),sp
    ld sp,MC_REG_TOP
    push af
    ld a,i                          ; P/V = interrupts on
    jp pe,mc_break_2
    ld a,i                          ; an interrupt during LD A,I gives 0, so look twice
mc_break_2:
    push af
    call rom_on_di
    jp mc_enter
mc_call:                            ; call IX with the ROMs off
    call rom_off_ei
    call mc_call_ix
    jp rom_on_di
mc_call_ix:
    jp (ix)
mc_ram_peek:
    ld a,(hl)
    ret
mc_ram_poke:
    ld (hl),a
    ret
mc_ram_in:
    in a,(c)
    ret
mc_ram_out:
    out (c),a
    ret
mc_ram_go:                          ; to the program. Its AF is on the stack
    call rom_off
    pop af
    ld sp,(BREAK_SP)
mc_ram_ei:
    ei                              ; or NOP
mc_ram_jp:
    jp 0                            ; its PC
mc_ram_return:                      ; a program started with G returns here
    call mc_break
mc_ram_returned:
    assert ASMPC <= BREAKPOINT_END, "the break routine is too long"
mc_ram_end:
    dephase

; ----------------------------------------------------------------------
; K held at start-up: from ext_machine in tikiext.asm. SP = MC_STACK.
mc_start:
    ld hl,MC_REG_HL2                ; all registers 0
    ld de,MC_REG_HL2+1
    ld bc,MC_REG_TOP-MC_REG_HL2-1
    ld (hl),0
    ldir
    ld a,4                          ; interrupts on
    ld (MC_REG_IFF),a
    xor a
    ld (MC_GFX),a
    ld h,a
    ld l,a
    ld (MC_ADDR),hl
    ld a,MODE_TEXT
    ld (MC_MODE),a
    call mc_fresh
    call mc_say
    defb CH_CR, CH_LF, "Maskinkodemonitor. G eller X = start fra disk, ? = hjelp", CH_CR, CH_LF, CH_END
    jp mc_loop

; Ready for G: PC = boot, and a stack with a return address to the machine code monitor.
mc_fresh:
    ld hl,mc_ram_return
    ld (STACK_TOP-2),hl
    ld hl,STACK_TOP-2
    ld (MC_SP),hl
    ld hl,v_boot
    ld (MC_PC),hl
    ret

; ----------------------------------------------------------------------
; From mc_break: ROMs on, interrupts off, AF and MC_REG_IFF saved.
mc_enter:
    push bc
    push de
    push hl
    push ix
    push iy
    ex af,af'
    exx
    push af
    push bc
    push de
    push hl                         ; SP = MC_STACK
    ld hl,SYSREG                    ; the program may have graphics memory on
    ld a,(hl)
    and 8
    ld (MC_GFX),a
    res 3,(hl)
    ld a,(gfx_mode)                 ; and another graphics mode
    and 0x30
    ld (MC_MODE),a
    ld a,MODE_TEXT
    ld (gfx_mode),a
    out (GFX_MODE),a
    ld hl,(BREAK_SP)                ; PC is on the program's stack
    call mc_peek
    ld e,a
    inc hl
    call mc_peek
    ld d,a
    inc hl
    ld (MC_SP),hl
    ld (MC_PC),de
    ld (MC_ADDR),de
    ld hl,mc_ram_returned
    or a
    sbc hl,de
    jr nz,mc_stopped
    call mc_fresh                   ; the program returned
    call mc_say
    defb CH_NORMAL, CH_CR, CH_LF, "Ferdig", CH_CR, CH_LF, CH_END
    jr mc_show_flush
mc_stopped:
    call mc_say
    defb CH_NORMAL, CH_CR, CH_LF, CH_BELL, CH_COLOUR, "AVBRUTT, adr: ", CH_END
    dec de                          ; the address of the RST
    ex de,hl
    call mc_hex4
    call mc_say
    defb CH_NORMAL, "  G = fortsett, X = start fra disk, ? = hjelp", CH_CR, CH_LF, CH_END
mc_show_flush:
    call mc_show_regs
mc_flush:                           ; forget the keys typed so far
    call mc_const
    jr z,mc_loop
    call mc_getc
    jr mc_flush

; ----------------------------------------------------------------------
; Read a command and run it.
mc_loop:
    ld sp,MC_STACK
    ld hl,mc_loop
    ld (MC_ERROR),hl
    ld a,'>'
    call mc_putc
    call mc_getline
    call mc_skip
    or a
    jr z,mc_loop
    inc hl
    ex de,hl
    ld hl,mc_commands
    ld b,(mc_commands_end-mc_commands)/3
mc_find:
    cp (hl)
    inc hl
    jr z,mc_found
    inc hl
    inc hl
    djnz mc_find
mc_bad:                             ; from anywhere: say ? and go on at MC_ERROR
    call mc_say
    defb "?", CH_CR, CH_LF, CH_END
    ld sp,MC_STACK
    ld hl,(MC_ERROR)
    jp (hl)
mc_found:
    ld bc,mc_loop                   ; the command returns there
    push bc
    ld c,(hl)
    inc hl
    ld b,(hl)
    push bc
    ex de,hl                        ; HL = rest of the line
    ret

mc_commands:
    defb 'D'
    defw mc_dump
    defb 'E'
    defw mc_edit
    defb 'I'
    defw mc_in
    defb 'O'
    defw mc_out
    defb 'G'
    defw mc_go
    defb 'R'
    defw mc_regs
    defb 'X'
    defw mc_boot
    defb '?'
    defw mc_help
mc_commands_end:

mc_help:
    call mc_end
    call mc_say
    defb "D 100 1FF       vis minnet fra 100 til 1FF. D alene: videre", CH_CR, CH_LF
    defb "E 100 3E 05     skriv 3E 05 fra adresse 100", CH_CR, CH_LF
    defb "E 100           en og en: ny verdi, Enter = neste, . = slutt", CH_CR, CH_LF
    defb "I 7   O 7 30    les port 7, skriv 30 til port 7", CH_CR, CH_LF
    defb "G 100           kj|r fra 100. G alene: fortsett", CH_CR, CH_LF
    defb "R   R HL 1234   vis registrene, sett HL", CH_CR, CH_LF
    defb "X               start fra disk", CH_CR, CH_LF
    defb "Alle tall er heksadesimale. FF (RST 38) i et program stopper det.", CH_CR, CH_LF, CH_END
    ret

mc_boot:
    call mc_end
    jp v_boot                       ; it turns the ROMs off itself

; ----------------------------------------------------------------------
; D from to. Any key stops it.
mc_dump:
    ld bc,(con_width)               ; 16 bytes take 72 columns of 6 dots
    ld a,b
    or a
    ld a,16
    jr nz,mc_dump_width
    ld a,c
    cp 72*6/2
    ld a,16
    jr nc,mc_dump_width
    ld a,8
mc_dump_width:
    ld (MC_WIDTH),a
    call mc_number
    jr z,mc_dump_all                ; no address: go on from the last one
    ld b,d
    ld c,e
    call mc_number
    ld (MC_ADDR),bc
    jr nz,mc_dump_to
mc_dump_all:                        ; 16 lines
    ld a,(MC_WIDTH)
    dec a
    add a,a
    add a,a
    add a,a
    add a,a
    or 15
    ld e,a
    ld d,0
    ld hl,(MC_ADDR)
    add hl,de
    ex de,hl
    jr nc,mc_dump_go
    ld de,0xFFFF
    jr mc_dump_go
mc_dump_to:
    call mc_end
    ld h,d
    ld l,e
    or a
    sbc hl,bc
    jp c,mc_bad                   ; "to" is before "from"
mc_dump_go:
    ld hl,(MC_ADDR)

; HL = address, DE = last address
mc_dump_line:
    push de
    ex de,hl                        ; C = bytes on this line
    or a
    sbc hl,de
    ld a,(MC_WIDTH)
    ld b,a
    ld c,a
    dec a
    inc h
    dec h
    jr nz,mc_dump_full
    cp l
    jr c,mc_dump_full
    ld c,l
    inc c
mc_dump_full:
    ex de,hl
    call mc_hex4
    call mc_space
    push hl
    push bc
mc_dump_hex:
    call mc_space
    ld a,c
    or a
    jr z,mc_dump_blank
    dec c
    call mc_peek
    inc hl
    call mc_hex2
    jr mc_dump_hex_2
mc_dump_blank:
    call mc_space
    call mc_space
mc_dump_hex_2:
    djnz mc_dump_hex
    pop bc
    pop hl
    call mc_space
    call mc_space
    ld b,c
mc_dump_text:
    call mc_peek
    inc hl
    cp 0x20
    jr c,mc_dump_dot
    cp 0x7F
    jr c,mc_dump_char
mc_dump_dot:
    ld a,'.'
mc_dump_char:
    call mc_putc
    djnz mc_dump_text
    call mc_crlf
    ld (MC_ADDR),hl
    pop de
    dec hl                          ; was that the last address?
    ld a,h
    cp d
    jr nz,mc_dump_more
    ld a,l
    cp e
    ret z
mc_dump_more:
    inc hl
    call mc_const
    jr z,mc_dump_line
    jp mc_getc

; ----------------------------------------------------------------------
; E address, or E address byte ...
mc_edit:
    call mc_number
    jp z,mc_bad
    ld (MC_EDIT),de
    call mc_bytes
    ld a,b
    or a
    jr nz,mc_edit_write
    ld hl,mc_edit_ask               ; after an error: ask again
    ld (MC_ERROR),hl
mc_edit_ask:
    ld hl,(MC_EDIT)
    call mc_hex4
    call mc_space
    call mc_space
    call mc_peek
    call mc_hex2
    call mc_space
    call mc_space
    call mc_getline
    call mc_skip
    cp '.'
    jr nz,mc_edit_new
    inc hl
    call mc_end
    jp mc_loop
mc_edit_new:
    call mc_bytes
    ld a,b
    or a
    call nz,mc_edit_write
    jr nz,mc_edit_ask
    ld hl,(MC_EDIT)                 ; only RETURN: leave it, go to the next
    inc hl
    ld (MC_EDIT),hl
    jr mc_edit_ask

; Write B bytes from MC_LINE to MC_EDIT, and move it on. Out: NZ.
mc_edit_write:
    ld de,MC_LINE
    ld hl,(MC_EDIT)
mc_edit_byte:
    ld a,(de)
    inc de
    call mc_poke
    inc hl
    djnz mc_edit_byte
    ld (MC_EDIT),hl
    or 1
    ret

; ----------------------------------------------------------------------
; I port
mc_in:
    call mc_number
    jp z,mc_bad
    call mc_end
    ld b,d                          ; the high byte goes out on A15-A8
    ld c,e
    push ix
    ld ix,mc_ram_in
    call mc_call
    pop ix
    call mc_hex2
    jp mc_crlf

; ----------------------------------------------------------------------
; O port byte
mc_out:
    call mc_number
    jp z,mc_bad
    ld b,d
    ld c,e
    call mc_byte
    jp z,mc_bad
    call mc_end
    ld a,c
    and 0xFC
    cp SYSREG_PORT
    ld a,e
    jr z,mc_out_sysreg
    push ix
    ld ix,mc_ram_out
    call mc_call
    pop ix
    ret
mc_out_sysreg:                      ; the system register (1C-1F). Memory must not change
    and 8                           ; under us, so the program gets bit 3 with G. Bit 2,
    ld (MC_GFX),a                   ; ROMs off, is always 1 for the program
    ld a,e
    and 0xF3
    ld (SYSREG),a
    out (SYSREG_PORT),a
    ret

; ----------------------------------------------------------------------
; G, or G address
mc_go:
    call mc_number
    jr z,mc_go_now
    call mc_end
    ld (MC_PC),de
mc_go_now:
    ld a,(MC_REG_IFF)
    and 4
    jr z,mc_go_di                   ; A = 0 = NOP
    ld a,0xFB                       ; EI
mc_go_di:
    ld (mc_ram_ei),a
    ld hl,(MC_PC)
    ld (mc_ram_jp+1),hl
    ld hl,(MC_SP)
    ld (BREAK_SP),hl
    ld a,(MC_MODE)
    ld (gfx_mode),a
    out (GFX_MODE),a
    ld hl,SYSREG
    ld a,(MC_GFX)
    or (hl)
    ld (hl),a
    ld sp,MC_REG_HL2
    pop hl
    pop de
    pop bc
    pop af
    exx
    ex af,af'
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    pop af                          ; MC_REG_IFF
    jp mc_ram_go

; ----------------------------------------------------------------------
; R, or R name value
mc_regs:
    call mc_skip
    or a
    jr z,mc_show_regs
    ld b,a                          ; B, C, E = the name
    inc hl
    ld c,(hl)
    ld a,c
    or a
    jp z,mc_bad
    inc hl
    ld e,' '
    ld a,(hl)
    cp 0x27
    jr nz,mc_regs_name
    ld e,a
    inc hl
mc_regs_name:
    ld ix,mc_reg_tab-5
mc_regs_next:
    push de
    ld de,5
    add ix,de
    pop de
    ld a,(ix+0)
    or a
    jp z,mc_bad
    cp b
    jr nz,mc_regs_next
    ld a,(ix+1)
    cp c
    jr nz,mc_regs_next
    ld a,(ix+2)
    cp e
    jr nz,mc_regs_next
    call mc_number
    jp z,mc_bad
    call mc_end
    ld l,(ix+3)
    ld h,(ix+4)
    ld (hl),e
    inc hl
    ld (hl),d

mc_show_regs:
    ld ix,mc_reg_tab
mc_show_next:
    ld a,(ix+0)
    or a
    jr z,mc_show_flags
    ld c,(ix+2)
    ld a,c
    cp 0x27                         ; AF' starts the second line
    jr nz,mc_show_name
    ld a,(ix+0)
    cp 'A'
    call z,mc_crlf
mc_show_name:
    ld a,(ix+0)
    call mc_putc
    ld a,(ix+1)
    call mc_putc
    ld a,c
    cp ' '
    call nz,mc_putc
    ld a,'='
    call mc_putc
    ld l,(ix+3)
    ld h,(ix+4)
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    call mc_hex4
    call mc_space
    ld de,5
    add ix,de
    jr mc_show_next
mc_show_flags:
    call mc_say
    defb "Flagg=", CH_END
    ld a,(MC_REG_AF)
    ld e,a
    ld hl,mc_flag_names
    ld b,8
mc_show_flag:
    ld a,(hl)
    inc hl
    sla e
    jr c,mc_show_flag_2
    cp '.'                          ; bits 5 and 3 have no name
    jr z,mc_show_flag_3
    ld a,'-'
mc_show_flag_2:
    cp '.'
    call nz,mc_putc
mc_show_flag_3:
    djnz mc_show_flag
    call mc_space
    ld a,(MC_REG_IFF)
    and 4
    ld a,'E'                        ; interrupts: EI or DI
    jr nz,mc_show_ei
    ld a,'D'
mc_show_ei:
    call mc_putc
    ld a,'I'
    call mc_putc
    jp mc_crlf

mc_flag_names:
    defb "SZ.H.PNC"
mc_reg_tab:
    defb "PC "
    defw MC_PC
    defb "SP "
    defw MC_SP
    defb "AF "
    defw MC_REG_AF
    defb "BC "
    defw MC_REG_BC
    defb "DE "
    defw MC_REG_DE
    defb "HL "
    defw MC_REG_HL
    defb "IX "
    defw MC_REG_IX
    defb "IY "
    defw MC_REG_IY
    defb "AF", 0x27
    defw MC_REG_AF2
    defb "BC", 0x27
    defw MC_REG_BC2
    defb "DE", 0x27
    defw MC_REG_DE2
    defb "HL", 0x27
    defw MC_REG_HL2
    defb 0

; ----------------------------------------------------------------------
; Reading the line. HL = next character.

; Skip spaces. Out: A = the character there, 0 at the end.
mc_skip:
    ld a,(hl)
    cp ' '
    ret nz
    inc hl
    jr mc_skip

; Nothing more may follow.
mc_end:
    call mc_skip
    or a
    ret z
    jp mc_bad

; Hexadecimal number, 1 to 4 digits. Out: DE and NZ, or Z if there is none.
mc_number:
    call mc_skip
    or a
    ret z
    push bc
    ld de,0
    ld b,5
mc_number_digit:
    ld a,(hl)
    or a
    jr z,mc_number_end
    cp ' '
    jr z,mc_number_end
    sub '0'
    jp c,mc_bad
    cp 10
    jr c,mc_number_add
    sub 'A'-'0'
    jp c,mc_bad
    cp 6
    jp nc,mc_bad
    add a,10
mc_number_add:
    dec b
    jp z,mc_bad                   ; five digits
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    or l
    ld l,a
    ex de,hl
    inc hl
    jr mc_number_digit
mc_number_end:
    pop bc
    or 1
    ret

; The same, but at most FF.
mc_byte:
    call mc_number
    ret z
    inc d
    dec d
    jp nz,mc_bad
    or 1
    ret

; Bytes to the end of the line, to MC_LINE. They take less room than the text, so they
; never catch up with it. Out: B = count.
mc_bytes:
    ld ix,MC_LINE
    ld b,0
mc_bytes_next:
    call mc_byte
    ret z
    ld (ix+0),e
    inc ix
    inc b
    jr mc_bytes_next

; ----------------------------------------------------------------------
; Console and memory. All registers are kept, but A when it is the answer.

; Read a line to MC_LINE, in upper case. Out: HL = MC_LINE.
mc_getline:
    push bc
    ld hl,MC_LINE
    ld b,0
mc_getline_key:
    call mc_getc
    cp CH_CR
    jr z,mc_getline_end
    cp 0x7F                         ; SLETT and left arrow
    jr z,mc_getline_back
    cp 0x08
    jr z,mc_getline_back
    cp 0x20
    jr c,mc_getline_key
    cp 0x7F
    jr nc,mc_getline_key
    cp 'a'
    jr c,mc_getline_put
    cp 'z'+1
    jr nc,mc_getline_put
    and 0xDF
mc_getline_put:
    ld c,a
    ld a,b
    cp MC_LINE_MAX
    jr nc,mc_getline_key
    ld (hl),c
    inc hl
    inc b
    ld a,c
    call mc_putc
    jr mc_getline_key
mc_getline_back:
    ld a,b
    or a
    jr z,mc_getline_key
    dec b
    dec hl
    call mc_say
    defb 0x08, ' ', 0x08, CH_END
    jr mc_getline_key
mc_getline_end:
    ld (hl),0
    ld hl,MC_LINE
    pop bc

mc_crlf:
    call mc_say
    defb CH_CR, CH_LF, CH_END
    ret

mc_say:                             ; print the text after the CALL
    ex (sp),hl
    push af
mc_say_next:
    ld a,(hl)
    inc hl
    cp CH_END
    jr z,mc_say_end
    call mc_putc
    jr mc_say_next
mc_say_end:
    pop af
    ex (sp),hl
    ret

mc_hex4:                            ; HL
    push af
    ld a,h
    call mc_hex2
    ld a,l
    call mc_hex2
    pop af
    ret
mc_hex2:                            ; A
    push af
    rrca
    rrca
    rrca
    rrca
    call mc_hex1
    pop af
mc_hex1:
    push af
    and 15
    add a,0x90
    daa
    adc a,0x40
    daa
    call mc_putc
    pop af
    ret

mc_space:
    push af
    ld a,' '
    call mc_putc
    pop af
    ret
mc_putc:
    push ix
    ld ix,v_conout_safe
    jr mc_call_pop
mc_getc:
    push ix
    ld ix,v_conin_safe
    jr mc_call_pop
mc_peek:                            ; A = (HL) in RAM
    push ix
    ld ix,mc_ram_peek
    jr mc_call_pop
mc_poke:                            ; (HL) = A in RAM
    push ix
    ld ix,mc_ram_poke
mc_call_pop:
    call mc_call
    pop ix
    ret
mc_const:                           ; NZ if a key waits
    push bc
    push de
    push hl
    push ix
    push iy
    ld ix,v_const
    call mc_call
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    ret
