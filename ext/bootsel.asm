; SPDX-License-Identifier: GPL-3.0-or-later
; Boot choice. Runs in RAM (EXT_RAM) after the banner and any error texts, in place of
; the monitor's own boot. ROMs off, interrupts on.
;
; Only the chosen drive is tried. If it does not work, the monitor's boot goes on as
; usual: floppy A and the hard disk in turn.
;
; Floppy B: TIKO's boot sector, and TIKO itself, use drive 0. So the two drives change
; places in the monitor: drive 0 becomes the one marked B, and drive 1 the one marked A.
; That lasts until the next cold start.
;
; DANGER: programs that set the drive select bits themselves still see the real
; drives. TIKO's NYPLATE (format) and RAKOPI (raw copy) do. After a start from B,
; "NYPLATE B:" formats the disk the machine was started from, although DIR B: shows
; the other one. Nothing here can prevent that, so there is a warning, and a key must
; be pressed.

v_boot          equ 0xF003          ; the monitor's jump table
v_select        equ 0xF01B
v_seek          equ 0xF021
v_read          equ 0xF024
v_format        equ 0xF030
v_conin_safe    equ 0xF05D
delay_10ms      equ 0xF2C3

ext_boot_a:
    call print_inline
    defb CH_CR, CH_LF, "Starter fra diskett A", CH_CR, CH_LF, CH_END
    ld bc,FLOPPY_TRIES*256+0
    jp boot_choice
ext_boot_b:
    call print_inline
    defb CH_CR, CH_LF, "Starter fra diskett B. A: er stasjon B, og B: er stasjon A.", CH_CR, CH_LF
    defb CH_COLOUR, "ADVARSEL: NYPLATE og R]KOPI bytter ikke. Der er B: platen du starter fra!", CH_NORMAL, CH_CR, CH_LF
    defb "Trykk en tast", CH_CR, CH_LF, CH_END
    call v_conin_safe
    ld de,0x03F6                    ; OR 3, XOR C: 1 gives 2, and 2 gives 1
    ld a,0xA9
    call boot_set_bits
    ld bc,FLOPPY_TRIES*256+0
    jr boot_choice
ext_boot_h:
    call print_inline
    defb CH_CR, CH_LF, "Starter fra harddisken", CH_CR, CH_LF, CH_END
    ld bc,HD_TRIES*256+4

; B = tries, C = drive
boot_choice:
    ld sp,STACK_TOP
    push bc
    call v_format                   ; find the format
    jr c,boot_choice_failed
    pop bc
    push bc
    call v_select
    jr nz,boot_choice_failed
    ld bc,0                         ; track 0
    call v_seek
    jr nz,boot_choice_failed
    ld hl,BOOTBUF
    ld c,1                          ; sector 1
    call v_read
    jr nz,boot_choice_failed
    ld hl,BOOTBUF                   ; 128 equal bytes: a data disk, not a boot sector
    ld b,127
    ld a,(hl)
boot_choice_check:
    inc hl
    cp (hl)
    jr nz,boot_choice_run
    djnz boot_choice_check
boot_choice_failed:
    ld b,50                         ; 0.5 s, in case the drive is still starting
boot_choice_wait:
    call delay_10ms
    djnz boot_choice_wait
    pop bc
    djnz boot_choice
    call print_inline
    defb CH_CR, CH_LF, CH_COLOUR, "Fant ikke noe system der. Pr|ver A og harddisken", CH_NORMAL, CH_CR, CH_LF, CH_END
    ld de,0xFCE6                    ; AND FC, OR C: the drives as they were
    ld a,0xB1
    call boot_set_bits
    ld hl,0xFFFF                    ; no drive in use, no tracks known
    ld (FD_DRIVE),hl
    ld (FD_DRIVE+1),hl
    jp v_boot

boot_choice_run:                    ; from here as the monitor's boot
    ld sp,STACK_TOP
    ld hl,BOOTBUF
    ld de,0x0080
    ld bc,128
    ldir
    ld hl,(RAM_RESULT)
    ld a,h
    or l
    jp z,BOOTBUF
    call print_inline               ; after an error text: leave it on the screen
    defb CH_CR, CH_LF, CH_LF, CH_END
    jp BOOTBUF

; Write DE, A in the two places where the monitor sets the drive select bits.
boot_set_bits:
    ld (FD_SELECT_BITS),de
    ld (FD_SELECT_BITS+2),a
    ld (FD_TRY_BITS),de
    ld (FD_TRY_BITS+2),a
    ret
