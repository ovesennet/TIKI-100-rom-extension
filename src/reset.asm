; Runs in ROM at 0000: reset, RAM test, checksum, copy to RAM.

; ----------------------------------------------------------------------
; reset (0000)
; Power-on and reset. Everything up to the copy at rom_copy uses registers
; only: no RAM has been tested yet.
reset:
    di
    jr reset_go                     ; over the text below
    defb 0xFF, 0xFF, 0xFF
    defb 0xEA                       ; first byte of the checksum; probably here to make the sum 0
    defb "MONITOR for TIKI 100 (c) Per B. Jensen for Tiki-Data A/S"

; ----------------------------------------------------------------------
; reset_go (003F)
; RAM test and ROM checksum.
; B counts what went wrong: 2 = nothing, +2 = RAM error, +1 = ROM error.
reset_go:
    ld sp,STACK_TOP
    ld b,2                          ; no errors yet
    ld a,0x20                       ; port 7F is on the expansion bus; purpose unknown
    out (0x7F),a
    ld hl,0x4000                    ; RAM under the ROM (0000-3FFF) is not tested
    ld de,0xC000                    ; 48K, 4000-FFFF
ramtest_loop:
    ld c,(hl)                       ; keep the old contents
    ld a,e                          ; each cell gets one value only: the low byte of the count
    ld (hl),a
    xor (hl)                        ; 0 if it reads back the same, else the bits that differ
    jr nz,ramtest_bad
    ld (hl),c                       ; put the old contents back
    inc hl
    dec de
    ld a,d
    or e
    jr nz,ramtest_loop
    jr ramtest_done
ramtest_bad:
    inc b
    inc b
ifdef V203W
    xor c                           ; BUG 3: XOR with the old contents spoils the bit pattern
else
    nop                             ; fix 3: A is already the bad bits
endif
ramtest_done:
    ld (RAM_RESULT),a               ; 0 = OK, else the bad bits
    ld (hl),c
    xor a                           ; checksum: bytes 0006-1FFF must add up to 0
    ld hl,6
    ld de,0x2000-6
romsum_loop:
    add a,(hl)
    ld c,a
    inc hl
    dec de
    ld a,e
    or d
    ld a,c
    jr nz,romsum_loop
    or a
    jr z,romsum_done
    inc b
ifdef V203W
    cpl                             ; BUG 4: a sum of FF becomes 0, which means "no error"
else
    nop                             ; fix 4: A is not 0 here, and must stay so
endif

; ----------------------------------------------------------------------
; romsum_done (0079)
; Blink the lamp: 1 = OK, 2 = ROM error, 3 = RAM error, 4 = both.
romsum_done:
    ld (ROM_RESULT),a
    sla b                           ; lamp changes = 2 x blinks
    dec b
    ld c,0x31                       ; first value for the system register: ROM on, single density, drive 0
blink_loop:
    dec b
    jr z,rom_copy
    ld hl,0x6000                    ; delay count
blink_delay:
    ex de,hl                        ; two EX that cancel out: only to pass the time
    ex de,hl
    dec hl
    ld a,h
    or l
    jr nz,blink_delay
    ld a,c
    xor 0x20                        ; bit 5 = lamp
    out (SYSREG_PORT),a
    ld c,a
    jr blink_loop

; ----------------------------------------------------------------------
; rom_copy (0096)
; Copy the three run-time blocks from ROM to RAM.
rom_copy:
    ld hl,init_rom
    ld de,init
    ld bc,init_end-init
    ldir
    ld hl,console_rom
    ld de,console
    ld bc,0x1000                    ; 256 bytes too many: the first page of socket U9 lands at EF00-EFFF
    ldir
    ld hl,monitor_rom
    ld de,monitor
    ld bc,monitor_end-monitor+0x100 ; 256 bytes too many: leftovers land at F9E9-FAE8
    ldir
    jp init
