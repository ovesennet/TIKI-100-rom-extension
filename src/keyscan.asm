; Runs in ROM, inside the timer interrupt: keyboard.

; ----------------------------------------------------------------------
; kbd_tick (00BA)
; Keyboard, called from the timer interrupt (125 times a second) with the ROM
; paged in. Finds at most one changed key per call, and handles debounce,
; auto-repeat and the queue.
;
; KBD_TIMER counts ticks: 2 after a new key (debounce), then 0x6E-0x0A = 100
; ticks (0.8 s) to the first repeat, then 6 ticks (48 ms) between repeats.
kbd_tick:
    call kbd_scan                   ; A = character, C = KBD_STATE
    bit 7,c                         ; bit 7: a character key changed
    ld hl,KBD_TIMER
    jr nz,kbd_changed
kbd_repeat:
    xor a
    cp (hl)
    ret z                           ; no key is waiting or repeating
    dec (hl)
    cp (hl)
    jr nz,kbd_repeat_next
    ld a,(KBD_MODE)
    bit 4,a                         ; auto-repeat turned off?
    jr nz,kbd_send                  ; yes: send it once and leave the timer at 0
    jr kbd_repeat_first
kbd_repeat_next:
    ld a,10
    cp (hl)
    ret nz
    ld a,0x10                       ; 6 ticks to the next one
    jr kbd_repeat_set
kbd_repeat_first:
    ld a,0x6E
kbd_repeat_set:
    ld (hl),a
kbd_send:
    ld hl,KBD_STATE
    res 5,(hl)                      ; the character is no longer waiting
    ld a,(KBD_CHAR)
    ld hl,KBQ
    ld de,KBQ_BUF
    jp queue_put
kbd_changed:
    bit 6,c                         ; bit 6: pressed (1) or released (0)
    jr nz,kbd_pressed
    ld a,(KBD_REPKEY)               ; released: is it the key that repeats?
    ld b,a
    ld a,(KBD_KEY)
    cp b
    jr nz,kbd_repeat                ; no: carry on repeating
    xor a                           ; yes: stop
    ld (hl),a
    ld (KBD_CHAR),a
    ld hl,KBD_STATE
    res 5,(hl)
    ret
kbd_pressed:
    ld hl,KBD_CHAR                  ; new character in, old one to B
    ld b,(hl)
    ld (hl),a
    ld hl,KBD_TIMER
    ld a,2                          ; debounce time
    ld (hl),a
    ld a,(KBD_KEY)
    ld (KBD_REPKEY),a
    ld hl,KBD_STATE
    bit 5,(hl)                      ; was the old character still waiting?
    set 5,(hl)
    ret z                           ; no
    ld a,b                          ; yes: send it now
    ld hl,KBQ
    ld de,KBQ_BUF
    jp queue_put

; ----------------------------------------------------------------------
; kbd_scan (012C)
; Read the matrix and find the first key that changed.
; Out: C = KBD_STATE (bit 7 = character key changed, bit 6 = pressed),
; A = its character.
; Function keys (codes 80 and up in the key tables) are handled here, and
; return with bit 7 clear.
kbd_scan:
    xor a
    out (KBD),a                     ; back to column 0
    ld hl,KBD_MODE
    ld b,12                         ; 12 columns
kbd_scan_col:
    in a,(KBD)
    cpl                             ; a pressed key reads 0
    ld e,a
    inc hl
    xor (hl)                        ; compare with the last scan
    jr nz,kbd_scan_found
    djnz kbd_scan_col
    ld hl,KBD_STATE
    res 7,(hl)
    ld c,(hl)
    xor a
    ret

; ----------------------------------------------------------------------
; kbd_scan_found (0146)
; One or more bits changed. Take the lowest one, leave the rest for next time.
kbd_scan_found:
    ld c,0xFF
    ld d,0
    scf
kbd_scan_found_2:
    rl d
    inc c
    rra
    jr nc,kbd_scan_found_2
    ld a,d                          ; D = the bit alone, C = its number
    and e                           ; not 0 if pressed
    ld e,a
    ld a,(hl)
    xor d
    ld (hl),a                       ; update the stored matrix
    ld hl,KBD_STATE
    set 7,(hl)
    set 6,(hl)
    ld a,e
    or a
    jr nz,kbd_scan_found_3
    res 6,(hl)
kbd_scan_found_3:
    ld a,12                         ; key number = column x 8 + bit
    sub b
    add a,a
    add a,a
    add a,a
    or c
    ld (KBD_KEY),a
    ld d,0
    ld e,a
    ld hl,KBD_STATE
    bit 0,(hl)                      ; CTRL held?
    jr nz,kbd_use_ctrl
    bit 1,(hl)                      ; SHIFT held?
    jr nz,kbd_use_shift
    ld hl,key_normal
    jr kbd_lookup
kbd_use_shift:
    ld hl,key_shift
    jr kbd_lookup
kbd_use_ctrl:
    ld hl,key_ctrl
kbd_lookup:
    add hl,de
    ld a,(hl)
    ld hl,KBD_STATE
    bit 7,a                         ; 80 and up: function key
    jr nz,kbd_function
    bit 3,(hl)                      ; GRAFIKK on: set bit 7
    jr z,kbd_lookup_2
    set 7,a
    jr kbd_char
kbd_lookup_2:
    inc hl
    bit 2,(hl)                      ; LOCK mode: letters only?
    dec hl
    jr z,kbd_char
    bit 2,(hl)                      ; and is LOCK on?
    jr z,kbd_char
    cp 0x61                         ; 'a' to '}': turn into capitals
    jr c,kbd_char
    cp 0x7E
    jr nc,kbd_char
    res 5,a
kbd_char:
    set 4,(hl)                      ; a character key has been used since start-up
    ld c,(hl)
    ret

; ----------------------------------------------------------------------
; kbd_function (01B2)
; Function key codes: 80 none, 81 CTRL, 82 SHIFT, 83 LOCK, 84 GRAFIKK,
; 85 SHIFT+BRYT = cold start, 86 CTRL+GRAFIKK = print the screen,
; 87 CTRL+keypad plus = change LOCK mode, 88 CTRL+keypad minus = change
; GRAFIKK mode, 89 CTRL+keypad star = auto-repeat on/off,
; 8A CTRL+/ = boot again.
kbd_function:
    push af
    xor a
    ld (KBD_TIMER),a                ; stop repeating
    pop af
    bit 6,(hl)                      ; pressed?
    jp z,kbd_f81
    cp 0x83
    jr nz,kbd_f87
    inc hl
    bit 2,(hl)                      ; LOCK mode
    dec hl
    ld a,4                          ; letters only: toggle LOCK
    jr nz,kbd_toggle_state
    ld a,6                          ; all keys: toggle LOCK and SHIFT together
    jr kbd_toggle_state
kbd_f87:
    cp 0x87
    jr nz,kbd_f88
    res 1,(hl)                      ; let go of LOCK and SHIFT
    res 2,(hl)
    ld a,4
    jr kbd_toggle_mode
kbd_f88:
    cp 0x88
    jr nz,kbd_f89
    ld a,8                          ; bit 3 of KBD_MODE: GRAFIKK while held, or on/off
kbd_toggle_mode:
    inc hl
    xor (hl)
    ld (hl),a
    dec hl
    jr kbd_lamps
kbd_f89:
    cp 0x89
    jr nz,kbd_f8a
    ld a,0x10
    inc hl
    xor (hl)
    ld (hl),a
    dec hl
    jr kbd_lamps
kbd_toggle_state:
    xor (hl)
    ld (hl),a
kbd_lamps:
    ld a,(SYSREG)
    or 0xA0                         ; both lamps off (active low)
    bit 2,(hl)                      ; LOCK
    jr z,kbd_lamps_2
    res 7,a
kbd_lamps_2:
    bit 3,(hl)                      ; GRAFIKK
    jr z,kbd_lamps_3
    res 5,a
kbd_lamps_3:
    ld (SYSREG),a
    out (SYSREG_PORT),a
    jp kbd_no_char
kbd_f8a:
    cp 0x8A
    jr z,kbd_f8a_2
    cp 0x85
    jr nz,kbd_f86
    bit 2,(hl)                      ; SHIFT+BRYT with LOCK on gives code 3, as BRYT alone does
    jr nz,kbd_f85_lock
kbd_f8a_2:
    bit 4,(hl)                      ; nothing happens until a character key has been used
    jr z,kbd_no_char
    ld hl,v_cold
    cp 0x85
    jr z,kbd_leave
    ld hl,(INT_SP)                  ; boot: leave the interrupted address at the top of the stack
    ld a,(hl)
    ld e,a
    inc hl
    ld a,(hl)
    ld d,a
    ld (STACK_TOP),de
    ld hl,v_boot
    xor a
    ld (KBQ),a                      ; empty the keyboard queue
    ld (KBQ+1),a
    ld (KBQ+2),a
kbd_leave:
    push hl
    jp int_reti                     ; RETI to v_cold or v_boot
kbd_f85_lock:
    ld a,3
    jp kbd_char
kbd_f86:
    cp 0x86
    jr nz,kbd_f81
    push af
    push hl
    call screen_dump
    pop hl
    pop af
    jr kbd_no_char
kbd_f81:
    cp 0x81
    jr nz,kbd_f82
    set 0,(hl)
    bit 6,(hl)                      ; released?
    jr nz,kbd_no_char
    res 0,(hl)
    jr kbd_no_char
kbd_f82:
    cp 0x82
    jr nz,kbd_f84
    set 1,(hl)
    bit 6,(hl)
    jr nz,kbd_no_char
    res 1,(hl)
    inc hl
    bit 2,(hl)
    dec hl
    jr nz,kbd_no_char
    res 2,(hl)                      ; LOCK for all keys: SHIFT turns it off, and the lamp too
    ld a,(SYSREG)
    or 0x80
    ld (SYSREG),a
    out (SYSREG_PORT),a
    jr kbd_no_char
kbd_f84:
    cp 0x84
    jr nz,kbd_no_char
    ld a,8
    bit 6,(hl)                      ; pressed: toggle
    jp nz,kbd_toggle_state
    inc hl
    bit 3,(hl)                      ; released: toggle back if it is to work only while held
    dec hl
    jp nz,kbd_toggle_state
    xor a
    jp kbd_toggle_state
kbd_no_char:
    res 7,(hl)                      ; not a character key
    ld c,(hl)
    xor a
    ret
