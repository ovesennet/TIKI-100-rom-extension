; SPDX-License-Identifier: GPL-3.0-or-later
; Game: ORMEN LANGE, a snake. From the test menu, so it runs in RAM (EXT_RAM) with the
; ROMs off and interrupts on. 4 colours, 32 x 25 cells of 16 x 10 dots; the top row is
; text. The snake is kept in the map: each of its cells holds the direction to the next
; one, so the tail can follow the head.

print_hex4      equ 0xF2E6          ; monitor: print HL as four hex digits and a space
v_kbd_st        equ 0xF051          ; is a key waiting?
v_kbd_get       equ 0xF054          ; read it

SG_MAP          equ 0xA000          ; 32 bytes per row. sg_draw needs H x 8 = 0
SG_EMPTY        equ 0               ; in the map; 1-4 = snake, direction + 1
SG_WALL         equ 5
SG_APPLE        equ 6

SG_VARS         equ 0xB050
SG_DIR          equ SG_VARS+0       ; direction: 0 right, 1 down, 2 left, 3 up
SG_TURN1        equ SG_VARS+1       ; the next two turns, FF = none
SG_TURN2        equ SG_VARS+2
SG_LAST         equ SG_VARS+3       ; direction after those turns
SG_HEAD         equ SG_VARS+4       ; map addresses
SG_TAIL         equ SG_VARS+6
SG_GROW         equ SG_VARS+8       ; steps left before the tail moves
SG_LEFT         equ SG_VARS+9       ; apples left on this level
SG_LEVEL        equ SG_VARS+10      ; 1-9
SG_SCORE        equ SG_VARS+11      ; word, BCD
SG_SEED         equ SG_VARS+13      ; word, for the random numbers
SG_SOUND        equ SG_VARS+15      ; word: next note
SG_VOLUME       equ SG_VARS+17      ; volume of this one, 0 = silent

SG_APPLES       equ 10              ; per level
SG_LEVELS       equ 9
SG_START        equ SG_MAP+22*32+3  ; the snake starts here, to the right

sg_start:
    call st_off
    call print_inline
    defb CH_PALETTE, CH_NORMAL, CH_CLEAR, CH_COLOUR, "ORMEN LANGE", CH_NORMAL, CH_CR, CH_LF, CH_LF
    defb "Styr ormen med piltastene. Den vokser for hvert eple.", CH_CR, CH_LF
    defb "10 epler gir ny bane. Pass deg for veggene og halen!", CH_CR, CH_LF, CH_LF
    defb "MELLOMROM  Start. Under spillet: pause til neste tast", CH_CR, CH_LF
    defb "RETUR  Tilbake", CH_CR, CH_LF, CH_END
sg_start_key:
    call v_conin_safe
    cp CH_CR
    jp z,ext_tester
    cp ' '
    jr nz,sg_start_key

sg_new:
    ld hl,(TICKS)                   ; as random as the player
    ld (SG_SEED),hl
    ld hl,0
    ld (SG_SCORE),hl
    xor a
    ld (SG_VOLUME),a
    ld a,6                          ; noise pitch for the crash
    out (AY_REG),a
    ld a,24
    out (AY_DATA),a
    ld a,1

; Start level A.
sg_level:
    ld (SG_LEVEL),a
    ld hl,sg_snd_level
    call sg_play
    call print_inline
    defb CH_CLEAR, CH_CURSOR_OFF, "ORMEN LANGE      Bane ", CH_END
    ld a,(SG_LEVEL)
    add a,'0'
    call v_conout_safe
    call print_inline
    defb "      Poeng ", CH_END
    ld hl,(SG_SCORE)
    call print_hex4
    call print_inline
    defb "     Rekord ", CH_END
    ld hl,(sg_record)
    call print_hex4
    ld hl,sg_palette
    ld a,0x20                       ; 4 colours, 512 dots
    call pt_palette

    ld hl,SG_MAP                    ; not empty outside the field
    ld de,SG_MAP+1
    ld bc,32*32-1
    ld (hl),SG_WALL
    ldir
    ld hl,SG_MAP+32
    ld de,SG_MAP+33
    ld bc,24*32-1
    ld (hl),SG_EMPTY
    ldir

    ld a,(SG_LEVEL)                 ; 4 lines for the frame, and 2 more for each level up to 5
    cp 5
    jr c,sg_few_walls
    ld a,5
sg_few_walls:
    add a,a
    add a,2
    ld b,a
    ld ix,sg_walls
sg_wall_line:
    push bc
    ld l,(ix+0)
    ld h,(ix+1)
    ld b,(ix+3)
sg_wall_cell:
    push bc
    ld (hl),SG_WALL
    ld de,sg_pic_wall
    ld c,0xAA                       ; colour 2
    call sg_draw
    ld a,(ix+2)
    call sg_move
    pop bc
    djnz sg_wall_cell
    ld bc,4
    add ix,bc
    pop bc
    djnz sg_wall_line

    ld hl,SG_START
    ld (SG_HEAD),hl
    ld (SG_TAIL),hl
    xor a
    ld (SG_DIR),a
    ld (SG_LAST),a
    dec a
    ld (SG_TURN1),a
    ld (SG_TURN2),a
    ld a,3
    ld (SG_GROW),a
    ld a,SG_APPLES
    ld (SG_LEFT),a
    call sg_draw_head
    call sg_new_apple
    ld b,60                         ; time to look at the level
    jr sg_wait

; ---- One step

sg_step:
    ld a,(SG_LEVEL)                 ; 0.14 s on level 1, 0.06 s on level 9
    ld b,a
    ld a,15
    sub b
    ld b,a
sg_wait:
    call sg_tick
    call sg_key
    jr z,sg_wait_next
    cp CH_CR
    jp z,sg_start
    cp ' '
    call z,sg_pause
    call sg_turn
sg_wait_next:
    djnz sg_wait

    ld a,(SG_TURN1)                 ; the next turn, if there is one
    cp 0xFF
    jr z,sg_no_turn
    ld (SG_DIR),a
    ld a,(SG_TURN2)
    ld (SG_TURN1),a
    ld a,0xFF
    ld (SG_TURN2),a
sg_no_turn:
    ld hl,(SG_HEAD)
    ld a,(SG_DIR)
    inc a
    ld (hl),a
    ld de,sg_pic_body
    ld c,0x55                       ; colour 1
    call sg_draw

    ld hl,SG_GROW                   ; the tail goes first: the head may take its place
    ld a,(hl)
    or a
    jr z,sg_tail_moves
    dec (hl)
    jr sg_tail_done
sg_tail_moves:
    ld hl,(SG_TAIL)
    ld b,(hl)
    ld (hl),SG_EMPTY
    ld c,0
    call sg_draw
    ld a,b
    dec a
    call sg_move
    ld (SG_TAIL),hl
sg_tail_done:
    ld hl,(SG_HEAD)
    ld a,(SG_DIR)
    call sg_move
    ld a,(hl)
    or a
    jr z,sg_move_head
    cp SG_APPLE
    jr nz,sg_crash
    ld (SG_HEAD),hl
    call sg_draw_head
    ld hl,sg_snd_apple
    call sg_play
    ld hl,SG_GROW
    inc (hl)
    inc (hl)
    inc (hl)
    ld a,(SG_LEVEL)                 ; as many points as the number of the level
    ld hl,SG_SCORE
    add a,(hl)
    daa
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,0
    daa
    ld (hl),a
    ld bc,35                        ; over the old score
    call tester_goto
    ld hl,(SG_SCORE)
    call print_hex4
    ld hl,SG_LEFT
    dec (hl)
    jr z,sg_level_done
    call sg_new_apple
    jp sg_step
sg_move_head:
    ld (SG_HEAD),hl
    call sg_draw_head
    jp sg_step

sg_level_done:
    ld a,(SG_LEVEL)
    cp SG_LEVELS
    jp z,sg_level
    inc a
    jp sg_level

; ---- The end

sg_crash:
    ld hl,sg_snd_crash
    call sg_play
    ld bc,0x0C10
    call tester_goto
    call print_inline
    defb " AU!  MELLOMROM: nytt spill  RETUR: tilbake ", CH_END
    ld hl,(SG_SCORE)
    ld de,(sg_record)
    or a
    sbc hl,de
    jr c,sg_end_key
    jr z,sg_end_key
    add hl,de
    ld (sg_record),hl
    ld b,70                         ; the crash first, then a fanfare
sg_end_wait:
    call sg_tick
    djnz sg_end_wait
    ld hl,sg_snd_level
    call sg_play
    ld bc,0x0E21
    call tester_goto
    call print_inline
    defb " NY REKORD! ", CH_END
sg_end_key:
    call sg_tick
    call sg_key
    jr z,sg_end_key
    cp CH_CR
    jp z,sg_start
    cp ' '
    jr nz,sg_end_key
    jp sg_new

; ---- Keys

; A = key, or Z if there is none.
sg_key:
    call v_kbd_st
    ret z
    call v_kbd_get
    or a
    ret

; Wait for another key than space, which may still be repeating.
sg_pause:
    call st_off
sg_pause_key:
    call v_conin_safe
    cp ' '
    jr z,sg_pause_key
    cp CH_CR
    ret nz
    pop hl
    jp sg_start

; Key A: if it is a turn to the left or right of the way the snake will be going, put it in
; line. So a key that repeats counts once, and the snake never turns back into itself.
sg_turn:
    ld c,0
    cp 0x18                         ; right
    jr z,sg_turn_ok
    inc c
    cp 0x0B                         ; down
    jr z,sg_turn_ok
    inc c
    cp 0x08                         ; left
    jr z,sg_turn_ok
    inc c
    cp 0x1C                         ; up
    ret nz
sg_turn_ok:
    ld hl,SG_LAST
    ld a,c
    xor (hl)
    rra
    ret nc                          ; the same way, or straight back
    ld hl,SG_TURN1
    ld a,(hl)
    inc a
    jr z,sg_turn_store
    inc hl
    ld a,(hl)
    inc a
    ret nz                          ; two are waiting already
sg_turn_store:
    ld (hl),c
    ld a,c
    ld (SG_LAST),a
    ret

; ---- The field

; HL = the next cell in direction A. BC is kept.
sg_move:
    ld de,1
    rra
    jr nc,sg_move_one
    ld e,32
sg_move_one:
    rra
    jr c,sg_move_back
    add hl,de
    ret
sg_move_back:
    or a
    sbc hl,de
    ret

; Put an apple in an empty cell. The number series (x 5 + odd number) goes through all
; 65536 values, so it always finds one.
sg_new_apple:
    ld hl,(SG_SEED)
sg_apple_try:
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,de
    ld de,0x3711
    add hl,de
    ld (SG_SEED),hl
    ld e,h                          ; the ten highest bits are the cell
    ld a,l
    rlca
    rlca
    and 3
    or SG_MAP/256
    ld d,a
    ld a,(de)
    or a
    jr nz,sg_apple_try
    ex de,hl
    ld (hl),SG_APPLE
    ld de,sg_pic_apple
    ld c,0xAA
    jr sg_draw

; The head at SG_HEAD, looking the way it goes.
sg_draw_head:
    ld a,(SG_DIR)
    ld l,a                          ; x 10
    add a,a
    add a,a
    add a,l
    add a,a
    ld l,a
    ld h,0
    ld de,sg_pic_head
    add hl,de
    ex de,hl
    ld hl,(SG_HEAD)
    ld (hl),1                       ; anything but empty
    ld c,0x55

; Draw the picture at DE in the cell HL, in the colour in C (repeated in all four dots).
; HL and B are kept.
sg_draw:
    push bc
    push hl
    ld a,l
    add hl,hl
    add hl,hl
    add hl,hl                       ; H = row
    and 0x1F
    add a,a
    add a,a
    ld l,a                          ; 4 bytes per column
    ld a,h
    add a,a
    add a,a
    add a,h
    ld h,a                          ; and 10 lines of 128 bytes per row
    ld b,10
sg_draw_line:
    push bc
    ld a,(de)
    inc de
    push de
    ld d,a
    ld b,4
sg_draw_byte:
    push bc
    sla d                           ; each bit is two dots wide. The first dot is lowest
    sbc a,a
    and 0x0F
    ld e,a
    sla d
    sbc a,a
    and 0xF0
    or e
    and c
    call v_gfxwrite
    inc hl
    pop bc
    djnz sg_draw_byte
    ld de,128-4
    add hl,de
    pop de
    pop bc
    djnz sg_draw_line
    pop hl
    pop bc
    ret

; ---- Sound: channel A, while the game goes on

; Start the sound at HL.
sg_play:
    ld a,7
    out (AY_REG),a
    ld a,(hl)
    inc hl
    out (AY_DATA),a
    ld (SG_SOUND),hl
    ld a,3                          ; the first note at the next tick
    ld (SG_VOLUME),a
    ret

; Wait 10 ms, and go on with the sound: 5 ticks per note, fading. BC is kept.
sg_tick:
    call delay_10ms
    ld a,(SG_VOLUME)
    or a
    ret z
    sub 3
    jr nz,sg_volume
    ld hl,(SG_SOUND)
    ld a,(hl)
    inc hl
    ld (SG_SOUND),hl
    or a
    jr z,sg_volume                  ; the end
    ld l,a                          ; period = 4 x the note
    ld h,0
    add hl,hl
    add hl,hl
    xor a
    out (AY_REG),a
    ld a,l
    out (AY_DATA),a
    ld a,1
    out (AY_REG),a
    ld a,h
    out (AY_DATA),a
    ld a,15
sg_volume:
    ld (SG_VOLUME),a
    ld l,a
    ld a,8
    out (AY_REG),a
    ld a,l
    out (AY_DATA),a
    ret

; Sound chip register 7, notes, 0. Frequency = 2 MHz / 64 / note
sg_snd_apple:
    defb 0xFE, 47, 30, 0                                    ; 665, 1042 Hz
sg_snd_level:
    defb 0xFE, 60, 47, 40, 30, 40, 30, 0                    ; C E G C G C
sg_snd_crash:
    defb 0xF6, 60, 80, 100, 130, 160, 190, 220, 250, 0      ; with noise

; ---- Data

sg_record:
    defw 0                          ; BCD, until the machine restarts

sg_palette:                         ; RRRGGGBB: black, green, red, white
    defb 0x00, 0x1C, 0xE4, 0xFF, 0x00, 0x1C, 0xE4, 0xFF
    defb 0x00, 0x1C, 0xE4, 0xFF, 0x00, 0x1C, 0xE4, 0xFF

macro WALL row, column, direction, length
    defw SG_MAP+(row)*32+(column)
    defb direction, length
endm
sg_walls:
    WALL 1, 0, 0, 32                ; the frame
    WALL 24, 0, 0, 32
    WALL 2, 0, 1, 22
    WALL 2, 31, 1, 22
    WALL 8, 8, 0, 16                ; from level 2
    WALL 17, 8, 0, 16
    WALL 6, 4, 1, 14                ; 3
    WALL 6, 27, 1, 14
    WALL 12, 10, 0, 5               ; 4
    WALL 13, 17, 0, 5
    WALL 2, 10, 1, 4                ; 5
    WALL 2, 21, 1, 4

sg_pic_wall:
    defb 0xFE, 0xFE, 0xFE, 0xFE, 0x00, 0xEF, 0xEF, 0xEF, 0xEF, 0x00
sg_pic_apple:
    defb 0x0C, 0x18, 0x7E, 0xFF, 0xDF, 0xDF, 0xFF, 0xFF, 0x7E, 0x3C
sg_pic_body:
    defb 0x3C, 0x7E, 0xFF, 0xFF, 0xE7, 0xE7, 0xFF, 0xFF, 0x7E, 0x3C
sg_pic_head:
    defb 0x3C, 0x7E, 0xFB, 0xFF, 0xFC, 0xFC, 0xFF, 0xFB, 0x7E, 0x3C     ; right
    defb 0x3C, 0x7E, 0xFF, 0xFF, 0xFF, 0xFF, 0xDB, 0xFF, 0x66, 0x24     ; down
    defb 0x3C, 0x7E, 0xDF, 0xFF, 0x3F, 0x3F, 0xFF, 0xDF, 0x7E, 0x3C     ; left
    defb 0x24, 0x66, 0xFF, 0xDB, 0xFF, 0xFF, 0xFF, 0xFF, 0x7E, 0x3C     ; up
