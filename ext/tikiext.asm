; SPDX-License-Identifier: GPL-3.0-or-later
; TIKI-100 extension ROM 1.0.0 for socket U9 (2000-3FFF).
; Build: python tools/build.py -> build/tikiext.rom
;
; The monitor calls 2000 during start-up if the byte there is C3 (JP). At that
; point the ROMs are on, interrupts are off, and the I/O chips and the monitor's
; jump table are ready, but the banner is not printed. All registers may be
; changed. Return with RET, the ROMs on and interrupts off.
;
; At every start it prints one line. A key held at start-up chooses:
;   A, B, H   start from floppy A, floppy B or the hard disk
;   K         machine code monitor (mcode.asm)
;   T         test menu: keyboard, sound, picture, memory, and a game (tester.asm,
;             game.asm)
;   M         memory test (memtest.asm). It also runs if the monitor's own RAM
;             test has found an error
; The machine code monitor also takes over the monitor's break routine (RST 38).

    include "../src/defs.inc"

print_inline    equ 0xF2D6          ; monitor: print the text after the CALL
EXT_RAM         equ 0x8000          ; free at start-up: nothing is loaded yet
FONT_ROM        equ 0x1853          ; the font (E753) in U10

SYS_ROM         equ 0xB1            ; system register: ROMs on, lamps off, drive 0
SYS_ROM_GFX     equ 0xB9            ; the same with graphics memory at 4000-BFFF
SYS_ROM_LAMPS   equ 0x11            ; ROMs on, both lamps lit
SYS_RAM         equ 0xB5            ; ROMs off

KEY_A_COL       equ 1               ; keys in the key matrix: column and bit
KEY_A_BIT       equ 3
KEY_B_COL       equ 3
KEY_B_BIT       equ 7
KEY_H_COL       equ 4
KEY_H_BIT       equ 2
KEY_K_COL       equ 5
KEY_K_BIT       equ 2
KEY_M_COL       equ 4
KEY_M_BIT       equ 7
KEY_T_COL       equ 3
KEY_T_BIT       equ 5

; Monitor code in RAM that is changed for the boot choice. src/fixed.inc stops the
; build of the monitor ROM if one of these moves.
INIT_BOOT       equ 0xC0DE          ; JP F003 at the end of start-up
FD_SELECT_BITS  equ 0xF576          ; AND FC, OR C: drive select bits from C = 1 or 2
FD_TRY_BITS     equ 0xF8D8          ; the same in fd_try_select

FLOPPY_TRIES    equ 3               ; about 2.5 s each without a disk
HD_TRIES        equ 8               ; about 0.5 s each without a hard disk

SKIP_HL         equ 0x544D          ; HL' and DE' after a test: do not start it by itself again
SKIP_DE         equ 0x4B49

    org ROM_U9
ext_first:
    jp ext_start                    ; must be first: the monitor looks for C3
    defb "TIKIEXT", 1, 0            ; name, version 1.0

ext_start:
    ld hl,mc_ram_rom                ; the new break routine
    ld de,BREAKPOINT
    ld bc,mc_ram_end-mc_break
    ldir
    xor a
    out (KBD),a                     ; back to column 0
    in a,(KBD)
    in a,(KBD)                      ; column 1
    ld c,a
    in a,(KBD)
    in a,(KBD)                      ; column 3
    ld d,a
    in a,(KBD)                      ; column 4
    ld e,a
    in a,(KBD)                      ; column 5
    ld b,a
    bit KEY_M_BIT,e                 ; a pressed key reads 0
    jp z,memtest
    ld hl,KBD_MATRIX+KEY_A_COL      ; HL, A = the key's place in the monitor's copy of the
    ld a,1<<KEY_A_BIT               ; matrix
    ld ix,ext_boot_a
    bit KEY_A_BIT,c
    jr z,ext_boot
    ld hl,KBD_MATRIX+KEY_B_COL
    ld a,1<<KEY_B_BIT
    ld ix,ext_boot_b
    bit KEY_B_BIT,d
    jr z,ext_boot
    ld hl,KBD_MATRIX+KEY_H_COL
    ld a,1<<KEY_H_BIT
    ld ix,ext_boot_h
    bit KEY_H_BIT,e
    jr z,ext_boot
    ld hl,KBD_MATRIX+KEY_K_COL
    ld a,1<<KEY_K_BIT
    ld ix,ext_machine
    bit KEY_K_BIT,b
    jr z,ext_boot
    ld hl,KBD_MATRIX+KEY_T_COL
    ld a,1<<KEY_T_BIT
    ld ix,ext_tester
    bit KEY_T_BIT,d
    jr z,ext_boot
    exx                             ; restarted after a test? The monitor does not use
    ld a,h                          ; the alternate registers, so they still hold the mark
    xor SKIP_HL/256
    ld b,a
    ld a,l
    xor SKIP_HL%256
    or b
    ld b,a
    ld a,d
    xor SKIP_DE/256
    or b
    ld b,a
    ld a,e
    xor SKIP_DE%256
    or b
    ld hl,0                         ; it counts only once
    exx
    jr z,ext_line
    ld a,(RAM_RESULT)               ; did the monitor find a RAM error?
    or a
    jp nz,memtest
    jr ext_line

; ----------------------------------------------------------------------
; A, B, H, K or T is held. Mark the key as seen, so that the monitor does not take it as
; typed, and let start-up end in our own code instead of the monitor's own boot.
ext_boot:
    ld (hl),a
    ld (INIT_BOOT+1),ix
    exx                             ; clear the mark, see below
    ld hl,0
    exx

; ----------------------------------------------------------------------
; Print the line. This needs graphics memory at 0000-7FFF, where this ROM is, so
; the code is copied to RAM and turns the ROMs off while it runs.
ext_line:
    ld hl,ext_rom
    ld de,EXT_RAM
    ld bc,ext_end-EXT_RAM
    ldir                            ; also sets the game's record to 0
    jp EXT_RAM                      ; its RET goes back to the monitor

ext_rom:
    phase EXT_RAM
    ld a,SYS_RAM                    ; what the monitor sets next
    ld (SYSREG),a
    out (SYSREG_PORT),a
    call print_inline               ; this also turns interrupts on
    defb "Utvidelses-ROM 1.0.0. Hold: A/B diskett, H harddisk, K monitor, M minne, T test", CH_CR, CH_LF, CH_END
    di
    ld a,(SYSREG)
    res 2,a                         ; ROMs on again
    ld (SYSREG),a
    out (SYSREG_PORT),a
    ret

ext_machine:                        ; K held: after the banner, ROMs off
    ld sp,MC_STACK
    call rom_on_di
    jp mc_start

    include "bootsel.asm"
    include "tester.asm"
    include "game.asm"
ext_end:
    dephase

    include "memtest.asm"
    include "mcode.asm"

ext_fill:
    assert ext_fill-ext_first <= 0x2000, "the extension ROM is more than 8 KB"
    defs 0x2000-(ext_fill-ext_first), 0xFF
